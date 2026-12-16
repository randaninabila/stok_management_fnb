import 'package:flutter/material.dart';

import '../../models/ingredient_model.dart';
import '../../models/inventory_model.dart';
import '../../models/purchase_request_model.dart';
import '../../models/stock_movement_model.dart';
import '../../models/user_model.dart';

import '../../services/auth_service.dart';
import '../../services/ingredient_service.dart';
import '../../services/inventory_service.dart';
import '../../services/purchase_request_service.dart';
import '../../services/stock_movement_service.dart';
import '../../services/stock_transaction_service.dart';

const Color _warehouseGreen = Color(0xFF245B49);
const Color _warehouseBackground = Color(0xFFFAFBFA);
const Color _warehouseField = Color(0xFFF1F3F1);
const Color _warehouseBorder = Color(0xFFE8EBE8);

// ======================================================
// 1. HALAMAN PENGAJUAN PEMBELIAN
// ======================================================

class WarehousePurchaseRequestsPage extends StatefulWidget {
  const WarehousePurchaseRequestsPage({
    super.key,
    this.onNavigate,
  });

  final ValueChanged<int>? onNavigate;

  @override
  State<WarehousePurchaseRequestsPage> createState() =>
      _WarehousePurchaseRequestsPageState();
}

class _WarehousePurchaseRequestsPageState
    extends State<WarehousePurchaseRequestsPage> {
  final PurchaseRequestService _service = PurchaseRequestService();
  final TextEditingController _searchController = TextEditingController();

  late final Future<UserModel?> _profileFuture;

  String _status = 'pending';
  String _search = '';

  @override
  void initState() {
    super.initState();
    _profileFuture = AuthService().getCurrentUserProfile();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<UserModel?>(
      future: _profileFuture,
      builder: (context, profileSnapshot) {
        if (profileSnapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            backgroundColor: _warehouseBackground,
            body: Center(child: CircularProgressIndicator()),
          );
        }

        if (profileSnapshot.hasError || profileSnapshot.data == null) {
          return Scaffold(
            backgroundColor: _warehouseBackground,
            appBar: AppBar(
              title: const Text('Pengajuan Pembelian'),
              backgroundColor: Colors.white,
              foregroundColor: const Color(0xFF202522),
              elevation: 0,
            ),
            body: const Center(
              child: Text('Profil pengguna gagal dimuat.'),
            ),
          );
        }

        final user = profileSnapshot.data!;

        return Scaffold(
          backgroundColor: Colors.white,
          body: SafeArea(
            child: Column(
              children: [
                const _WarehouseBrandHeader(),
                Expanded(
                  child: StreamBuilder<List<PurchaseRequestModel>>(
                    stream: _service.getRequestsByUser(user.uid),
                    builder: (context, snapshot) {
                      if (snapshot.hasError) {
                        return const Center(
                          child: Text(
                            'Pengajuan pembelian gagal dimuat.\n'
                            'Periksa koneksi dan izin Firestore.',
                            textAlign: TextAlign.center,
                          ),
                        );
                      }

                      if (!snapshot.hasData) {
                        return const Center(
                          child: CircularProgressIndicator(),
                        );
                      }

                      final requests = snapshot.data!;

                      final pendingCount = requests
                          .where((request) => request.status == 'pending')
                          .length;

                      final filtered = requests.where((request) {
                        final matchesStatus = request.status == _status;

                        final matchesSearch = request.itemName
                            .toLowerCase()
                            .contains(_search.toLowerCase());

                        return matchesStatus && matchesSearch;
                      }).toList();

                      return Column(
                        children: [
                          Padding(
                            padding: const EdgeInsets.fromLTRB(
                              20,
                              8,
                              20,
                              14,
                            ),
                            child: Row(
                              children: [
                                IconButton(
                                  visualDensity: VisualDensity.compact,
                                  padding: EdgeInsets.zero,
                                  constraints: const BoxConstraints(
                                    minWidth: 36,
                                    minHeight: 40,
                                  ),
                                  onPressed: () => Navigator.pop(context),
                                  icon: const Icon(
                                    Icons.arrow_back_rounded,
                                    size: 24,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                const Expanded(
                                  child: Text(
                                    'Pengajuan Pembelian',
                                    style: TextStyle(
                                      fontSize: 22,
                                      fontWeight: FontWeight.w800,
                                      color: Color(0xFF202522),
                                    ),
                                  ),
                                ),
                                if (pendingCount > 0)
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 9,
                                      vertical: 6,
                                    ),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFFFF3D8),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Text(
                                      '$pendingCount menunggu',
                                      style: const TextStyle(
                                        color: Color(0xFFAB741A),
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 20,
                            ),
                            child: TextField(
                              controller: _searchController,
                              onChanged: (value) {
                                setState(() => _search = value.trim());
                              },
                              decoration: InputDecoration(
                                hintText: 'Cari nama bahan...',
                                hintStyle: TextStyle(
                                  color: Colors.grey.shade500,
                                  fontSize: 14,
                                ),
                                prefixIcon: Icon(
                                  Icons.search_rounded,
                                  color: Colors.grey.shade500,
                                ),
                                suffixIcon: _search.isEmpty
                                    ? null
                                    : IconButton(
                                        onPressed: () {
                                          _searchController.clear();
                                          setState(() => _search = '');
                                        },
                                        icon: const Icon(Icons.close_rounded),
                                      ),
                                filled: true,
                                fillColor: _warehouseField,
                                contentPadding: const EdgeInsets.symmetric(
                                  vertical: 13,
                                ),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(14),
                                  borderSide: BorderSide.none,
                                ),
                                enabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(14),
                                  borderSide: BorderSide.none,
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(14),
                                  borderSide: const BorderSide(
                                    color: _warehouseGreen,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 7),
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 20,
                            ),
                            child: Row(
                              children: [
                                _statusTab('pending', 'Menunggu'),
                                _statusTab('approved', 'Disetujui'),
                                _statusTab('rejected', 'Ditolak'),
                              ],
                            ),
                          ),
                          const Divider(
                            height: 1,
                            color: _warehouseBorder,
                          ),
                          Expanded(
                            child: ListView(
                              padding: const EdgeInsets.fromLTRB(
                                20,
                                14,
                                20,
                                20,
                              ),
                              children: [
                                if (filtered.isEmpty)
                                  _emptyMessage(
                                    _search.isEmpty
                                        ? 'Belum ada pengajuan pada kategori ini.'
                                        : 'Bahan yang dicari tidak ditemukan.',
                                  )
                                else
                                  ...filtered.map(_requestCard),
                                const SizedBox(height: 8),
                                _informationBanner(),
                              ],
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
          bottomNavigationBar: _WarehouseBottomNavigationBar(
            currentIndex: 2,
            onTap: _handleNavigation,
          ),
        );
      },
    );
  }

  Widget _statusTab(String value, String label) {
    final selected = _status == value;

    return Expanded(
      child: InkWell(
        onTap: () => setState(() => _status = value),
        child: Container(
          padding: const EdgeInsets.only(
            top: 13,
            bottom: 11,
          ),
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(
                color: selected
                    ? _warehouseGreen
                    : Colors.transparent,
                width: 2.5,
              ),
            ),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: selected
                  ? _warehouseGreen
                  : Colors.grey.shade500,
              fontWeight: selected
                  ? FontWeight.w800
                  : FontWeight.w600,
              fontSize: 13,
            ),
          ),
        ),
      ),
    );
  }

  Widget _requestCard(PurchaseRequestModel request) {
    final statusLabel = switch (request.status) {
      'pending' => 'Menunggu',
      'approved' => 'Disetujui',
      'rejected' => 'Ditolak',
      'received' => 'Diterima',
      _ => request.status,
    };

    final statusColor = switch (request.status) {
      'approved' => const Color(0xFF2D8A52),
      'rejected' => const Color(0xFFD33D3D),
      _ => const Color(0xFFB77916),
    };

    return Card(
      color: Colors.white,
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(15),
        side: const BorderSide(color: _warehouseBorder),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(15),
        onTap: () => _showRequestDetail(
          request,
          statusLabel,
          statusColor,
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: 14,
            vertical: 13,
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF3D8),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.grain_rounded,
                  color: Color(0xFFB77916),
                  size: 23,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      request.itemName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF202522),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _dateText(request.createdAt),
                      style: TextStyle(
                        color: Colors.grey.shade600,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    '${_displayQuantity(request.quantity, request.unit)} '
                    '${_displayUnit(request.unit)}',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF202522),
                    ),
                  ),
                  const SizedBox(height: 5),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: statusColor.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      statusLabel,
                      style: TextStyle(
                        color: statusColor,
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _informationBanner() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFEAF5EC),
        borderRadius: BorderRadius.circular(15),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.info_outline_rounded,
            color: Color(0xFF43845B),
            size: 20,
          ),
          SizedBox(width: 10),
          Expanded(
            child: Text.rich(
              TextSpan(
                style: TextStyle(
                  fontSize: 12,
                  height: 1.45,
                  color: Color(0xFF7C8C7F),
                ),
                children: [
                  TextSpan(
                    text:
                        'Stok bertambah setelah bahan diterima dan dicatat di ',
                  ),
                  TextSpan(
                    text: 'Barang Masuk.',
                    style: TextStyle(
                      color: Color(0xFF536B59),
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showRequestDetail(
    PurchaseRequestModel request,
    String statusLabel,
    Color statusColor,
  ) async {
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(request.itemName),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _detailLine(
              'Jumlah Diajukan',
              '${_displayQuantity(request.quantity, request.unit)} '
              '${_displayUnit(request.unit)}',
            ),
            _detailLine(
              'Tanggal Pengajuan',
              _dateText(request.createdAt),
            ),
            _detailLine(
              'Status',
              statusLabel,
              color: statusColor,
            ),
            _detailLine(
              'Nomor Pengajuan',
              request.requestNumber,
            ),
            if ((request.approvalNotes ?? '').trim().isNotEmpty)
              _detailLine(
                'Catatan Owner',
                request.approvalNotes!,
              ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Tutup'),
          ),
        ],
      ),
    );
  }

  Widget _detailLine(
    String label,
    String value, {
    Color? color,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                color: Colors.grey.shade600,
                fontSize: 12,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: TextStyle(
                color: color ?? const Color(0xFF202522),
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _handleNavigation(int index) {
    final callback = widget.onNavigate;
    Navigator.of(context).pop();
    callback?.call(index);
  }
}

// ======================================================
// 2. FORM AJUKAN PERMINTAAN
// HALAMAN BARU, BUKAN BOTTOM SHEET
// ======================================================

class WarehouseCreatePurchaseRequestPage
    extends StatefulWidget {
  const WarehouseCreatePurchaseRequestPage({
    super.key,
    this.onNavigate,
  });

  final ValueChanged<int>? onNavigate;

  @override
  State<WarehouseCreatePurchaseRequestPage> createState() =>
      _WarehouseCreatePurchaseRequestPageState();
}

class _WarehouseCreatePurchaseRequestPageState
    extends State<WarehouseCreatePurchaseRequestPage> {
  final IngredientService _ingredientService = IngredientService();
  final InventoryService _inventoryService = InventoryService();
  final PurchaseRequestService _requestService = PurchaseRequestService();

  final TextEditingController _quantityController =
      TextEditingController();

  final TextEditingController _notesController =
      TextEditingController();

  late final Stream<List<IngredientModel>> _ingredientsStream;
  late final Stream<List<InventoryModel>> _inventoryStream;

  IngredientModel? _selectedIngredient;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();

    _ingredientsStream =
        _ingredientService.getActiveIngredients();

    _inventoryStream =
        _inventoryService.getInventoryByLocation('Gudang Utama');
  }

  @override
  void dispose() {
    _quantityController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF202522),
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          onPressed: () => Navigator.pop(context),
          icon: const Icon(Icons.arrow_back_rounded),
        ),
        title: const Text(
          'Ajukan Permintaan',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      body: SafeArea(
        top: false,
        child: StreamBuilder<List<IngredientModel>>(
          stream: _ingredientsStream,
          builder: (context, ingredientSnapshot) {
            if (ingredientSnapshot.hasError) {
              return const Center(
                child: Text('Data bahan gagal dimuat.'),
              );
            }

            if (!ingredientSnapshot.hasData) {
              return const Center(
                child: CircularProgressIndicator(),
              );
            }

            return StreamBuilder<List<InventoryModel>>(
              stream: _inventoryStream,
              builder: (context, inventorySnapshot) {
                final inventory = inventorySnapshot.data ??
                    const <InventoryModel>[];

                final stock = _findStock(
                  inventory,
                  _selectedIngredient,
                );

                return ListView(
                  padding: const EdgeInsets.fromLTRB(
                    22,
                    12,
                    22,
                    24,
                  ),
                  children: [
                    _fieldLabel('Nama Bahan'),
                    const SizedBox(height: 8),
                    _ingredientAutocomplete(
                      ingredientSnapshot.data!,
                    ),
                    const SizedBox(height: 18),
                    _fieldLabel('Stok Gudang Saat Ini'),
                    const SizedBox(height: 8),
                    _readOnlyField(
                      _selectedIngredient == null
                          ? 'Pilih bahan terlebih dahulu'
                          : inventorySnapshot.hasError
                              ? 'Gagal memuat stok'
                              : !inventorySnapshot.hasData
                                  ? 'Memuat stok...'
                                  : stock == null
                                      ? '0 ${_displayUnit(_selectedIngredient!.unit)}'
                                      : '${_displayQuantity(stock.quantity, stock.unit)} '
                                          '${_displayUnit(stock.unit)}',
                    ),
                    const SizedBox(height: 18),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          flex: 3,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _fieldLabel('Jumlah Diajukan'),
                              const SizedBox(height: 8),
                              TextField(
                                controller: _quantityController,
                                enabled: !_submitting,
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                  decimal: true,
                                ),
                                decoration: _inputDecoration(
                                  hintText: 'Masukkan jumlah',
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          flex: 2,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _fieldLabel('Satuan'),
                              const SizedBox(height: 8),
                              Container(
                                height: 56,
                                width: double.infinity,
                                alignment: Alignment.centerLeft,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                ),
                                decoration: BoxDecoration(
                                  color: _warehouseField,
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: Text(
                                  _selectedIngredient == null
                                      ? '-'
                                      : _displayUnit(
                                          _selectedIngredient!.unit,
                                        ),
                                  style: TextStyle(
                                    color: _selectedIngredient == null
                                        ? Colors.grey.shade500
                                        : const Color(0xFF202522),
                                    fontSize: 15,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    _fieldLabel('Catatan (Opsional)'),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _notesController,
                      enabled: !_submitting,
                      maxLines: 4,
                      minLines: 4,
                      decoration: _inputDecoration(
                        hintText:
                            'cth. Stok habis permintaan banyak, dibutuhkan segera',
                        alignLabelWithHint: true,
                      ),
                    ),
                    const SizedBox(height: 30),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: _submitting ? null : _submit,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _warehouseGreen,
                          foregroundColor: Colors.white,
                          disabledBackgroundColor: Colors.grey.shade400,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: _submitting
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Text(
                                'Kirim Permintaan',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    SizedBox(
                      width: double.infinity,
                      child: TextButton(
                        onPressed: _submitting
                            ? null
                            : () => Navigator.pop(context, false),
                        child: const Text(
                          'Batalkan Permintaan',
                          style: TextStyle(
                            color: Color(0xFFD33D3D),
                            fontWeight: FontWeight.w800,
                            fontSize: 14,
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              },
            );
          },
        ),
      ),
      bottomNavigationBar: _WarehouseBottomNavigationBar(
        currentIndex: 1,
        onTap: _handleNavigation,
      ),
    );
  }

  Widget _ingredientAutocomplete(
    List<IngredientModel> ingredients,
  ) {
    return Autocomplete<IngredientModel>(
      displayStringForOption: (ingredient) => ingredient.name,
      optionsBuilder: (textEditingValue) {
        final query = textEditingValue.text.trim().toLowerCase();

        if (query.isEmpty) {
          return const Iterable<IngredientModel>.empty();
        }

        return ingredients.where(
          (ingredient) =>
              ingredient.name.toLowerCase().contains(query),
        );
      },
      onSelected: (ingredient) {
        setState(() => _selectedIngredient = ingredient);
      },
      fieldViewBuilder: (
        context,
        textController,
        focusNode,
        onFieldSubmitted,
      ) {
        return TextField(
          controller: textController,
          focusNode: focusNode,
          enabled: !_submitting,
          onChanged: (value) {
            if (_selectedIngredient != null &&
                value.trim() != _selectedIngredient!.name) {
              setState(() => _selectedIngredient = null);
            }
          },
          onEditingComplete: onFieldSubmitted,
          decoration: _inputDecoration(
            hintText: 'cth. Arabica Gayo',
          ),
        );
      },
      optionsViewBuilder: (
        context,
        onSelected,
        options,
      ) {
        final optionsList = options.toList();

        return Align(
          alignment: Alignment.topLeft,
          child: Material(
            elevation: 5,
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxHeight: 220,
                maxWidth: 340,
              ),
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(vertical: 6),
                shrinkWrap: true,
                itemCount: optionsList.length,
                separatorBuilder: (_, __) => const Divider(
                  height: 1,
                  indent: 14,
                  endIndent: 14,
                ),
                itemBuilder: (context, index) {
                  final ingredient = optionsList[index];

                  return ListTile(
                    dense: true,
                    title: Text(
                      ingredient.name,
                      style: const TextStyle(fontSize: 14),
                    ),
                    subtitle: Text(
                      _displayUnit(ingredient.unit),
                      style: const TextStyle(fontSize: 11),
                    ),
                    onTap: () => onSelected(ingredient),
                  );
                },
              ),
            ),
          ),
        );
      },
    );
  }

  InventoryModel? _findStock(
    List<InventoryModel> inventory,
    IngredientModel? ingredient,
  ) {
    if (ingredient == null) return null;

    for (final item in inventory) {
      if (item.itemId == ingredient.id) return item;
    }

    return null;
  }

  Widget _fieldLabel(String label) {
    return Text(
      label,
      style: TextStyle(
        color: Colors.grey.shade600,
        fontSize: 13,
        fontWeight: FontWeight.w700,
      ),
    );
  }

  Widget _readOnlyField(String value) {
    return Container(
      width: double.infinity,
      height: 56,
      alignment: Alignment.centerLeft,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: _warehouseField,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Text(
        value,
        style: TextStyle(
          color: value.startsWith('Pilih') ||
                  value.startsWith('Memuat') ||
                  value.startsWith('Belum') ||
                  value.startsWith('0 ')
              ? Colors.grey.shade500
              : const Color(0xFF202522),
          fontSize: 14,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  InputDecoration _inputDecoration({
    required String hintText,
    bool alignLabelWithHint = false,
  }) {
    return InputDecoration(
      hintText: hintText,
      hintStyle: TextStyle(
        color: Colors.grey.shade500,
        fontSize: 14,
      ),
      filled: true,
      fillColor: _warehouseField,
      alignLabelWithHint: alignLabelWithHint,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 16,
        vertical: 17,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(
          color: _warehouseGreen,
        ),
      ),
    );
  }

  Future<void> _submit() async {
    final ingredient = _selectedIngredient;

    final quantity = double.tryParse(
      _quantityController.text.trim().replaceAll(',', '.'),
    );

    if (ingredient == null) {
      _showMessage('Pilih nama bahan dari daftar terlebih dahulu.');
      return;
    }

    if (quantity == null || !quantity.isFinite || quantity <= 0) {
      _showMessage('Jumlah harus berupa angka lebih dari 0.');
      return;
    }

    final quantityInBaseUnit =
        (ingredient.unit == 'gram' || ingredient.unit == 'ml')
            ? quantity * 1000
            : quantity;

    // Backend membutuhkan reason.
    // Catatan di form tetap opsional.
    final notes = _notesController.text.trim();
    final reason = notes.isEmpty
        ? 'Tidak ada catatan tambahan.'
        : notes;

    setState(() => _submitting = true);

    try {
      await _requestService.createPurchaseRequest(
        itemId: ingredient.id,
        itemName: ingredient.name,
        quantity: quantityInBaseUnit,
        unit: ingredient.unit,
        reason: reason,
      );

      if (!mounted) return;

      Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) return;

      _showMessage('Pengajuan gagal: $error');
    } finally {
      if (mounted) {
        setState(() => _submitting = false);
      }
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  void _handleNavigation(int index) {
    final callback = widget.onNavigate;
    Navigator.of(context).pop();
    callback?.call(index);
  }
}

// ======================================================
// 3. HEADER DAN BOTTOM NAVIGATION
// ======================================================

class _WarehouseBrandHeader extends StatelessWidget {
  const _WarehouseBrandHeader();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 58,
      padding: const EdgeInsets.symmetric(horizontal: 22),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(
          bottom: BorderSide(color: Color(0xFFF0F1F0)),
        ),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.inventory_2_rounded,
            color: _warehouseGreen,
            size: 25,
          ),
          const SizedBox(width: 8),
          const Text(
            'Nutrack',
            style: TextStyle(
              color: Color(0xFF202522),
              fontWeight: FontWeight.w800,
              fontSize: 19,
            ),
          ),
          const Spacer(),
          Icon(
            Icons.notifications_none_rounded,
            color: Colors.grey.shade800,
            size: 25,
          ),
        ],
      ),
    );
  }
}

class _WarehouseBottomNavigationBar extends StatelessWidget {
  const _WarehouseBottomNavigationBar({
    required this.currentIndex,
    required this.onTap,
  });

  final int currentIndex;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    return BottomNavigationBar(
      currentIndex: currentIndex,
      onTap: onTap,
      type: BottomNavigationBarType.fixed,
      backgroundColor: Colors.white,
      selectedItemColor: _warehouseGreen,
      unselectedItemColor: Colors.grey.shade500,
      selectedLabelStyle: const TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w800,
      ),
      unselectedLabelStyle: const TextStyle(fontSize: 11),
      items: const [
        BottomNavigationBarItem(
          icon: Icon(Icons.home_outlined),
          activeIcon: Icon(Icons.home_rounded),
          label: 'Beranda',
        ),
        BottomNavigationBarItem(
          icon: Icon(Icons.inventory_2_outlined),
          activeIcon: Icon(Icons.inventory_2_rounded),
          label: 'Stok',
        ),
        BottomNavigationBarItem(
          icon: Icon(Icons.history_rounded),
          activeIcon: Icon(Icons.history_rounded),
          label: 'Aktivitas',
        ),
        BottomNavigationBarItem(
          icon: Icon(Icons.person_outline_rounded),
          activeIcon: Icon(Icons.person_rounded),
          label: 'Profil',
        ),
      ],
    );
  }
}

// ======================================================
// 4. BARANG MASUK
// Sesuai prototype PDF:
// - Search nama bahan
// - Filter Semua / Hari Ini / Minggu Ini / Bulan Ini
// - Riwayat transaksi barang masuk
// - Data dari stock_movements tipe purchase_in
// ======================================================

class WarehouseIncomingGoodsPage extends StatefulWidget {
  const WarehouseIncomingGoodsPage({
    super.key,
    this.onNavigate,
  });

  final ValueChanged<int>? onNavigate;

  @override
  State<WarehouseIncomingGoodsPage> createState() =>
      _WarehouseIncomingGoodsPageState();
}

class _WarehouseIncomingGoodsPageState
    extends State<WarehouseIncomingGoodsPage> {
  final StockMovementService _movementService = StockMovementService();
  final PurchaseRequestService _purchaseRequestService =
      PurchaseRequestService();
  final StockTransactionService _stockTransactionService =
      StockTransactionService();

  final TextEditingController _searchController = TextEditingController();

  late final Future<UserModel?> _profileFuture;
  late final Stream<List<StockMovementModel>> _incomingStream;

  String _search = '';
  String _dateFilter = 'Semua';

  final Set<String> _receivingRequestIds = <String>{};

  @override
  void initState() {
    super.initState();

    _profileFuture = AuthService().getCurrentUserProfile();

    // Barang Masuk mengambil transaksi purchase_in dari Firestore.
    _incomingStream = _movementService.getMovementsByType('purchase_in');
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<UserModel?>(
      future: _profileFuture,
      builder: (context, profileSnapshot) {
        if (profileSnapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            backgroundColor: Colors.white,
            body: Center(child: CircularProgressIndicator()),
          );
        }

        if (profileSnapshot.hasError || profileSnapshot.data == null) {
          return Scaffold(
            backgroundColor: Colors.white,
            appBar: AppBar(
              title: const Text('Barang Masuk'),
              backgroundColor: Colors.white,
              foregroundColor: const Color(0xFF202522),
              elevation: 0,
            ),
            body: const Center(
              child: Text('Profil pengguna gagal dimuat.'),
            ),
          );
        }

        final user = profileSnapshot.data!;

        return Scaffold(
          backgroundColor: Colors.white,
          body: SafeArea(
            child: Column(
              children: [
                const _WarehouseBrandHeader(),
                Expanded(
                  child: Column(
                    children: [
                      // JUDUL DAN TOMBOL KEMBALI
                      Padding(
                        padding: const EdgeInsets.fromLTRB(
                          20,
                          8,
                          20,
                          14,
                        ),
                        child: Row(
                          children: [
                            IconButton(
                              visualDensity: VisualDensity.compact,
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(
                                minWidth: 30,
                                minHeight: 40,
                              ),
                              onPressed: () => Navigator.pop(context),
                              icon: const Icon(
                                Icons.arrow_back_rounded,
                                size: 24,
                              ),
                            ),
                            const SizedBox(width: 5),
                            const Expanded(
                              child: Text(
                                'Barang Masuk',
                                style: TextStyle(
                                  fontSize: 23,
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFF202522),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                      // PENCARIAN NAMA BAHAN
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                        ),
                        child: TextField(
                          controller: _searchController,
                          onChanged: (value) {
                            setState(() => _search = value.trim());
                          },
                          decoration: InputDecoration(
                            hintText: 'Cari nama bahan...',
                            hintStyle: TextStyle(
                              color: Colors.grey.shade500,
                              fontSize: 14,
                            ),
                            prefixIcon: Icon(
                              Icons.search_rounded,
                              color: Colors.grey.shade500,
                            ),
                            suffixIcon: _search.isEmpty
                                ? null
                                : IconButton(
                                    onPressed: () {
                                      _searchController.clear();
                                      setState(() => _search = '');
                                    },
                                    icon: const Icon(Icons.close_rounded),
                                  ),
                            filled: true,
                            fillColor: _warehouseField,
                            contentPadding: const EdgeInsets.symmetric(
                              vertical: 13,
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: BorderSide.none,
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: BorderSide.none,
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: const BorderSide(
                                color: _warehouseGreen,
                              ),
                            ),
                          ),
                        ),
                      ),

                      const SizedBox(height: 18),

                      // FILTER PERIODE
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                        ),
                        child: Row(
                          children: [
                            _dateFilterChip('Semua'),
                            const SizedBox(width: 8),
                            _dateFilterChip('Hari Ini'),
                            const SizedBox(width: 8),
                            _dateFilterChip('Minggu Ini'),
                            const SizedBox(width: 8),
                            _dateFilterChip('Bulan Ini'),
                          ],
                        ),
                      ),

                      const SizedBox(height: 18),

                      // DATA BARANG MASUK FIRESTORE
                      Expanded(
                        child: StreamBuilder<List<PurchaseRequestModel>>(
                          stream: _purchaseRequestService.getRequestsByUser(
                            user.uid,
                          ),
                          builder: (context, requestSnapshot) {
                            // Permintaan approved hanya ditampilkan ketika
                            // memang ada barang yang menunggu diterima.
                            final approvedRequests =
                                requestSnapshot.data
                                        ?.where(
                                          (request) =>
                                              request.status == 'approved',
                                        )
                                        .toList() ??
                                    <PurchaseRequestModel>[];

                            return StreamBuilder<List<StockMovementModel>>(
                              stream: _incomingStream,
                              builder: (context, movementSnapshot) {
                                if (movementSnapshot.hasError) {
                                  return const Center(
                                    child: Padding(
                                      padding: EdgeInsets.all(24),
                                      child: Text(
                                        'Data barang masuk gagal dimuat.\n'
                                        'Periksa koneksi dan izin Firestore.',
                                        textAlign: TextAlign.center,
                                      ),
                                    ),
                                  );
                                }

                                if (!movementSnapshot.hasData) {
                                  return const Center(
                                    child: CircularProgressIndicator(),
                                  );
                                }

                                // Barang masuk yang sudah diterima:
                                // movementType purchase_in dan tujuan
                                // Gudang Utama.
                                final incoming = movementSnapshot.data!
                                    .where(
                                      (movement) =>
                                          movement.toLocation == 'Gudang Utama',
                                    )
                                    .where(_matchesDateFilter)
                                    .where(
                                      (movement) => movement.itemName
                                          .toLowerCase()
                                          .contains(_search.toLowerCase()),
                                    )
                                    .toList();

                                // Tampilkan transaksi terbaru di urutan atas.
                                incoming.sort((a, b) {
                                  final aTime =
                                      a.createdAt?.millisecondsSinceEpoch ?? 0;
                                  final bTime =
                                      b.createdAt?.millisecondsSinceEpoch ?? 0;

                                  return bTime.compareTo(aTime);
                                });

                                return ListView(
                                  padding: const EdgeInsets.fromLTRB(
                                    20,
                                    0,
                                    20,
                                    20,
                                  ),
                                  children: [
                                    // Bagian ini muncul hanya saat ada
                                    // pembelian yang disetujui Owner.
                                    if (approvedRequests.isNotEmpty)
                                      _pendingReceiptSection(
                                        approvedRequests,
                                      ),

                                    if (approvedRequests.isNotEmpty)
                                      const SizedBox(height: 14),

                                    if (incoming.isEmpty)
                                      _emptyMessage(
                                        _search.isNotEmpty
                                            ? 'Barang yang dicari tidak ditemukan.'
                                            : _dateFilter == 'Semua'
                                                ? 'Belum ada barang masuk yang tercatat.'
                                                : 'Tidak ada barang masuk pada periode ini.',
                                      )
                                    else
                                      _incomingMovementList(incoming),
                                  ],
                                );
                              },
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          bottomNavigationBar: _WarehouseBottomNavigationBar(
            currentIndex: 2,
            onTap: _handleNavigation,
          ),
        );
      },
    );
  }

  // ----------------------------------------------------
  // FILTER PERIODE
  // ----------------------------------------------------

  Widget _dateFilterChip(String label) {
    final selected = _dateFilter == label;

    return InkWell(
      borderRadius: BorderRadius.circular(30),
      onTap: () {
        setState(() => _dateFilter = label);
      },
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 9,
        ),
        decoration: BoxDecoration(
          color: selected ? _warehouseGreen : Colors.white,
          borderRadius: BorderRadius.circular(30),
          border: Border.all(
            color: selected ? _warehouseGreen : _warehouseBorder,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? Colors.white : Colors.grey.shade600,
            fontSize: 12,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
      ),
    );
  }

  bool _matchesDateFilter(StockMovementModel movement) {
    if (_dateFilter == 'Semua') return true;

    final createdAt = movement.createdAt;

    if (createdAt == null) return false;

    final date = createdAt.toLocal();
    final now = DateTime.now();

    final today = DateTime(
      now.year,
      now.month,
      now.day,
    );

    if (_dateFilter == 'Hari Ini') {
      final tomorrow = today.add(const Duration(days: 1));

      return !date.isBefore(today) && date.isBefore(tomorrow);
    }

    if (_dateFilter == 'Minggu Ini') {
      final startOfWeek = today.subtract(
        Duration(days: today.weekday - DateTime.monday),
      );

      final startOfNextWeek = startOfWeek.add(
        const Duration(days: 7),
      );

      return !date.isBefore(startOfWeek) &&
          date.isBefore(startOfNextWeek);
    }

    if (_dateFilter == 'Bulan Ini') {
      final startOfMonth = DateTime(
        now.year,
        now.month,
      );

      final startOfNextMonth = DateTime(
        now.year,
        now.month + 1,
      );

      return !date.isBefore(startOfMonth) &&
          date.isBefore(startOfNextMonth);
    }

    return true;
  }

  // ----------------------------------------------------
  // DAFTAR RIWAYAT BARANG MASUK
  // ----------------------------------------------------

  Widget _incomingMovementList(
    List<StockMovementModel> movements,
  ) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _warehouseBorder),
      ),
      child: Column(
        children: [
          for (int i = 0; i < movements.length; i++) ...[
            _incomingMovementTile(movements[i]),
            if (i != movements.length - 1)
              const Divider(
                height: 1,
                indent: 64,
                color: _warehouseBorder,
              ),
          ],
        ],
      ),
    );
  }

  Widget _incomingMovementTile(StockMovementModel movement) {
    final quantity = _displayQuantity(
      movement.quantity,
      movement.unit,
    );

    final unit = _displayUnit(movement.unit);

    return ListTile(
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 14,
        vertical: 7,
      ),
      minVerticalPadding: 10,
      leading: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: const Color(0xFFF1F4F1),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(
          _incomingItemIcon(movement.itemName),
          color: _warehouseGreen,
          size: 23,
        ),
      ),
      title: Text(
        movement.itemName,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(
          color: Color(0xFF202522),
          fontSize: 14,
          fontWeight: FontWeight.w800,
        ),
      ),
      subtitle: Text(
        _incomingDateText(movement.createdAt),
        style: TextStyle(
          color: Colors.grey.shade600,
          fontSize: 12,
        ),
      ),
      trailing: Text(
        '+$quantity $unit',
        style: const TextStyle(
          color: Color(0xFF2D8A52),
          fontSize: 16,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }

  IconData _incomingItemIcon(String itemName) {
    final name = itemName.toLowerCase();

    if (name.contains('sirup') ||
        name.contains('syrup') ||
        name.contains('susu') ||
        name.contains('milk') ||
        name.contains('lemon')) {
      return Icons.water_drop_outlined;
    }

    if (name.contains('kopi') ||
        name.contains('coffee') ||
        name.contains('biji')) {
      return Icons.coffee_outlined;
    }

    if (name.contains('es') || name.contains('ice')) {
      return Icons.ac_unit_rounded;
    }

    return Icons.inventory_2_outlined;
  }

  // ----------------------------------------------------
  // PEMBELIAN DISETUJUI YANG BELUM DITERIMA
  // Hanya tampil ketika ada request berstatus approved.
  // ----------------------------------------------------

  Widget _pendingReceiptSection(
    List<PurchaseRequestModel> requests,
  ) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFFFFBF1),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(
          color: const Color(0xFFF1E5C9),
        ),
      ),
      child: ExpansionTile(
        initiallyExpanded: true,
        tilePadding: const EdgeInsets.symmetric(horizontal: 14),
        childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
        leading: const Icon(
          Icons.pending_actions_rounded,
          color: Color(0xFFB77916),
        ),
        title: const Text(
          'Pembelian menunggu diterima',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w800,
          ),
        ),
        subtitle: Text(
          '${requests.length} pengajuan disetujui Owner',
          style: const TextStyle(fontSize: 11),
        ),
        children: requests.map((request) {
          final isReceiving =
              _receivingRequestIds.contains(request.id);

          return Container(
            margin: const EdgeInsets.only(top: 8),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: _warehouseBorder),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  request.itemName,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${_displayQuantity(request.quantity, request.unit)} '
                  '${_displayUnit(request.unit)}',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey.shade600,
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: isReceiving
                        ? null
                        : () => _confirmReceive(request),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _warehouseGreen,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        vertical: 11,
                      ),
                    ),
                    child: isReceiving
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Text('Catat Barang Diterima'),
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }

  Future<void> _confirmReceive(
    PurchaseRequestModel request,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Konfirmasi Barang Masuk'),
        content: Text(
          'Pastikan ${_displayQuantity(request.quantity, request.unit)} '
          '${_displayUnit(request.unit)} ${request.itemName} '
          'sudah benar-benar diterima.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: _warehouseGreen,
            ),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Ya, Terima'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    setState(() {
      _receivingRequestIds.add(request.id);
    });

    try {
      // Backend:
      // 1. Mengubah status purchase request menjadi received.
      // 2. Menambah inventory Gudang Utama.
      // 3. Memperbarui stock alert.
      // 4. Mencatat stock movement purchase_in.
      await _stockTransactionService.receivePurchase(
        requestId: request.id,
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Barang berhasil diterima dan stok Gudang Utama diperbarui.',
          ),
        ),
      );
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Penerimaan barang gagal: $error'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _receivingRequestIds.remove(request.id);
        });
      }
    }
  }

  // ----------------------------------------------------
  // FORMAT TANGGAL BARANG MASUK
  // ----------------------------------------------------

  String _incomingDateText(DateTime? value) {
    if (value == null) {
      return 'Waktu tidak tersedia';
    }

    final date = value.toLocal();
    final now = DateTime.now();

    final today = DateTime(
      now.year,
      now.month,
      now.day,
    );

    final yesterday = today.subtract(
      const Duration(days: 1),
    );

    final movementDay = DateTime(
      date.year,
      date.month,
      date.day,
    );

    final time =
        '${date.hour.toString().padLeft(2, '0')}.'
        '${date.minute.toString().padLeft(2, '0')}';

    if (movementDay == today) {
      return 'Hari ini, $time';
    }

    if (movementDay == yesterday) {
      return 'Kemarin, $time';
    }

    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'Mei',
      'Jun',
      'Jul',
      'Agu',
      'Sep',
      'Okt',
      'Nov',
      'Des',
    ];

    return '${date.day} ${months[date.month - 1]}, $time';
  }

  // ----------------------------------------------------
  // NAVIGASI BOTTOM NAVIGATION
  // ----------------------------------------------------

  void _handleNavigation(int index) {
    final callback = widget.onNavigate;

    Navigator.of(context).pop();

    callback?.call(index);
  }
}

// ======================================================
// 5. HELPER
// ======================================================

Widget _emptyMessage(String message) {
  return Container(
    width: double.infinity,
    padding: const EdgeInsets.all(22),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: _warehouseBorder),
    ),
    child: Text(
      message,
      textAlign: TextAlign.center,
      style: TextStyle(
        color: Colors.grey.shade600,
      ),
    ),
  );
}

String _dateText(DateTime? value) {
  if (value == null) {
    return 'Waktu tidak tersedia';
  }

  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];

  return '${value.day} ${months[value.month - 1]}, '
      '${value.hour.toString().padLeft(2, '0')}.'
      '${value.minute.toString().padLeft(2, '0')}';
}

String _quantityText(double value) {
  return value == value.roundToDouble()
      ? value.toInt().toString()
      : value.toStringAsFixed(1);
}

String _displayQuantity(
  double quantity,
  String unit,
) {
  final value = (unit == 'gram' || unit == 'ml')
      ? quantity / 1000
      : quantity;

  return _quantityText(value);
}

String _displayUnit(String unit) {
  if (unit == 'gram') return 'Kg';
  if (unit == 'ml') return 'L';
  return unit;
}