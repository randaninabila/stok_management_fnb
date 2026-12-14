import 'package:flutter/material.dart';

import '../../models/menu_model.dart';
import '../../models/order_model.dart';
import '../../services/menu_service.dart';
import '../../services/order_service.dart';
import '../../utils/app_colors.dart';
import 'kasir_theme.dart';
import 'kasir_widgets.dart';

// Detail satu pesanan. Ditampilkan di dalam tab Pesanan (bottom bar tetap ada).
// Data diambil dari stream, jadi status ikut berubah saat dapur memproses.
class KasirOrderDetailPage extends StatefulWidget {
  final OrderModel order;
  final VoidCallback onBack;

  const KasirOrderDetailPage({
    super.key,
    required this.order,
    required this.onBack,
  });

  @override
  State<KasirOrderDetailPage> createState() => _KasirOrderDetailPageState();
}

class _KasirOrderDetailPageState extends State<KasirOrderDetailPage> {
  late final Stream<List<OrderModel>> _ordersStream =
      OrderService().getAllOrders();
  late final Stream<List<MenuModel>> _menusStream =
      MenuService().getAllMenus();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Bar atas: kembali + judul
        SizedBox(
          height: 56,
          child: Row(
            children: [
              IconButton(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                onPressed: widget.onBack,
                icon: const Icon(
                  Icons.chevron_left,
                  size: 32,
                  color: AppColors.charcoal,
                ),
              ),
              const Text(
                'Detail Pesanan',
                style: TextStyle(
                  color: AppColors.charcoal,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: StreamBuilder<List<OrderModel>>(
            stream: _ordersStream,
            builder: (context, orderSnapshot) {
              final orders = orderSnapshot.data ?? const <OrderModel>[];
              final order = orders.firstWhere(
                (o) => o.id == widget.order.id,
                orElse: () => widget.order,
              );

              return StreamBuilder<List<MenuModel>>(
                stream: _menusStream,
                builder: (context, menuSnapshot) {
                  final images = <String, String?>{
                    for (final m in menuSnapshot.data ?? const <MenuModel>[])
                      m.id: m.imageUrl,
                  };
                  return _buildContent(order, images);
                },
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildContent(OrderModel order, Map<String, String?> images) {
    final customer = order.customerName.trim().isEmpty
        ? '-'
        : order.customerName.trim();

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Nomor pesanan + status
          Row(
            children: [
              Expanded(
                child: Text(
                  formatOrderLabel(order.orderNumber),
                  style: const TextStyle(
                    color: AppColors.charcoal,
                    fontSize: 24,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              KasirStatusPill(status: order.status),
            ],
          ),
          const SizedBox(height: 16),

          // Pemesan + waktu
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: _info('Pemesan', customer, bold: true)),
              Expanded(
                child: _info(
                  'Waktu pesanan',
                  formatOrderDateTime(order.createdAt),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          const Divider(height: 1, color: AppColors.borderLight),
          const SizedBox(height: 20),

          const Text(
            'Menu Pesanan',
            style: TextStyle(color: AppColors.mutedGray, fontSize: 14),
          ),
          const SizedBox(height: 10),

          // Daftar menu
          Container(
            decoration: BoxDecoration(
              color: AppColors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.borderLight),
            ),
            child: Column(
              children: [
                for (var i = 0; i < order.items.length; i++) ...[
                  if (i > 0)
                    const Divider(height: 1, color: AppColors.borderLight),
                  _itemRow(order.items[i], images[order.items[i].menuId]),
                ],
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Total
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Total',
                  style: TextStyle(
                    color: AppColors.subtleText,
                    fontSize: 15,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              Text(
                formatRupiah(order.totalAmount),
                style: const TextStyle(
                  color: AppColors.charcoal,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _info(String label, String value, {bool bold = false}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(color: AppColors.subtleText, fontSize: 13),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(
            color: AppColors.charcoal,
            fontSize: bold ? 16 : 15,
            fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
      ],
    );
  }

  Widget _itemRow(OrderItem item, String? imageUrl) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          _thumbnail(imageUrl),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              item.menuName,
              style: const TextStyle(
                color: AppColors.charcoal,
                fontSize: 15,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            '${item.quantity} Porsi',
            style: const TextStyle(
              color: AppColors.charcoal,
              fontSize: 15,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  Widget _thumbnail(String? imageUrl) {
    final placeholder = Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        color: AppColors.sageTint,
        borderRadius: BorderRadius.circular(8),
      ),
      child: const Icon(
        Icons.local_cafe_outlined,
        size: 22,
        color: AppColors.evergreen,
      ),
    );

    if (imageUrl == null || imageUrl.trim().isEmpty) return placeholder;

    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: Image.network(
        imageUrl,
        width: 44,
        height: 44,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => placeholder,
        loadingBuilder: (context, child, progress) {
          return progress == null ? child : placeholder;
        },
      ),
    );
  }
}
