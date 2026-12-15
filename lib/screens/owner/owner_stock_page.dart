import 'package:flutter/material.dart';

import '../../utils/app_colors.dart';
import '../../utils/app_formatters.dart';
import '../../utils/stock_status.dart';
import '../../widgets/owner_widgets.dart';
import 'owner_data.dart';
import 'owner_ingredient_form_page.dart';
import 'owner_ingredient_detail_page.dart';

class OwnerStockPage extends StatefulWidget {
  const OwnerStockPage({
    super.key,
    required this.store,
    required this.onSelectTab,
  });

  final OwnerDataStore store;
  final ValueChanged<int> onSelectTab;

  @override
  State<OwnerStockPage> createState() => _OwnerStockPageState();
}

class _OwnerStockPageState extends State<OwnerStockPage> {
  final TextEditingController _searchController = TextEditingController();

  String _query = '';
  String? _location; // null = semua lokasi
  StockStatus? _statusFilter; // null = semua status

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _openDetail(StockRow row) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => OwnerIngredientDetailPage(
          store: widget.store,
          itemId: row.itemId,
          onSelectTab: widget.onSelectTab,
        ),
      ),
    );
  }
    void _openAddForm() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => OwnerIngredientFormPage(
          store: widget.store,
          onSelectTab: widget.onSelectTab,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.store,
      builder: (context, _) {
        return Column(
          children: [
            const OwnerHeader(),
            Expanded(child: _buildBody()),
          ],
        );
      },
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

    final rows = buildStockRows(
      inventory: store.inventory,
      ingredients: store.ingredients,
      location: _location,
    );

    final query = _query.trim().toLowerCase();

    final searched = query.isEmpty
        ? rows
        : rows
            .where((row) => row.itemName.toLowerCase().contains(query))
            .toList();

    final counts = <StockStatus, int>{
      for (final status in StockStatus.values)
        status: searched.where((row) => row.status == status).length,
    };

    final visible = _statusFilter == null
        ? searched
        : searched.where((row) => row.status == _statusFilter).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
      children: [
        const OwnerPageTitle(title: 'Persediaan Bahan'),
        const SizedBox(height: 16),
        TextField(
          controller: _searchController,
          onChanged: (value) => setState(() => _query = value),
          style: const TextStyle(fontSize: 14, color: AppColors.ownerText),
          decoration: InputDecoration(
            hintText: 'Cari nama bahan...',
            hintStyle: const TextStyle(
              fontSize: 14,
              color: AppColors.ownerMuted,
            ),
            prefixIcon: const Icon(
              Icons.search,
              size: 20,
              color: AppColors.ownerMuted,
            ),
            filled: true,
            fillColor: AppColors.ownerSurface,
            contentPadding: const EdgeInsets.symmetric(vertical: 14),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide.none,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide.none,
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(
                color: AppColors.ownerPrimary,
                width: 1.2,
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            _LocationChip(
              label: 'Semua',
              selected: _location == null,
              onTap: () => setState(() => _location = null),
            ),
            const SizedBox(width: 8),
            _LocationChip(
              label: 'Gudang',
              selected: _location == kLocationGudang,
              onTap: () => setState(() => _location = kLocationGudang),
            ),
            const SizedBox(width: 8),
            _LocationChip(
              label: 'Dapur',
              selected: _location == kLocationDapur,
              onTap: () => setState(() => _location = kLocationDapur),
            ),
          ],
        ),
        const SizedBox(height: 14),
        _AddIngredientButton(onPressed: _openAddForm),
        const SizedBox(height: 14),
        _StatusTabs(
          selected: _statusFilter,
          counts: counts,
          onChanged: (status) => setState(() => _statusFilter = status),
        ),
        const SizedBox(height: 14),
        if (visible.isEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 40),
            child: OwnerStateMessage(
              icon: Icons.inventory_2_outlined,
              message: store.inventory.isEmpty
                  ? 'Belum ada data stok. Jalankan inisialisasi data master '
                      'dari halaman Profil.'
                  : 'Tidak ada bahan yang cocok.',
            ),
          )
        else
          OwnerCard(
            child: Column(
              children: [
                for (var i = 0; i < visible.length; i++) ...[
                  if (i > 0)
                    const Divider(height: 1, color: AppColors.ownerBorder),
                  _StockTile(
                    row: visible[i],
                    onTap: () => _openDetail(visible[i]),
                  ),
                ],
              ],
            ),
          ),
      ],
    );
  }
}

class _LocationChip extends StatelessWidget {
  const _LocationChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        height: 34,
        padding: const EdgeInsets.symmetric(horizontal: 18),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? AppColors.ownerPrimary : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected ? AppColors.ownerPrimary : AppColors.ownerBorder,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
            color: selected ? Colors.white : AppColors.ownerMuted,
          ),
        ),
      ),
    );
  }
}

class _StatusTabs extends StatelessWidget {
  const _StatusTabs({
    required this.selected,
    required this.counts,
    required this.onChanged,
  });

  final StockStatus? selected;
  final Map<StockStatus, int> counts;
  final ValueChanged<StockStatus?> onChanged;

  @override
  Widget build(BuildContext context) {
    return OwnerCard(
      child: Row(
        children: StockStatus.values.map((status) {
          final isSelected = selected == status;
          final color = stockStatusColor(status);

          return Expanded(
            child: InkWell(
              onTap: () => onChanged(isSelected ? null : status),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 11),
                decoration: BoxDecoration(
                  border: Border(
                    bottom: BorderSide(
                      color: isSelected ? color : Colors.transparent,
                      width: 2,
                    ),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: color,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        '${status.label} (${counts[status] ?? 0})',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: isSelected ? color : AppColors.ownerText,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _StockTile extends StatelessWidget {
  const _StockTile({required this.row, required this.onTap});

  final StockRow row;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            OwnerItemIcon(
              icon: iconForCategory(row.category, row.itemType),
              status: row.status,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                row.itemName,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppColors.ownerText,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  AppFormatters.quantity(row.quantity, row.unit),
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: stockStatusColor(row.status),
                  ),
                ),
                const SizedBox(height: 4),
                OwnerStatusBadge(status: row.status),
              ],
            ),
            const SizedBox(width: 4),
            const Icon(
              Icons.chevron_right,
              size: 20,
              color: AppColors.ownerMuted,
            ),
          ],
        ),
      ),
    );
  }
}

class _AddIngredientButton extends StatelessWidget {
  const _AddIngredientButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 48,
      child: ElevatedButton.icon(
        onPressed: onPressed,
        icon: const Icon(Icons.add, size: 20),
        label: const Text(
          'Tambah Bahan',
          style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.ownerPrimary,
          foregroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
    );
  }
}