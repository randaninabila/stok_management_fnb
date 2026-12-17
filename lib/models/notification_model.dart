import 'package:cloud_firestore/cloud_firestore.dart';

class NotificationModel {
  final String id;
  final String recipientUid;
  final String recipientRole;
  final String title;
  final String body;
  final String type;
  final String referenceType;
  final String referenceId;
  final bool isRead;
  final DateTime? readAt;
  final String createdBy;
  final String createdByName;
  final DateTime? createdAt;

  NotificationModel({
    required this.id,
    required this.recipientUid,
    required this.recipientRole,
    required this.title,
    required this.body,
    required this.type,
    required this.referenceType,
    required this.referenceId,
    required this.isRead,
    this.readAt,
    required this.createdBy,
    required this.createdByName,
    this.createdAt,
  });

  factory NotificationModel.fromMap(
    String documentId,
    Map<String, dynamic> map,
  ) {
    return NotificationModel(
      id: documentId,
      recipientUid: map['recipientUid'] ?? '',
      recipientRole: map['recipientRole'] ?? '',
      title: map['title'] ?? '',
      body: map['body'] ?? '',
      type: map['type'] ?? '',
      referenceType: map['referenceType'] ?? '',
      referenceId: map['referenceId'] ?? '',
      isRead: map['isRead'] == true,
      readAt: (map['readAt'] as Timestamp?)?.toDate(),
      createdBy: map['createdBy'] ?? '',
      createdByName: map['createdByName'] ?? '',
      createdAt: (map['createdAt'] as Timestamp?)?.toDate(),
    );
  }
}
