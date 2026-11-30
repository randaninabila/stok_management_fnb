import 'package:flutter/material.dart';

import '../../services/ingredient_management_service.dart';
import '../../utils/app_colors.dart';
import '../../utils/app_formatters.dart';
import '../../utils/stock_status.dart';
import '../../widgets/owner_widgets.dart';
import 'owner_data.dart';
import 'owner_ingredient_form_page.dart';

class OwnerIngredientDetailPage extends StatefulWidget {
  const OwnerIngredientDetailPage({
    super.key,
    required this.store,
    required this.itemId,
    required this.onSelectTab,
  });

  final OwnerDataStore store;
  final String itemId;
  final ValueChanged<int> onSelectTab;

  @override
  State<OwnerIngredientDetailPage> createState() =>
      _OwnerIngredientDetailPageState();
}

class _OwnerIngredientDetailPageState extends State<OwnerIngredientDetailPage> {
  final IngredientManagementService _service = IngredientManagementService();

  bool _isDeleting = false;

  int _locationOrder(String location) {
    if (location == kLocationGudang) return 0;
    if (location == kLocationDapur) return 1;
    return 2;
  }

  void _openEdit() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => OwnerIngredientFormPage(
          store: widget.store,
          itemId: widget.itemId,
          onSelectTab: widget.onSelectTab,
        ),
      ),
    );
  }

  Future<void> _delete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => const _DeleteDialog(),
    );

    if (confirmed != true || !mounted) return;

    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);

    setState(() => _isDeleting = true);

    try {
      await _service.archiveIngredient(widget.itemId);

      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Bahan berhasil dihapus.'),
            backgroundColor: AppColors.ownerPrimary,
            behavior: SnackBarBehavior.floating,
          ),
        );

      if (mounted) {
        navigator.pop();
      }
    } catch (error) {
      final message = error is IngredientManagementException
          ? error.message
          : 'Gagal menghapus bahan. Silakan coba lagi.';

      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(message),
            backgroundColor: AppColors.ownerDanger,
            behavior: SnackBarBehavior.floating,
          ),
        );

      if (mounted) {
        setState(() => _isDeleting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return OwnerTheme(
      child: Scaffold(
        body: SafeArea(
          bottom: false,
          child: Column(
            children: [
              OwnerSubHeader(
                title: 'Detail Bahan',
                trailing: IconButton(
                  onPressed: _openEdit,
                  icon: const Icon(
                    Icons.edit_outlined,
                    size: 22,
                    color: AppColors.ownerText,
                  ),
                ),
              ),
              Expanded(
                child: ListenableBuilder(
                  listenable: widget.store,
                  builder: (context, _) => _buildBody(),
                ),
              ),
            ],
          ),
        ),
        bottomNavigationBar: OwnerBottomNav(
          currentIndex: 1,
          onTap: widget.onSelectTab,
        ),
      ),
    );
  }

  Widget _buildBody() {
    final store = widget.store;
    final itemId = widget.itemId;

    final entries =
        store.inventory.where((entry) => entry.itemId == itemId).toList();

    if (entries.isEmpty) {
      return const OwnerStateMessage(
        icon: Icons.inventory_2_outlined,
        message: 'Data stok bahan ini tidak ditemukan.',
      );
    }

    entries.sort(
      (a, b) =>
          _locationOrder(a.location).compareTo(_locationOrder(b.location)),
    );

    final ingredient = store.ingredientById(itemId);
    final name = ingredient?.name ?? entries.first.itemName;
    final category = ingredient?.category ?? '';
    final unit = entries.first.unit;

    final total = entries.fold<double>(
      0,
      (sum, entry) => sum + entry.quantity,
    );

    final status = worstStatus(
      entries.map(
        (entry) => stockStatusOf(
          quantity: entry.quantity,
          minimumStock: entry.minimumStock,
        ),
      ),
    );

    final statusLabel = status == StockStatus.aman ? 'Tersedia' : status.label;

    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(24, 16, 24, 16),
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: OwnerItemIcon(
                  icon: iconForCategory(category, entries.first.itemType),
                  size: 56,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                name,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  color: AppColors.ownerText,
                ),
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      category.isEmpty ? '-' : category,
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.ownerMuted,
                      ),
                    ),
                  ),
                  OwnerTextBadge(
                    label: statusLabel,
                    foreground: stockStatusColor(status),
                    background: stockStatusBackground(status),
                    fontSize: 11,
                  ),
                ],
              ),
              const SizedBox(height: 20),
              const Divider(height: 1, color: AppColors.ownerBorder),
              const SizedBox(height: 20),
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Total Stok',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: AppColors.ownerText,
                      ),
                    ),
                  ),
                  Text(
                    AppFormatters.quantity(total, unit),
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      color: AppColors.ownerText,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              const Text(
                'RINCIAN LOKASI',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.8,
                  color: AppColors.ownerMuted,
                ),
              ),
              const SizedBox(height: 8),
              ...entries.map((entry) {
                final isGudang = entry.location == kLocationGudang;

                return Container(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  decoration: const BoxDecoration(
                    border: Border(
                      bottom: BorderSide(color: AppColors.ownerBorder),
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: isGudang
                              ? AppColors.ownerPrimary
                              : AppColors.ownerMuted,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          entry.location,
                          style: const TextStyle(
                            fontSize: 15,
                            color: AppColors.ownerText,
                          ),
                        ),
                      ),
                      Text(
                        AppFormatters.quantity(entry.quantity, entry.unit),
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: AppColors.ownerText,
                        ),
                      ),
                    ],
                  ),
                );
              }),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 12),
          child: Column(
            children: [
              OwnerPrimaryButton(
                label: 'Edit Bahan',
                onPressed: _isDeleting ? null : _openEdit,
              ),
              const SizedBox(height: 4),
              TextButton(
                onPressed: _isDeleting ? null : _delete,
                child: _isDeleting
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppColors.ownerDanger,
                        ),
                      )
                    : const Text(
                        'Hapus Bahan',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: AppColors.ownerDanger,
                        ),
                      ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// Dialog hapus sesuai desain (Batal merah muda, Ya hijau).
class _DeleteDialog extends StatelessWidget {
  const _DeleteDialog();

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
      ),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Hapus Bahan',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: AppColors.ownerText,
              ),
            ),
            const SizedBox(height: 10),
            const Text(
              'Bahan akan disembunyikan dari daftar stok. '
              'Riwayat transaksi tetap tersimpan.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: AppColors.ownerMuted),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: SizedBox(
                    height: 48,
                    child: TextButton(
                      onPressed: () => Navigator.pop(context, false),
                      style: TextButton.styleFrom(
                        backgroundColor: AppColors.ownerDangerSoft,
                        foregroundColor: AppColors.ownerDanger,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text(
                        'Batal',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: SizedBox(
                    height: 48,
                    child: ElevatedButton(
                      onPressed: () => Navigator.pop(context, true),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.ownerPrimary,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text(
                        'Ya',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}