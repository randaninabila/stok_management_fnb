import 'package:flutter/material.dart';

import '../../models/purchase_request_model.dart';
import '../../utils/app_colors.dart';
import '../../widgets/owner_widgets.dart';
import 'owner_data.dart';
import 'owner_purchase_request_detail_page.dart';

class OwnerPurchaseRequestsPage extends StatefulWidget {
  const OwnerPurchaseRequestsPage({
    super.key,
    required this.store,
    required this.onSelectTab,
  });

  final OwnerDataStore store;
  final ValueChanged<int> onSelectTab;

  @override
  State<OwnerPurchaseRequestsPage> createState() =>
      _OwnerPurchaseRequestsPageState();
}

class _OwnerPurchaseRequestsPageState
    extends State<OwnerPurchaseRequestsPage> {
  // 0 = Menunggu, 1 = Disetujui, 2 = Ditolak
  int _tab = 0;

  static const List<String> _tabLabels = [
    'Menunggu',
    'Disetujui',
    'Ditolak',
  ];

  bool _matchesTab(PurchaseRequestModel request) {
    switch (_tab) {
      case 0:
        return request.isPending;
      case 1:
        // Pengajuan yang sudah diterima tetap masuk "Disetujui".
        return request.isApproved || request.isReceived;
      default:
        return request.isRejected;
    }
  }

  String get _emptyMessage {
    switch (_tab) {
      case 0:
        return 'Tidak ada pengajuan yang menunggu.';
      case 1:
        return 'Belum ada pengajuan yang disetujui.';
      default:
        return 'Belum ada pengajuan yang ditolak.';
    }
  }

  void _openDetail(PurchaseRequestModel request) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => OwnerPurchaseRequestDetailPage(
          store: widget.store,
          requestId: request.id,
          onSelectTab: widget.onSelectTab,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return OwnerTheme(
      child: Scaffold(
        body: SafeArea(
          bottom: false,
          child: ListenableBuilder(
            listenable: widget.store,
            builder: (context, _) {
              return Column(
                children: [
                  const OwnerHeader(),
                  Expanded(child: _buildBody()),
                ],
              );
            },
          ),
        ),
        bottomNavigationBar: OwnerBottomNav(
          currentIndex: 0,
          onTap: widget.onSelectTab,
        ),
      ),
    );
  }

  Widget _buildBody() {
    final store = widget.store;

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

    final requests = store.requests.where(_matchesTab).toList();
    final hasPending = store.pendingRequests.isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.fromLTRB(20, 16, 20, 8),
          child: OwnerPageTitle(title: 'Daftar Pengajuan'),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          decoration: const BoxDecoration(
            border: Border(
              bottom: BorderSide(color: AppColors.ownerBorder),
            ),
          ),
          child: Row(
            children: List.generate(_tabLabels.length, (index) {
              final selected = index == _tab;

              return InkWell(
                onTap: () => setState(() => _tab = index),
                child: Container(
                  margin: const EdgeInsets.only(right: 24),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  decoration: BoxDecoration(
                    border: Border(
                      bottom: BorderSide(
                        color: selected
                            ? AppColors.ownerPrimary
                            : Colors.transparent,
                        width: 2,
                      ),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        _tabLabels[index],
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: selected
                              ? AppColors.ownerPrimary
                              : AppColors.ownerMuted,
                        ),
                      ),
                      if (index == 0 && hasPending) ...[
                        const SizedBox(width: 6),
                        Container(
                          width: 6,
                          height: 6,
                          decoration: const BoxDecoration(
                            color: AppColors.ownerWarning,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              );
            }),
          ),
        ),
        Expanded(
          child: requests.isEmpty
              ? OwnerStateMessage(
                  icon: Icons.receipt_long_outlined,
                  message: _emptyMessage,
                )
              : ListView.separated(
                  padding: const EdgeInsets.all(20),
                  itemCount: requests.length,
                  separatorBuilder: (context, index) =>
                      const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final request = requests[index];

                    return OwnerRequestCard(
                      request: request,
                      onOpen: () => _openDetail(request),
                    );
                  },
                ),
        ),
      ],
    );
  }
}