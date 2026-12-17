import 'package:flutter/material.dart';

import '../../models/purchase_request_model.dart';
import '../../utils/app_colors.dart';
import '../../utils/app_formatters.dart';
import '../../utils/stock_status.dart';
import '../../widgets/owner_widgets.dart';
import 'owner_data.dart';
import 'owner_profile_page.dart';
import 'owner_purchase_request_detail_page.dart';
import 'owner_purchase_requests_page.dart';
import 'owner_stock_page.dart';

// Halaman utama Owner: shell navigasi (Beranda, Stok, Profil).
class OwnerHomePage extends StatefulWidget {
  const OwnerHomePage({super.key});

  @override
  State<OwnerHomePage> createState() => _OwnerHomePageState();
}

class _OwnerHomePageState extends State<OwnerHomePage> {
  late final OwnerDataStore _store;
  int _index = 0;

  @override
  void initState() {
    super.initState();
    _store = OwnerDataStore();
  }

  @override
  void dispose() {
    _store.dispose();
    super.dispose();
  }

  // Dipakai juga oleh halaman yang di-push agar bottom nav tetap berfungsi.
  void _selectTab(int index) {
    Navigator.of(context).popUntil((route) => route.isFirst);

    if (index != _index) {
      setState(() => _index = index);
    }
  }

  @override
  Widget build(BuildContext context) {
    return OwnerTheme(
      child: Scaffold(
        body: SafeArea(
          bottom: false,
          child: IndexedStack(
            index: _index,
            children: [
              _DashboardTab(store: _store, onSelectTab: _selectTab),
              OwnerStockPage(store: _store, onSelectTab: _selectTab),
              OwnerProfilePage(store: _store),
            ],
          ),
        ),
        bottomNavigationBar: OwnerBottomNav(
          currentIndex: _index,
          onTap: _selectTab,
        ),
      ),
    );
  }
}

// ======================================================
// Tab Beranda
// ======================================================

class _DashboardTab extends StatelessWidget {
  const _DashboardTab({
    required this.store,
    required this.onSelectTab,
  });

  final OwnerDataStore store;
  final ValueChanged<int> onSelectTab;

  void _openRequests(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => OwnerPurchaseRequestsPage(
          store: store,
          onSelectTab: onSelectTab,
        ),
      ),
    );
  }

  void _openRequestDetail(BuildContext context, PurchaseRequestModel request) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => OwnerPurchaseRequestDetailPage(
          store: store,
          requestId: request.id,
          onSelectTab: onSelectTab,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        return Column(
          children: [
            OwnerHeader(
              onOpenReference: (notification) {
                if (notification.referenceType == 'purchase_request' &&
                    notification.referenceId.isNotEmpty) {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => OwnerPurchaseRequestDetailPage(
                        store: store,
                        requestId: notification.referenceId,
                        onSelectTab: onSelectTab,
                      ),
                    ),
                  );
                } else if (notification.referenceType == 'stock_alert' ||
                    notification.type == 'stock_alert') {
                  onSelectTab(1);
                }
              },
            ),
            Expanded(child: _buildBody(context)),
          ],
        );
      },
    );
  }

  Widget _buildBody(BuildContext context) {
    if (store.errorMessage != null) {
      return OwnerStateMessage(
        icon: Icons.error_outline,
        message: store.errorMessage!,
        actionLabel: 'Coba Lagi',
        onAction: store.retry,
      );
    }

    if (store.isLoading) {
      return const OwnerLoading();
    }

    final gudangRows = buildStockRows(
      inventory: store.inventory,
      ingredients: store.ingredients,
      location: kLocationGudang,
    );

    final dapurRows = buildStockRows(
      inventory: store.inventory,
      ingredients: store.ingredients,
      location: kLocationDapur,
    );

    final lowRows = buildLowStockRows(
      inventory: store.inventory,
      ingredients: store.ingredients,
    );

    final pending = store.pendingRequests;

    final profileName = (store.profile?.name ?? '').trim();
    final greetingName = profileName.isEmpty ? 'Owner' : profileName;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                '${AppFormatters.greeting()}, $greetingName',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 14,
                  color: AppColors.ownerMuted,
                ),
              ),
            ),
            const SizedBox(width: 8),
            const OwnerDateChip(),
          ],
        ),
        const SizedBox(height: 6),
        const Text(
          'Ringkasan Persediaan',
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w700,
            color: AppColors.ownerText,
          ),
        ),
        const SizedBox(height: 16),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: _LocationCard(
                title: 'Gudang',
                icon: Icons.warehouse_outlined,
                rows: gudangRows,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _LocationCard(
                title: 'Dapur',
                icon: Icons.soup_kitchen_outlined,
                rows: dapurRows,
              ),
            ),
          ],
        ),
        const SizedBox(height: 28),
        OwnerSectionHeader(
          title: 'Bahan Menipis',
          countLabel: '${lowRows.length} Bahan',
          actionLabel: 'Lihat Semua',
          onAction: () => onSelectTab(1),
        ),
        const SizedBox(height: 12),
        if (lowRows.isEmpty)
          const OwnerCard(
            padding: EdgeInsets.all(20),
            child: Center(
              child: Text(
                'Semua stok masih aman.',
                style: TextStyle(
                  fontSize: 14,
                  color: AppColors.ownerMuted,
                ),
              ),
            ),
          )
        else
          OwnerCard(
            child: Column(
              children: [
                for (var i = 0; i < lowRows.length && i < 4; i++) ...[
                  if (i > 0)
                    const Divider(height: 1, color: AppColors.ownerBorder),
                  _LowStockTile(row: lowRows[i]),
                ],
              ],
            ),
          ),
        const SizedBox(height: 28),
        OwnerSectionHeader(
          title: 'Pengajuan Pembelian',
          showDot: pending.isNotEmpty,
          actionLabel: 'Lihat Semua',
          onAction: () => _openRequests(context),
        ),
        const SizedBox(height: 12),
        if (pending.isEmpty)
          const OwnerCard(
            padding: EdgeInsets.all(20),
            child: Center(
              child: Text(
                'Tidak ada pengajuan yang menunggu.',
                style: TextStyle(
                  fontSize: 14,
                  color: AppColors.ownerMuted,
                ),
              ),
            ),
          )
        else
          OwnerRequestCard(
            request: pending.first,
            onOpen: () => _openRequestDetail(context, pending.first),
          ),
      ],
    );
  }
}

class _LocationCard extends StatelessWidget {
  const _LocationCard({
    required this.title,
    required this.icon,
    required this.rows,
  });

  final String title;
  final IconData icon;
  final List<StockRow> rows;

  @override
  Widget build(BuildContext context) {
    final status = locationStatus(rows);

    Color statusColor = AppColors.ownerMuted;
    String statusText = '-';

    if (status != null) {
      statusText = status.label;
      statusColor = status == StockStatus.aman
          ? AppColors.ownerPrimary
          : stockStatusColor(status);
    }

    return OwnerCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              OwnerItemIcon(icon: icon),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 3,
                ),
                decoration: BoxDecoration(
                  color: AppColors.ownerSurface,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  '${rows.length} Jenis',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    color: AppColors.ownerMuted,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            title,
            style: const TextStyle(
              fontSize: 13,
              color: AppColors.ownerMuted,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            statusText,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: statusColor,
            ),
          ),
        ],
      ),
    );
  }
}

class _LowStockTile extends StatelessWidget {
  const _LowStockTile({required this.row});

  final StockRow row;

  @override
  Widget build(BuildContext context) {
    final isEmpty = row.status == StockStatus.habis;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          OwnerItemIcon(
            icon: iconForCategory(row.category, row.itemType),
            status: row.status,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        row.itemName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: AppColors.ownerText,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    OwnerStatusBadge(status: row.status),
                  ],
                ),
                if (row.location != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    row.location!,
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.ownerMuted,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            AppFormatters.quantity(row.quantity, row.unit),
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: isEmpty ? AppColors.ownerDanger : AppColors.ownerText,
            ),
          ),
        ],
      ),
    );
  }
}