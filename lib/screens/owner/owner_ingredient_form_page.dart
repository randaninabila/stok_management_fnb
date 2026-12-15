import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../models/ingredient_model.dart';
import '../../models/inventory_model.dart';
import '../../services/ingredient_management_service.dart';
import '../../services/stock_transaction_service.dart';
import '../../utils/app_colors.dart';
import '../../utils/stock_status.dart';
import '../../widgets/owner_widgets.dart';
import 'owner_data.dart';

class OwnerIngredientFormPage extends StatefulWidget {
  const OwnerIngredientFormPage({
    super.key,
    required this.store,
    required this.onSelectTab,
    this.itemId,
  });

  final OwnerDataStore store;
  final ValueChanged<int> onSelectTab;

  // null = tambah bahan baru, terisi = edit bahan.
  final String? itemId;

  @override
  State<OwnerIngredientFormPage> createState() =>
      _OwnerIngredientFormPageState();
}

class _OwnerIngredientFormPageState extends State<OwnerIngredientFormPage> {
  static const Map<String, String> _itemTypeLabels = {
    'raw_material': 'Bahan Baku',
    'finished_good': 'Barang Jadi',
  };

  final IngredientManagementService _service = IngredientManagementService();

  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _gudangQtyController = TextEditingController();
  final TextEditingController _dapurQtyController = TextEditingController();
  final TextEditingController _gudangMinController = TextEditingController();
  final TextEditingController _dapurMinController = TextEditingController();

  String _category = '';
  String _unit = '';
  String? _itemType;

  bool _isSaving = false;
  String? _error;

  IngredientModel? _ingredient;
  InventoryModel? _gudangDoc;
  InventoryModel? _dapurDoc;

  bool get _isEdit => widget.itemId != null;

  @override
  void initState() {
    super.initState();

    final id = widget.itemId;
    if (id == null) return;

    _ingredient = widget.store.ingredientById(id);

    for (final document in widget.store.inventory) {
      if (document.itemId != id) continue;

      if (document.location == kLocationGudang) _gudangDoc = document;
      if (document.location == kLocationDapur) _dapurDoc = document;
    }

    final ingredient = _ingredient;

    if (ingredient != null) {
      _nameController.text = ingredient.name;
      _category = ingredient.category;
      _unit = ingredient.unit;
      _itemType = ingredient.itemType;
    }

    if (_gudangDoc != null) {
      _gudangMinController.text = _plain(_gudangDoc!.minimumStock);
    }

    if (_dapurDoc != null) {
      _dapurMinController.text = _plain(_dapurDoc!.minimumStock);
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _gudangQtyController.dispose();
    _dapurQtyController.dispose();
    _gudangMinController.dispose();
    _dapurMinController.dispose();
    super.dispose();
  }

  // ----------------------------------------------------
  // Helper
  // ----------------------------------------------------

  String _plain(double value) {
    return value == value.roundToDouble()
        ? value.toStringAsFixed(0)
        : value.toString();
  }

  // Kosong dianggap 0. Mengembalikan null jika bukan angka valid.
  double? _parseNumber(String text) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return 0;

    final parsed = double.tryParse(trimmed.replaceAll(',', '.'));
    if (parsed == null || !parsed.isFinite || parsed < 0) return null;

    return parsed;
  }

  List<String> _distinctValues(Iterable<String> values) {
    final result = values
        .map((value) => value.trim())
        .where((value) => value.isNotEmpty)
        .toSet()
        .toList();

    result.sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
    return result;
  }

  void _refreshAlert(String itemId, String location) {
    // Best-effort: gagal (mis. Functions belum di-deploy) diabaikan.
    StockTransactionService()
        .refreshStockAlert(itemId: itemId, location: location)
        .catchError((Object _) => <String, dynamic>{});
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: AppColors.ownerPrimary,
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  String _errorText(Object error) {
    if (error is IngredientManagementException) return error.message;

    if (error is FirebaseException && error.code == 'permission-denied') {
      return 'Akses ditolak. Pastikan akun Owner aktif dan aturan Firestore '
          'sudah terpasang.';
    }

    return 'Gagal menyimpan data. Silakan coba lagi.';
  }

  // ----------------------------------------------------
  // Simpan
  // ----------------------------------------------------

  Future<void> _save() async {
    FocusScope.of(context).unfocus();

    setState(() => _error = null);

    if (_isEdit) {
      await _saveEdit();
    } else {
      await _saveCreate();
    }
  }

  Future<void> _saveCreate() async {
    final name = _nameController.text.trim();
    final itemType = _itemType;

    if (name.isEmpty) {
      setState(() => _error = 'Nama bahan wajib diisi.');
      return;
    }

    if (_category.trim().isEmpty) {
      setState(() => _error = 'Kategori wajib dipilih atau diisi.');
      return;
    }

    if (_unit.trim().isEmpty) {
      setState(() => _error = 'Satuan wajib dipilih atau diisi.');
      return;
    }

    if (itemType == null) {
      setState(() => _error = 'Jenis item wajib dipilih.');
      return;
    }

    final gudangQty = _parseNumber(_gudangQtyController.text);
    final dapurQty = _parseNumber(_dapurQtyController.text);
    final gudangMin = _parseNumber(_gudangMinController.text);
    final dapurMin = _parseNumber(_dapurMinController.text);

    if (gudangQty == null ||
        dapurQty == null ||
        gudangMin == null ||
        dapurMin == null) {
      setState(() => _error = 'Isi jumlah stok dengan angka nol atau lebih.');
      return;
    }

    setState(() => _isSaving = true);

    try {
      final id = await _service.createIngredient(
        name: name,
        category: _category,
        unit: _unit,
        itemType: itemType,
        gudangQuantity: gudangQty,
        dapurQuantity: dapurQty,
        gudangMinimum: gudangMin,
        dapurMinimum: dapurMin,
      );

      if (gudangQty <= gudangMin) _refreshAlert(id, kLocationGudang);
      if (dapurQty <= dapurMin) _refreshAlert(id, kLocationDapur);

      if (!mounted) return;

      _showMessage('Bahan berhasil ditambahkan.');
      Navigator.pop(context);
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = _errorText(error));
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  Future<void> _saveEdit() async {
    final ingredient = _ingredient;
    if (ingredient == null) return;

    if (_category.trim().isEmpty) {
      setState(() => _error = 'Kategori wajib dipilih atau diisi.');
      return;
    }

    final gudangMin = _parseNumber(_gudangMinController.text);
    final dapurMin = _parseNumber(_dapurMinController.text);

    if (gudangMin == null || dapurMin == null) {
      setState(() => _error = 'Isi stok minimum dengan angka nol atau lebih.');
      return;
    }

    final changedMinimums = <String, double>{};
    final changedLocations = <String>[];

    final gudangDoc = _gudangDoc;
    if (gudangDoc != null && gudangMin != gudangDoc.minimumStock) {
      changedMinimums[gudangDoc.id] = gudangMin;
      changedLocations.add(kLocationGudang);
    }

    final dapurDoc = _dapurDoc;
    if (dapurDoc != null && dapurMin != dapurDoc.minimumStock) {
      changedMinimums[dapurDoc.id] = dapurMin;
      changedLocations.add(kLocationDapur);
    }

    final categoryChanged = _category.trim() != ingredient.category;

    if (!categoryChanged && changedMinimums.isEmpty) {
      _showMessage('Tidak ada perubahan untuk disimpan.');
      Navigator.pop(context);
      return;
    }

    setState(() => _isSaving = true);

    try {
      await _service.updateIngredient(
        ingredientId: ingredient.id,
        category: _category,
        minimumStockByInventoryId: changedMinimums,
      );

      for (final location in changedLocations) {
        _refreshAlert(ingredient.id, location);
      }

      if (!mounted) return;

      _showMessage('Perubahan bahan disimpan.');
      Navigator.pop(context);
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = _errorText(error));
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  // ----------------------------------------------------
  // UI
  // ----------------------------------------------------

  @override
  Widget build(BuildContext context) {
    return OwnerTheme(
      child: Scaffold(
        body: SafeArea(
          bottom: false,
          child: Column(
            children: [
              OwnerSubHeader(
                title: _isEdit ? 'Edit Bahan' : 'Tambah Bahan Baru',
              ),
              Expanded(
                child: ListenableBuilder(
                  listenable: widget.store,
                  builder: (context, _) => _buildForm(),
                ),
              ),
            ],
          ),
        ),
        bottomNavigationBar: OwnerBottomNav(
          currentIndex: 1,
          onTap: widget.onSelectTab,
        ),
      ),
    );
  }

  Widget _buildForm() {
    if (_isEdit && _ingredient == null) {
      return const OwnerStateMessage(
        icon: Icons.inventory_2_outlined,
        message: 'Data bahan tidak ditemukan.',
      );
    }

    final categories = _distinctValues(
      widget.store.ingredients.map((ingredient) => ingredient.category),
    );

    final units = _distinctValues(
      widget.store.ingredients.map((ingredient) => ingredient.unit),
    );

    return ListView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
      children: [
        _FieldLabel('Nama Bahan'),
        if (_isEdit)
          _LockedField(value: _nameController.text)
        else
          TextField(
            controller: _nameController,
            textCapitalization: TextCapitalization.words,
            style: const TextStyle(fontSize: 15, color: AppColors.ownerText),
            decoration: _fieldDecoration(hint: 'cth. Arabica Gayo'),
          ),
        const SizedBox(height: 16),
        _FieldLabel('Kategori'),
        _ChoiceField(
          options: categories,
          hint: 'Pilih Kategori',
          otherHint: 'Tulis kategori baru',
          initialValue: _category,
          onChanged: (value) => _category = value,
        ),
        const SizedBox(height: 16),
        _FieldLabel('Satuan'),
        if (_isEdit)
          _LockedField(value: _unit)
        else ...[
          _ChoiceField(
            options: units,
            hint: 'Pilih Satuan',
            otherHint: 'Tulis satuan baru',
            initialValue: _unit,
            onChanged: (value) => setState(() => _unit = value),
          ),
        ],
        if (!_isEdit) ...[
          const SizedBox(height: 16),
          _FieldLabel('Jenis Item'),
          _DropdownShell(
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                isExpanded: true,
                value: _itemType,
                hint: const Text(
                  'Pilih Jenis Item',
                  style: TextStyle(fontSize: 15, color: AppColors.ownerMuted),
                ),
                icon: const Icon(
                  Icons.keyboard_arrow_down,
                  color: AppColors.ownerMuted,
                ),
                borderRadius: BorderRadius.circular(12),
                dropdownColor: Colors.white,
                items: _itemTypeLabels.entries
                    .map(
                      (entry) => DropdownMenuItem<String>(
                        value: entry.key,
                        child: Text(
                          entry.value,
                          style: const TextStyle(
                            fontSize: 15,
                            color: AppColors.ownerText,
                          ),
                        ),
                      ),
                    )
                    .toList(),
                onChanged: (value) => setState(() => _itemType = value),
              ),
            ),
          ),
          const SizedBox(height: 16),
          _FieldLabel('Stok Gudang Utama (stok awal)'),
          _NumberField(controller: _gudangQtyController, unit: _unit),
          const SizedBox(height: 16),
          _FieldLabel('Stok Dapur (stok awal)'),
          _NumberField(controller: _dapurQtyController, unit: _unit),
        ],
        if (!_isEdit || _gudangDoc != null) ...[
          const SizedBox(height: 16),
          _FieldLabel('Stok Minimum Gudang Utama'),
          _NumberField(
            controller: _gudangMinController,
            unit: _unit,
            editable: _isEdit,
          ),
        ],
        if (!_isEdit || _dapurDoc != null) ...[
          const SizedBox(height: 16),
          _FieldLabel('Stok Minimum Dapur'),
          _NumberField(
            controller: _dapurMinController,
            unit: _unit,
            editable: _isEdit,
          ),
        ],
        if (_isEdit) ...[
          const SizedBox(height: 12),
          const Text(
            'Nama dan satuan tidak dapat diubah agar riwayat stok tetap '
            'konsisten. Jumlah stok diubah melalui transfer, penyesuaian, '
            'atau penerimaan barang.',
            style: TextStyle(fontSize: 12, color: AppColors.ownerMuted),
          ),
        ],
        const SizedBox(height: 20),
        if (_error != null) ...[
          Text(
            _error!,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: AppColors.ownerDanger,
            ),
          ),
          const SizedBox(height: 12),
        ],
        OwnerPrimaryButton(
          label: 'Simpan Bahan',
          isLoading: _isSaving,
          onPressed: _save,
        ),
      ],
    );
  }
}

// ======================================================
// Komponen form
// ======================================================

InputDecoration _fieldDecoration({
  String? hint,
  Widget? suffixIcon,
  String? suffixText,
}) {
  return InputDecoration(
    hintText: hint,
    hintStyle: const TextStyle(fontSize: 15, color: Color(0xFFB4B8B5)),
    suffixIcon: suffixIcon,
    suffixText: suffixText,
    suffixStyle: const TextStyle(fontSize: 14, color: AppColors.ownerMuted),
    filled: true,
    fillColor: AppColors.ownerSurface,
    contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: BorderSide.none,
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: BorderSide.none,
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: const BorderSide(color: AppColors.ownerPrimary, width: 1.2),
    ),
  );
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: AppColors.ownerMuted,
        ),
      ),
    );
  }
}

class _LockedField extends StatelessWidget {
  const _LockedField({required this.value});

  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      decoration: BoxDecoration(
        color: AppColors.ownerSurface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              value.isEmpty ? '-' : value,
              style: const TextStyle(fontSize: 15, color: AppColors.ownerMuted),
            ),
          ),
          const Icon(
            Icons.lock_outline,
            size: 18,
            color: AppColors.ownerMuted,
          ),
        ],
      ),
    );
  }
}

class _NumberField extends StatelessWidget {
  const _NumberField({
    required this.controller,
    required this.unit,
    this.editable = false,
  });

  final TextEditingController controller;
  final String unit;
  final bool editable;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      inputFormatters: [
        FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
      ],
      style: const TextStyle(fontSize: 15, color: AppColors.ownerText),
      decoration: _fieldDecoration(
        hint: '0',
        suffixText: unit.isEmpty ? null : unit,
        suffixIcon: editable
            ? const Icon(
                Icons.edit_outlined,
                size: 20,
                color: AppColors.ownerText,
              )
            : null,
      ),
    );
  }
}

class _DropdownShell extends StatelessWidget {
  const _DropdownShell({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.ownerSurface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: child,
    );
  }
}

// Dropdown dari nilai yang sudah ada di data, plus opsi "Lainnya...".
class _ChoiceField extends StatefulWidget {
  const _ChoiceField({
    required this.options,
    required this.hint,
    required this.otherHint,
    required this.initialValue,
    required this.onChanged,
  });

  final List<String> options;
  final String hint;
  final String otherHint;
  final String initialValue;
  final ValueChanged<String> onChanged;

  @override
  State<_ChoiceField> createState() => _ChoiceFieldState();
}

class _ChoiceFieldState extends State<_ChoiceField> {
  static const String _otherKey = '__other__';

  final TextEditingController _otherController = TextEditingController();
  String? _selected;

  @override
  void initState() {
    super.initState();

    final initial = widget.initialValue;

    if (initial.isNotEmpty && widget.options.contains(initial)) {
      _selected = initial;
    } else if (initial.isNotEmpty) {
      _selected = _otherKey;
      _otherController.text = initial;
    } else if (widget.options.isEmpty) {
      _selected = _otherKey;
    }
  }

  @override
  void dispose() {
    _otherController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _DropdownShell(
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              isExpanded: true,
              value: _selected,
              hint: Text(
                widget.hint,
                style: const TextStyle(
                  fontSize: 15,
                  color: AppColors.ownerText,
                ),
              ),
              icon: const Icon(
                Icons.keyboard_arrow_down,
                color: AppColors.ownerMuted,
              ),
              borderRadius: BorderRadius.circular(12),
              dropdownColor: Colors.white,
              items: [
                ...widget.options.map(
                  (option) => DropdownMenuItem<String>(
                    value: option,
                    child: Text(
                      option,
                      style: const TextStyle(
                        fontSize: 15,
                        color: AppColors.ownerText,
                      ),
                    ),
                  ),
                ),
                const DropdownMenuItem<String>(
                  value: _otherKey,
                  child: Text(
                    'Lainnya...',
                    style: TextStyle(
                      fontSize: 15,
                      color: AppColors.ownerPrimary,
                    ),
                  ),
                ),
              ],
              onChanged: (value) {
                setState(() => _selected = value);

                widget.onChanged(
                  value == _otherKey
                      ? _otherController.text.trim()
                      : (value ?? ''),
                );
              },
            ),
          ),
        ),
        if (_selected == _otherKey) ...[
          const SizedBox(height: 8),
          TextField(
            controller: _otherController,
            style: const TextStyle(fontSize: 15, color: AppColors.ownerText),
            decoration: _fieldDecoration(hint: widget.otherHint),
            onChanged: (value) => widget.onChanged(value.trim()),
          ),
        ],
      ],
    );
  }
}