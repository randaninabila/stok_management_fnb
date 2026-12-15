import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

import '../../models/ingredient_model.dart';
import '../../models/inventory_model.dart';
import '../../models/purchase_request_model.dart';
import '../../models/user_model.dart';
import '../../services/auth_service.dart';
import '../../services/ingredient_service.dart';
import '../../services/inventory_service.dart';
import '../../services/purchase_request_service.dart';

// Menyimpan data Firestore untuk seluruh halaman Owner.
// Setiap collection hanya di-subscribe satu kali.
class OwnerDataStore extends ChangeNotifier {
  OwnerDataStore() {
    _start();
  }

  final InventoryService _inventoryService = InventoryService();
  final IngredientService _ingredientService = IngredientService();
  final PurchaseRequestService _requestService = PurchaseRequestService();
  final AuthService _authService = AuthService();

  final List<StreamSubscription<dynamic>> _subscriptions = [];
  bool _disposed = false;

  List<InventoryModel> inventory = const [];
  List<IngredientModel> ingredients = const [];
  List<PurchaseRequestModel> requests = const [];
  UserModel? profile;

  bool _inventoryReady = false;
  bool _ingredientsReady = false;
  bool _requestsReady = false;

  String? errorMessage;

  bool get isLoading =>
      !(_inventoryReady && _ingredientsReady && _requestsReady);

  List<PurchaseRequestModel> get pendingRequests =>
      requests.where((request) => request.isPending).toList();

  IngredientModel? ingredientById(String id) {
    for (final ingredient in ingredients) {
      if (ingredient.id == id) return ingredient;
    }
    return null;
  }

  // Stok Gudang Utama untuk satu item (dipakai pada detail pengajuan).
  InventoryModel? warehouseStockOf(String itemId) {
    for (final document in inventory) {
      if (document.itemId == itemId && document.location == 'Gudang Utama') {
        return document;
      }
    }
    return null;
  }

  void _start() {
    errorMessage = null;

    _subscriptions.add(
      _inventoryService.getAllInventory().listen(
        (data) {
          inventory = data;
          _inventoryReady = true;
          _notify();
        },
        onError: (Object error) => _handleError(error),
      ),
    );

    _subscriptions.add(
      _ingredientService.getAllIngredients().listen(
        (data) {
          ingredients = data;
          _ingredientsReady = true;
          _notify();
        },
        onError: (Object error) => _handleError(error),
      ),
    );

    _subscriptions.add(
      _requestService.getAllRequests().listen(
        (data) {
          requests = data;
          _requestsReady = true;
          _notify();
        },
        onError: (Object error) => _handleError(error),
      ),
    );

    _loadProfile();
  }

  Future<void> _loadProfile() async {
    try {
      profile = await _authService.getCurrentUserProfile();
    } catch (_) {
      profile = null;
    }

    _notify();
  }

  void _handleError(Object error) {
    if (error is FirebaseException && error.code == 'permission-denied') {
      errorMessage =
          'Akses data ditolak. Periksa aturan Firestore dan role akun.';
    } else {
      errorMessage = 'Gagal memuat data. Periksa koneksi lalu coba lagi.';
    }

    _notify();
  }

  // Memuat ulang seluruh data setelah terjadi error.
  void retry() {
    for (final subscription in _subscriptions) {
      subscription.cancel();
    }
    _subscriptions.clear();

    _inventoryReady = false;
    _ingredientsReady = false;
    _requestsReady = false;

    _start();
    _notify();
  }

  void _notify() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;

    for (final subscription in _subscriptions) {
      subscription.cancel();
    }
    _subscriptions.clear();

    super.dispose();
  }
}