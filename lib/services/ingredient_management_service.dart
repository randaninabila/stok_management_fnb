import 'package:cloud_firestore/cloud_firestore.dart';

import '../utils/stock_status.dart';
import 'menu_service.dart';
import 'recipe_service.dart';

// Error bisnis dengan pesan siap tampil ke pengguna.
class IngredientManagementException implements Exception {
  final String message;

  const IngredientManagementException(this.message);

  @override
  String toString() => message;
}

// Pengelolaan data master bahan oleh Owner.
// Operasi ini diizinkan langsung oleh Firestore Rules:
// - ingredients: create/update oleh Owner
// - inventory: create oleh Owner, update hanya minimumStock
// Perubahan jumlah stok TIDAK dilakukan di sini.
class IngredientManagementService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final RecipeService _recipeService = RecipeService();
  final MenuService _menuService = MenuService();

  CollectionReference<Map<String, dynamic>> get _ingredients =>
      _firestore.collection('ingredients');

  CollectionReference<Map<String, dynamic>> get _inventory =>
      _firestore.collection('inventory');

  // "Biji Kopi Arabica" -> "biji_kopi_arabica" (sama dengan pola ID seeder).
  static String slugify(String input) {
    final lower = input.trim().toLowerCase();
    final replaced = lower.replaceAll(RegExp(r'[^a-z0-9]+'), '_');
    return replaced.replaceAll(RegExp(r'^_+|_+$'), '');
  }

  bool _isValidAmount(double value) => value.isFinite && value >= 0;

  // Membuat 1 dokumen ingredients + 2 dokumen inventory secara atomik.
  // Mengembalikan ID bahan yang dibuat.
  Future<String> createIngredient({
    required String name,
    required String category,
    required String unit,
    required String itemType,
    required double gudangQuantity,
    required double dapurQuantity,
    required double gudangMinimum,
    required double dapurMinimum,
  }) async {
    final cleanName = name.trim();
    final cleanCategory = category.trim();
    final cleanUnit = unit.trim();

    if (cleanName.isEmpty) {
      throw const IngredientManagementException('Nama bahan wajib diisi.');
    }

    if (cleanCategory.isEmpty) {
      throw const IngredientManagementException('Kategori wajib diisi.');
    }

    if (cleanUnit.isEmpty) {
      throw const IngredientManagementException('Satuan wajib diisi.');
    }

    if (itemType != 'raw_material' && itemType != 'finished_good') {
      throw const IngredientManagementException('Jenis item tidak valid.');
    }

    if (!_isValidAmount(gudangQuantity) ||
        !_isValidAmount(dapurQuantity) ||
        !_isValidAmount(gudangMinimum) ||
        !_isValidAmount(dapurMinimum)) {
      throw const IngredientManagementException(
        'Jumlah stok harus berupa angka nol atau lebih.',
      );
    }

    final id = slugify(cleanName);

    if (id.isEmpty) {
      throw const IngredientManagementException(
        'Nama bahan harus mengandung huruf atau angka.',
      );
    }

    final ingredientRef = _ingredients.doc(id);
    final existing = await ingredientRef.get();

    if (existing.exists) {
      throw const IngredientManagementException(
        'Bahan dengan nama serupa sudah ada.',
      );
    }

    Map<String, dynamic> inventoryData({
      required String location,
      required double quantity,
      required double minimumStock,
    }) {
      return {
        'itemId': id,
        'itemName': cleanName,
        'itemType': itemType,
        'location': location,
        'quantity': quantity,
        'minimumStock': minimumStock,
        'unit': cleanUnit,
        'updatedAt': FieldValue.serverTimestamp(),
      };
    }

    final batch = _firestore.batch();

    batch.set(ingredientRef, {
      'name': cleanName,
      'category': cleanCategory,
      'unit': cleanUnit,
      'itemType': itemType,
      'isActive': true,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });

    batch.set(
      _inventory.doc('${id}_gudang_utama'),
      inventoryData(
        location: kLocationGudang,
        quantity: gudangQuantity,
        minimumStock: gudangMinimum,
      ),
    );

    batch.set(
      _inventory.doc('${id}_dapur'),
      inventoryData(
        location: kLocationDapur,
        quantity: dapurQuantity,
        minimumStock: dapurMinimum,
      ),
    );

    await batch.commit();

    return id;
  }

  // Mengubah kategori dan stok minimum.
  // minimumStockByInventoryId: ID dokumen inventory -> stok minimum baru.
  Future<void> updateIngredient({
    required String ingredientId,
    required String category,
    required Map<String, double> minimumStockByInventoryId,
  }) async {
    final cleanCategory = category.trim();

    if (cleanCategory.isEmpty) {
      throw const IngredientManagementException('Kategori wajib diisi.');
    }

    for (final value in minimumStockByInventoryId.values) {
      if (!_isValidAmount(value)) {
        throw const IngredientManagementException(
          'Stok minimum harus berupa angka nol atau lebih.',
        );
      }
    }

    final batch = _firestore.batch();

    batch.update(_ingredients.doc(ingredientId), {
      'category': cleanCategory,
      'updatedAt': FieldValue.serverTimestamp(),
    });

    minimumStockByInventoryId.forEach((inventoryId, minimumStock) {
      batch.update(_inventory.doc(inventoryId), {
        'minimumStock': minimumStock,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });

    await batch.commit();
  }

  // "Hapus" bahan = menandai isActive false (soft delete).
  // Dokumen inventory dan riwayat transaksi tetap utuh.
  Future<void> archiveIngredient(String ingredientId) async {
    final recipes = await _recipeService.getAllRecipes().first;

    final recipeNames = recipes
        .where(
          (recipe) => recipe.ingredients.any(
            (ingredient) => ingredient.ingredientId == ingredientId,
          ),
        )
        .map((recipe) => recipe.menuName)
        .toList();

    if (recipeNames.isNotEmpty) {
      final shown = recipeNames.take(3).join(', ');
      final suffix = recipeNames.length > 3 ? ', dan lainnya' : '';

      throw IngredientManagementException(
        'Bahan masih dipakai pada resep: $shown$suffix. '
        'Bahan tidak dapat dihapus.',
      );
    }

    final menus = await _menuService.getAllMenus().first;

    final linkedMenus = menus
        .where((menu) => menu.isFinishedGoods && menu.id == ingredientId)
        .toList();

    if (linkedMenus.isNotEmpty) {
      throw IngredientManagementException(
        'Barang jadi ini masih terhubung dengan menu '
        '"${linkedMenus.first.name}". Bahan tidak dapat dihapus.',
      );
    }

    await _ingredients.doc(ingredientId).update({
      'isActive': false,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }
}