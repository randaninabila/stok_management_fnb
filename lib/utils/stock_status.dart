import '../models/ingredient_model.dart';
import '../models/inventory_model.dart';

// Nama lokasi sesuai data aktual di Firestore.
const String kLocationGudang = 'Gudang Utama';
const String kLocationDapur = 'Dapur';

// Urutan enum = tingkat keparahan (aman paling ringan).
enum StockStatus { aman, menipis, habis }

extension StockStatusLabel on StockStatus {
  String get label {
    switch (this) {
      case StockStatus.aman:
        return 'Aman';
      case StockStatus.menipis:
        return 'Menipis';
      case StockStatus.habis:
        return 'Habis';
    }
  }
}

// Habis: stok 0. Menipis: stok <= minimum (sama dengan aturan backend).
StockStatus stockStatusOf({
  required double quantity,
  required double minimumStock,
}) {
  if (quantity <= 0) return StockStatus.habis;
  if (quantity <= minimumStock) return StockStatus.menipis;
  return StockStatus.aman;
}

StockStatus worstStatus(Iterable<StockStatus> statuses) {
  var worst = StockStatus.aman;

  for (final status in statuses) {
    if (status.index > worst.index) {
      worst = status;
    }
  }

  return worst;
}

// Satu baris tampilan stok.
// location == null berarti gabungan Gudang Utama + Dapur.
class StockRow {
  final String itemId;
  final String itemName;
  final String itemType;
  final String category;
  final String unit;
  final String? location;
  final double quantity;
  final double minimumStock;
  final StockStatus status;

  const StockRow({
    required this.itemId,
    required this.itemName,
    required this.itemType,
    required this.category,
    required this.unit,
    required this.location,
    required this.quantity,
    required this.minimumStock,
    required this.status,
  });
}

int _byName(StockRow a, StockRow b) {
  return a.itemName.toLowerCase().compareTo(b.itemName.toLowerCase());
}

// Menyusun baris stok dari dokumen inventory.
// Bahan yang ditandai tidak aktif pada koleksi ingredients disembunyikan.
List<StockRow> buildStockRows({
  required List<InventoryModel> inventory,
  required List<IngredientModel> ingredients,
  String? location,
}) {
  final ingredientById = <String, IngredientModel>{
    for (final ingredient in ingredients) ingredient.id: ingredient,
  };

  final visible = inventory.where((document) {
    final ingredient = ingredientById[document.itemId];
    return ingredient == null || ingredient.isActive;
  }).toList();

  if (location != null) {
    final rows = visible
        .where((document) => document.location == location)
        .map((document) {
      final ingredient = ingredientById[document.itemId];

      return StockRow(
        itemId: document.itemId,
        itemName: ingredient?.name ?? document.itemName,
        itemType: document.itemType,
        category: ingredient?.category ?? '',
        unit: document.unit,
        location: document.location,
        quantity: document.quantity,
        minimumStock: document.minimumStock,
        status: stockStatusOf(
          quantity: document.quantity,
          minimumStock: document.minimumStock,
        ),
      );
    }).toList();

    rows.sort(_byName);
    return rows;
  }

  final grouped = <String, List<InventoryModel>>{};

  for (final document in visible) {
    grouped.putIfAbsent(document.itemId, () => <InventoryModel>[]);
    grouped[document.itemId]!.add(document);
  }

  final rows = grouped.entries.map((entry) {
    final documents = entry.value;
    final first = documents.first;
    final ingredient = ingredientById[entry.key];

    return StockRow(
      itemId: entry.key,
      itemName: ingredient?.name ?? first.itemName,
      itemType: first.itemType,
      category: ingredient?.category ?? '',
      unit: first.unit,
      location: null,
      quantity: documents.fold<double>(
        0,
        (total, document) => total + document.quantity,
      ),
      minimumStock: documents.fold<double>(
        0,
        (total, document) => total + document.minimumStock,
      ),
      // Status terburuk di antara kedua lokasi.
      status: worstStatus(
        documents.map(
          (document) => stockStatusOf(
            quantity: document.quantity,
            minimumStock: document.minimumStock,
          ),
        ),
      ),
    );
  }).toList();

  rows.sort(_byName);
  return rows;
}

// Daftar stok menipis/habis per lokasi, yang paling parah di atas.
List<StockRow> buildLowStockRows({
  required List<InventoryModel> inventory,
  required List<IngredientModel> ingredients,
}) {
  final rows = <StockRow>[
    ...buildStockRows(
      inventory: inventory,
      ingredients: ingredients,
      location: kLocationGudang,
    ),
    ...buildStockRows(
      inventory: inventory,
      ingredients: ingredients,
      location: kLocationDapur,
    ),
  ].where((row) => row.status != StockStatus.aman).toList();

  double ratio(StockRow row) {
    if (row.minimumStock <= 0) return 0;
    return row.quantity / row.minimumStock;
  }

  rows.sort((a, b) {
    final bySeverity = b.status.index.compareTo(a.status.index);
    if (bySeverity != 0) return bySeverity;

    final byRatio = ratio(a).compareTo(ratio(b));
    if (byRatio != 0) return byRatio;

    return _byName(a, b);
  });

  return rows;
}

// Status ringkas satu lokasi untuk kartu di Beranda.
// null jika lokasi belum memiliki data.
StockStatus? locationStatus(List<StockRow> rows) {
  if (rows.isEmpty) return null;

  if (rows.every((row) => row.status == StockStatus.habis)) {
    return StockStatus.habis;
  }

  if (rows.any((row) => row.status != StockStatus.aman)) {
    return StockStatus.menipis;
  }

  return StockStatus.aman;
}