import 'package:cloud_firestore/cloud_firestore.dart';

class KitchenRequestModel {
  final String id;
  final String requestNumber;
  final String itemId;
  final String itemName;
  final double quantity;
  final String unit;
  final String notes;
  final String status; // 'menunggu' | 'dikirim' | 'diterima' | 'ditolak' | 'dibatalkan'
  final bool stockSent;
  final bool stockReceived;
  final String requestedBy;
  final String requestedByName;
  final String? processedBy;
  final String? processedByName;
  final String? processNotes;
  final String? receivedBy;
  final String? receivedByName;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final DateTime? sentAt;
  final DateTime? receivedAt;

  KitchenRequestModel({
    required this.id,
    required this.requestNumber,
    required this.itemId,
    required this.itemName,
    required this.quantity,
    required this.unit,
    required this.notes,
    required this.status,
    required this.stockSent,
    required this.stockReceived,
    required this.requestedBy,
    required this.requestedByName,
    this.processedBy,
    this.processedByName,
    this.processNotes,
    this.receivedBy,
    this.receivedByName,
    this.createdAt,
    this.updatedAt,
    this.sentAt,
    this.receivedAt,
  });

  factory KitchenRequestModel.fromMap(
    String documentId,
    Map<String, dynamic> map,
  ) {
    return KitchenRequestModel(
      id: documentId,
      requestNumber: map['requestNumber'] ?? '',
      itemId: map['itemId'] ?? '',
      itemName: map['itemName'] ?? '',
      quantity: (map['quantity'] as num?)?.toDouble() ?? 0,
      unit: map['unit'] ?? '',
      notes: map['notes'] ?? '',
      status: map['status'] ?? 'menunggu',
      stockSent: map['stockSent'] == true,
      stockReceived: map['stockReceived'] == true,
      requestedBy: map['requestedBy'] ?? '',
      requestedByName: map['requestedByName'] ?? '',
      processedBy: map['processedBy'] as String?,
      processedByName: map['processedByName'] as String?,
      processNotes: map['processNotes'] as String?,
      receivedBy: map['receivedBy'] as String?,
      receivedByName: map['receivedByName'] as String?,
      createdAt: (map['createdAt'] as Timestamp?)?.toDate(),
      updatedAt: (map['updatedAt'] as Timestamp?)?.toDate(),
      sentAt: (map['sentAt'] as Timestamp?)?.toDate(),
      receivedAt: (map['receivedAt'] as Timestamp?)?.toDate(),
    );
  }

  bool get isWaiting => status == 'menunggu';
  bool get isSent => status == 'dikirim';
  bool get isReceived => status == 'diterima';
  bool get isRejected => status == 'ditolak';
  bool get isCancelled => status == 'dibatalkan';
}
