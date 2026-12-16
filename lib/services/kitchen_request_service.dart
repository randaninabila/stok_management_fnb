import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';

import '../models/kitchen_request_model.dart';

class KitchenRequestService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseFunctions _functions =
      FirebaseFunctions.instanceFor(region: 'asia-southeast2');

  CollectionReference<Map<String, dynamic>> get _collection =>
      _firestore.collection('kitchen_requests');

  Future<Map<String, dynamic>> _call(
    String functionName,
    Map<String, dynamic> payload,
  ) async {
    try {
      final callable = _functions.httpsCallable(functionName);
      final result = await callable.call<Map<String, dynamic>>(payload);
      final data = result.data;
      if (data['success'] != true) {
        throw Exception(
          data['message'] ?? 'Operasi gagal ($functionName).',
        );
      }
      return data;
    } on FirebaseFunctionsException catch (e) {
      throw Exception(
        e.message ?? 'Terjadi kesalahan pada server ($functionName).',
      );
    }
  }

  // Mengambil seluruh permintaan bahan dapur secara realtime (tanpa composite index).
  Stream<List<KitchenRequestModel>> getAllRequests() {
    return _collection.snapshots().map((snapshot) {
      final list = snapshot.docs
          .map((doc) => KitchenRequestModel.fromMap(doc.id, doc.data()))
          .toList();
      list.sort(
        (a, b) => (b.createdAt ?? DateTime(2000))
            .compareTo(a.createdAt ?? DateTime(2000)),
      );
      return list;
    });
  }

  Future<KitchenRequestModel?> getRequestById(String requestId) async {
    final doc = await _collection.doc(requestId).get();
    if (!doc.exists || doc.data() == null) return null;
    return KitchenRequestModel.fromMap(doc.id, doc.data()!);
  }

  Future<String> createKitchenRequest({
    required String itemId,
    required double quantity,
    String notes = '',
  }) async {
    if (itemId.trim().isEmpty) {
      throw ArgumentError('Bahan wajib dipilih.');
    }
    if (!quantity.isFinite || quantity <= 0) {
      throw ArgumentError('Jumlah permintaan harus lebih dari 0.');
    }

    final data = await _call('createKitchenRequest', {
      'itemId': itemId.trim(),
      'quantity': quantity,
      'notes': notes.trim(),
    });
    return (data['requestId'] as String?) ?? '';
  }

  Future<void> sendKitchenRequest({
    required String requestId,
    String processNotes = '',
  }) async {
    await _call('sendKitchenRequest', {
      'requestId': requestId,
      'processNotes': processNotes.trim(),
    });
  }

  Future<void> rejectKitchenRequest({
    required String requestId,
    required String processNotes,
  }) async {
    if (processNotes.trim().isEmpty) {
      throw ArgumentError('Alasan penolakan wajib diisi.');
    }
    await _call('rejectKitchenRequest', {
      'requestId': requestId,
      'processNotes': processNotes.trim(),
    });
  }

  Future<void> cancelKitchenRequest({
    required String requestId,
  }) async {
    await _call('cancelKitchenRequest', {
      'requestId': requestId,
    });
  }

  Future<void> confirmKitchenReceipt({
    required String requestId,
  }) async {
    await _call('confirmKitchenReceipt', {
      'requestId': requestId,
    });
  }
}
