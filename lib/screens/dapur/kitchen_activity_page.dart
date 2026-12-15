import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../../models/kitchen_request_model.dart';
import '../../models/order_model.dart';
import '../../models/user_model.dart';
import '../../services/kitchen_request_service.dart';
import '../../services/notification_service.dart';
import '../../services/order_service.dart';
import '../../utils/app_colors.dart';
import '../../utils/date_formatter.dart';
import '../notifications/notifications_page.dart';
import 'kitchen_request_form_page.dart';
import 'widgets/status_pill.dart';

class KitchenActivityPage extends StatefulWidget {
  final UserModel user;
  final ValueNotifier<Map<String, String?>?>? navigationTrigger;

  const KitchenActivityPage({
    super.key,
    required this.user,
    this.navigationTrigger,
  });

  @override
  State<KitchenActivityPage> createState() => _KitchenActivityPageState();
}

class _KitchenActivityPageState extends State<KitchenActivityPage> {
  final OrderService _orderService = OrderService();
  final KitchenRequestService _requestService = KitchenRequestService();
  final NotificationService _notificationService = NotificationService();

  late Stream<List<KitchenRequestModel>> _requestsStream;
  late Stream<int> _unreadCountStream;

  // Navigation state within Activity Tab:
  // 'menu' | 'orders' | 'order-detail' | 'requests' | 'receipts'
  String _activeView = 'menu';
  OrderModel? _selectedOrder;

  // Filter & search states
  final TextEditingController _orderSearchController = TextEditingController();
  String _orderSearchQuery = '';
  String _orderStatusFilter = 'Semua';

  final TextEditingController _requestSearchController = TextEditingController();
  String _requestSearchQuery = '';
  String _requestStatusFilter = 'Semua';

  final TextEditingController _receiptSearchController = TextEditingController();
  String _receiptSearchQuery = '';
  String _receiptStatusFilter = 'Semua';

  bool _isProcessingAction = false;

  @override
  void initState() {
    super.initState();
    _requestsStream = _requestService.getAllRequests();
    _unreadCountStream = _notificationService.getUnreadCount(widget.user.uid);
    widget.navigationTrigger?.addListener(_handleNavigationTrigger);
  }

  void _handleNavigationTrigger() {
    final payload = widget.navigationTrigger?.value;
    if (payload == null || !mounted) return;
    final view = payload['view'];
    final statusFilter = payload['statusFilter'];
    setState(() {
      if (view != null && view.isNotEmpty) {
        _activeView = view;
      }
      if (view == 'orders' && statusFilter != null) {
        _orderStatusFilter = statusFilter;
      }
    });
  }

  @override
  void dispose() {
    widget.navigationTrigger?.removeListener(_handleNavigationTrigger);
    _orderSearchController.dispose();
    _requestSearchController.dispose();
    _receiptSearchController.dispose();
    super.dispose();
  }

  void _navigateTo(String view, [OrderModel? order]) {
    setState(() {
      _activeView = view;
      if (order != null) {
        _selectedOrder = order;
      }
    });
  }

  void _goBack() {
    setState(() {
      if (_activeView == 'order-detail') {
        _activeView = 'orders';
      } else {
        _activeView = 'menu';
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.white,
      body: SafeArea(
        top: false,
        child: PopScope(
          canPop: _activeView == 'menu',
          onPopInvokedWithResult: (didPop, result) {
            if (!didPop && _activeView != 'menu') {
              _goBack();
            }
          },
          child: _buildCurrentView(),
        ),
      ),
    );
  }

  Widget _buildCurrentView() {
    switch (_activeView) {
      case 'orders':
        return _buildOrdersView();
      case 'order-detail':
        return _buildOrderDetailView();
      case 'requests':
        return _buildRequestsView();
      case 'receipts':
        return _buildReceiptsView();
      case 'menu':
      default:
        return _buildMenuView();
    }
  }

  // ==========================================
  // VIEW 1: MENU UTAMA AKTIVITAS DAPUR (.activity)
  // ==========================================
  Widget _buildMenuView() {
    final todayFormatted = formatIndonesianDate(DateTime.now());

    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 1. Page Header (Judul & Tanggal)
          _buildPageHeader(
            title: 'Aktivitas Dapur',
            subtitle: todayFormatted,
          ),
          const SizedBox(height: 18),

          // 2. Notice Banner (Notifikasi belum dibaca dari Firestore)
          StreamBuilder<int>(
            stream: _unreadCountStream,
            builder: (context, snapshot) {
              final unreadCount = snapshot.data ?? 0;
              if (unreadCount <= 0) return const SizedBox.shrink();

              return Column(
                children: [
                  InkWell(
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => NotificationsPage(
                            userRole: widget.user.role,
                          ),
                        ),
                      );
                    },
                    borderRadius: BorderRadius.circular(14),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(13),
                      decoration: BoxDecoration(
                        color: AppColors.statusSuccessBg,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            CupertinoIcons.bell_fill,
                            color: AppColors.primary,
                            size: 20,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '$unreadCount notifikasi belum dibaca',
                                  style: const TextStyle(
                                    color: AppColors.primary,
                                    fontSize: 13,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                const Text(
                                  'Ketuk untuk membuka daftar notifikasi',
                                  style: TextStyle(
                                    color: AppColors.subtleText,
                                    fontSize: 11,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const Icon(
                            CupertinoIcons.chevron_right,
                            color: AppColors.primary,
                            size: 16,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                ],
              );
            },
          ),

          // 3. Section Title
          const Text(
            'Pilihan Aktivitas',
            style: TextStyle(
              color: AppColors.charcoal,
              fontSize: 19,
              fontWeight: FontWeight.bold,
              letterSpacing: -0.2,
            ),
          ),
          const SizedBox(height: 14),

          // 4. Menu List (3 Pilihan Aktivitas)
          Column(
            children: [
              _buildMenuListItem(
                icon: CupertinoIcons.doc_text,
                title: 'Daftar Pesanan',
                subtitle: 'Kelola pesanan masuk dan proses dapur',
                onTap: () => _navigateTo('orders'),
              ),
              const SizedBox(height: 10),
              _buildMenuListItem(
                icon: CupertinoIcons.cube_box,
                title: 'Permintaan Bahan',
                subtitle: 'Ajukan kebutuhan bahan ke gudang',
                onTap: () => _navigateTo('requests'),
              ),
              const SizedBox(height: 10),
              _buildMenuListItem(
                icon: CupertinoIcons.arrow_down_doc,
                title: 'Penerimaan Bahan',
                subtitle: 'Periksa dan konfirmasi kiriman bahan',
                onTap: () => _navigateTo('receipts'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMenuListItem({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        constraints: const BoxConstraints(minHeight: 74),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.mistGray,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: AppColors.sageTint,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                icon,
                color: AppColors.primary,
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      color: AppColors.charcoal,
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      color: AppColors.subtleText,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              CupertinoIcons.chevron_right,
              color: AppColors.mutedGray,
              size: 18,
            ),
          ],
        ),
      ),
    );
  }

  // ==========================================
  // VIEW 2: DAFTAR PESANAN (.orders)
  // ==========================================
  Widget _buildOrdersView() {
    const statuses = ['Semua', 'Menunggu', 'Diproses', 'Selesai'];

    return StreamBuilder<List<OrderModel>>(
      stream: _orderService.getAllOrders(),
      builder: (context, snapshot) {
        final isLoading = snapshot.connectionState == ConnectionState.waiting;
        final hasError = snapshot.hasError;
        final allOrders = snapshot.data ?? [];

        final filteredOrders = allOrders.where((order) {
          final query = _orderSearchQuery.toLowerCase().trim();
          final orderNo = order.orderNumber.toLowerCase();
          final matchesMenu = order.items.any(
            (item) => item.menuName.toLowerCase().contains(query),
          );

          final matchesSearch = query.isEmpty ||
              orderNo.contains(query) ||
              matchesMenu;

          if (!matchesSearch) return false;

          if (_orderStatusFilter == 'Semua') return true;
          return order.status.toLowerCase() == _orderStatusFilter.toLowerCase();
        }).toList();

        return SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Back Button & Header
              _buildPageHeaderWithBack(
                title: 'Daftar Pesanan',
                subtitle: 'Cari dan kelola status pesanan dapur',
                onBack: _goBack,
              ),
              const SizedBox(height: 20),

              // Search & Filter
              _buildSearchBox(
                controller: _orderSearchController,
                hintText: 'Cari nomor atau nama menu',
                onChanged: (val) => setState(() => _orderSearchQuery = val),
              ),
              const SizedBox(height: 10),
              _buildChipFilter(
                options: statuses,
                selected: _orderStatusFilter,
                onSelected: (val) => setState(() => _orderStatusFilter = val),
              ),
              const SizedBox(height: 16),

              // List of Orders
              if (isLoading)
                const Center(
                  child: Padding(
                    padding: EdgeInsets.all(40),
                    child: CupertinoActivityIndicator(radius: 14),
                  ),
                )
              else if (hasError)
                _buildErrorCard('Gagal memuat daftar pesanan dari Firestore.')
              else if (filteredOrders.isEmpty)
                _buildEmptyState(
                  message: allOrders.isEmpty
                      ? 'Belum ada pesanan masuk'
                      : 'Pesanan tidak ditemukan',
                  description: allOrders.isEmpty
                      ? 'Pesanan pelanggan akan otomatis muncul di sini.'
                      : 'Coba ubah kata kunci atau filter status pesanan.',
                )
              else
                Column(
                  children: filteredOrders.map((order) {
                    String menuTitle = 'Pesanan';
                    int totalPortions = 0;

                    if (order.items.isNotEmpty) {
                      menuTitle = order.items.first.menuName;
                      if (order.items.length > 1) {
                        menuTitle = '$menuTitle +${order.items.length - 1} lainnya';
                      }
                      totalPortions = order.items.fold<int>(
                        0,
                        (sum, item) => sum + item.quantity,
                      );
                    }

                    final timeStr = formatOrderDateTime(order.createdAt);
                    final subtitle = '${order.orderNumber} · $totalPortions porsi · $timeStr';

                    return Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      child: InkWell(
                        onTap: () => _navigateTo('order-detail', order),
                        borderRadius: BorderRadius.circular(16),
                        child: Container(
                          constraints: const BoxConstraints(minHeight: 74),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 15,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.mistGray,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      order.orderNumber,
                                      style: const TextStyle(
                                        color: AppColors.subtleText,
                                        fontSize: 12,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      menuTitle,
                                      style: const TextStyle(
                                        color: AppColors.charcoal,
                                        fontSize: 16,
                                        fontWeight: FontWeight.w600,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      subtitle,
                                      style: const TextStyle(
                                        color: AppColors.subtleText,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 12),
                              StatusPill(status: order.status),
                            ],
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
            ],
          ),
        );
      },
    );
  }

  // ==========================================
  // VIEW 3: DETAIL PESANAN (.order-detail)
  // ==========================================
  Widget _buildOrderDetailView() {
    final order = _selectedOrder;
    if (order == null) {
      return Center(
        child: ElevatedButton(
          onPressed: _goBack,
          child: const Text('Kembali ke Daftar Pesanan'),
        ),
      );
    }

    String mainTitle = 'Menu Pesanan';
    int totalPortions = 0;
    if (order.items.isNotEmpty) {
      mainTitle = order.items.map((i) => '${i.quantity}x ${i.menuName}').join(', ');
      totalPortions = order.items.fold<int>(0, (sum, i) => sum + i.quantity);
    }

    final dateStr = formatOrderDateTime(order.createdAt);

    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header with Back
          _buildPageHeaderWithBack(
            title: 'Detail Pesanan',
            subtitle: order.orderNumber,
            onBack: _goBack,
          ),
          const SizedBox(height: 20),

          // Detail Card (.detail-card di Figma)
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: AppColors.mistGray,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Menu',
                            style: TextStyle(
                              color: AppColors.subtleText,
                              fontSize: 12,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            mainTitle,
                            style: const TextStyle(
                              color: AppColors.charcoal,
                              fontSize: 19,
                              fontWeight: FontWeight.bold,
                              height: 1.2,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    StatusPill(status: order.status),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Jumlah',
                            style: TextStyle(
                              color: AppColors.subtleText,
                              fontSize: 12,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '$totalPortions porsi',
                            style: const TextStyle(
                              color: AppColors.charcoal,
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Waktu masuk',
                            style: TextStyle(
                              color: AppColors.subtleText,
                              fontSize: 12,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            dateStr,
                            style: const TextStyle(
                              color: AppColors.charcoal,
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // Section Title: Kebutuhan Bahan
          const Text(
            'Kebutuhan bahan',
            style: TextStyle(
              color: AppColors.charcoal,
              fontSize: 19,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),

          // Recipe Snapshot List (.detail-card)
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: AppColors.mistGray,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Builder(builder: (_) {
              // Kumpulkan seluruh bahan dari semua item pesanan
              final allIngredients = <Map<String, dynamic>>[];
              for (final item in order.items) {
                if (item.recipeSnapshot.isNotEmpty) {
                  for (final recipe in item.recipeSnapshot) {
                    final rawQty = recipe['quantity'];
                    final totalAmount = rawQty is num
                        ? rawQty.toDouble() * item.quantity
                        : (recipe['amountNeeded'] ?? recipe['amount'] ?? 0);
                    allIngredients.add({
                      'name': recipe['ingredientName'] ?? recipe['name'] ?? 'Bahan',
                      'amount': totalAmount,
                      'unit': recipe['unit'] ?? '',
                    });
                  }
                } else if (item.productType == 'finished_goods') {
                  allIngredients.add({
                    'name': item.menuName,
                    'amount': item.quantity,
                    'unit': item.unit,
                  });
                }
              }

              if (allIngredients.isEmpty) {
                return const Text(
                  'Tidak ada data snapshot resep untuk pesanan ini.',
                  style: TextStyle(
                    color: AppColors.subtleText,
                    fontSize: 13,
                  ),
                );
              }

              return Column(
                children: allIngredients.map((recipe) {
                  final amount = recipe['amount'];
                  final amountStr = amount is double
                      ? (amount % 1 == 0 ? amount.toInt().toString() : amount.toString())
                      : amount.toString();
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          recipe['name'].toString(),
                          style: const TextStyle(
                            color: AppColors.charcoal,
                            fontSize: 14,
                          ),
                        ),
                        Text(
                          '$amountStr ${recipe['unit']}',
                          style: const TextStyle(
                            color: AppColors.charcoal,
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              );
            }),
          ),
          const SizedBox(height: 24),

          // Section Title: Status Pesanan
          const Text(
            'Status Pesanan',
            style: TextStyle(
              color: AppColors.charcoal,
              fontSize: 19,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 14),

          // Stepper (.stepper di Figma)
          _buildStepper(order.status),
          const SizedBox(height: 24),

          // Action Buttons
          if (order.status == 'menunggu')
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: _isProcessingAction
                    ? null
                    : () => _handleStartProcessing(order.id),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: AppColors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: _isProcessingAction
                    ? const CupertinoActivityIndicator(color: AppColors.white)
                    : const Text(
                        'Mulai Proses',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
              ),
            ),

          if (order.status == 'diproses')
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: _isProcessingAction
                    ? null
                    : () => _handleCompleteOrder(order.id),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: AppColors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: _isProcessingAction
                    ? const CupertinoActivityIndicator(color: AppColors.white)
                    : const Text(
                        'Pesanan Selesai',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
              ),
            ),

          if (order.status == 'selesai')
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(15),
              decoration: BoxDecoration(
                color: AppColors.statusSuccessBg,
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Text(
                'Pesanan sudah selesai. Stok bahan telah diperbarui satu kali sesuai resep.',
                style: TextStyle(
                  color: AppColors.primary,
                  fontSize: 13,
                  height: 1.4,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildStepper(String status) {
    const steps = ['Menunggu', 'Diproses', 'Selesai'];
    final normalized = status.toLowerCase();
    int activeIndex = 0;
    if (normalized == 'diproses') activeIndex = 1;
    if (normalized == 'selesai') activeIndex = 2;

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: List.generate(steps.length, (index) {
        final isDone = index <= activeIndex;
        final isCompletedStep = index < activeIndex;

        return Expanded(
          child: Row(
            children: [
              Column(
                children: [
                  Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color: isDone ? AppColors.primary : AppColors.borderSoft,
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: Text(
                        isCompletedStep ? '✓' : '${index + 1}',
                        style: TextStyle(
                          color: isDone ? AppColors.white : AppColors.mutedGray,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    steps[index],
                    style: TextStyle(
                      color: isDone ? AppColors.primary : AppColors.mutedGray,
                      fontSize: 12,
                      fontWeight: isDone ? FontWeight.w600 : FontWeight.normal,
                    ),
                  ),
                ],
              ),
              if (index < steps.length - 1)
                Expanded(
                  child: Container(
                    height: 2,
                    margin: const EdgeInsets.only(bottom: 20),
                    color: index < activeIndex
                        ? AppColors.primary
                        : AppColors.borderSoft,
                  ),
                ),
            ],
          ),
        );
      }),
    );
  }

  // ==========================================
  // VIEW 4: PERMINTAAN BAHAN (.requests)
  // ==========================================
  Widget _buildRequestsView() {
    const statuses = [
      'Semua',
      'Menunggu',
      'Dikirim',
      'Diterima',
      'Ditolak',
      'Dibatalkan',
    ];

    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _buildPageHeaderWithBack(
                  title: 'Permintaan Bahan',
                  subtitle: 'Pantau kebutuhan bahan dapur ke gudang',
                  onBack: _goBack,
                ),
              ),
              InkWell(
                onTap: _openRequestForm,
                borderRadius: BorderRadius.circular(100),
                child: Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: AppColors.mistGray,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: AppColors.borderSoft,
                      width: 1,
                    ),
                  ),
                  child: const Icon(
                    CupertinoIcons.plus,
                    color: AppColors.primary,
                    size: 20,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // Search & Filter
          _buildSearchBox(
            controller: _requestSearchController,
            hintText: 'Cari bahan atau nomor permintaan',
            onChanged: (val) => setState(() => _requestSearchQuery = val),
          ),
          const SizedBox(height: 10),
          _buildChipFilter(
            options: statuses,
            selected: _requestStatusFilter,
            onSelected: (val) => setState(() => _requestStatusFilter = val),
          ),
          const SizedBox(height: 16),

          StreamBuilder<List<KitchenRequestModel>>(
            stream: _requestsStream,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting &&
                  !snapshot.hasData) {
                return const Center(
                  child: Padding(
                    padding: EdgeInsets.all(40),
                    child: CupertinoActivityIndicator(radius: 14),
                  ),
                );
              }
              if (snapshot.hasError) {
                return _buildEmptyState(
                  message: 'Gagal memuat permintaan',
                  description: 'Terjadi kesalahan saat membaca data permintaan bahan.',
                );
              }

              final allRequests = snapshot.data ?? [];
              final query = _requestSearchQuery.trim().toLowerCase();
              final filtered = allRequests.where((req) {
                final matchesQuery = query.isEmpty ||
                    req.itemName.toLowerCase().contains(query) ||
                    req.requestNumber.toLowerCase().contains(query);
                if (!matchesQuery) return false;
                if (_requestStatusFilter == 'Semua') return true;
                return req.status.toLowerCase() ==
                    _requestStatusFilter.toLowerCase();
              }).toList();

              if (filtered.isEmpty) {
                return _buildEmptyState(
                  message: 'Permintaan tidak ditemukan',
                  description: allRequests.isEmpty
                      ? 'Belum ada pengajuan kebutuhan bahan dapur yang tercatat.'
                      : 'Coba ubah kata kunci pencarian atau filter status.',
                );
              }

              return Column(
                children: filtered.map(_buildKitchenRequestCard).toList(),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildKitchenRequestCard(KitchenRequestModel req) {
    final qtyDisplay = req.quantity % 1 == 0
        ? req.quantity.toInt().toString()
        : req.quantity.toString();

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.mistGray,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      req.itemName,
                      style: const TextStyle(
                        color: AppColors.charcoal,
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${req.requestNumber} · $qtyDisplay ${req.unit}',
                      style: const TextStyle(
                        color: AppColors.subtleText,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              StatusPill(status: req.status),
            ],
          ),
          if (req.notes.trim().isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              'Catatan: ${req.notes}',
              style: const TextStyle(
                color: AppColors.subtleText,
                fontSize: 12,
              ),
            ),
          ],
          if ((req.processNotes ?? '').trim().isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              'Info Gudang: ${req.processNotes}',
              style: TextStyle(
                color: req.isRejected
                    ? AppColors.statusError
                    : AppColors.primary,
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                formatOrderDateTime(req.createdAt),
                style: const TextStyle(
                  color: AppColors.mutedGray,
                  fontSize: 11,
                ),
              ),
              if (req.isWaiting)
                TextButton(
                  onPressed: _isProcessingAction
                      ? null
                      : () => _cancelKitchenRequest(req),
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.statusError,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: const Text(
                    'Batalkan',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                  ),
                ),
              if (req.isSent && !req.stockReceived)
                TextButton(
                  onPressed: _isProcessingAction
                      ? null
                      : () => _navigateTo('receipts'),
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.primary,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: const Text(
                    'Konfirmasi Penerimaan →',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  // ==========================================
  // VIEW 5: PENERIMAAN BAHAN (.receipts)
  // ==========================================
  Widget _buildReceiptsView() {
    const statuses = ['Semua', 'Dikirim', 'Diterima'];

    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildPageHeaderWithBack(
            title: 'Penerimaan Bahan',
            subtitle: 'Periksa kiriman untuk Stok Dapur',
            onBack: _goBack,
          ),
          const SizedBox(height: 20),

          // Search & Filter
          _buildSearchBox(
            controller: _receiptSearchController,
            hintText: 'Cari nomor, bahan, atau pengirim',
            onChanged: (val) => setState(() => _receiptSearchQuery = val),
          ),
          const SizedBox(height: 10),
          _buildChipFilter(
            options: statuses,
            selected: _receiptStatusFilter,
            onSelected: (val) => setState(() => _receiptStatusFilter = val),
          ),
          const SizedBox(height: 16),

          StreamBuilder<List<KitchenRequestModel>>(
            stream: _requestsStream,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting &&
                  !snapshot.hasData) {
                return const Center(
                  child: Padding(
                    padding: EdgeInsets.all(40),
                    child: CupertinoActivityIndicator(radius: 14),
                  ),
                );
              }
              if (snapshot.hasError) {
                return _buildEmptyState(
                  message: 'Gagal memuat kiriman',
                  description: 'Terjadi kesalahan saat membaca data penerimaan bahan.',
                );
              }

              final shipmentList = (snapshot.data ?? [])
                  .where((req) => req.isSent || req.isReceived)
                  .toList();
              final query = _receiptSearchQuery.trim().toLowerCase();
              final filtered = shipmentList.where((req) {
                final matchesQuery = query.isEmpty ||
                    req.itemName.toLowerCase().contains(query) ||
                    req.requestNumber.toLowerCase().contains(query) ||
                    (req.processedByName ?? '').toLowerCase().contains(query);
                if (!matchesQuery) return false;
                if (_receiptStatusFilter == 'Semua') return true;
                return req.status.toLowerCase() ==
                    _receiptStatusFilter.toLowerCase();
              }).toList();

              if (filtered.isEmpty) {
                return _buildEmptyState(
                  message: 'Pengiriman tidak ditemukan',
                  description: shipmentList.isEmpty
                      ? 'Belum ada kiriman bahan dari Gudang yang perlu dikonfirmasi.'
                      : 'Coba ubah kata kunci pencarian atau filter status.',
                );
              }

              return Column(
                children: filtered.map(_buildReceiptCard).toList(),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildReceiptCard(KitchenRequestModel req) {
    final qtyDisplay = req.quantity % 1 == 0
        ? req.quantity.toInt().toString()
        : req.quantity.toString();

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.mistGray,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      req.itemName,
                      style: const TextStyle(
                        color: AppColors.charcoal,
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${req.requestNumber} · $qtyDisplay ${req.unit}',
                      style: const TextStyle(
                        color: AppColors.subtleText,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              StatusPill(status: req.status),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Dikirim oleh: ${req.processedByName ?? 'Staf Gudang'} · ${formatOrderDateTime(req.sentAt ?? req.updatedAt)}',
            style: const TextStyle(
              color: AppColors.subtleText,
              fontSize: 12,
            ),
          ),
          if ((req.processNotes ?? '').trim().isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              'Catatan Gudang: ${req.processNotes}',
              style: const TextStyle(
                color: AppColors.subtleText,
                fontSize: 12,
              ),
            ),
          ],
          if (req.isReceived && req.receivedAt != null) ...[
            const SizedBox(height: 4),
            Text(
              'Diterima oleh: ${req.receivedByName ?? 'Staf Dapur'} · ${formatOrderDateTime(req.receivedAt)}',
              style: const TextStyle(
                color: AppColors.primary,
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
          if (req.isSent && !req.stockReceived) ...[
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              height: 42,
              child: ElevatedButton.icon(
                onPressed: _isProcessingAction
                    ? null
                    : () => _confirmKitchenReceipt(req),
                icon: const Icon(CupertinoIcons.checkmark_circle, size: 18),
                label: const Text('Konfirmasi Bahan Diterima'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: AppColors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  // ==========================================
  // SHARED WIDGETS
  // ==========================================
  Widget _buildPageHeader({
    required String title,
    required String subtitle,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            color: AppColors.charcoal,
            fontSize: 30,
            fontWeight: FontWeight.bold,
            letterSpacing: -0.5,
            height: 1.2,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          subtitle,
          style: const TextStyle(
            color: AppColors.subtleText,
            fontSize: 13,
            height: 1.4,
          ),
        ),
      ],
    );
  }

  Widget _buildPageHeaderWithBack({
    required String title,
    required String subtitle,
    required VoidCallback onBack,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        InkWell(
          onTap: onBack,
          borderRadius: BorderRadius.circular(8),
          child: const Padding(
            padding: EdgeInsets.symmetric(vertical: 4),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  CupertinoIcons.arrow_left,
                  size: 16,
                  color: AppColors.primary,
                ),
                SizedBox(width: 6),
                Text(
                  'Kembali',
                  style: TextStyle(
                    color: AppColors.primary,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),
        Text(
          title,
          style: const TextStyle(
            color: AppColors.charcoal,
            fontSize: 28,
            fontWeight: FontWeight.bold,
            letterSpacing: -0.4,
            height: 1.2,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          subtitle,
          style: const TextStyle(
            color: AppColors.subtleText,
            fontSize: 13,
          ),
        ),
      ],
    );
  }

  Widget _buildSearchBox({
    required TextEditingController controller,
    required String hintText,
    required ValueChanged<String> onChanged,
  }) {
    return Container(
      height: 46,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: AppColors.mistGray,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          const Icon(
            CupertinoIcons.search,
            color: AppColors.mutedGray,
            size: 18,
          ),
          const SizedBox(width: 9),
          Expanded(
            child: TextField(
              controller: controller,
              onChanged: onChanged,
              style: const TextStyle(
                color: AppColors.charcoal,
                fontSize: 15,
              ),
              decoration: InputDecoration(
                hintText: hintText,
                hintStyle: const TextStyle(
                  color: AppColors.mutedGray,
                  fontSize: 15,
                ),
                border: InputBorder.none,
                isDense: true,
                contentPadding: EdgeInsets.zero,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildChipFilter({
    required List<String> options,
    required String selected,
    required ValueChanged<String> onSelected,
  }) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: options.map((option) {
          final isSelected = selected == option;
          return Padding(
            padding: const EdgeInsets.only(right: 7),
            child: InkWell(
              onTap: () => onSelected(option),
              borderRadius: BorderRadius.circular(100),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: isSelected ? AppColors.primary : AppColors.white,
                  borderRadius: BorderRadius.circular(100),
                  border: Border.all(
                    color: isSelected ? AppColors.primary : AppColors.borderSoft,
                    width: 1,
                  ),
                ),
                child: Text(
                  option,
                  style: TextStyle(
                    color: isSelected ? AppColors.white : AppColors.subtleText,
                    fontSize: 12,
                    fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildEmptyState({
    required String message,
    required String description,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 56, horizontal: 20),
      child: Column(
        children: [
          Container(
            width: 54,
            height: 54,
            decoration: const BoxDecoration(
              color: AppColors.sageTint,
              shape: BoxShape.circle,
            ),
            child: const Center(
              child: Text(
                '⌕',
                style: TextStyle(
                  fontSize: 28,
                  color: AppColors.primary,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            message,
            style: const TextStyle(
              color: AppColors.charcoal,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            description,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.mutedGray,
              fontSize: 13,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorCard(String errorMsg) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            const Icon(
              CupertinoIcons.exclamationmark_triangle,
              color: AppColors.statusError,
              size: 36,
            ),
            const SizedBox(height: 10),
            Text(
              errorMsg,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.subtleText,
                fontSize: 13,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ==========================================
  // ACTIONS & DIALOGS
  // ==========================================
  Future<void> _handleStartProcessing(String orderId) async {
    setState(() => _isProcessingAction = true);
    try {
      await _orderService.startProcessingOrder(orderId: orderId);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Pesanan mulai diproses.'),
          backgroundColor: AppColors.primary,
        ),
      );
      _goBack();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('Exception: ', '')),
          backgroundColor: AppColors.statusError,
        ),
      );
    } finally {
      if (mounted) setState(() => _isProcessingAction = false);
    }
  }

  Future<void> _handleCompleteOrder(String orderId) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: AppColors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          title: const Text(
            'Selesaikan Pesanan?',
            style: TextStyle(
              color: AppColors.charcoal,
              fontWeight: FontWeight.bold,
            ),
          ),
          content: const Text(
            'Pastikan pesanan sudah selesai disiapkan. Stok bahan akan diperbarui secara otomatis sesuai resep.',
            style: TextStyle(color: AppColors.subtleText, fontSize: 14),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text(
                'Batal',
                style: TextStyle(color: AppColors.subtleText),
              ),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(context, true),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: AppColors.white,
              ),
              child: const Text('Ya, Selesaikan'),
            ),
          ],
        );
      },
    );

    if (confirm != true) return;

    setState(() => _isProcessingAction = true);
    try {
      await _orderService.completeOrder(orderId: orderId);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Pesanan selesai. Stok dapur telah diperbarui sesuai resep.'),
          backgroundColor: AppColors.primary,
        ),
      );
      _goBack();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('Exception: ', '')),
          backgroundColor: AppColors.statusError,
        ),
      );
    } finally {
      if (mounted) setState(() => _isProcessingAction = false);
    }
  }

  Future<void> _openRequestForm() async {
    await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => const KitchenRequestFormPage(),
      ),
    );
  }

  Future<void> _cancelKitchenRequest(KitchenRequestModel req) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
        ),
        title: const Text(
          'Batalkan Permintaan?',
          style: TextStyle(
            color: AppColors.charcoal,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
        content: Text(
          'Permintaan ${req.requestNumber} (${req.itemName}) akan dibatalkan.',
          style: const TextStyle(color: AppColors.subtleText, fontSize: 14),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text(
              'Tidak',
              style: TextStyle(color: AppColors.subtleText),
            ),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.statusError,
              foregroundColor: AppColors.white,
            ),
            child: const Text('Ya, Batalkan'),
          ),
        ],
      ),
    );

    if (confirm != true) return;
    setState(() => _isProcessingAction = true);
    try {
      await _requestService.cancelKitchenRequest(requestId: req.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Permintaan bahan berhasil dibatalkan.'),
          backgroundColor: AppColors.primary,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('Exception: ', '')),
          backgroundColor: AppColors.statusError,
        ),
      );
    } finally {
      if (mounted) setState(() => _isProcessingAction = false);
    }
  }

  Future<void> _confirmKitchenReceipt(KitchenRequestModel req) async {
    final qtyDisplay = req.quantity % 1 == 0
        ? req.quantity.toInt().toString()
        : req.quantity.toString();

    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
        ),
        title: const Text(
          'Konfirmasi Penerimaan Bahan?',
          style: TextStyle(
            color: AppColors.charcoal,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
        content: Text(
          'Stok Dapur untuk ${req.itemName} akan bertambah sebesar $qtyDisplay ${req.unit}. Pastikan bahan sudah diterima secara fisik.',
          style: const TextStyle(color: AppColors.subtleText, fontSize: 14),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text(
              'Batal',
              style: TextStyle(color: AppColors.subtleText),
            ),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: AppColors.white,
            ),
            child: const Text('Ya, Sudah Diterima'),
          ),
        ],
      ),
    );

    if (confirm != true) return;
    setState(() => _isProcessingAction = true);
    try {
      await _requestService.confirmKitchenReceipt(requestId: req.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Penerimaan dikonfirmasi. Stok Dapur telah bertambah.'),
          backgroundColor: AppColors.primary,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('Exception: ', '')),
          backgroundColor: AppColors.statusError,
        ),
      );
    } finally {
      if (mounted) setState(() => _isProcessingAction = false);
    }
  }
}
