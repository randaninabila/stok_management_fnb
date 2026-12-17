import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../models/notification_model.dart';
import '../../services/notification_service.dart';
import '../../utils/app_colors.dart';
import '../../utils/date_formatter.dart';

class NotificationsPage extends StatefulWidget {
  final String userRole;
  final void Function(NotificationModel notification)? onOpenReference;

  const NotificationsPage({
    super.key,
    required this.userRole,
    this.onOpenReference,
  });

  @override
  State<NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends State<NotificationsPage> {
  final NotificationService _notificationService = NotificationService();
  late final String _uid;
  late Stream<List<NotificationModel>> _notificationsStream;
  bool _markingAll = false;

  @override
  void initState() {
    super.initState();
    _uid = FirebaseAuth.instance.currentUser?.uid ?? '';
    _notificationsStream = _notificationService.getUserNotifications(_uid);
  }

  void _retry() {
    setState(() {
      _notificationsStream = _notificationService.getUserNotifications(_uid);
    });
  }

  Future<void> _markAllRead() async {
    if (_markingAll) return;
    setState(() => _markingAll = true);
    try {
      await _notificationService.markAllAsRead();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Semua notifikasi ditandai sudah dibaca.'),
          backgroundColor: AppColors.evergreen,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal menandai notifikasi: $e'),
          backgroundColor: AppColors.statusError,
        ),
      );
    } finally {
      if (mounted) setState(() => _markingAll = false);
    }
  }

  Future<void> _handleTapNotification(NotificationModel notification) async {
    if (!notification.isRead) {
      try {
        await _notificationService.markAsRead(notification.id);
      } catch (_) {
        // Tetap lanjutkan navigasi detail meski update status baca gagal sementara.
      }
    }

    if (!mounted) return;
    if (widget.onOpenReference != null) {
      Navigator.pop(context);
      widget.onOpenReference!(notification);
      return;
    }

    _showNotificationDetailSheet(notification);
  }

  void _showNotificationDetailSheet(NotificationModel notification) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  notification.title,
                  style: const TextStyle(
                    color: AppColors.charcoal,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  formatOrderDateTime(notification.createdAt),
                  style: const TextStyle(
                    color: AppColors.mutedGray,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  notification.body,
                  style: const TextStyle(
                    color: AppColors.subtleText,
                    fontSize: 14,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    onPressed: () => Navigator.pop(sheetContext),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.evergreen,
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
          ),
        );
      },
    );
  }

  IconData _iconForType(String type) {
    if (type.startsWith('order_')) return CupertinoIcons.doc_text;
    if (type.startsWith('kitchen_request_')) return CupertinoIcons.cube_box;
    if (type.startsWith('purchase_')) return CupertinoIcons.cart;
    if (type == 'stock_alert') return CupertinoIcons.exclamationmark_triangle;
    return CupertinoIcons.bell;
  }

  Color _accentForType(String type) {
    if (type == 'stock_alert' ||
        type == 'kitchen_request_rejected' ||
        type == 'purchase_request_rejected') {
      return AppColors.statusError;
    }
    if (type == 'kitchen_request_received' ||
        type == 'purchase_request_approved' ||
        type == 'purchase_received' ||
        type == 'order_completed') {
      return AppColors.statusSuccess;
    }
    return AppColors.evergreen;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.white,
      appBar: AppBar(
        backgroundColor: AppColors.white,
        foregroundColor: AppColors.charcoal,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: const Icon(CupertinoIcons.chevron_left, size: 22),
          onPressed: () => Navigator.maybePop(context),
        ),
        title: const Text(
          'Notifikasi',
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
        actions: [
          StreamBuilder<List<NotificationModel>>(
            stream: _notificationsStream,
            builder: (context, snapshot) {
              final hasUnread =
                  (snapshot.data ?? []).any((item) => !item.isRead);
              if (!hasUnread) return const SizedBox.shrink();

              return TextButton(
                onPressed: _markingAll ? null : _markAllRead,
                child: _markingAll
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CupertinoActivityIndicator(radius: 8),
                      )
                    : const Text(
                        'Tandai Dibaca',
                        style: TextStyle(
                          color: AppColors.evergreen,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
              );
            },
          ),
        ],
      ),
      body: _uid.isEmpty
          ? _buildEmptyState(
              title: 'Sesi Pengguna Tidak Ditemukan',
              subtitle: 'Silakan login kembali untuk melihat notifikasi Anda.',
            )
          : StreamBuilder<List<NotificationModel>>(
              stream: _notificationsStream,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting &&
                    !snapshot.hasData) {
                  return const Center(
                    child: CupertinoActivityIndicator(radius: 14),
                  );
                }

                if (snapshot.hasError) {
                  return _buildErrorState();
                }

                final notifications = snapshot.data ?? [];
                if (notifications.isEmpty) {
                  return _buildEmptyState(
                    title: 'Belum Ada Notifikasi',
                    subtitle:
                        'Pemberitahuan aktivitas terbaru untuk akun Anda akan muncul secara otomatis di sini.',
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 16,
                  ),
                  itemCount: notifications.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final item = notifications[index];
                    return _buildNotificationCard(item);
                  },
                );
              },
            ),
    );
  }

  Widget _buildNotificationCard(NotificationModel item) {
    final isUnread = !item.isRead;
    final accent = _accentForType(item.type);

    return Material(
      color: isUnread ? AppColors.sageTint : AppColors.mistGray,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: () => _handleTapNotification(item),
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: isUnread
                ? Border.all(
                    color: AppColors.evergreen.withValues(alpha: 0.25),
                    width: 1,
                  )
                : null,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppColors.white,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  _iconForType(item.type),
                  color: accent,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Expanded(
                          child: Text(
                            item.title,
                            style: TextStyle(
                              color: AppColors.charcoal,
                              fontSize: 15,
                              fontWeight:
                                  isUnread ? FontWeight.w700 : FontWeight.w600,
                            ),
                          ),
                        ),
                        if (isUnread) ...[
                          const SizedBox(width: 8),
                          Container(
                            width: 8,
                            height: 8,
                            decoration: const BoxDecoration(
                              color: AppColors.evergreen,
                              shape: BoxShape.circle,
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      item.body,
                      style: const TextStyle(
                        color: AppColors.subtleText,
                        fontSize: 13,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          formatOrderDateTime(item.createdAt),
                          style: const TextStyle(
                            color: AppColors.mutedGray,
                            fontSize: 11,
                          ),
                        ),
                        Text(
                          isUnread ? 'Belum dibaca' : 'Sudah dibaca',
                          style: TextStyle(
                            color: isUnread
                                ? AppColors.evergreen
                                : AppColors.mutedGray,
                            fontSize: 11,
                            fontWeight:
                                isUnread ? FontWeight.w600 : FontWeight.normal,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState({
    required String title,
    required String subtitle,
  }) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 58,
              height: 58,
              decoration: const BoxDecoration(
                color: AppColors.sageTint,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                CupertinoIcons.bell,
                color: AppColors.evergreen,
                size: 26,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.charcoal,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.mutedGray,
                fontSize: 13,
                height: 1.4,
              ),
            ),
          ],
        ),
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
              'Gagal Memuat Notifikasi',
              style: TextStyle(
                color: AppColors.charcoal,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Periksa koneksi internet Anda lalu coba lagi.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.subtleText, fontSize: 13),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _retry,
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
      ),
    );
  }
}
