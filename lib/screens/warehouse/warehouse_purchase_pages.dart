import 'package:flutter/material.dart';

import '../../models/ingredient_model.dart';
import '../../models/purchase_request_model.dart';
import '../../models/stock_movement_model.dart';
import '../../models/user_model.dart';
import '../../services/auth_service.dart';
import '../../services/ingredient_service.dart';
import '../../services/purchase_request_service.dart';
import '../../services/stock_movement_service.dart';
import '../../services/stock_transaction_service.dart';

const Color _warehouseGreen = Color(0xFF245B49);
const Color _warehouseBackground = Color(0xFFFAFBFA);

class WarehousePurchaseRequestsPage extends StatefulWidget {
  const WarehousePurchaseRequestsPage({super.key});

  @override
  State<WarehousePurchaseRequestsPage> createState() => _WarehousePurchaseRequestsPageState();
}

class _WarehousePurchaseRequestsPageState extends State<WarehousePurchaseRequestsPage> {
  final PurchaseRequestService _service = PurchaseRequestService();
  final Future<UserModel?> _profileFuture = AuthService().getCurrentUserProfile();
  final TextEditingController _searchController = TextEditingController();
  String _status = 'pending';
  String _search = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<UserModel?>(
      future: _profileFuture,
      builder: (context, profileSnapshot) {
        if (profileSnapshot.hasError) {
          return Scaffold(appBar: AppBar(title: const Text('Pengajuan Pembelian')), body: const Center(child: Text('Profil pengguna gagal dimuat.')));
        }
        if (profileSnapshot.connectionState == ConnectionState.waiting) {
          return Scaffold(appBar: AppBar(title: const Text('Pengajuan Pembelian')), body: const Center(child: CircularProgressIndicator()));
        }
        final user = profileSnapshot.data;
        if (user == null) {
          return Scaffold(appBar: AppBar(title: const Text('Pengajuan Pembelian')), body: const Center(child: Text('Profil pengguna tidak ditemukan.')));
        }
        return Scaffold(
          backgroundColor: _warehouseBackground,
          appBar: AppBar(
            title: const Text('Pengajuan Pembelian', style: TextStyle(fontWeight: FontWeight.w800)),
            backgroundColor: Colors.white,
            foregroundColor: const Color(0xFF202522),
            elevation: 0,
            actions: [
              Padding(
                padding: const EdgeInsets.only(right: 16),
                child: Center(child: _pendingCount(user.uid)),
              ),
            ],
          ),
          floatingActionButton: FloatingActionButton.extended(
            backgroundColor: _warehouseGreen,
            foregroundColor: Colors.white,
            onPressed: () => _openCreateForm(context),
            icon: const Icon(Icons.add),
            label: const Text('Ajukan'),
          ),
          body: StreamBuilder<List<PurchaseRequestModel>>(
            stream: _service.getRequestsByUser(user.uid),
            builder: (context, snapshot) {
              if (snapshot.hasError) return const Center(child: Text('Pengajuan pembelian gagal dimuat.'));
              if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
              final requests = snapshot.data!;
              final filtered = requests.where((request) {
                final statusMatch = request.status == _status;
                final searchMatch = request.itemName.toLowerCase().contains(_search.toLowerCase());
                return statusMatch && searchMatch;
              }).toList();

              return ListView(
                padding: const EdgeInsets.fromLTRB(18, 18, 18, 90),
                children: [
                  TextField(
                    controller: _searchController,
                    onChanged: (value) => setState(() => _search = value),
                    decoration: InputDecoration(
                      hintText: 'Cari nama bahan...',
                      prefixIcon: const Icon(Icons.search),
                      filled: true,
                      fillColor: const Color(0xFFF0F2F0),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(13), borderSide: BorderSide.none),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      _statusTab('pending', 'Menunggu'),
                      _statusTab('approved', 'Disetujui'),
                      _statusTab('rejected', 'Ditolak'),
                    ],
                  ),
                  const SizedBox(height: 16),
                  if (filtered.isEmpty)
                    _emptyMessage('Belum ada pengajuan pada kategori ini.')
                  else
                    ...filtered.map((request) => _requestCard(request)),
                  if (requests.any((request) => request.status == 'received')) ...[
                    const SizedBox(height: 12),
                    const Text('Barang yang sudah diterima dapat dilihat di menu Barang Masuk.', style: TextStyle(color: Colors.grey, fontSize: 12)),
                  ],
                ],
              );
            },
          ),
        );
      },
    );
  }

  Widget _pendingCount(String userId) {
    return StreamBuilder<List<PurchaseRequestModel>>(
      stream: _service.getRequestsByUser(userId),
      builder: (context, snapshot) {
        final count = snapshot.data?.where((item) => item.status == 'pending').length ?? 0;
        return Text('$count menunggu', style: const TextStyle(fontSize: 12, color: _warehouseGreen, fontWeight: FontWeight.w700));
      },
    );
  }

  Widget _statusTab(String value, String label) {
    final selected = _status == value;
    return Expanded(
      child: InkWell(
        onTap: () => setState(() => _status = value),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(border: Border(bottom: BorderSide(color: selected ? _warehouseGreen : Colors.transparent, width: 2))),
          child: Text(label, textAlign: TextAlign.center, style: TextStyle(color: selected ? _warehouseGreen : Colors.grey.shade600, fontWeight: selected ? FontWeight.w800 : FontWeight.w500, fontSize: 12)),
        ),
      ),
    );
  }

  Widget _requestCard(PurchaseRequestModel request) {
    final statusLabel = switch (request.status) {
      'pending' => 'Menunggu',
      'approved' => 'Disetujui',
      'rejected' => 'Ditolak',
      'received' => 'Diterima',
      _ => request.status,
    };
    final color = request.status == 'approved' ? Colors.green : request.status == 'rejected' ? Colors.red : Colors.orange;
    return Card(
      color: Colors.white,
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15), side: const BorderSide(color: Color(0xFFE8EBE8))),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        leading: const CircleAvatar(backgroundColor: Color(0xFFEAF4EE), child: Icon(Icons.inventory_2_outlined, color: _warehouseGreen)),
        title: Text(request.itemName, style: const TextStyle(fontWeight: FontWeight.w800)),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 5),
          child: Text('${_dateText(request.createdAt)}\n${request.requestNumber}', style: TextStyle(color: Colors.grey.shade600, fontSize: 11)),
        ),
        isThreeLine: true,
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text('${_displayQuantity(request.quantity, request.unit)} ${_displayUnit(request.unit)}', style: const TextStyle(fontWeight: FontWeight.w800)),
            const SizedBox(height: 6),
            Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4), decoration: BoxDecoration(color: color.withValues(alpha: .12), borderRadius: BorderRadius.circular(7)), child: Text(statusLabel, style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.w700))),
          ],
        ),
      ),
    );
  }

  Future<void> _openCreateForm(BuildContext context) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      builder: (_) => const _CreatePurchaseRequestSheet(),
    );
  }
}

class _CreatePurchaseRequestSheet extends StatefulWidget {
  const _CreatePurchaseRequestSheet();

  @override
  State<_CreatePurchaseRequestSheet> createState() => _CreatePurchaseRequestSheetState();
}

class _CreatePurchaseRequestSheetState extends State<_CreatePurchaseRequestSheet> {
  final IngredientService _ingredientService = IngredientService();
  final PurchaseRequestService _requestService = PurchaseRequestService();
  final TextEditingController _quantityController = TextEditingController();
  final TextEditingController _reasonController = TextEditingController();
  IngredientModel? _selectedIngredient;
  bool _submitting = false;

  @override
  void dispose() {
    _quantityController.dispose();
    _reasonController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 22, 20, bottomInset + 20),
      child: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Ajukan Permintaan', style: TextStyle(fontSize: 21, fontWeight: FontWeight.w800)),
              const SizedBox(height: 20),
              const Text('Nama Bahan', style: TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              StreamBuilder<List<IngredientModel>>(
                stream: _ingredientService.getActiveIngredients(),
                builder: (context, snapshot) {
                  if (!snapshot.hasData) return const LinearProgressIndicator();
                  final ingredients = snapshot.data!;
                  return DropdownButtonFormField<IngredientModel>(
                    value: _selectedIngredient,
                    isExpanded: true,
                    decoration: const InputDecoration(hintText: 'Pilih bahan', border: OutlineInputBorder()),
                    items: ingredients.map((item) => DropdownMenuItem(value: item, child: Text(item.name, overflow: TextOverflow.ellipsis))).toList(),
                    onChanged: _submitting ? null : (value) => setState(() => _selectedIngredient = value),
                  );
                },
              ),
              const SizedBox(height: 16),
              const Text('Jumlah Diajukan', style: TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              TextField(
                controller: _quantityController,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(hintText: 'Masukkan jumlah', suffixText: _selectedIngredient == null ? 'Satuan' : _displayUnit(_selectedIngredient!.unit), border: const OutlineInputBorder()),
              ),
              const SizedBox(height: 16),
              const Text('Catatan / Alasan', style: TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              TextField(
                controller: _reasonController,
                maxLines: 3,
                decoration: const InputDecoration(hintText: 'Contoh: Stok hampir habis dan dibutuhkan segera', border: OutlineInputBorder()),
              ),
              const SizedBox(height: 22),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _submitting ? null : _submit,
                  style: ElevatedButton.styleFrom(backgroundColor: _warehouseGreen, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 15)),
                  child: _submitting ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Text('Kirim Permintaan'),
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(width: double.infinity, child: TextButton(onPressed: _submitting ? null : () => Navigator.pop(context), child: const Text('Batalkan Permintaan', style: TextStyle(color: Colors.red)))),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _submit() async {
    final ingredient = _selectedIngredient;
    final quantity = double.tryParse(_quantityController.text.trim().replaceAll(',', '.'));
    final reason = _reasonController.text.trim();

    if (ingredient == null) {
      _showMessage('Pilih bahan terlebih dahulu.');
      return;
    }
    if (quantity == null || !quantity.isFinite || quantity <= 0) {
      _showMessage('Jumlah harus berupa angka lebih dari 0.');
      return;
    }
    if (reason.isEmpty) {
      _showMessage('Alasan pengajuan wajib diisi.');
      return;
    }

    setState(() => _submitting = true);
    try {
      final quantityInBaseUnit = (ingredient.unit == 'gram' || ingredient.unit == 'ml')
          ? quantity * 1000
          : quantity;
      await _requestService.createPurchaseRequest(
        itemId: ingredient.id,
        itemName: ingredient.name,
        quantity: quantityInBaseUnit,
        unit: ingredient.unit,
        reason: reason,
      );
      if (!mounted) return;
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Pengajuan pembelian berhasil dikirim.')));
    } catch (error) {
      _showMessage('Pengajuan gagal: $error');
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }
}

class WarehouseIncomingGoodsPage extends StatelessWidget {
  const WarehouseIncomingGoodsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final profileFuture = AuthService().getCurrentUserProfile();
    return FutureBuilder<UserModel?>(
      future: profileFuture,
      builder: (context, profileSnapshot) {
        if (profileSnapshot.hasError) return Scaffold(appBar: AppBar(title: const Text('Barang Masuk')), body: const Center(child: Text('Profil pengguna gagal dimuat.')));
        if (profileSnapshot.connectionState == ConnectionState.waiting) return Scaffold(appBar: AppBar(title: const Text('Barang Masuk')), body: const Center(child: CircularProgressIndicator()));
        final user = profileSnapshot.data;
        if (user == null) return Scaffold(appBar: AppBar(title: const Text('Barang Masuk')), body: const Center(child: Text('Profil pengguna tidak ditemukan.')));
        return Scaffold(
          backgroundColor: _warehouseBackground,
          appBar: AppBar(title: const Text('Barang Masuk', style: TextStyle(fontWeight: FontWeight.w800)), backgroundColor: Colors.white, foregroundColor: const Color(0xFF202522), elevation: 0),
          body: ListView(
            padding: const EdgeInsets.all(18),
            children: [
              const Text('Pembelian yang siap diterima', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
              const SizedBox(height: 10),
              StreamBuilder<List<PurchaseRequestModel>>(
                stream: PurchaseRequestService().getRequestsByUser(user.uid),
                builder: (context, snapshot) {
                  if (snapshot.hasError) return const Text('Data pembelian gagal dimuat.');
                  if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
                  final approved = snapshot.data!.where((item) => item.status == 'approved').toList();
                  if (approved.isEmpty) return _emptyMessage('Tidak ada pembelian yang menunggu penerimaan.');
                  return Column(children: approved.map((request) => _approvedPurchaseCard(context, request)).toList());
                },
              ),
              const SizedBox(height: 22),
              const Text('Riwayat barang masuk', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
              const SizedBox(height: 10),
              StreamBuilder<List<StockMovementModel>>(
                stream: StockMovementService().getMovementsByType('purchase_in'),
                builder: (context, snapshot) {
                  if (snapshot.hasError) return const Text('Riwayat barang masuk gagal dimuat.');
                  if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
                  final movements = snapshot.data!.where((item) => item.toLocation == 'Gudang Utama').toList();
                  if (movements.isEmpty) return _emptyMessage('Belum ada barang masuk yang tercatat.');
                  return Column(children: movements.map((movement) => _movementCard(movement)).toList());
                },
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _approvedPurchaseCard(BuildContext context, PurchaseRequestModel request) {
    return Card(
      color: Colors.white,
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 9),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14), side: const BorderSide(color: Color(0xFFE8EBE8))),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(request.itemName, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
            const SizedBox(height: 5),
            Text('${_displayQuantity(request.quantity, request.unit)} ${_displayUnit(request.unit)} • Disetujui Owner', style: TextStyle(color: Colors.grey.shade600, fontSize: 12)),
            if ((request.approvalNotes ?? '').isNotEmpty) ...[
              const SizedBox(height: 5),
              Text('Catatan: ${request.approvalNotes}', style: const TextStyle(fontSize: 12)),
            ],
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => _confirmReceive(context, request),
                style: ElevatedButton.styleFrom(backgroundColor: _warehouseGreen, foregroundColor: Colors.white),
                child: const Text('Catat Barang Diterima'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _movementCard(StockMovementModel movement) {
    return Card(
      color: Colors.white,
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: const CircleAvatar(backgroundColor: Color(0xFFEAF4EE), child: Icon(Icons.inventory_rounded, color: _warehouseGreen)),
        title: Text(movement.itemName, style: const TextStyle(fontWeight: FontWeight.w700)),
        subtitle: Text(_dateText(movement.createdAt)),
        trailing: Text('+${_quantityText(movement.quantity)} ${movement.unit}', style: const TextStyle(color: _warehouseGreen, fontWeight: FontWeight.w800)),
      ),
    );
  }

  Future<void> _confirmReceive(BuildContext context, PurchaseRequestModel request) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Konfirmasi Barang Masuk'),
        content: Text('Pastikan ${_displayQuantity(request.quantity, request.unit)} ${_displayUnit(request.unit)} ${request.itemName} sudah benar-benar diterima.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Batal')),
          FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('Ya, Terima')),
        ],
      ),
    );
    if (confirmed != true) return;

    try {
      await StockTransactionService().receivePurchase(requestId: request.id);
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Barang berhasil dicatat masuk ke Gudang Utama.')));
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Penerimaan gagal: $error')));
    }
  }
}

Widget _emptyMessage(String message) {
  return Container(
    width: double.infinity,
    padding: const EdgeInsets.all(22),
    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: const Color(0xFFE8EBE8))),
    child: Text(message, textAlign: TextAlign.center, style: TextStyle(color: Colors.grey.shade600)),
  );
}

String _dateText(DateTime? value) {
  if (value == null) return 'Waktu tidak tersedia';
  const months = ['Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', 'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'];
  return '${value.day} ${months[value.month - 1]}, ${value.hour.toString().padLeft(2, '0')}.${value.minute.toString().padLeft(2, '0')}';
}

String _quantityText(double value) => value == value.roundToDouble() ? value.toInt().toString() : value.toStringAsFixed(1);

String _displayQuantity(double quantity, String unit) {
  final value = (unit == 'gram' || unit == 'ml') ? quantity / 1000 : quantity;
  return _quantityText(value);
}

String _displayUnit(String unit) {
  if (unit == 'gram') return 'Kg';
  if (unit == 'ml') return 'L';
  return unit;
}
