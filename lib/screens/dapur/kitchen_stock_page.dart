import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../../models/inventory_model.dart';
import '../../models/user_model.dart';
import '../../services/inventory_service.dart';
import '../../utils/app_colors.dart';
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

  String _searchQuery = '';
  String _selectedFilter = 'Semua'; // 'Semua', 'Aman', 'Menipis', 'Habis'

  final List<String> _filterOptions = const [
    'Semua',
    'Aman',
    'Menipis',
    'Habis',
  ];

  @override
  void dispose() {
    _searchController.dispose();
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.white,
      body: SafeArea(
        top: false,
        child: StreamBuilder<List<InventoryModel>>(
          stream: _inventoryService.getInventoryByLocation('Dapur'),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(
                child: Padding(
                  padding: EdgeInsets.all(40),
                  child: CupertinoActivityIndicator(radius: 14),
                ),
              );
            }

            if (snapshot.hasError) {
              return _buildErrorState();
            }

            final allInventory = snapshot.data ?? [];

            // Filter data sesuai search query dan filter status
            final filteredList = allInventory.where((item) {
              final matchesSearch = item.itemName
                  .toLowerCase()
                  .contains(_searchQuery.toLowerCase().trim());

              if (!matchesSearch) return false;

              final status = _getItemStatus(item);
              if (_selectedFilter == 'Semua') return true;
              return status.toLowerCase() == _selectedFilter.toLowerCase();
            }).toList();

            return SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.symmetric(
                horizontal: 20,
                vertical: 24,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // 1. Page Header (Judul & Subtitle & Action)
                  _buildPageHeader(allInventory.length),
                  const SizedBox(height: 20),

                  // 2. Search & Filter Bar
                  _buildSearchFilter(),
                  const SizedBox(height: 16),

                  // 3. Stock List / Empty State
                  if (filteredList.isEmpty)
                    _buildEmptyState(allInventory.isEmpty)
                  else
                    _buildStockList(filteredList),

                  const SizedBox(height: 20),

                  // 4. Permission Note (Figma specification)
                  const Text(
                    'Staf Dapur hanya mengelola pencatatan stok dapur, bukan stok Gudang Utama.',
                    style: TextStyle(
                      color: AppColors.subtleText,
                      fontSize: 12,
                      height: 1.4,
                    ),
                  ),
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
        // Tombol Tambah Bahan (+ / round-add di Figma)
        InkWell(
          onTap: _showAddStockDialog,
          borderRadius: BorderRadius.circular(100),
          child: Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: AppColors.mistGray,
              shape: BoxShape.circle,
              border: Border.all(
                color: AppColors.borderSoft,
                width: 1,
              ),
            ),
            child: const Icon(
              CupertinoIcons.plus,
              color: AppColors.primary,
              size: 20,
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
        // Search Input
        Container(
          height: 46,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            color: AppColors.mistGray,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              const Icon(
                CupertinoIcons.search,
                color: AppColors.mutedGray,
                size: 18,
              ),
              const SizedBox(width: 9),
              Expanded(
                child: TextField(
                  controller: _searchController,
                  onChanged: (value) {
                    setState(() {
                      _searchQuery = value;
                    });
                  },
                  style: const TextStyle(
                    color: AppColors.charcoal,
                    fontSize: 15,
                  ),
                  decoration: const InputDecoration(
                    hintText: 'Cari nama bahan',
                    hintStyle: TextStyle(
                      color: AppColors.mutedGray,
                      fontSize: 15,
                    ),
                    border: InputBorder.none,
                    isDense: true,
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
              ),
              if (_searchQuery.isNotEmpty)
                GestureDetector(
                  onTap: () {
                    _searchController.clear();
                    setState(() {
                      _searchQuery = '';
                    });
                  },
                  child: const Icon(
                    CupertinoIcons.clear_circled_solid,
                    color: AppColors.mutedGray,
                    size: 18,
                  ),
                ),
            ],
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
                      color: isSelected ? AppColors.primary : AppColors.white,
                      borderRadius: BorderRadius.circular(100),
                      border: Border.all(
                        color: isSelected
                            ? AppColors.primary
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

        final subtitle = '$qtyDisplay ${item.unit} · Minimum $minDisplay ${item.unit}';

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
                  color: AppColors.primary,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            isDatabaseEmpty
                ? 'Belum Ada Stok Bahan'
                : 'Data Tidak Ditemukan',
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
    return Center(
      child: Padding(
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
          ],
        ),
      ),
    );
  }

  void _showItemDetailDialog(InventoryModel item) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        final status = _getItemStatus(item);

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
                    _buildDetailRow('Jumlah Tersedia', '${item.quantity} ${item.unit}'),
                    const Divider(color: AppColors.borderSoft, height: 16),
                    _buildDetailRow('Batas Minimum', '${item.minimumStock} ${item.unit}'),
                    const Divider(color: AppColors.borderSoft, height: 16),
                    _buildDetailRow('Lokasi Stok', item.location.isNotEmpty ? item.location : 'Dapur'),
                    const Divider(color: AppColors.borderSoft, height: 16),
                    _buildDetailRow('Tipe Bahan', item.itemType.isNotEmpty ? item.itemType : 'Bahan Baku'),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(context),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: AppColors.white,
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

  void _showAddStockDialog() {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: AppColors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          title: const Text(
            'Kelola Stok Dapur',
            style: TextStyle(
              color: AppColors.charcoal,
              fontWeight: FontWeight.bold,
              fontSize: 18,
            ),
          ),
          content: const Text(
            'Penambahan atau pengisian stok bahan di Dapur dilakukan melalui alur Permintaan Bahan ke Gudang pada tab Aktivitas.',
            style: TextStyle(
              color: AppColors.subtleText,
              fontSize: 14,
              height: 1.4,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text(
                'Mengerti',
                style: TextStyle(
                  color: AppColors.primary,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
