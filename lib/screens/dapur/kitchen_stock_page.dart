import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../models/inventory_model.dart';
import '../../models/user_model.dart';
import '../../services/inventory_service.dart';
import '../../utils/app_colors.dart';
import 'kitchen_request_form_page.dart';
import 'widgets/status_pill.dart';

class KitchenStockPage extends StatefulWidget {
  final UserModel user;

  const KitchenStockPage({
    super.key,
    required this.user,
  });

  @override
  State<KitchenStockPage> createState() => _KitchenStockPageState();
}

class _KitchenStockPageState extends State<KitchenStockPage> {
  final InventoryService _inventoryService = InventoryService();
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();

  late Stream<List<InventoryModel>> _inventoryStream;

  String _searchQuery = '';
  String _selectedFilter = 'Semua'; // 'Semua', 'Aman', 'Menipis', 'Habis'

  final List<String> _filterOptions = const [
    'Semua',
    'Aman',
    'Menipis',
    'Habis',
  ];

  @override
  void initState() {
    super.initState();
    _inventoryStream = _inventoryService.getInventoryByLocation('Dapur');
  }

  @override
  void dispose() {
    _searchController.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  String _getItemStatus(InventoryModel item) {
    if (item.quantity <= 0) {
      return 'Habis';
    } else if (item.isLowStock) {
      return 'Menipis';
    } else {
      return 'Aman';
    }
  }

  Future<void> _openRequestForm({String? ingredientId}) async {
    await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => KitchenRequestFormPage(
          initialIngredientId: ingredientId,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.white,
      resizeToAvoidBottomInset: true,
      body: SafeArea(
        top: false,
        child: StreamBuilder<List<InventoryModel>>(
          stream: _inventoryStream,
          builder: (context, snapshot) {
            final allInventory = snapshot.data ?? [];
            final isWaiting =
                snapshot.connectionState == ConnectionState.waiting &&
                    !snapshot.hasData;
            final hasError = snapshot.hasError && !snapshot.hasData;

            final query = _searchQuery.toLowerCase().trim();
            final filteredList = allInventory.where((item) {
              final matchesSearch =
                  query.isEmpty || item.itemName.toLowerCase().contains(query);
              if (!matchesSearch) return false;

              final status = _getItemStatus(item);
              if (_selectedFilter == 'Semua') return true;
              return status.toLowerCase() == _selectedFilter.toLowerCase();
            }).toList();

            return GestureDetector(
              behavior: HitTestBehavior.translucent,
              onTap: () => FocusScope.of(context).unfocus(),
              child: ListView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 24,
                ),
                children: [
                  // 1. Page Header (Judul & Subtitle & Tombol Ajukan Permintaan)
                  _buildPageHeader(allInventory.length),
                  const SizedBox(height: 20),

                  // 2. Search & Filter Bar (tetap terpasang agar keyboard tidak tertutup)
                  _buildSearchFilter(),
                  const SizedBox(height: 16),

                  // 3. Loading / Error / Data / Empty State
                  if (isWaiting)
                    const Center(
                      child: Padding(
                        padding: EdgeInsets.all(40),
                        child: CupertinoActivityIndicator(radius: 14),
                      ),
                    )
                  else if (hasError)
                    _buildErrorState()
                  else if (filteredList.isEmpty)
                    _buildEmptyState(allInventory.isEmpty)
                  else
                    _buildStockList(filteredList),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildPageHeader(int totalCount) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Stok Dapur',
                style: TextStyle(
                  color: AppColors.charcoal,
                  fontSize: 30,
                  fontWeight: FontWeight.bold,
                  letterSpacing: -0.5,
                  height: 1.2,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                '$totalCount bahan dikelola di dapur',
                style: const TextStyle(
                  color: AppColors.subtleText,
                  fontSize: 13,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
        // Tombol Ajukan Permintaan Bahan (+)
        Tooltip(
          message: 'Ajukan Permintaan Bahan ke Gudang',
          child: InkWell(
            onTap: () => _openRequestForm(),
            borderRadius: BorderRadius.circular(12),
            child: Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: AppColors.sageTint,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                CupertinoIcons.plus,
                color: AppColors.evergreen,
                size: 20,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSearchFilter() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: _searchController,
          focusNode: _searchFocusNode,
          keyboardType: TextInputType.text,
          textInputAction: TextInputAction.search,
          onChanged: (value) {
            setState(() {
              _searchQuery = value;
            });
          },
          style: const TextStyle(
            color: AppColors.charcoal,
            fontSize: 15,
          ),
          decoration: InputDecoration(
            hintText: 'Cari nama bahan',
            hintStyle: const TextStyle(
              color: AppColors.mutedGray,
              fontSize: 15,
            ),
            prefixIcon: const Icon(
              CupertinoIcons.search,
              color: AppColors.mutedGray,
              size: 18,
            ),
            suffixIcon: _searchQuery.isNotEmpty
                ? IconButton(
                    icon: const Icon(
                      CupertinoIcons.clear_circled_solid,
                      color: AppColors.mutedGray,
                      size: 18,
                    ),
                    onPressed: () {
                      _searchController.clear();
                      setState(() {
                        _searchQuery = '';
                      });
                    },
                  )
                : null,
            filled: true,
            fillColor: AppColors.mistGray,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 12,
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
        const SizedBox(height: 10),

        // Filter Chips (.chips di Figma)
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: _filterOptions.map((option) {
              final isSelected = _selectedFilter == option;
              return Padding(
                padding: const EdgeInsets.only(right: 7),
                child: InkWell(
                  onTap: () {
                    setState(() {
                      _selectedFilter = option;
                    });
                  },
                  borderRadius: BorderRadius.circular(100),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: isSelected ? AppColors.evergreen : AppColors.white,
                      borderRadius: BorderRadius.circular(100),
                      border: Border.all(
                        color: isSelected
                            ? AppColors.evergreen
                            : AppColors.borderSoft,
                        width: 1,
                      ),
                    ),
                    child: Text(
                      option,
                      style: TextStyle(
                        color: isSelected
                            ? AppColors.white
                            : AppColors.subtleText,
                        fontSize: 12,
                        fontWeight:
                            isSelected ? FontWeight.w600 : FontWeight.normal,
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }

  Widget _buildStockList(List<InventoryModel> items) {
    return Column(
      children: items.map((item) {
        final status = _getItemStatus(item);

        final qtyDisplay = item.quantity % 1 == 0
            ? item.quantity.toInt().toString()
            : item.quantity.toString();
        final minDisplay = item.minimumStock % 1 == 0
            ? item.minimumStock.toInt().toString()
            : item.minimumStock.toString();

        final subtitle =
            '$qtyDisplay ${item.unit} · Minimum $minDisplay ${item.unit}';

        return Container(
          margin: const EdgeInsets.only(bottom: 10),
          child: InkWell(
            onTap: () => _showItemDetailDialog(item),
            borderRadius: BorderRadius.circular(16),
            child: Container(
              constraints: const BoxConstraints(minHeight: 74),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
              decoration: BoxDecoration(
                color: AppColors.mistGray,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.itemName,
                          style: const TextStyle(
                            color: AppColors.charcoal,
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          subtitle,
                          style: const TextStyle(
                            color: AppColors.subtleText,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  StatusPill(status: status),
                ],
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildEmptyState(bool isDatabaseEmpty) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 56, horizontal: 20),
      child: Column(
        children: [
          Container(
            width: 54,
            height: 54,
            decoration: const BoxDecoration(
              color: AppColors.sageTint,
              shape: BoxShape.circle,
            ),
            child: const Center(
              child: Text(
                '⌕',
                style: TextStyle(
                  fontSize: 28,
                  color: AppColors.evergreen,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            isDatabaseEmpty ? 'Belum Ada Stok Bahan' : 'Data Tidak Ditemukan',
            style: const TextStyle(
              color: AppColors.charcoal,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            isDatabaseEmpty
                ? 'Data stok bahan di lokasi Dapur belum tercatat di Firestore.'
                : 'Coba ubah kata kunci pencarian atau filter yang digunakan.',
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.mutedGray,
              fontSize: 13,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState() {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            CupertinoIcons.exclamationmark_triangle,
            color: AppColors.statusError,
            size: 40,
          ),
          const SizedBox(height: 12),
          const Text(
            'Gagal Memuat Stok Dapur',
            style: TextStyle(
              color: AppColors.charcoal,
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Terjadi kendala saat membaca data stok dari Firestore.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppColors.subtleText,
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 14),
          ElevatedButton(
            onPressed: () {
              setState(() {
                _inventoryStream =
                    _inventoryService.getInventoryByLocation('Dapur');
              });
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.evergreen,
              foregroundColor: AppColors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: const Text('Coba Lagi'),
          ),
        ],
      ),
    );
  }

  void _showItemDetailDialog(InventoryModel item) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        final status = _getItemStatus(item);
        final qtyDisplay = item.quantity % 1 == 0
            ? item.quantity.toInt().toString()
            : item.quantity.toString();
        final minDisplay = item.minimumStock % 1 == 0
            ? item.minimumStock.toInt().toString()
            : item.minimumStock.toString();

        return Container(
          padding: const EdgeInsets.all(24),
          decoration: const BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      item.itemName,
                      style: const TextStyle(
                        color: AppColors.charcoal,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  StatusPill(status: status),
                ],
              ),
              const SizedBox(height: 18),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.mistGray,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  children: [
                    _buildDetailRow(
                      'Jumlah Tersedia',
                      '$qtyDisplay ${item.unit}',
                    ),
                    const Divider(color: AppColors.borderSoft, height: 16),
                    _buildDetailRow(
                      'Batas Minimum',
                      '$minDisplay ${item.unit}',
                    ),
                    const Divider(color: AppColors.borderSoft, height: 16),
                    _buildDetailRow(
                      'Lokasi Stok',
                      item.location.isNotEmpty ? item.location : 'Dapur',
                    ),
                    const Divider(color: AppColors.borderSoft, height: 16),
                    _buildDetailRow(
                      'Tipe Bahan',
                      item.itemType == 'finished_goods'
                          ? 'Barang Jadi'
                          : 'Bahan Baku',
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.pop(sheetContext);
                    _openRequestForm(ingredientId: item.itemId);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.evergreen,
                    foregroundColor: AppColors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text('Ajukan Permintaan Bahan ke Gudang'),
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                height: 46,
                child: TextButton(
                  onPressed: () => Navigator.pop(sheetContext),
                  style: TextButton.styleFrom(
                    backgroundColor: AppColors.mistGray,
                    foregroundColor: AppColors.evergreen,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text('Tutup'),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: AppColors.subtleText,
            fontSize: 14,
          ),
        ),
        Text(
          value,
          style: const TextStyle(
            color: AppColors.charcoal,
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}
