import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../../models/inventory_model.dart';
import '../../models/notification_model.dart';
import '../../models/stock_movement_model.dart';
import '../../models/user_model.dart';
import '../../services/auth_service.dart';
import '../../services/inventory_service.dart';
import '../../services/kitchen_request_service.dart';
import '../../services/notification_service.dart';
import '../../services/stock_movement_service.dart';
import '../../widgets/nutrack_logo.dart';
import '../notifications/notifications_page.dart';
import 'warehouse_purchase_pages.dart';

class WarehouseHomePage extends StatefulWidget {
  const WarehouseHomePage({super.key});

  @override
  State<WarehouseHomePage> createState() => _WarehouseHomePageState();
}

class _WarehouseHomePageState extends State<WarehouseHomePage> {
  static const Color _green = Color(0xFF245B49);
  static const Color _greenLight = Color(0xFFEAF4EE);
  static const Color _pageBackground = Color(0xFFFAFBFA);

  final InventoryService _inventoryService = InventoryService();
  final StockMovementService _movementService = StockMovementService();
  final NotificationService _notificationService = NotificationService();

  int _selectedIndex = 0;
  String _searchQuery = '';
  String _stockFilter = 'Aman';
  late final Future<UserModel?> _profileFuture;
  late final Stream<int> _unreadCountStream;

  @override
  void initState() {
    super.initState();
    _profileFuture = AuthService().getCurrentUserProfile();
    _unreadCountStream = _notificationService.getUnreadCount(
      FirebaseAuth.instance.currentUser?.uid ?? '',
    );
  }

  void _changeTab(int index) {
    setState(() => _selectedIndex = index);
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<UserModel?>(
      future: _profileFuture,
      builder: (context, profileSnapshot) {
        final user = profileSnapshot.data;
        final pages = <Widget>[
          _buildDashboard(user),
          _buildStockPage(),
          _buildActivityPage(),
          _buildProfilePage(user),
        ];

        return Scaffold(
          backgroundColor: _pageBackground,
          appBar: _buildAppBar(),
          body: profileSnapshot.connectionState == ConnectionState.waiting
              ? const Center(child: CircularProgressIndicator())
              : pages[_selectedIndex],
          bottomNavigationBar: BottomNavigationBar(
            currentIndex: _selectedIndex,
            onTap: _changeTab,
            type: BottomNavigationBarType.fixed,
            backgroundColor: Colors.white,
            selectedItemColor: _green,
            unselectedItemColor: Colors.grey.shade500,
            selectedLabelStyle: const TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 12,
            ),
            unselectedLabelStyle: const TextStyle(fontSize: 12),
            items: const [
              BottomNavigationBarItem(
                icon: Icon(Icons.home_outlined),
                activeIcon: Icon(Icons.home_rounded),
                label: 'Beranda',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.inventory_2_outlined),
                activeIcon: Icon(Icons.inventory_2_rounded),
                label: 'Stok',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.history_rounded),
                label: 'Aktivitas',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.person_outline_rounded),
                activeIcon: Icon(Icons.person_rounded),
                label: 'Profil',
              ),
            ],
          ),
        );
      },
    );
  }

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      backgroundColor: Colors.white,
      foregroundColor: const Color(0xFF202522),
      elevation: 0,
      titleSpacing: 20,
      title: Row(
        children: [
          const NuTrackLogoMark(width: 32),
          const SizedBox(width: 8),
          const Text(
            'Nutrack',
            style: TextStyle(
              color: Color(0xFF202522),
              fontSize: 20,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
      actions: [
        StreamBuilder<int>(
          stream: _unreadCountStream,
          builder: (context, snapshot) {
            final unreadCount = snapshot.data ?? 0;
            return IconButton(
              tooltip: 'Notifikasi',
              onPressed: _openNotifications,
              icon: Stack(
                clipBehavior: Clip.none,
                children: [
                  const Icon(Icons.notifications_none_rounded),
                  if (unreadCount > 0)
                    Positioned(
                      top: -4,
                      right: -4,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 4,
                          vertical: 1,
                        ),
                        constraints: const BoxConstraints(
                          minWidth: 16,
                          minHeight: 16,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.red.shade700,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: Colors.white, width: 1.5),
                        ),
                        child: Center(
                          child: Text(
                            unreadCount > 99 ? '99+' : '$unreadCount',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 9,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            );
          },
        ),
        const SizedBox(width: 8),
      ],
    );
  }

  Widget _buildDashboard(UserModel? user) {
    return StreamBuilder<List<InventoryModel>>(
      stream: _inventoryService.getInventoryByLocation('Gudang Utama'),
      builder: (context, inventorySnapshot) {
        if (inventorySnapshot.hasError) {
          return _errorState('Gagal memuat ringkasan stok.');
        }

        if (!inventorySnapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final inventory = inventorySnapshot.data!;
        final lowStock = inventory
            .where((item) => item.quantity > 0 && item.isLowStock)
            .length;

        return ListView(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    _greeting(),
                    style: TextStyle(color: Colors.grey.shade600, fontSize: 14),
                  ),
                ),
                _datePill(),
              ],
            ),
            const SizedBox(height: 10),
            const Text(
              'Ringkasan Gudang',
              style: TextStyle(fontSize: 25, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                color: _green,
                borderRadius: BorderRadius.circular(22),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Halo, ${_firstName(user?.name ?? 'Staf Gudang')}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 27,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 5),
                  const Text(
                    'Kelola stok gudang dengan mudah',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 25),
            const Text(
              'Ringkasan Stok',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _summaryCard(
                    title: 'Gudang Utama',
                    value: '${inventory.length}',
                    valueColor: const Color(0xFF202522),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _summaryCard(
                    title: 'Bahan Menipis',
                    value: '$lowStock',
                    valueColor: const Color(0xFFB77916),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 25),
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Aktivitas Terbaru',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                  ),
                ),
                TextButton(
                  onPressed: _openMovementHistory,
                  child: const Text(
                    'Lihat Semua',
                    style: TextStyle(color: _green),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            _recentMovementCard(limit: 3),
          ],
        );
      },
    );
  }

  Widget _buildStockPage() {
    return StreamBuilder<List<InventoryModel>>(
      stream: _inventoryService.getInventoryByLocation('Gudang Utama'),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _errorState('Gagal memuat daftar stok.');
        }

        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final allItems = snapshot.data!;

        final safeCount = allItems
            .where((item) => item.quantity > item.minimumStock)
            .length;

        final lowCount = allItems
            .where((item) => item.quantity > 0 && item.isLowStock)
            .length;

        final emptyCount = allItems.where((item) => item.quantity <= 0).length;

        final filtered = allItems.where((item) {
          final matchesSearch = item.itemName.toLowerCase().contains(
            _searchQuery.toLowerCase(),
          );

          final matchesFilter = switch (_stockFilter) {
            'Aman' => item.quantity > item.minimumStock,
            'Menipis' => item.quantity > 0 && item.isLowStock,
            'Habis' => item.quantity <= 0,
            _ => true,
          };

          return matchesSearch && matchesFilter;
        }).toList()..sort((a, b) => a.itemName.compareTo(b.itemName));

        return ListView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Daftar Stok Gudang',
                    style: TextStyle(fontSize: 23, fontWeight: FontWeight.w800),
                  ),
                ),
                _datePill(),
              ],
            ),
            const SizedBox(height: 18),
            TextField(
              onChanged: (value) {
                setState(() => _searchQuery = value);
              },
              decoration: InputDecoration(
                hintText: 'Cari nama bahan...',
                prefixIcon: const Icon(Icons.search),
                filled: true,
                fillColor: const Color(0xFFF1F3F1),
                contentPadding: const EdgeInsets.symmetric(vertical: 14),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _openCreatePurchaseRequest,
                icon: const Icon(Icons.add),
                label: const Text('Ajukan Permintaan'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: _green,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 15),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(13),
                  ),
                ),
              ),
            ),
            const Padding(
              padding: EdgeInsets.only(top: 7, bottom: 14),
              child: Text(
                '*Mengajukan Permintaan ke Owner',
                style: TextStyle(
                  color: Colors.redAccent,
                  fontSize: 11,
                  fontStyle: FontStyle.italic,
                ),
              ),
            ),
            Row(
              children: [
                _filterChip('Aman', safeCount, const Color(0xFF2D8A52)),
                const SizedBox(width: 6),
                _filterChip('Menipis', lowCount, const Color(0xFFB77916)),
                const SizedBox(width: 6),
                _filterChip('Habis', emptyCount, const Color(0xFFD33D3D)),
              ],
            ),
            const SizedBox(height: 15),
            if (filtered.isEmpty)
              _emptyState('Tidak ada bahan yang sesuai.')
            else
              _inventoryList(filtered),
          ],
        );
      },
    );
  }

  Widget _buildActivityPage() {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
      children: [
        const Text(
          'Aktivitas Gudang',
          style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 18),
        _activityTile(
          icon: Icons.inventory_rounded,
          title: 'Barang Masuk',
          subtitle: 'Catat bahan yang diterima dari pembelian',
          onTap: _openIncomingGoods,
        ),
        _activityTile(
          icon: Icons.kitchen_rounded,
          title: 'Permintaan Dapur',
          subtitle: 'Kirim bahan dari Gudang Utama ke Dapur',
          onTap: _openKitchenTransfer,
        ),
        _activityTile(
          icon: Icons.shopping_cart_checkout_rounded,
          title: 'Pengajuan Pembelian',
          subtitle: 'Ajukan pembelian bahan kepada Owner',
          onTap: _openPurchaseRequests,
        ),
      ],
    );
  }

  Widget _buildProfilePage(UserModel? user) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 26, 20, 28),
      children: [
        const Text(
          'Profil',
          style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 26),
        CircleAvatar(
          radius: 43,
          backgroundColor: _greenLight,
          child: const Icon(Icons.person_rounded, size: 48, color: _green),
        ),
        const SizedBox(height: 12),
        Text(
          user?.name ?? 'Staf Gudang',
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 4),
        Text(
          user?.email ?? '-',
          textAlign: TextAlign.center,
          style: TextStyle(color: Colors.grey.shade600),
        ),
        const SizedBox(height: 7),
        const Center(
          child: Text(
            'Staf Gudang',
            style: TextStyle(color: _green, fontWeight: FontWeight.w700),
          ),
        ),
        const SizedBox(height: 30),
        const Text(
          'Informasi akun',
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 14),
        _profileInfo('Nama', user?.name ?? '-'),
        _profileInfo('Peran', 'Staf Gudang'),
        const SizedBox(height: 20),
        _profileAction(
          icon: Icons.lock_outline_rounded,
          title: 'Ubah Kata Sandi',
          onTap: () {
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => const _ChangeWarehousePasswordPage(),
              ),
            );
          },
        ),
        _profileAction(
          icon: Icons.logout_rounded,
          title: 'Logout',
          color: Colors.red.shade700,
          onTap: _confirmLogout,
        ),
      ],
    );
  }

  Widget _recentMovementCard({int? limit}) {
    return StreamBuilder<List<StockMovementModel>>(
      stream: _movementService.getAllMovements(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _emptyState('Riwayat aktivitas tidak dapat dimuat.');
        }

        if (!snapshot.hasData) {
          return const Padding(
            padding: EdgeInsets.all(20),
            child: Center(child: CircularProgressIndicator()),
          );
        }

        final movements = snapshot.data!
            .where(
              (movement) =>
                  movement.fromLocation == 'Gudang Utama' ||
                  movement.toLocation == 'Gudang Utama' ||
                  (movement.fromLocation == null &&
                      movement.toLocation == null),
            )
            .take(limit ?? snapshot.data!.length)
            .toList();

        if (movements.isEmpty) {
          return _emptyState('Belum ada aktivitas stok.');
        }

        return Container(
          decoration: BoxDecoration(
            color: Colors.white,
            border: Border.all(color: const Color(0xFFE8EBE8)),
            borderRadius: BorderRadius.circular(18),
          ),
          child: Column(
            children: [
              for (int i = 0; i < movements.length; i++) ...[
                _movementTile(movements[i]),
                if (i != movements.length - 1)
                  const Divider(height: 1, indent: 62),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _movementTile(StockMovementModel movement) {
    final isIncoming =
        movement.movementType == 'purchase_in' ||
        (movement.movementType == 'transfer' &&
            movement.toLocation == 'Gudang Utama') ||
        (movement.movementType == 'adjustment' &&
            movement.toLocation == 'Gudang Utama');

    final amountPrefix = isIncoming ? '+' : '-';
    final amountColor = isIncoming
        ? const Color(0xFF2D8A52)
        : const Color(0xFFD33D3D);

    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      leading: Container(
        width: 42,
        height: 42,
        decoration: BoxDecoration(
          color: _greenLight,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(_movementIcon(movement.movementType), color: _green),
      ),
      title: Text(
        movement.itemName,
        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
      ),
      subtitle: Text(
        _formatDateTime(movement.createdAt),
        style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
      ),
      trailing: Text(
        '$amountPrefix${_displayQuantity(movement.quantity, movement.unit)} ${_displayUnit(movement.unit)}',
        style: TextStyle(color: amountColor, fontWeight: FontWeight.w800),
      ),
    );
  }

  Widget _inventoryList(List<InventoryModel> items) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: const Color(0xFFE8EBE8)),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        children: [
          for (int i = 0; i < items.length; i++) ...[
            _inventoryTile(items[i]),
            if (i != items.length - 1) const Divider(height: 1, indent: 65),
          ],
        ],
      ),
    );
  }

  Widget _inventoryTile(InventoryModel item) {
    final status = item.quantity <= 0
        ? 'Habis'
        : item.isLowStock
        ? 'Menipis'
        : 'Aman';

    final color = status == 'Aman'
        ? const Color(0xFF2D8A52)
        : status == 'Menipis'
        ? const Color(0xFFB77916)
        : const Color(0xFFD33D3D);

    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
      leading: Container(
        width: 42,
        height: 42,
        decoration: BoxDecoration(
          color: const Color(0xFFF1F4F1),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(_itemIcon(item.itemName), color: _green),
      ),
      title: Text(
        item.itemName,
        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
      ),
      trailing: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(
            '${_displayQuantity(item.quantity, item.unit)} ${_displayUnit(item.unit)}',
            style: TextStyle(color: color, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 4),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              status,
              style: TextStyle(
                color: color,
                fontSize: 10,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _filterChip(String label, int count, Color color) {
    final selected = _stockFilter == label;

    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () {
          setState(() {
            _stockFilter = selected ? 'Semua' : label;
          });
        },
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 4),
          decoration: BoxDecoration(
            color: selected ? color.withValues(alpha: 0.10) : Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: selected ? color : const Color(0xFFE8EBE8),
            ),
          ),
          child: Column(
            children: [
              Text(
                label,
                style: TextStyle(
                  color: color,
                  fontWeight: FontWeight.w700,
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 2),
              Text('$count', style: TextStyle(color: color, fontSize: 12)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _activityTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Card(
      color: Colors.white,
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: Color(0xFFE8EBE8)),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
        leading: Container(
          width: 46,
          height: 46,
          decoration: BoxDecoration(
            color: _greenLight,
            borderRadius: BorderRadius.circular(13),
          ),
          child: Icon(icon, color: _green),
        ),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(
            subtitle,
            style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
          ),
        ),
        trailing: const Icon(Icons.chevron_right_rounded),
        onTap: onTap,
      ),
    );
  }

  Widget _summaryCard({
    required String title,
    required String value,
    required Color valueColor,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE8EBE8)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
          ),
          const SizedBox(height: 5),
          Text(
            value,
            style: TextStyle(
              color: valueColor,
              fontSize: 25,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }

  Widget _profileInfo(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
          ),
          const SizedBox(height: 4),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w600)),
          const Divider(height: 18),
        ],
      ),
    );
  }

  Widget _profileAction({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
    Color? color,
  }) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(icon, color: color ?? _green),
      title: Text(
        title,
        style: TextStyle(
          color: color ?? const Color(0xFF202522),
          fontWeight: FontWeight.w600,
        ),
      ),
      trailing: const Icon(Icons.chevron_right_rounded),
      onTap: onTap,
    );
  }

  Widget _datePill() {
    final now = DateTime.now();

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: const Color(0xFFF0F2F0),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.calendar_today_rounded, size: 14),
          const SizedBox(width: 6),
          Text(
            '${now.day} ${_monthName(now.month)} ${now.year}',
            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }

  Widget _emptyState(String message) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE8EBE8)),
      ),
      child: Text(
        message,
        textAlign: TextAlign.center,
        style: TextStyle(color: Colors.grey.shade600),
      ),
    );
  }

  Widget _errorState(String message) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Text(message, textAlign: TextAlign.center),
      ),
    );
  }

  Future<void> _openNotifications() async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => NotificationsPage(
          userRole: 'staf gudang',
          onOpenReference: _handleNotificationReference,
        ),
      ),
    );
  }

  void _handleNotificationReference(NotificationModel notification) {
    final refType = notification.referenceType;
    final type = notification.type;
    if (refType == 'kitchen_request' || type.startsWith('kitchen_request_')) {
      _openKitchenTransfer();
      return;
    }
    if (type == 'purchase_request_approved') {
      _openIncomingGoods();
      return;
    }
    if (refType == 'purchase_request' || type.startsWith('purchase_')) {
      _openPurchaseRequests();
      return;
    }
    if (refType == 'stock_alert' ||
        refType == 'inventory' ||
        type == 'stock_alert') {
      _changeTab(1);
    }
  }

  Future<void> _openPurchaseRequests() async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => WarehousePurchaseRequestsPage(
          onNotificationsTap: _openNotifications,
        ),
      ),
    );
  }

  Future<void> _openCreatePurchaseRequest() async {
    final created = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => const WarehouseCreatePurchaseRequestPage(),
      ),
    );

    if (!mounted || created != true) return;

    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => WarehousePurchaseRequestsPage(
          onNotificationsTap: _openNotifications,
        ),
      ),
    );
  }

  Future<void> _openIncomingGoods() async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => WarehouseIncomingGoodsPage(
          onNavigate: _changeTab,
          onNotificationsTap: _openNotifications,
        ),
      ),
    );
  }

  // Fungsi ini sengaja tidak diubah.
  Future<void> _openKitchenTransfer() async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const _WarehouseKitchenTransferPage()),
    );
  }

  Future<void> _openMovementHistory() async {
    await Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => _WarehouseMovementHistoryPage()));
  }

  Future<void> _confirmLogout() async {
    final shouldLogout = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Keluar dari akun?'),
        content: const Text(
          'Anda perlu masuk kembali untuk mengakses akun Gudang.',
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(dialogContext, false);
            },
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red.shade700),
            onPressed: () {
              Navigator.pop(dialogContext, true);
            },
            child: const Text('Logout'),
          ),
        ],
      ),
    );

    if (shouldLogout == true) {
      await AuthService().logout();
    }
  }

  String _greeting() {
    final hour = DateTime.now().hour;
    if (hour < 11) return 'Selamat pagi, Gudang';
    if (hour < 15) return 'Selamat siang, Gudang';
    if (hour < 18) return 'Selamat sore, Gudang';
    return 'Selamat malam, Gudang';
  }

  String _firstName(String name) {
    return name.trim().split(' ').first;
  }

  String _formatQuantity(double value) {
    return value == value.roundToDouble()
        ? value.toInt().toString()
        : value.toStringAsFixed(1);
  }

  String _displayQuantity(double quantity, String unit) {
    final value = (unit == 'gram' || unit == 'ml') ? quantity / 1000 : quantity;

    return _formatQuantity(value);
  }

  String _displayUnit(String unit) {
    if (unit == 'gram') return 'Kg';
    if (unit == 'ml') return 'L';
    return unit;
  }

  String _formatDateTime(DateTime? value) {
    if (value == null) return 'Waktu tidak tersedia';

    return '${value.day} ${_monthName(value.month)}, '
        '${value.hour.toString().padLeft(2, '0')}.'
        '${value.minute.toString().padLeft(2, '0')}';
  }

  String _monthName(int month) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'Mei',
      'Jun',
      'Jul',
      'Agu',
      'Sep',
      'Okt',
      'Nov',
      'Des',
    ];

    return months[month - 1];
  }

  IconData _movementIcon(String type) {
    return switch (type) {
      'purchase_in' => Icons.inventory_rounded,
      'transfer' => Icons.swap_horiz_rounded,
      'waste' => Icons.delete_outline_rounded,
      'adjustment' => Icons.tune_rounded,
      'order_deduction' => Icons.receipt_long_rounded,
      _ => Icons.history_rounded,
    };
  }

  IconData _itemIcon(String name) {
    final value = name.toLowerCase();

    if (value.contains('susu') || value.contains('milk')) {
      return Icons.local_drink_outlined;
    }
    if (value.contains('sirup') || value.contains('syrup')) {
      return Icons.water_drop_outlined;
    }
    if (value.contains('es batu') || value.contains('ice')) {
      return Icons.ac_unit_rounded;
    }
    if (value.contains('kopi') || value.contains('coffee')) {
      return Icons.coffee_outlined;
    }

    return Icons.inventory_2_outlined;
  }
}

// ======================================================
// RIWAYAT MUTASI STOK
// ======================================================

class _WarehouseMovementHistoryPage extends StatelessWidget {
  _WarehouseMovementHistoryPage();

  static const Color _green = Color(0xFF245B49);

  final StockMovementService _movementService = StockMovementService();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFAFBFA),
      appBar: AppBar(
        title: const Text(
          'Riwayat Aktivitas',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF202522),
        elevation: 0,
      ),
      body: StreamBuilder<List<StockMovementModel>>(
        stream: _movementService.getAllMovements(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(child: Text('Riwayat aktivitas gagal dimuat.'));
          }

          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final movements = snapshot.data!
              .where(
                (movement) =>
                    movement.fromLocation == 'Gudang Utama' ||
                    movement.toLocation == 'Gudang Utama' ||
                    (movement.fromLocation == null &&
                        movement.toLocation == null),
              )
              .toList();

          if (movements.isEmpty) {
            return const Center(child: Text('Belum ada aktivitas stok.'));
          }

          return ListView.separated(
            padding: const EdgeInsets.all(18),
            itemCount: movements.length,
            separatorBuilder: (_, __) => const SizedBox(height: 8),
            itemBuilder: (context, index) {
              final movement = movements[index];

              final isIncoming =
                  movement.movementType == 'purchase_in' ||
                  (movement.movementType == 'transfer' &&
                      movement.toLocation == 'Gudang Utama') ||
                  (movement.movementType == 'adjustment' &&
                      movement.toLocation == 'Gudang Utama');

              final prefix = isIncoming ? '+' : '-';

              final amountColor = isIncoming
                  ? const Color(0xFF2D8A52)
                  : const Color(0xFFD33D3D);

              return Card(
                color: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                  side: const BorderSide(color: Color(0xFFE8EBE8)),
                ),
                child: ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 5,
                  ),
                  leading: Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: const Color(0xFFEAF4EE),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      _movementIcon(movement.movementType),
                      color: _green,
                    ),
                  ),
                  title: Text(
                    movement.itemName,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    '${_movementLabel(movement.movementType)} • '
                    '${_dateText(movement.createdAt)}',
                    style: TextStyle(color: Colors.grey.shade600, fontSize: 11),
                  ),
                  trailing: Text(
                    '$prefix'
                    '${_displayQuantity(movement.quantity, movement.unit)} '
                    '${_displayUnit(movement.unit)}',
                    style: TextStyle(
                      color: amountColor,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }

  static IconData _movementIcon(String type) {
    return switch (type) {
      'purchase_in' => Icons.inventory_rounded,
      'transfer' => Icons.swap_horiz_rounded,
      'waste' => Icons.delete_outline_rounded,
      'adjustment' => Icons.tune_rounded,
      'order_deduction' => Icons.receipt_long_rounded,
      _ => Icons.history_rounded,
    };
  }

  static String _movementLabel(String type) {
    return switch (type) {
      'purchase_in' => 'Barang masuk',
      'transfer' => 'Transfer stok',
      'waste' => 'Barang terbuang',
      'adjustment' => 'Penyesuaian stok',
      'order_deduction' => 'Penggunaan pesanan',
      _ => 'Mutasi stok',
    };
  }

  static String _formatQuantity(double quantity) {
    return quantity == quantity.roundToDouble()
        ? quantity.toInt().toString()
        : quantity.toStringAsFixed(1);
  }

  static String _displayQuantity(double quantity, String unit) {
    final value = (unit == 'gram' || unit == 'ml') ? quantity / 1000 : quantity;

    return _formatQuantity(value);
  }

  static String _displayUnit(String unit) {
    if (unit == 'gram') return 'Kg';
    if (unit == 'ml') return 'L';
    return unit;
  }

  static String _dateText(DateTime? value) {
    if (value == null) return 'Waktu tidak tersedia';

    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'Mei',
      'Jun',
      'Jul',
      'Agu',
      'Sep',
      'Okt',
      'Nov',
      'Des',
    ];

    return '${value.day} ${months[value.month - 1]} ${value.year}, '
        '${value.hour.toString().padLeft(2, '0')}.'
        '${value.minute.toString().padLeft(2, '0')}';
  }
}

// ======================================================
// PERMINTAAN DAPUR
// KODE INI SENGAJA TIDAK DIUBAH.
// ======================================================

class _WarehouseKitchenTransferPage extends StatefulWidget {
  const _WarehouseKitchenTransferPage();

  @override
  State<_WarehouseKitchenTransferPage> createState() =>
      _WarehouseKitchenTransferPageState();
}

class _WarehouseKitchenTransferPageState
    extends State<_WarehouseKitchenTransferPage> {
  static const Color _green = Color(0xFF245B49);
  static const Color _background = Color(0xFFFAFBFA);

  final TextEditingController _searchController = TextEditingController();

  String _searchQuery = '';
  String _selectedFilter = 'Semua';

  final List<String> _filters = const ['Semua', 'Baru', 'Diproses', 'Selesai'];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _background,
      appBar: AppBar(
        title: const Text(
          'Permintaan Dapur',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF202522),
        elevation: 0,
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('kitchen_requests')
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'Data permintaan Dapur gagal dimuat. '
                  'Periksa koneksi atau izin Firestore.',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }

          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final documents = snapshot.data!.docs.toList();

          documents.sort((a, b) {
            final dateA = _kitchenRequestDate(a.data()['createdAt']);
            final dateB = _kitchenRequestDate(b.data()['createdAt']);

            if (dateA == null && dateB == null) return 0;
            if (dateA == null) return 1;
            if (dateB == null) return -1;

            return dateB.compareTo(dateA);
          });

          final filteredRequests = documents.where((document) {
            final data = document.data();

            final status = _kitchenRequestStatus(data['status']);

            final itemName = (data['itemName'] ?? '').toString().toLowerCase();

            final requester =
                (data['requestedByName'] ??
                        data['requesterName'] ??
                        'Staf Dapur')
                    .toString()
                    .toLowerCase();

            final search = _searchQuery.trim().toLowerCase();

            final matchesFilter =
                _selectedFilter == 'Semua' ||
                status == _selectedFilter.toLowerCase();

            final matchesSearch =
                search.isEmpty ||
                itemName.contains(search) ||
                requester.contains(search);

            return matchesFilter && matchesSearch;
          }).toList();

          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
            children: [
              TextField(
                controller: _searchController,
                onChanged: (value) {
                  setState(() => _searchQuery = value);
                },
                decoration: InputDecoration(
                  hintText: 'Cari nama bahan...',
                  prefixIcon: const Icon(Icons.search),
                  filled: true,
                  fillColor: Colors.white,
                  contentPadding: const EdgeInsets.symmetric(vertical: 14),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: Color(0xFFE8EBE8)),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: Color(0xFFE8EBE8)),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: _filters.map((filter) {
                    final selected = _selectedFilter == filter;

                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(filter),
                        selected: selected,
                        onSelected: (_) {
                          setState(() {
                            _selectedFilter = filter;
                          });
                        },
                        selectedColor: _green,
                        backgroundColor: Colors.white,
                        side: BorderSide(
                          color: selected ? _green : const Color(0xFFE8EBE8),
                        ),
                        labelStyle: TextStyle(
                          color: selected ? Colors.white : Colors.grey.shade700,
                          fontWeight: FontWeight.w600,
                          fontSize: 12,
                        ),
                        showCheckmark: false,
                      ),
                    );
                  }).toList(),
                ),
              ),
              const SizedBox(height: 20),
              if (documents.isEmpty)
                _emptyRequestState(
                  icon: Icons.inbox_outlined,
                  message:
                      'Belum ada permintaan dari Dapur.\n'
                      'Permintaan akan muncul di sini setelah Staf Dapur mengirimkan permintaan bahan.',
                )
              else if (filteredRequests.isEmpty)
                _emptyRequestState(
                  icon: Icons.search_off_rounded,
                  message: 'Tidak ada permintaan yang sesuai dengan pencarian atau filter.',
                )
              else
                ...filteredRequests.map((document) {
                  final data = document.data();

                  final itemName =
                      (data['itemName'] ?? 'Nama bahan tidak tersedia')
                          .toString();

                  final quantity = _kitchenNumber(
                    data['quantityRequested'] ??
                        data['requestedQuantity'] ??
                        data['quantity'],
                  );

                  final unit = (data['unit'] ?? '').toString();

                  final requester =
                      (data['requestedByName'] ??
                              data['requesterName'] ??
                              'Staf Dapur')
                          .toString();

                  final status = _kitchenRequestStatus(data['status']);

                  final date = _kitchenRequestDate(data['createdAt']);

                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _requestCard(
                      itemName: itemName,
                      quantity: quantity,
                      unit: unit,
                      requester: requester,
                      status: status,
                      date: date,
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => _WarehouseKitchenRequestDetailPage(
                              requestId: document.id,
                            ),
                          ),
                        );
                      },
                    ),
                  );
                }),
            ],
          );
        },
      ),
    );
  }

  Widget _requestCard({
    required String itemName,
    required double quantity,
    required String unit,
    required String requester,
    required String status,
    required DateTime? date,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFE8EBE8)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      itemName,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  _kitchenStatusPill(status),
                ],
              ),
              const SizedBox(height: 11),
              Text(
                'Jumlah: ${_kitchenDisplayQuantity(quantity, unit)} '
                '${_kitchenDisplayUnit(unit)}',
                style: const TextStyle(
                  color: Color(0xFF424A45),
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Peminta: $requester',
                style: TextStyle(color: Colors.grey.shade700, fontSize: 12),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Icon(
                    Icons.access_time_rounded,
                    size: 14,
                    color: Colors.grey.shade600,
                  ),
                  const SizedBox(width: 5),
                  Expanded(
                    child: Text(
                      _kitchenDateText(date),
                      style: TextStyle(
                        color: Colors.grey.shade600,
                        fontSize: 11,
                      ),
                    ),
                  ),
                  const Icon(Icons.chevron_right_rounded, color: _green),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _emptyRequestState({required IconData icon, required String message}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 30),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE8EBE8)),
      ),
      child: Column(
        children: [
          Icon(icon, size: 42, color: Colors.grey.shade400),
          const SizedBox(height: 12),
          Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.grey.shade600,
              height: 1.5,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }
}

// ======================================================
// DETAIL PERMINTAAN DAPUR
// ======================================================

class _WarehouseKitchenRequestDetailPage extends StatefulWidget {
  const _WarehouseKitchenRequestDetailPage({required this.requestId});

  final String requestId;

  @override
  State<_WarehouseKitchenRequestDetailPage> createState() =>
      _WarehouseKitchenRequestDetailPageState();
}

class _WarehouseKitchenRequestDetailPageState
    extends State<_WarehouseKitchenRequestDetailPage> {
  static const Color _green = Color(0xFF245B49);

  final KitchenRequestService _kitchenRequestService = KitchenRequestService();
  late final Stream<DocumentSnapshot<Map<String, dynamic>>> _requestStream;
  late final Stream<List<InventoryModel>> _warehouseStockStream;
  bool _isProcessing = false;

  @override
  void initState() {
    super.initState();
    _requestStream = FirebaseFirestore.instance
        .collection('kitchen_requests')
        .doc(widget.requestId)
        .snapshots();
    _warehouseStockStream =
        InventoryService().getInventoryByLocation('Gudang Utama');
  }

  Future<void> _sendRequest({
    required String itemName,
    required double quantity,
    required String unit,
  }) async {
    if (_isProcessing) return;

    String notes = '';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Kirim Bahan ke Dapur?'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Kirim ${_kitchenDisplayQuantity(quantity, unit)} ${_kitchenDisplayUnit(unit)} $itemName ke Dapur. Stok Gudang Utama akan berkurang.',
            ),
            const SizedBox(height: 12),
            TextField(
              maxLines: 2,
              onChanged: (value) => notes = value,
              decoration: const InputDecoration(
                labelText: 'Catatan pengiriman (opsional)',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: _green),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Kirim Sekarang'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    setState(() => _isProcessing = true);
    try {
      await _kitchenRequestService.sendKitchenRequest(
        requestId: widget.requestId,
        processNotes: notes.trim(),
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Bahan berhasil dikirim ke Dapur.'),
          backgroundColor: _green,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('Exception: ', '')),
          backgroundColor: Colors.red.shade700,
        ),
      );
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  Future<void> _rejectRequest({required String itemName}) async {
    if (_isProcessing) return;

    String reason = '';
    String? errorText;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Tolak Permintaan Dapur?'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Permintaan bahan: $itemName'),
              const SizedBox(height: 12),
              TextField(
                maxLines: 2,
                onChanged: (value) {
                  reason = value;
                  if (errorText != null) {
                    setDialogState(() => errorText = null);
                  }
                },
                decoration: InputDecoration(
                  labelText: 'Alasan penolakan (wajib)',
                  errorText: errorText,
                  border: const OutlineInputBorder(),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Batal'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: Colors.red.shade700),
              onPressed: () {
                if (reason.trim().isEmpty) {
                  setDialogState(() {
                    errorText = 'Alasan penolakan wajib diisi.';
                  });
                  return;
                }
                Navigator.pop(dialogContext, true);
              },
              child: const Text('Tolak'),
            ),
          ],
        ),
      ),
    );

    if (confirmed != true || !mounted) return;

    setState(() => _isProcessing = true);
    try {
      await _kitchenRequestService.rejectKitchenRequest(
        requestId: widget.requestId,
        processNotes: reason.trim(),
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Permintaan dapur ditolak.'),
          backgroundColor: _green,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('Exception: ', '')),
          backgroundColor: Colors.red.shade700,
        ),
      );
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFAFBFA),
      appBar: AppBar(
        title: const Text(
          'Permintaan Barang',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF202522),
        elevation: 0,
      ),
      body: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: _requestStream,
        builder: (context, requestSnapshot) {
          if (requestSnapshot.hasError) {
            return const Center(child: Text('Detail permintaan gagal dimuat.'));
          }

          if (!requestSnapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          if (!requestSnapshot.data!.exists) {
            return const Center(child: Text('Permintaan tidak ditemukan.'));
          }

          final data = requestSnapshot.data!.data()!;

          final itemId = (data['itemId'] ?? '').toString();

          final itemName = (data['itemName'] ?? 'Nama bahan tidak tersedia')
              .toString();

          final unit = (data['unit'] ?? '').toString();

          final requestedQuantity = _kitchenNumber(
            data['quantityRequested'] ??
                data['requestedQuantity'] ??
                data['quantity'],
          );

          final alreadySent = _kitchenNumber(data['quantitySent']);

          final requester =
              (data['requestedByName'] ?? data['requesterName'] ?? 'Staf Dapur')
                  .toString();

          final status = _kitchenRequestStatus(data['status']);

          final date = _kitchenRequestDate(data['createdAt']);

          final notes = (data['notes'] ?? '').toString();

          final remainingQuantity = (requestedQuantity - alreadySent)
              .clamp(0.0, double.infinity)
              .toDouble();

          return StreamBuilder<List<InventoryModel>>(
            stream: _warehouseStockStream,
            builder: (context, stockSnapshot) {
              if (stockSnapshot.hasError) {
                return const Center(
                  child: Text('Data stok Gudang Utama gagal dimuat.'),
                );
              }

              if (!stockSnapshot.hasData) {
                return const Center(child: CircularProgressIndicator());
              }

              InventoryModel? stockItem;

              for (final item in stockSnapshot.data!) {
                if (item.itemId == itemId) {
                  stockItem = item;
                  break;
                }
              }

              final currentStock = stockItem?.quantity ?? 0;

              return ListView(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
                children: [
                  Container(
                    padding: const EdgeInsets.all(17),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: const Color(0xFFE8EBE8)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                itemName,
                                style: const TextStyle(
                                  fontSize: 19,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                            _kitchenStatusPill(status),
                          ],
                        ),
                        const SizedBox(height: 20),
                        _detailInfoRow(
                          'Jumlah Diminta',
                          '${_kitchenDisplayQuantity(requestedQuantity, unit)} '
                              '${_kitchenDisplayUnit(unit)}',
                        ),
                        _detailInfoRow('Peminta', requester),
                        _detailInfoRow(
                          'Tanggal Permintaan',
                          _kitchenDateText(date),
                        ),
                        if (alreadySent > 0)
                          _detailInfoRow(
                            'Sudah Dikirim',
                            '${_kitchenDisplayQuantity(alreadySent, unit)} '
                                '${_kitchenDisplayUnit(unit)}',
                          ),
                        if (notes.trim().isNotEmpty)
                          _detailInfoRow('Catatan Dapur', notes),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  _stockInfoCard(
                    title: 'Stok Saat Ini',
                    quantity: currentStock,
                    unit: unit,
                  ),
                  const SizedBox(height: 12),
                  _stockInfoCard(
                    title: 'Sisa Permintaan',
                    quantity: remainingQuantity,
                    unit: unit,
                  ),
                  if (stockItem == null) ...[
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(13),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFF3F0),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        'Data bahan ini belum ditemukan di stok Gudang Utama.',
                        style: TextStyle(
                          color: Colors.red.shade700,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 18),
                  if ((data['processNotes'] ?? '').toString().trim().isNotEmpty) ...[
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(13),
                        border: Border.all(color: const Color(0xFFE8EBE8)),
                      ),
                      child: _detailInfoRow(
                        'Catatan Gudang',
                        data['processNotes'].toString(),
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                  if (status == 'baru')
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: _isProcessing
                                ? null
                                : () => _rejectRequest(itemName: itemName),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: Colors.red.shade700,
                              side: BorderSide(color: Colors.red.shade300),
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            child: const Text(
                              'Tolak',
                              style: TextStyle(fontWeight: FontWeight.w700),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          flex: 2,
                          child: ElevatedButton(
                            onPressed: _isProcessing
                                ? null
                                : () => _sendRequest(
                                      itemName: itemName,
                                      quantity: requestedQuantity,
                                      unit: unit,
                                    ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: _green,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            child: _isProcessing
                                ? const SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : const Text(
                                    'Kirim ke Dapur',
                                    style: TextStyle(fontWeight: FontWeight.w700),
                                  ),
                          ),
                        ),
                      ],
                    )
                  else
                    Container(
                      padding: const EdgeInsets.all(15),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEAF4EE),
                        borderRadius: BorderRadius.circular(13),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(Icons.info_outline_rounded, color: _green),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              status == 'dikirim'
                                  ? 'Bahan sudah dikirim ke Dapur dan menunggu konfirmasi penerimaan.'
                                  : status == 'diterima' || status == 'selesai'
                                      ? 'Bahan telah diterima dan dikonfirmasi oleh Staf Dapur.'
                                      : status == 'ditolak'
                                          ? 'Permintaan bahan ini telah ditolak.'
                                          : status == 'dibatalkan'
                                              ? 'Permintaan bahan ini dibatalkan oleh Dapur.'
                                              : 'Status permintaan: $status.',
                              style: const TextStyle(fontSize: 12, height: 1.5),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              );
            },
          );
        },
      ),
    );
  }

  Widget _detailInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 13),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 135,
            child: Text(
              label,
              style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
            ),
          ),
          const Text(':', style: TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }

  Widget _stockInfoCard({
    required String title,
    required double quantity,
    required String unit,
  }) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: const Color(0xFFE8EBE8)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
            ),
          ),
          Text(
            '${_kitchenDisplayQuantity(quantity, unit)} '
            '${_kitchenDisplayUnit(unit)}',
            style: const TextStyle(
              color: _green,
              fontWeight: FontWeight.w800,
              fontSize: 15,
            ),
          ),
        ],
      ),
    );
  }
}

// ======================================================
// HELPER PERMINTAAN DAPUR
// ======================================================

String _kitchenRequestStatus(dynamic value) {
  final status = (value ?? 'baru').toString().trim().toLowerCase();

  if (['baru', 'new', 'pending', 'menunggu'].contains(status)) {
    return 'baru';
  }

  if (['dikirim', 'sent'].contains(status)) {
    return 'dikirim';
  }

  if (['diproses', 'processing', 'in_progress'].contains(status)) {
    return 'diproses';
  }

  if (['diterima', 'received'].contains(status)) {
    return 'diterima';
  }

  if (['selesai', 'completed', 'done'].contains(status)) {
    return 'selesai';
  }

  if (['ditolak', 'rejected', 'declined'].contains(status)) {
    return 'ditolak';
  }

  if (['dibatalkan', 'cancelled', 'canceled'].contains(status)) {
    return 'dibatalkan';
  }

  return status;
}

double _kitchenNumber(dynamic value) {
  if (value is num) {
    return value.toDouble();
  }

  return double.tryParse(value?.toString() ?? '') ?? 0;
}

DateTime? _kitchenRequestDate(dynamic value) {
  if (value is Timestamp) {
    return value.toDate();
  }

  if (value is DateTime) {
    return value;
  }

  if (value is String) {
    return DateTime.tryParse(value);
  }

  return null;
}

String _kitchenFormatNumber(double value) {
  if (value == value.roundToDouble()) {
    return value.toInt().toString();
  }

  return value
      .toStringAsFixed(2)
      .replaceAll(RegExp(r'0+$'), '')
      .replaceAll(RegExp(r'\.$'), '');
}

String _kitchenDisplayQuantity(double quantity, String unit) {
  final value = (unit == 'gram' || unit == 'ml') ? quantity / 1000 : quantity;

  return _kitchenFormatNumber(value);
}

String _kitchenDisplayUnit(String unit) {
  if (unit == 'gram') return 'Kg';
  if (unit == 'ml') return 'L';
  return unit;
}

String _kitchenDateText(DateTime? value) {
  if (value == null) {
    return 'Waktu tidak tersedia';
  }

  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];

  return '${value.day} ${months[value.month - 1]} ${value.year}, '
      '${value.hour.toString().padLeft(2, '0')}.'
      '${value.minute.toString().padLeft(2, '0')}';
}

Widget _kitchenStatusPill(String status) {
  final label = switch (status) {
    'baru' => 'Baru',
    'dikirim' => 'Dikirim',
    'diproses' => 'Diproses',
    'diterima' => 'Diterima',
    'selesai' => 'Selesai',
    'ditolak' => 'Ditolak',
    'dibatalkan' => 'Dibatalkan',
    _ => status,
  };

  final color = switch (status) {
    'baru' => const Color(0xFFB7791F),
    'dikirim' => const Color(0xFF2563A6),
    'diproses' => const Color(0xFF2563A6),
    'diterima' => const Color(0xFF245B49),
    'selesai' => const Color(0xFF245B49),
    'ditolak' => const Color(0xFFB42318),
    'dibatalkan' => const Color(0xFFB42318),
    _ => Colors.grey,
  };

  return Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.10),
      borderRadius: BorderRadius.circular(20),
    ),
    child: Text(
      label,
      style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.w700),
    ),
  );
}

// ======================================================
// NOTIFIKASI
// ======================================================

class _WarehouseNotificationsPage extends StatefulWidget {
  const _WarehouseNotificationsPage();

  @override
  State<_WarehouseNotificationsPage> createState() =>
      _WarehouseNotificationsPageState();
}

class _WarehouseNotificationsPageState
    extends State<_WarehouseNotificationsPage> {
  static const Color _green = Color(0xFF245B49);
  static const Color _orange = Color(0xFFB77916);
  static const Color _red = Color(0xFFD33D3D);

  final InventoryService _inventoryService = InventoryService();

  String _searchQuery = '';
  String _selectedFilter = 'Semua';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFAFBFA),
      appBar: AppBar(
        title: const Text(
          'Notifikasi',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF202522),
        elevation: 0,
      ),
      body: StreamBuilder<List<InventoryModel>>(
        stream: _inventoryService.getInventoryByLocation('Gudang Utama'),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'Notifikasi gagal dimuat. Periksa koneksi dan izin Firestore.',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }

          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final allItems = snapshot.data!;
          final query = _searchQuery.trim().toLowerCase();

          final lowStockItems =
              allItems
                  .where((item) => item.quantity > 0 && item.isLowStock)
                  .where((item) => item.itemName.toLowerCase().contains(query))
                  .toList()
                ..sort((a, b) => a.itemName.compareTo(b.itemName));

          final emptyStockItems =
              allItems
                  .where((item) => item.quantity <= 0)
                  .where((item) => item.itemName.toLowerCase().contains(query))
                  .toList()
                ..sort((a, b) => a.itemName.compareTo(b.itemName));

          final showLowStock = _selectedFilter != 'Habis';
          final showEmptyStock = _selectedFilter != 'Stok Menipis';
          final hasResults =
              (showLowStock && lowStockItems.isNotEmpty) ||
              (showEmptyStock && emptyStockItems.isNotEmpty);

          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
            children: [
              TextField(
                onChanged: (value) {
                  setState(() => _searchQuery = value);
                },
                decoration: InputDecoration(
                  hintText: 'Cari nama bahan...',
                  prefixIcon: const Icon(Icons.search),
                  filled: true,
                  fillColor: const Color(0xFFF1F3F1),
                  contentPadding: const EdgeInsets.symmetric(vertical: 14),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _filterChip('Semua'),
                    const SizedBox(width: 8),
                    _filterChip('Stok Menipis'),
                    const SizedBox(width: 8),
                    _filterChip('Habis'),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              if (showLowStock && lowStockItems.isNotEmpty) ...[
                _notificationSection(
                  title: 'Stok Menipis',
                  countLabel: 'Bahan',
                  items: lowStockItems,
                  isEmptyStock: false,
                  onSeeAll: () {
                    setState(() => _selectedFilter = 'Stok Menipis');
                  },
                ),
              ],
              if (showEmptyStock && emptyStockItems.isNotEmpty) ...[
                if (showLowStock && lowStockItems.isNotEmpty)
                  const SizedBox(height: 24),
                _notificationSection(
                  title: 'Stok Habis',
                  countLabel: 'Bahan',
                  items: emptyStockItems,
                  isEmptyStock: true,
                  onSeeAll: () {
                    setState(() => _selectedFilter = 'Habis');
                  },
                ),
              ],
              if (!hasResults)
                Padding(
                  padding: const EdgeInsets.only(top: 50),
                  child: Column(
                    children: [
                      Icon(
                        Icons.notifications_none_rounded,
                        size: 48,
                        color: Colors.grey.shade400,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        query.isEmpty
                            ? 'Tidak ada notifikasi stok.'
                            : 'Bahan yang dicari tidak ditemukan.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.grey.shade600,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _filterChip(String label) {
    final selected = _selectedFilter == label;

    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) {
        setState(() => _selectedFilter = label);
      },
      selectedColor: _green,
      backgroundColor: Colors.white,
      side: BorderSide(color: selected ? _green : const Color(0xFFE8EBE8)),
      labelStyle: TextStyle(
        color: selected ? Colors.white : Colors.grey.shade700,
        fontWeight: FontWeight.w600,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
    );
  }

  Widget _notificationSection({
    required String title,
    required String countLabel,
    required List<InventoryModel> items,
    required bool isEmptyStock,
    required VoidCallback onSeeAll,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                title,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: const Color(0xFFF1F3F1),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                '${items.length} $countLabel',
                style: TextStyle(
                  color: Colors.grey.shade700,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(width: 8),
            TextButton(
              onPressed: onSeeAll,
              child: const Text(
                'Lihat Semua',
                style: TextStyle(color: _green, fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFE8EBE8)),
          ),
          child: Column(
            children: [
              for (int i = 0; i < items.length; i++) ...[
                _notificationItem(items[i], isEmptyStock: isEmptyStock),
                if (i != items.length - 1) const Divider(height: 1),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _notificationItem(InventoryModel item, {required bool isEmptyStock}) {
    final statusColor = isEmptyStock ? _red : _orange;
    final status = isEmptyStock ? 'Habis' : 'Menipis';

    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
      leading: Container(
        width: 42,
        height: 42,
        decoration: BoxDecoration(
          color: statusColor.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(_itemIcon(item.itemName), color: statusColor),
      ),
      title: Row(
        children: [
          Expanded(
            child: Text(
              item.itemName,
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
            decoration: BoxDecoration(
              color: statusColor.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              status,
              style: TextStyle(
                color: statusColor,
                fontSize: 10,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
      trailing: Text(
        '${_displayQuantity(item.quantity, item.unit)} ${_displayUnit(item.unit)}',
        style: TextStyle(
          color: statusColor,
          fontWeight: FontWeight.w800,
          fontSize: 14,
        ),
      ),
    );
  }

  IconData _itemIcon(String name) {
    final value = name.toLowerCase();

    if (value.contains('susu') || value.contains('milk')) {
      return Icons.local_drink_outlined;
    }
    if (value.contains('sirup') || value.contains('syrup')) {
      return Icons.water_drop_outlined;
    }
    if (value.contains('es batu') || value.contains('ice')) {
      return Icons.ac_unit_rounded;
    }
    if (value.contains('kopi') || value.contains('coffee')) {
      return Icons.coffee_outlined;
    }
    if (value.contains('bubuk') || value.contains('matcha')) {
      return Icons.spa_outlined;
    }

    return Icons.inventory_2_outlined;
  }

  String _displayQuantity(double quantity, String unit) {
    final value = (unit == 'gram' || unit == 'ml') ? quantity / 1000 : quantity;

    return value == value.roundToDouble()
        ? value.toInt().toString()
        : value.toStringAsFixed(1);
  }

  String _displayUnit(String unit) {
    if (unit == 'gram') return 'Kg';
    if (unit == 'ml') return 'L';
    return unit;
  }
}

// ======================================================
// UBAH KATA SANDI
// ======================================================

class _ChangeWarehousePasswordPage extends StatefulWidget {
  const _ChangeWarehousePasswordPage();

  @override
  State<_ChangeWarehousePasswordPage> createState() =>
      _ChangeWarehousePasswordPageState();
}

class _ChangeWarehousePasswordPageState
    extends State<_ChangeWarehousePasswordPage> {
  final _oldPassword = TextEditingController();
  final _newPassword = TextEditingController();
  final _confirmPassword = TextEditingController();

  bool _loading = false;
  bool _obscureOld = true;
  bool _obscureNew = true;
  bool _obscureConfirm = true;

  @override
  void dispose() {
    _oldPassword.dispose();
    _newPassword.dispose();
    _confirmPassword.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFAFBFA),
      appBar: AppBar(
        title: const Text(
          'Ubah Kata Sandi',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF202522),
        elevation: 0,
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            'Gunakan kata sandi yang kuat agar akun Staf Gudang tetap aman.',
            style: TextStyle(color: Colors.grey.shade700),
          ),
          const SizedBox(height: 24),
          _passwordField('Kata Sandi Lama', _oldPassword, _obscureOld, () {
            setState(() => _obscureOld = !_obscureOld);
          }),
          const SizedBox(height: 16),
          _passwordField('Kata Sandi Baru', _newPassword, _obscureNew, () {
            setState(() => _obscureNew = !_obscureNew);
          }),
          const SizedBox(height: 16),
          _passwordField(
            'Konfirmasi Kata Sandi Baru',
            _confirmPassword,
            _obscureConfirm,
            () {
              setState(() => _obscureConfirm = !_obscureConfirm);
            },
          ),
          const SizedBox(height: 24),
          const Text(
            'SYARAT KATA SANDI',
            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12),
          ),
          const SizedBox(height: 10),
          _requirement('Minimal 8 karakter'),
          _requirement('Sama dengan konfirmasi'),
          _requirement('Mengandung huruf dan angka'),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _loading ? null : _changePassword,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF245B49),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 15),
              ),
              child: _loading
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Text('Simpan Kata Sandi'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _passwordField(
    String label,
    TextEditingController controller,
    bool obscure,
    VoidCallback toggle,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        TextField(
          controller: controller,
          obscureText: obscure,
          decoration: InputDecoration(
            hintText: 'Masukkan $label',
            suffixIcon: IconButton(
              onPressed: toggle,
              icon: Icon(
                obscure
                    ? Icons.visibility_off_outlined
                    : Icons.visibility_outlined,
              ),
            ),
            filled: true,
            fillColor: Colors.white,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          ),
        ),
      ],
    );
  }

  Widget _requirement(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 7),
      child: Row(
        children: [
          const Icon(
            Icons.check_circle_outline,
            size: 17,
            color: Color(0xFF245B49),
          ),
          const SizedBox(width: 8),
          Text(text),
        ],
      ),
    );
  }

  Future<void> _changePassword() async {
    final oldValue = _oldPassword.text;
    final newValue = _newPassword.text;
    final confirmValue = _confirmPassword.text;

    if (oldValue.isEmpty || newValue.isEmpty || confirmValue.isEmpty) {
      _showMessage('Semua kolom kata sandi wajib diisi.');
      return;
    }

    if (newValue.length < 8 ||
        !RegExp(r'[A-Za-z]').hasMatch(newValue) ||
        !RegExp(r'\d').hasMatch(newValue)) {
      _showMessage(
        'Kata sandi baru harus minimal 8 karakter '
        'dan mengandung huruf serta angka.',
      );
      return;
    }

    if (newValue != confirmValue) {
      _showMessage('Konfirmasi kata sandi tidak sama.');
      return;
    }

    final user = FirebaseAuth.instance.currentUser;

    if (user == null || user.email == null) {
      _showMessage('Sesi login tidak ditemukan. Silakan login kembali.');
      return;
    }

    setState(() => _loading = true);

    try {
      final credential = EmailAuthProvider.credential(
        email: user.email!,
        password: oldValue,
      );

      await user.reauthenticateWithCredential(credential);
      await user.updatePassword(newValue);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Kata sandi berhasil diperbarui.')),
      );

      Navigator.pop(context);
    } on FirebaseAuthException catch (error) {
      final message =
          error.code == 'wrong-password' || error.code == 'invalid-credential'
          ? 'Kata sandi lama tidak sesuai.'
          : error.message ?? 'Gagal memperbarui kata sandi.';

      _showMessage(message);
    } catch (error) {
      _showMessage('Gagal memperbarui kata sandi: $error');
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }
}
