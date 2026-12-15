import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nutrack/models/kitchen_request_model.dart';
import 'package:nutrack/models/notification_model.dart';
import 'package:nutrack/screens/dapur/widgets/app_header.dart';
import 'package:nutrack/screens/dapur/widgets/status_pill.dart';

void main() {
  group('KitchenRequestModel', () {
    test('parses map and exposes status helpers correctly', () {
      final waiting = KitchenRequestModel.fromMap('req-1', {
        'requestNumber': 'KR-001',
        'itemId': 'item-1',
        'itemName': 'Biji Kopi Arabika',
        'quantity': 5,
        'unit': 'kg',
        'notes': 'Stok menipis',
        'status': 'menunggu',
        'stockSent': false,
        'stockReceived': false,
        'requestedBy': 'uid-dapur',
        'requestedByName': 'Staf Dapur',
      });

      expect(waiting.id, 'req-1');
      expect(waiting.requestNumber, 'KR-001');
      expect(waiting.quantity, 5.0);
      expect(waiting.isWaiting, isTrue);
      expect(waiting.isSent, isFalse);
      expect(waiting.isReceived, isFalse);

      final sent = KitchenRequestModel.fromMap('req-2', {
        'status': 'dikirim',
        'stockSent': true,
        'stockReceived': false,
      });
      expect(sent.isSent, isTrue);
      expect(sent.stockSent, isTrue);
      expect(sent.stockReceived, isFalse);

      final received = KitchenRequestModel.fromMap('req-3', {
        'status': 'diterima',
        'stockSent': true,
        'stockReceived': true,
      });
      expect(received.isReceived, isTrue);
      expect(received.stockReceived, isTrue);
    });
  });

  group('NotificationModel', () {
    test('parses recipientUid, reference, and read state', () {
      final notif = NotificationModel.fromMap('notif-1', {
        'recipientUid': 'uid-owner',
        'recipientRole': 'owner',
        'title': 'Pengajuan Pembelian Baru',
        'body': 'Gudang mengajukan pembelian Susu UHT.',
        'type': 'purchase_request_new',
        'referenceType': 'purchase_request',
        'referenceId': 'pr-123',
        'isRead': false,
        'createdBy': 'uid-gudang',
        'createdByName': 'Staf Gudang',
      });

      expect(notif.id, 'notif-1');
      expect(notif.recipientUid, 'uid-owner');
      expect(notif.recipientRole, 'owner');
      expect(notif.referenceType, 'purchase_request');
      expect(notif.referenceId, 'pr-123');
      expect(notif.isRead, isFalse);
    });
  });

  group('NuTrack Dapur Widgets', () {
    testWidgets('StatusPill renders kitchen request and stock labels', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: Column(
              children: [
                StatusPill(status: 'menunggu'),
                StatusPill(status: 'dikirim'),
                StatusPill(status: 'diterima'),
                StatusPill(status: 'Menipis'),
              ],
            ),
          ),
        ),
      );

      expect(find.text('Menunggu'), findsOneWidget);
      expect(find.text('Dikirim'), findsOneWidget);
      expect(find.text('Diterima'), findsOneWidget);
      expect(find.text('Menipis'), findsOneWidget);
    });

    testWidgets('AppHeader shows unread badge when notificationCount > 0', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: AppHeader(notificationCount: 4),
          ),
        ),
      );

      expect(find.text('Nutrack'), findsOneWidget);
      expect(find.text('4'), findsOneWidget);
    });

    testWidgets('AppHeader hides unread badge when notificationCount == 0', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: AppHeader(notificationCount: 0),
          ),
        ),
      );

      expect(find.text('Nutrack'), findsOneWidget);
      expect(find.text('0'), findsNothing);
    });
  });
}

