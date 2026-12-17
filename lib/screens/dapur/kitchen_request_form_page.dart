import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../models/ingredient_model.dart';
import '../../models/inventory_model.dart';
import '../../services/ingredient_service.dart';
import '../../services/inventory_service.dart';
import '../../services/kitchen_request_service.dart';
import '../../utils/app_colors.dart';

class KitchenRequestFormPage extends StatefulWidget {
  final String? initialIngredientId;

  const KitchenRequestFormPage({
    super.key,
    this.initialIngredientId,
  });

  @override
  State<KitchenRequestFormPage> createState() => _KitchenRequestFormPageState();
}

class _KitchenRequestFormPageState extends State<KitchenRequestFormPage> {
  final IngredientService _ingredientService = IngredientService();
  final InventoryService _inventoryService = InventoryService();
  final KitchenRequestService _requestService = KitchenRequestService();

  final TextEditingController _quantityController = TextEditingController();
  final TextEditingController _notesController = TextEditingController();

  late final Stream<List<IngredientModel>> _ingredientsStream;
  late final Stream<List<InventoryModel>> _dapurInventoryStream;

  String? _selectedIngredientId;
  String? _errorMessage;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _selectedIngredientId = widget.initialIngredientId;
    _ingredientsStream = _ingredientService.getActiveIngredients();
    _dapurInventoryStream = _inventoryService.getInventoryByLocation('Dapur');
  }

  @override
  void dispose() {
    _quantityController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  String _formatNum(double value) {
    return value % 1 == 0 ? value.toInt().toString() : value.toString();
  }

  Future<void> _submit(List<IngredientModel> ingredients) async {
    final selectedId = _selectedIngredientId;
    final parsedQty = double.tryParse(
      _quantityController.text.trim().replaceAll(',', '.'),
    );

    if (selectedId == null || selectedId.isEmpty) {
      setState(() {
        _errorMessage = 'Pilih bahan terlebih dahulu.';
      });
      return;
    }

    if (parsedQty == null || !parsedQty.isFinite || parsedQty <= 0) {
      setState(() {
        _errorMessage = 'Masukkan jumlah permintaan lebih dari 0.';
      });
      return;
    }

    setState(() {
      _errorMessage = null;
      _isSubmitting = true;
    });

    try {
      await _requestService.createKitchenRequest(
        itemId: selectedId,
        quantity: parsedQty,
        notes: _notesController.text,
      );

      if (!mounted) return;
      Navigator.pop(context, true);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Permintaan bahan berhasil dikirim ke Gudang Utama.'),
          backgroundColor: AppColors.evergreen,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      final cleanError = e.toString().replaceFirst('Exception: ', '');
      setState(() {
        _errorMessage = cleanError;
        _isSubmitting = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal mengirim permintaan: $cleanError'),
          backgroundColor: AppColors.statusError,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.white,
      resizeToAvoidBottomInset: true,
      appBar: AppBar(
        backgroundColor: AppColors.white,
        foregroundColor: AppColors.charcoal,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: const Icon(CupertinoIcons.chevron_left, size: 22),
          onPressed: _isSubmitting ? null : () => Navigator.pop(context),
        ),
        title: const Text(
          'Form Pengajuan Bahan',
          style: TextStyle(
            color: AppColors.charcoal,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1, color: AppColors.borderSubtle),
        ),
      ),
      body: SafeArea(
        child: StreamBuilder<List<IngredientModel>>(
          stream: _ingredientsStream,
          builder: (context, ingredientSnapshot) {
            if (ingredientSnapshot.connectionState == ConnectionState.waiting &&
                !ingredientSnapshot.hasData) {
              return const Center(
                child: CupertinoActivityIndicator(radius: 14),
              );
            }

            if (ingredientSnapshot.hasError) {
              return const Center(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: Text(
                    'Gagal memuat daftar bahan dari Firestore.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppColors.subtleText),
                  ),
                ),
              );
            }

            final ingredients = ingredientSnapshot.data ?? [];
            if (ingredients.isEmpty) {
              return const Center(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: Text(
                    'Belum ada data bahan aktif di database.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppColors.subtleText),
                  ),
                ),
              );
            }

            IngredientModel? selectedIngredient;
            if (_selectedIngredientId != null) {
              for (final item in ingredients) {
                if (item.id == _selectedIngredientId) {
                  selectedIngredient = item;
                  break;
                }
              }
            }

            return StreamBuilder<List<InventoryModel>>(
              stream: _dapurInventoryStream,
              builder: (context, inventorySnapshot) {
                final dapurStocks = inventorySnapshot.data ?? [];
                InventoryModel? currentStock;
                if (selectedIngredient != null) {
                  for (final s in dapurStocks) {
                    if (s.itemId == selectedIngredient.id) {
                      currentStock = s;
                      break;
                    }
                  }
                }

                return SingleChildScrollView(
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 20,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Ajukan kebutuhan bahan dari Dapur kepada Gudang Utama.',
                        style: TextStyle(
                          color: AppColors.subtleText,
                          fontSize: 13,
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: 22),

                      // Pilih Bahan
                      _buildFieldLabel('Pilih bahan', required: true),
                      const SizedBox(height: 8),
                      DropdownButtonFormField<String>(
                        initialValue: selectedIngredient?.id,
                        isExpanded: true,
                        icon: const Icon(
                          CupertinoIcons.chevron_down,
                          size: 18,
                          color: AppColors.mutedGray,
                        ),
                        decoration: InputDecoration(
                          hintText: 'Pilih bahan',
                          filled: true,
                          fillColor: AppColors.mistGray,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 14,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide.none,
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide.none,
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(
                              color: AppColors.evergreen,
                              width: 1.5,
                            ),
                          ),
                        ),
                        items: ingredients.map((item) {
                          return DropdownMenuItem<String>(
                            value: item.id,
                            child: Text(
                              '${item.name} (${item.unit})',
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: AppColors.charcoal,
                                fontSize: 15,
                              ),
                            ),
                          );
                        }).toList(),
                        onChanged: _isSubmitting
                            ? null
                            : (value) {
                                setState(() {
                                  _selectedIngredientId = value;
                                  _errorMessage = null;
                                });
                              },
                      ),

                      if (currentStock != null) ...[
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.sageTint,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            'Stok Dapur saat ini: ${_formatNum(currentStock.quantity)} ${currentStock.unit} (Minimum ${_formatNum(currentStock.minimumStock)} ${currentStock.unit})',
                            style: const TextStyle(
                              color: AppColors.evergreen,
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],

                      const SizedBox(height: 18),

                      // Jumlah Permintaan
                      _buildFieldLabel('Jumlah permintaan', required: true),
                      const SizedBox(height: 8),
                      TextField(
                        controller: _quantityController,
                        enabled: !_isSubmitting,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        textInputAction: TextInputAction.next,
                        onChanged: (_) {
                          if (_errorMessage != null) {
                            setState(() => _errorMessage = null);
                          }
                        },
                        style: const TextStyle(
                          color: AppColors.charcoal,
                          fontSize: 15,
                        ),
                        decoration: InputDecoration(
                          hintText: 'Masukkan jumlah',
                          hintStyle: const TextStyle(
                            color: AppColors.mutedGray,
                            fontSize: 15,
                          ),
                          suffixText: selectedIngredient?.unit ?? 'satuan',
                          suffixStyle: const TextStyle(
                            color: AppColors.evergreen,
                            fontWeight: FontWeight.w600,
                            fontSize: 14,
                          ),
                          filled: true,
                          fillColor: AppColors.mistGray,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 14,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide.none,
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide.none,
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(
                              color: AppColors.evergreen,
                              width: 1.5,
                            ),
                          ),
                        ),
                      ),

                      const SizedBox(height: 18),

                      // Catatan Opsional
                      _buildFieldLabel('Catatan (opsional)'),
                      const SizedBox(height: 8),
                      TextField(
                        controller: _notesController,
                        enabled: !_isSubmitting,
                        maxLines: 3,
                        textInputAction: TextInputAction.done,
                        style: const TextStyle(
                          color: AppColors.charcoal,
                          fontSize: 15,
                        ),
                        decoration: InputDecoration(
                          hintText: 'Tambahkan catatan kebutuhan bahan',
                          hintStyle: const TextStyle(
                            color: AppColors.mutedGray,
                            fontSize: 15,
                          ),
                          filled: true,
                          fillColor: AppColors.mistGray,
                          contentPadding: const EdgeInsets.all(14),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide.none,
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide.none,
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(
                              color: AppColors.evergreen,
                              width: 1.5,
                            ),
                          ),
                        ),
                      ),

                      if (_errorMessage != null) ...[
                        const SizedBox(height: 12),
                        Text(
                          _errorMessage!,
                          style: const TextStyle(
                            color: AppColors.statusError,
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],

                      const SizedBox(height: 26),

                      // Tombol Kirim Permintaan
                      SizedBox(
                        width: double.infinity,
                        height: 50,
                        child: ElevatedButton(
                          onPressed: _isSubmitting
                              ? null
                              : () => _submit(ingredients),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.evergreen,
                            foregroundColor: AppColors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          child: _isSubmitting
                              ? const CupertinoActivityIndicator(
                                  color: AppColors.white,
                                )
                              : const Text(
                                  'Kirim Permintaan',
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                        ),
                      ),
                      const SizedBox(height: 10),

                      // Tombol Batal
                      SizedBox(
                        width: double.infinity,
                        height: 50,
                        child: TextButton(
                          onPressed: _isSubmitting
                              ? null
                              : () => Navigator.pop(context),
                          style: TextButton.styleFrom(
                            backgroundColor: AppColors.mistGray,
                            foregroundColor: AppColors.evergreen,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          child: const Text(
                            'Batal',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }

  Widget _buildFieldLabel(String label, {bool required = false}) {
    return RichText(
      text: TextSpan(
        text: label,
        style: const TextStyle(
          color: AppColors.charcoal,
          fontSize: 15,
          fontWeight: FontWeight.w600,
        ),
        children: required
            ? const [
                TextSpan(
                  text: ' *',
                  style: TextStyle(color: AppColors.statusError),
                ),
              ]
            : const [],
      ),
    );
  }
}
