import 'package:flutter/material.dart';

import '../../models/order_model.dart';
import '../../services/order_service.dart';
import '../../utils/app_colors.dart';
import 'kasir_theme.dart';
import 'kasir_widgets.dart';

class KasirOrdersTab extends StatefulWidget {
  // Dipanggil saat "Tambah Pesanan" ditekan (pindah ke tab Menu).
  final VoidCallback onAddOrder;

  // Dipanggil saat satu pesanan di daftar ditekan (buka detail).
  final ValueChanged<OrderModel> onOpenOrder;

  const KasirOrdersTab({
    super.key,
    required this.onAddOrder,
    required this.onOpenOrder,
  });

  @override
  State<KasirOrdersTab> createState() => _KasirOrdersTabState();
}

class _KasirOrdersTabState extends State<KasirOrdersTab> {
  late final Stream<List<OrderModel>> _stream = OrderService().getAllOrders();

  String _two(int n) => n.toString().padLeft(2, '0');

  // 09.25
  String _formatTime(DateTime? date) {
    if (date == null) return '-';
    final d = date.toLocal();
    return '${_two(d.hour)}.${_two(d.minute)}';
  }

  String _orderLabel(OrderModel order) => formatOrderLabel(order.orderNumber);

  int _portions(OrderModel order) {
    return order.items.fold(0, (sum, item) => sum + item.quantity);
  }

  Widget _orderRow(OrderModel order) {
    final name = order.customerName.trim().isEmpty
        ? 'Tanpa nama'
        : order.customerName.trim();

    return InkWell(
      onTap: () => widget.onOpenOrder(order),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: const BoxDecoration(
          border: Border(
            bottom: BorderSide(color: AppColors.borderLight, width: 1),
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _orderLabel(order),
                    style: const TextStyle(
                      color: AppColors.charcoal,
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.charcoal,
                      fontSize: 17,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${_portions(order)} porsi · ${_formatTime(order.createdAt)}',
                    style: const TextStyle(
                      color: AppColors.subtleText,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  formatRupiah(order.totalAmount),
                  style: const TextStyle(
                    color: AppColors.charcoal,
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    KasirStatusPill(status: order.status),
                    const SizedBox(width: 8),
                    const Icon(
                      Icons.chevron_right,
                      size: 20,
                      color: AppColors.charcoal,
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.fromLTRB(20, 20, 20, 16),
          child: Text(
            'Daftar Pesanan',
            style: TextStyle(
              color: AppColors.charcoal,
              fontSize: 30,
              fontWeight: FontWeight.bold,
              letterSpacing: -0.5,
              height: 1.2,
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
          child: Row(
            children: [
              const Expanded(
                child: Text(
                  'Daftar Pesanan',
                  style: TextStyle(
                    color: AppColors.charcoal,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              GestureDetector(
                onTap: widget.onAddOrder,
                behavior: HitTestBehavior.opaque,
                child: const Padding(
                  padding: EdgeInsets.symmetric(vertical: 4),
                  child: Text(
                    'Tambah Pesanan',
                    style: TextStyle(
                      color: AppColors.evergreen,
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: StreamBuilder<List<OrderModel>>(
            stream: _stream,
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                debugPrint('Error pesanan: ${snapshot.error}');
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      'Gagal mengambil data pesanan.\n${snapshot.error}',
                      textAlign: TextAlign.center,
                    ),
                  ),
                );
              }

              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }

              final orders = snapshot.data ?? [];

              if (orders.isEmpty) {
                return const Center(child: Text('Belum ada pesanan.'));
              }

              return ListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                itemCount: orders.length,
                itemBuilder: (context, index) => _orderRow(orders[index]),
              );
            },
          ),
        ),
      ],
    );
  }
}
