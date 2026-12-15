import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../../models/inventory_model.dart';
import '../../models/order_model.dart';
import '../../models/user_model.dart';
import '../../services/inventory_service.dart';
import '../../services/order_service.dart';
import '../../utils/app_colors.dart';
import '../../utils/date_formatter.dart';
import 'widgets/status_pill.dart';

class KitchenHomePage extends StatelessWidget {
  final UserModel user;
  final ValueChanged<int>? onNavigateToTab;

  const KitchenHomePage({
    super.key,
    required this.user,
    this.onNavigateToTab,
  });

  @override
  Widget build(BuildContext context) {
    final inventoryService = InventoryService();
    final orderService = OrderService();

    final todayFormatted = formatIndonesianDate(DateTime.now());

    return Scaffold(
      backgroundColor: AppColors.white,
      body: SafeArea(
        top: false,
        child: StreamBuilder<List<InventoryModel>>(
          stream: inventoryService.getInventoryByLocation('Dapur'),
          builder: (context, inventorySnapshot) {
            return StreamBuilder<List<OrderModel>>(
              stream: orderService.getAllOrders(),
              builder: (context, orderSnapshot) {
                final isInventoryLoading =
                    inventorySnapshot.connectionState == ConnectionState.waiting;
                final isOrderLoading =
                    orderSnapshot.connectionState == ConnectionState.waiting;

                final hasError =
                    inventorySnapshot.hasError || orderSnapshot.hasError;

                if (hasError) {
                  return _buildErrorState(context);
                }

                if (isInventoryLoading && isOrderLoading) {
                  return const Center(
                    child: Padding(
                      padding: EdgeInsets.all(40),
                      child: CupertinoActivityIndicator(radius: 14),
                    ),
                  );
                }

                final inventoryList = inventorySnapshot.data ?? [];
                final allOrders = orderSnapshot.data ?? [];

                // Perhitungan Ringkasan Beranda
                final waitingCount = allOrders
                    .where((order) => order.status == 'menunggu')
                    .length;

                final processingCount = allOrders
                    .where((order) => order.status == 'diproses')
                    .length;

                final lowStockCount = inventoryList
                    .where((item) => item.isLowStock)
                    .length;

                // 3 Pesanan Terbaru
                final recentOrders = allOrders.take(3).toList();

                return SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 24,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // 1. Page Header (Judul & Tanggal)
                      _buildPageHeader(todayFormatted),
                      const SizedBox(height: 20),

                      // 2. Kartu Sapaan Staf Dapur (.welcome)
                      _buildWelcomeCard(),
                      const SizedBox(height: 28),

                      // 3. Section Title: Ringkasan Dapur (.section-title)
                      const Text(
                        'Ringkasan Dapur',
                        style: TextStyle(
                          color: AppColors.charcoal,
                          fontSize: 19,
                          fontWeight: FontWeight.bold,
                          letterSpacing: -0.2,
                        ),
                      ),
                      const SizedBox(height: 14),

                      // 4. Grid Ringkasan (.summary-grid)
                      _buildSummaryGrid(
                        waitingCount: waitingCount,
                        processingCount: processingCount,
                        lowStockCount: lowStockCount,
                      ),
                      const SizedBox(height: 28),

                      // 5. Section Title: Aktivitas Terbaru (.section-title)
                      const Text(
                        'Aktivitas terbaru',
                        style: TextStyle(
                          color: AppColors.charcoal,
                          fontSize: 19,
                          fontWeight: FontWeight.bold,
                          letterSpacing: -0.2,
                        ),
                      ),
                      const SizedBox(height: 14),

                      // 6. Daftar Pesanan Terbaru (.list)
                      _buildRecentOrdersList(recentOrders),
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

  // Header Halaman (Beranda & Tanggal)
  Widget _buildPageHeader(String dateString) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Beranda',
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
          dateString,
          style: const TextStyle(
            color: AppColors.subtleText,
            fontSize: 13,
            height: 1.4,
          ),
        ),
      ],
    );
  }

  // Kartu Sambutan Staf Dapur (.welcome di Figma)
  Widget _buildWelcomeCard() {
    final staffName = user.name.trim().isNotEmpty ? user.name : 'Staf Dapur';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.sageTint,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Selamat bekerja,',
            style: TextStyle(
              color: AppColors.subtleText,
              fontSize: 14,
              height: 1.2,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            staffName,
            style: const TextStyle(
              color: AppColors.charcoal,
              fontSize: 22,
              fontWeight: FontWeight.bold,
              letterSpacing: -0.3,
            ),
          ),
          const SizedBox(height: 9),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: AppColors.statusSuccessBg,
              borderRadius: BorderRadius.circular(6),
            ),
            child: const Text(
              'Staf Dapur',
              style: TextStyle(
                color: AppColors.statusSuccess,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Grid Ringkasan Dapur (.summary-grid di Figma)
  Widget _buildSummaryGrid({
    required int waitingCount,
    required int processingCount,
    required int lowStockCount,
  }) {
    return Row(
      children: [
        Expanded(
          child: _buildSummaryCard(
            count: waitingCount,
            label: 'Pesanan menunggu',
            onTap: () => onNavigateToTab?.call(2), // Pindah ke tab Aktivitas
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _buildSummaryCard(
            count: processingCount,
            label: 'Sedang diproses',
            onTap: () => onNavigateToTab?.call(2), // Pindah ke tab Aktivitas
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _buildSummaryCard(
            count: lowStockCount,
            label: 'Stok perlu perhatian',
            onTap: () => onNavigateToTab?.call(1), // Pindah ke tab Stok
          ),
        ),
      ],
    );
  }

  // Item Kartu Ringkasan
  Widget _buildSummaryCard({
    required int count,
    required String label,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        constraints: const BoxConstraints(minHeight: 112),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 15),
        decoration: BoxDecoration(
          color: AppColors.mistGray,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              '$count',
              style: const TextStyle(
                color: AppColors.charcoal,
                fontSize: 28,
                fontWeight: FontWeight.bold,
                height: 1.1,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              label,
              style: const TextStyle(
                color: AppColors.subtleText,
                fontSize: 12,
                height: 1.3,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Daftar Aktivitas Pesanan Terbaru (.list di Figma)
  Widget _buildRecentOrdersList(List<OrderModel> orders) {
    if (orders.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 20),
        decoration: BoxDecoration(
          color: AppColors.mistGray,
          borderRadius: BorderRadius.circular(16),
        ),
        child: const Column(
          children: [
            Text(
              '⌕',
              style: TextStyle(
                fontSize: 32,
                color: AppColors.mutedGray,
              ),
            ),
            SizedBox(height: 10),
            Text(
              'Belum ada pesanan terbaru',
              style: TextStyle(
                color: AppColors.charcoal,
                fontSize: 15,
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(height: 4),
            Text(
              'Pesanan masuk dari pelanggan akan muncul di sini.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppColors.mutedGray,
                fontSize: 12,
              ),
            ),
          ],
        ),
      );
    }

    return Column(
      children: orders.map((order) {
        // Ambil nama menu dari item pertama
        String menuTitle = 'Pesanan';
        int totalPortions = 0;

        if (order.items.isNotEmpty) {
          menuTitle = order.items.first.menuName;
          if (order.items.length > 1) {
            menuTitle = '$menuTitle +${order.items.length - 1} lainnya';
          }
          totalPortions = order.items.fold<int>(
            0,
            (sum, item) => sum + item.quantity,
          );
        }

        final timeFormatted = formatOrderDateTime(order.createdAt);
        final subtitle = '${order.orderNumber} · $totalPortions porsi · $timeFormatted';

        return Container(
          margin: const EdgeInsets.only(bottom: 10),
          child: InkWell(
            onTap: () => onNavigateToTab?.call(2), // Arahkan ke tab Aktivitas
            borderRadius: BorderRadius.circular(16),
            child: Container(
              constraints: const BoxConstraints(minHeight: 78),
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
                          menuTitle,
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
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  StatusPill(status: order.status),
                ],
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildErrorState(BuildContext context) {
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
              'Gagal Memuat Data Beranda',
              style: TextStyle(
                color: AppColors.charcoal,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Terjadi kendala saat membaca data dari Firestore.',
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
}

