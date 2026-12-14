import 'package:flutter/material.dart';

import '../../models/order_model.dart';
import '../../models/user_model.dart';
import '../../widgets/nutrack_bottom_nav.dart';
import 'kasir_cart.dart';
import 'kasir_cart_page.dart';
import 'kasir_menu_tab.dart';
import 'kasir_order_detail_page.dart';
import 'kasir_orders_tab.dart';
import 'kasir_profile_tab.dart';
import 'kasir_theme.dart';
import 'kasir_widgets.dart';

// Cangkang halaman kasir: header, bottom navigation (Menu / Pesanan / Profil)
// dan keranjang.
class KasirHomePage extends StatefulWidget {
  final UserModel user;

  const KasirHomePage({super.key, required this.user});

  @override
  State<KasirHomePage> createState() => _KasirHomePageState();
}

class _KasirHomePageState extends State<KasirHomePage> {
  static const int _menuTab = 0;
  static const int _ordersTab = 1;
  static const int _profileTab = 2;

  final KasirCart _cart = KasirCart();
  int _tabIndex = _menuTab;

  // Pesanan yang sedang dibuka detailnya (null = tampilkan daftar).
  OrderModel? _openedOrder;

  @override
  void dispose() {
    _cart.dispose();
    super.dispose();
  }

  Future<void> _openCart() async {
    final created = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => Theme(
          data: kasirTheme(),
          child: KasirCartPage(cart: _cart),
        ),
      ),
    );

    // Setelah pesanan dibuat, pindah ke tab Pesanan.
    if (created == true && mounted) {
      setState(() {
        _openedOrder = null;
        _tabIndex = _ordersTab;
      });
    }
  }

  bool get _showingDetail => _tabIndex == _ordersTab && _openedOrder != null;

  void _closeDetail() => setState(() => _openedOrder = null);

  @override
  Widget build(BuildContext context) {
    final detailOpen = _openedOrder != null;

    return Theme(
      data: kasirTheme(),
      child: PopScope(
        // Tombol back Android menutup detail dulu sebelum keluar.
        canPop: !_showingDetail,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) _closeDetail();
        },
        child: Scaffold(
          backgroundColor: Colors.white,
          body: SafeArea(
            bottom: false,
            child: Column(
              children: [
                if (!_showingDetail)
                  KasirHeader(
                    showNotifications: _tabIndex == _profileTab,
                    onNotificationsPressed: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Belum ada notifikasi.')),
                      );
                    },
                  ),
                Expanded(
                  child: IndexedStack(
                    index: _tabIndex,
                    children: [
                      KasirMenuTab(cart: _cart, onViewCart: _openCart),

                      // Tab Pesanan: daftar (tetap hidup di belakang) + detail.
                      Stack(
                        fit: StackFit.expand,
                        children: [
                          Offstage(
                            offstage: detailOpen,
                            child: KasirOrdersTab(
                              onAddOrder: () =>
                                  setState(() => _tabIndex = _menuTab),
                              onOpenOrder: (order) =>
                                  setState(() => _openedOrder = order),
                            ),
                          ),
                          if (detailOpen)
                            Positioned.fill(
                              child: KasirOrderDetailPage(
                                key: ValueKey(_openedOrder!.id),
                                order: _openedOrder!,
                                onBack: _closeDetail,
                              ),
                            ),
                        ],
                      ),

                      KasirProfileTab(user: widget.user),
                    ],
                  ),
                ),
              ],
            ),
          ),
          bottomNavigationBar: NutrackBottomNav(
            currentIndex: _tabIndex,
            onTap: (index) {
              setState(() {
                // Ketuk tab Pesanan saat detail terbuka = kembali ke daftar.
                if (index == _ordersTab && _tabIndex == _ordersTab) {
                  _openedOrder = null;
                }
                _tabIndex = index;
              });
            },
            items: const [
              NutrackNavItem(
                label: 'Menu',
                icon: Icons.local_cafe_outlined,
                activeIcon: Icons.local_cafe,
              ),
              NutrackNavItem(
                label: 'Pesanan',
                icon: Icons.assignment_outlined,
                activeIcon: Icons.assignment,
              ),
              NutrackNavItem(
                label: 'Profil',
                icon: Icons.person_outline,
                activeIcon: Icons.person,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
