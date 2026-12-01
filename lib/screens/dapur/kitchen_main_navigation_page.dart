import 'package:flutter/material.dart';
import '../../models/inventory_model.dart';
import '../../models/order_model.dart';
import '../../models/user_model.dart';
import '../../services/inventory_service.dart';
import '../../services/order_service.dart';
import '../../utils/app_colors.dart';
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

  final InventoryService _inventoryService = InventoryService();
  final OrderService _orderService = OrderService();

  void _onTabSelected(int index) {
    if (_currentIndex == index) return;
    setState(() {
      _currentIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<InventoryModel>>(
      stream: _inventoryService.getInventoryByLocation('Dapur'),
      builder: (context, inventorySnapshot) {
        return StreamBuilder<List<OrderModel>>(
          stream: _orderService.getAllOrders(),
          builder: (context, orderSnapshot) {
            final inventoryList = inventorySnapshot.data ?? [];
            final allOrders = orderSnapshot.data ?? [];

            final waitingOrders = allOrders
                .where((order) => order.status == 'menunggu')
                .length;

            final lowStockCount = inventoryList
                .where((item) => item.isLowStock)
                .length;

            final totalNotifications = waitingOrders + lowStockCount;

            return Scaffold(
              backgroundColor: AppColors.white,
              body: SafeArea(
                bottom: false,
                child: Column(
                  children: [
                    // Top App Header dengan logo Nutrack dan lonceng notifikasi
                    AppHeader(
                      notificationCount: totalNotifications,
                      onNotificationsPressed: () {
                        // Arahkan ke tab Aktivitas ketika lonceng ditekan
                        _onTabSelected(2);
                      },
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
                          ),

                          // Tab 1: Stok Dapur
                          KitchenStockPage(
                            user: widget.user,
                          ),

                          // Tab 2: Aktivitas Dapur (Daftar Pesanan, Permintaan Bahan, Penerimaan Bahan)
                          KitchenActivityPage(
                            user: widget.user,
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
      },
    );
  }
}
