import 'package:flutter/material.dart';
import '../../models/notification_model.dart';
import '../../models/user_model.dart';
import '../../services/notification_service.dart';
import '../../utils/app_colors.dart';
import '../notifications/notifications_page.dart';
import 'kitchen_home_page.dart';
import 'kitchen_stock_page.dart';
import 'kitchen_activity_page.dart';
import 'kitchen_profile_page.dart';
import 'widgets/app_header.dart';
import 'widgets/bottom_nav_bar.dart';

class KitchenMainNavigationPage extends StatefulWidget {
  final UserModel user;

  const KitchenMainNavigationPage({
    super.key,
    required this.user,
  });

  @override
  State<KitchenMainNavigationPage> createState() =>
      _KitchenMainNavigationPageState();
}

class _KitchenMainNavigationPageState extends State<KitchenMainNavigationPage> {
  int _currentIndex = 0;

  final NotificationService _notificationService = NotificationService();
  late final Stream<int> _unreadCountStream;
  final ValueNotifier<Map<String, String?>?> _activityTrigger =
      ValueNotifier<Map<String, String?>?>(null);

  @override
  void initState() {
    super.initState();
    _unreadCountStream = _notificationService.getUnreadCount(widget.user.uid);
  }

  @override
  void dispose() {
    _activityTrigger.dispose();
    super.dispose();
  }

  void _onTabSelected(int index) {
    if (_currentIndex == index) return;
    setState(() {
      _currentIndex = index;
    });
  }

  void _openActivityView(String view, {String? statusFilter}) {
    setState(() {
      _currentIndex = 2;
    });
    _activityTrigger.value = {
      'view': view,
      'statusFilter': statusFilter,
    };
  }

  void _handleNotificationReference(NotificationModel notification) {
    final refType = notification.referenceType;
    final type = notification.type;
    if (refType == 'order' || type.startsWith('order_')) {
      _openActivityView('orders');
      return;
    }
    if (type == 'kitchen_request_sent' || type == 'kitchen_request_received') {
      _openActivityView('receipts');
      return;
    }
    if (refType == 'kitchen_request' || type.startsWith('kitchen_request_')) {
      _openActivityView('requests');
      return;
    }
    if (refType == 'stock_alert' ||
        refType == 'inventory' ||
        type == 'stock_alert') {
      _onTabSelected(1);
      return;
    }
    _onTabSelected(2);
  }

  void _openNotifications() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => NotificationsPage(
          userRole: widget.user.role,
          onOpenReference: _handleNotificationReference,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<int>(
      stream: _unreadCountStream,
      builder: (context, unreadSnapshot) {
        final unreadCount = unreadSnapshot.data ?? 0;

        return Scaffold(
          backgroundColor: AppColors.white,
          body: SafeArea(
            bottom: false,
            child: Column(
              children: [
                // Top App Header dengan logo Nutrack dan lonceng notifikasi
                AppHeader(
                  notificationCount: unreadCount,
                  onNotificationsPressed: _openNotifications,
                ),

                // Konten 4 Tab Staf Dapur (Beranda, Stok, Aktivitas, Profil)
                Expanded(
                  child: IndexedStack(
                    index: _currentIndex,
                    children: [
                      // Tab 0: Beranda
                      KitchenHomePage(
                        user: widget.user,
                        onNavigateToTab: _onTabSelected,
                        onOpenOrders: ({String? statusFilter, String? orderId}) {
                          _openActivityView(
                            'orders',
                            statusFilter: statusFilter,
                          );
                        },
                        onOpenRequests: () => _openActivityView('requests'),
                      ),

                      // Tab 1: Stok Dapur
                      KitchenStockPage(
                        user: widget.user,
                      ),

                      // Tab 2: Aktivitas Dapur (Daftar Pesanan, Permintaan Bahan, Penerimaan Bahan)
                      KitchenActivityPage(
                        user: widget.user,
                        navigationTrigger: _activityTrigger,
                      ),

                      // Tab 3: Profil Pengguna
                      KitchenProfilePage(
                        user: widget.user,
                      ),
                    ],
                  ),
                ),

                // Custom Bottom Navigation Bar
                BottomNavBar(
                  activeIndex: _currentIndex,
                  onTabSelected: _onTabSelected,
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
