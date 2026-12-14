import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../models/inventory_model.dart';
import '../../models/stock_movement_model.dart';
import '../../models/stock_alert_model.dart';
import '../../models/user_model.dart';
import '../../services/auth_service.dart';
import '../../services/inventory_service.dart';
import '../../services/stock_movement_service.dart';
import '../../services/stock_alert_service.dart';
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
  final StockAlertService _alertService = StockAlertService();

  int _selectedIndex = 0;
  String _searchQuery = '';
  String _stockFilter = 'Aman';
  late final Future<UserModel?> _profileFuture;

  @override
  void initState() {
    super.initState();
    _profileFuture = AuthService().getCurrentUserProfile();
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
          const Icon(Icons.inventory_2_rounded, color: _green, size: 25),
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
        IconButton(
          tooltip: 'Notifikasi',
          onPressed: _openNotifications,
          icon: const Icon(Icons.notifications_none_rounded),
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
        final lowStock = inventory.where((item) => item.quantity > 0 && item.isLowStock).length;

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
                  onPressed: () => _changeTab(2),
                  child: const Text('Lihat Semua', style: TextStyle(color: _green)),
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
        if (snapshot.hasError) return _errorState('Gagal memuat daftar stok.');
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final allItems = snapshot.data!;
        final safeCount = allItems.where((item) => item.quantity > item.minimumStock).length;
        final lowCount = allItems.where((item) => item.quantity > 0 && item.isLowStock).length;
        final emptyCount = allItems.where((item) => item.quantity <= 0).length;
        final filtered = allItems.where((item) {
          final matchesSearch = item.itemName.toLowerCase().contains(_searchQuery.toLowerCase());
          final matchesFilter = switch (_stockFilter) {
            'Aman' => item.quantity > item.minimumStock,
            'Menipis' => item.quantity > 0 && item.isLowStock,
            'Habis' => item.quantity <= 0,
            _ => true,
          };
          return matchesSearch && matchesFilter;
        }).toList()
          ..sort((a, b) => a.itemName.compareTo(b.itemName));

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
              onChanged: (value) => setState(() => _searchQuery = value),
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
                onPressed: _openPurchaseRequests,
                icon: const Icon(Icons.add),
                label: const Text('Ajukan Permintaan'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: _green,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 15),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
                ),
              ),
            ),
            const Padding(
              padding: EdgeInsets.only(top: 7, bottom: 14),
              child: Text(
                '*Mengajukan permintaan pembelian kepada Owner',
                style: TextStyle(color: Colors.redAccent, fontSize: 11, fontStyle: FontStyle.italic),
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
        const Text('Aktivitas Gudang', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
        const SizedBox(height: 6),
        Text('Pilih aktivitas yang ingin kamu lakukan.', style: TextStyle(color: Colors.grey.shade600)),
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
          subtitle: 'Lihat dan proses permintaan bahan dari dapur',
          onTap: () => _showUnavailableFeature(
            'Permintaan Dapur',
            'Backend project saat ini belum memiliki collection dan Cloud Function untuk alur permintaan dari Staf Dapur. Fitur ini perlu disepakati dan ditambahkan bersama tim backend.',
          ),
        ),
        _activityTile(
          icon: Icons.shopping_cart_checkout_rounded,
          title: 'Pengajuan Pembelian',
          subtitle: 'Ajukan pembelian bahan kepada Owner',
          onTap: _openPurchaseRequests,
        ),
        _activityTile(
          icon: Icons.event_busy_rounded,
          title: 'Masa Kedaluwarsa Bahan',
          subtitle: 'Lihat masa kedaluwarsa bahan',
          onTap: () => _showUnavailableFeature(
            'Masa Kedaluwarsa Bahan',
            'Struktur database saat ini belum memiliki field tanggal kedaluwarsa atau batch bahan. Halaman ini belum bisa menampilkan data nyata sampai skema database ditambahkan.',
          ),
        ),
        const SizedBox(height: 18),
        const Text('Riwayat Aktivitas', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
        const SizedBox(height: 10),
        _recentMovementCard(),
      ],
    );
  }

  Widget _buildProfilePage(UserModel? user) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 26, 20, 28),
      children: [
        const Text('Profil', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
        const SizedBox(height: 26),
        CircleAvatar(
          radius: 43,
          backgroundColor: _greenLight,
          child: const Icon(Icons.person_rounded, size: 48, color: _green),
        ),
        const SizedBox(height: 12),
        Text(user?.name ?? 'Staf Gudang', textAlign: TextAlign.center, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
        const SizedBox(height: 4),
        Text(user?.email ?? '-', textAlign: TextAlign.center, style: TextStyle(color: Colors.grey.shade600)),
        const SizedBox(height: 7),
        const Center(
          child: Text('Staf Gudang', style: TextStyle(color: _green, fontWeight: FontWeight.w700)),
        ),
        const SizedBox(height: 30),
        const Text('Informasi akun', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
        const SizedBox(height: 14),
        _profileInfo('Nama', user?.name ?? '-'),
        _profileInfo('Peran', 'Staf Gudang'),
        const SizedBox(height: 20),
        _profileAction(
          icon: Icons.lock_outline_rounded,
          title: 'Ubah Kata Sandi',
          onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const _ChangeWarehousePasswordPage())),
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
        if (snapshot.hasError) return _emptyState('Riwayat aktivitas tidak dapat dimuat.');
        if (!snapshot.hasData) {
          return const Padding(
            padding: EdgeInsets.all(20),
            child: Center(child: CircularProgressIndicator()),
          );
        }

        final movements = snapshot.data!
            .where((movement) =>
                movement.fromLocation == 'Gudang Utama' ||
                movement.toLocation == 'Gudang Utama' ||
                (movement.fromLocation == null && movement.toLocation == null))
            .take(limit ?? snapshot.data!.length)
            .toList();

        if (movements.isEmpty) return _emptyState('Belum ada aktivitas stok.');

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
                if (i != movements.length - 1) const Divider(height: 1, indent: 62),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _movementTile(StockMovementModel movement) {
    final isIncoming = movement.movementType == 'purchase_in' ||
        (movement.movementType == 'transfer' && movement.toLocation == 'Gudang Utama') ||
        (movement.movementType == 'adjustment' && movement.toLocation == 'Gudang Utama');
    final amountPrefix = isIncoming ? '+' : '-';
    final amountColor = isIncoming ? const Color(0xFF2D8A52) : const Color(0xFFD33D3D);

    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      leading: Container(
        width: 42,
        height: 42,
        decoration: BoxDecoration(color: _greenLight, borderRadius: BorderRadius.circular(12)),
        child: Icon(_movementIcon(movement.movementType), color: _green),
      ),
      title: Text(movement.itemName, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
      subtitle: Text(_formatDateTime(movement.createdAt), style: TextStyle(color: Colors.grey.shade600, fontSize: 12)),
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
        decoration: BoxDecoration(color: const Color(0xFFF1F4F1), borderRadius: BorderRadius.circular(12)),
        child: Icon(_itemIcon(item.itemName), color: _green),
      ),
      title: Text(item.itemName, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
      trailing: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text('${_displayQuantity(item.quantity, item.unit)} ${_displayUnit(item.unit)}', style: TextStyle(color: color, fontWeight: FontWeight.w800)),
          const SizedBox(height: 4),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(6)),
            child: Text(status, style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.w700)),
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
        onTap: () => setState(() => _stockFilter = selected ? 'Semua' : label),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 4),
          decoration: BoxDecoration(
            color: selected ? color.withValues(alpha: 0.10) : Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: selected ? color : const Color(0xFFE8EBE8)),
          ),
          child: Column(
            children: [
              Text(label, style: TextStyle(color: color, fontWeight: FontWeight.w700, fontSize: 12)),
              const SizedBox(height: 2),
              Text('$count', style: TextStyle(color: color, fontSize: 12)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _activityTile({required IconData icon, required String title, required String subtitle, required VoidCallback onTap}) {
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
          decoration: BoxDecoration(color: _greenLight, borderRadius: BorderRadius.circular(13)),
          child: Icon(icon, color: _green),
        ),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(subtitle, style: TextStyle(color: Colors.grey.shade600, fontSize: 12)),
        ),
        trailing: const Icon(Icons.chevron_right_rounded),
        onTap: onTap,
      ),
    );
  }

  Widget _summaryCard({required String title, required String value, required Color valueColor}) {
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
          Text(title, style: TextStyle(color: Colors.grey.shade600, fontSize: 12)),
          const SizedBox(height: 5),
          Text(value, style: TextStyle(color: valueColor, fontSize: 25, fontWeight: FontWeight.w800)),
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
          Text(label, style: TextStyle(color: Colors.grey.shade600, fontSize: 12)),
          const SizedBox(height: 4),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w600)),
          const Divider(height: 18),
        ],
      ),
    );
  }

  Widget _profileAction({required IconData icon, required String title, required VoidCallback onTap, Color? color}) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(icon, color: color ?? _green),
      title: Text(title, style: TextStyle(color: color ?? const Color(0xFF202522), fontWeight: FontWeight.w600)),
      trailing: const Icon(Icons.chevron_right_rounded),
      onTap: onTap,
    );
  }

  Widget _datePill() {
    final now = DateTime.now();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(color: const Color(0xFFF0F2F0), borderRadius: BorderRadius.circular(20)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.calendar_today_rounded, size: 14),
          const SizedBox(width: 6),
          Text('${now.day} ${_monthName(now.month)} ${now.year}', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }

  Widget _emptyState(String message) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: const Color(0xFFE8EBE8))),
      child: Text(message, textAlign: TextAlign.center, style: TextStyle(color: Colors.grey.shade600)),
    );
  }

  Widget _errorState(String message) {
    return Center(child: Padding(padding: const EdgeInsets.all(24), child: Text(message, textAlign: TextAlign.center)));
  }

  Future<void> _openNotifications() async {
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => const _WarehouseNotificationsPage()));
  }

  Future<void> _openPurchaseRequests() async {
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => const WarehousePurchaseRequestsPage()));
  }

  Future<void> _openIncomingGoods() async {
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => const WarehouseIncomingGoodsPage()));
  }

  Future<void> _showUnavailableFeature(String title, String message) async {
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Mengerti'))],
      ),
    );
  }

  Future<void> _confirmLogout() async {
    final shouldLogout = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Keluar dari akun?'),
        content: const Text('Anda perlu masuk kembali untuk mengakses akun Gudang.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Batal')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red.shade700),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Logout'),
          ),
        ],
      ),
    );
    if (shouldLogout == true) await AuthService().logout();
  }

  String _greeting() {
    final hour = DateTime.now().hour;
    if (hour < 11) return 'Selamat pagi, Gudang';
    if (hour < 15) return 'Selamat siang, Gudang';
    if (hour < 18) return 'Selamat sore, Gudang';
    return 'Selamat malam, Gudang';
  }

  String _firstName(String name) => name.trim().split(' ').first;

  String _formatQuantity(double value) => value == value.roundToDouble() ? value.toInt().toString() : value.toStringAsFixed(1);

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
    return '${value.day} ${_monthName(value.month)}, ${value.hour.toString().padLeft(2, '0')}.${value.minute.toString().padLeft(2, '0')}';
  }

  String _monthName(int month) {
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', 'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'];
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
    if (value.contains('susu') || value.contains('milk')) return Icons.local_drink_outlined;
    if (value.contains('sirup') || value.contains('syrup')) return Icons.water_drop_outlined;
    if (value.contains('es batu') || value.contains('ice')) return Icons.ac_unit_rounded;
    if (value.contains('kopi') || value.contains('coffee')) return Icons.coffee_outlined;
    return Icons.inventory_2_outlined;
  }
}

class _WarehouseNotificationsPage extends StatelessWidget {
  const _WarehouseNotificationsPage();

  static const Color _green = Color(0xFF245B49);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFAFBFA),
      appBar: AppBar(
        title: const Text('Notifikasi', style: TextStyle(fontWeight: FontWeight.w800)),
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF202522),
        elevation: 0,
      ),
      body: StreamBuilder<List<StockAlertModel>>(
        stream: StockAlertService().getActiveAlerts(),
        builder: (context, snapshot) {
          if (snapshot.hasError) return const Center(child: Text('Notifikasi gagal dimuat.'));
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
          final alerts = snapshot.data!;
          if (alerts.isEmpty) return const Center(child: Text('Belum ada notifikasi stok.'));
          return ListView.separated(
            padding: const EdgeInsets.all(18),
            itemCount: alerts.length,
            separatorBuilder: (_, __) => const SizedBox(height: 8),
            itemBuilder: (context, index) {
              final alert = alerts[index];
              final isEmpty = alert.currentStock <= 0;
              return Card(
                color: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14), side: const BorderSide(color: Color(0xFFE8EBE8))),
                child: ListTile(
                  leading: Icon(Icons.warning_amber_rounded, color: isEmpty ? Colors.red : Colors.orange, size: 30),
                  title: Text(alert.itemName, style: const TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: Text(isEmpty ? 'Stok habis' : 'Stok menipis • ${alert.location}'),
                  trailing: Text('${alert.currentStock} ${alert.unit}', style: const TextStyle(color: _green, fontWeight: FontWeight.w800)),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class _FeatureInfoPage extends StatelessWidget {
  const _FeatureInfoPage({required this.title, required this.description});

  final String title;
  final String description;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.construction_rounded, size: 48, color: Color(0xFF245B49)),
              const SizedBox(height: 16),
              Text(description, textAlign: TextAlign.center),
            ],
          ),
        ),
      ),
    );
  }
}


class _ChangeWarehousePasswordPage extends StatefulWidget {
  const _ChangeWarehousePasswordPage();

  @override
  State<_ChangeWarehousePasswordPage> createState() => _ChangeWarehousePasswordPageState();
}

class _ChangeWarehousePasswordPageState extends State<_ChangeWarehousePasswordPage> {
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
        title: const Text('Ubah Kata Sandi', style: TextStyle(fontWeight: FontWeight.w800)),
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF202522),
        elevation: 0,
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text('Gunakan kata sandi yang kuat agar akun Staf Gudang tetap aman.', style: TextStyle(color: Colors.grey.shade700)),
          const SizedBox(height: 24),
          _passwordField('Kata Sandi Lama', _oldPassword, _obscureOld, () => setState(() => _obscureOld = !_obscureOld)),
          const SizedBox(height: 16),
          _passwordField('Kata Sandi Baru', _newPassword, _obscureNew, () => setState(() => _obscureNew = !_obscureNew)),
          const SizedBox(height: 16),
          _passwordField('Konfirmasi Kata Sandi Baru', _confirmPassword, _obscureConfirm, () => setState(() => _obscureConfirm = !_obscureConfirm)),
          const SizedBox(height: 24),
          const Text('SYARAT KATA SANDI', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12)),
          const SizedBox(height: 10),
          _requirement('Minimal 8 karakter'),
          _requirement('Sama dengan konfirmasi'),
          _requirement('Mengandung huruf dan angka'),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _loading ? null : _changePassword,
              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF245B49), foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 15)),
              child: _loading ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Text('Simpan Kata Sandi'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _passwordField(String label, TextEditingController controller, bool obscure, VoidCallback toggle) {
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
            suffixIcon: IconButton(onPressed: toggle, icon: Icon(obscure ? Icons.visibility_off_outlined : Icons.visibility_outlined)),
            filled: true,
            fillColor: Colors.white,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          ),
        ),
      ],
    );
  }

  Widget _requirement(String text) => Padding(
    padding: const EdgeInsets.only(bottom: 7),
    child: Row(children: [const Icon(Icons.check_circle_outline, size: 17, color: Color(0xFF245B49)), const SizedBox(width: 8), Text(text)]),
  );

  Future<void> _changePassword() async {
    final oldValue = _oldPassword.text;
    final newValue = _newPassword.text;
    final confirmValue = _confirmPassword.text;

    if (oldValue.isEmpty || newValue.isEmpty || confirmValue.isEmpty) {
      _showMessage('Semua kolom kata sandi wajib diisi.');
      return;
    }
    if (newValue.length < 8 || !RegExp(r'[A-Za-z]').hasMatch(newValue) || !RegExp(r'\d').hasMatch(newValue)) {
      _showMessage('Kata sandi baru harus minimal 8 karakter dan mengandung huruf serta angka.');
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
      final credential = EmailAuthProvider.credential(email: user.email!, password: oldValue);
      await user.reauthenticateWithCredential(credential);
      await user.updatePassword(newValue);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Kata sandi berhasil diperbarui.')));
      Navigator.pop(context);
    } on FirebaseAuthException catch (error) {
      final message = error.code == 'wrong-password' || error.code == 'invalid-credential'
          ? 'Kata sandi lama tidak sesuai.'
          : error.message ?? 'Gagal memperbarui kata sandi.';
      _showMessage(message);
    } catch (error) {
      _showMessage('Gagal memperbarui kata sandi: $error');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }
}
