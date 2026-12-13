import 'dart:io';

import 'package:fintrack/app.dart';
import 'package:fintrack/core/providers.dart';
import 'package:fintrack/core/sync/sync_models.dart';
import 'package:fintrack/features/categories/data/category_models.dart';
import 'package:fintrack/features/receipts/data/pending_receipts.dart';
import 'package:fintrack/features/receipts/data/receipt_scanner.dart';
import 'package:fintrack/features/receipts/data/receipt_storage.dart';
import 'package:fintrack/features/receipts/logic/receipt_providers.dart';
import 'package:fintrack/features/receipts/logic/receipt_uploader.dart';
import 'package:fintrack/features/transactions/data/mock_transaction_repository.dart';
import 'package:fintrack/features/transactions/data/transaction_models.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeScanner implements ReceiptScanner {
  @override
  Future<ReceiptScan?> scan(ReceiptSource source) async =>
      const ReceiptScan(text: 'SHOP\nTOTAL 45.50', imagePath: '/fake/receipt.jpg');
}

void main() {
  group('uploader', () {
    late MockTransactionRepository transactions;
    late InMemoryPendingReceipts pending;
    late MockReceiptStorage storage;
    late ReceiptUploader uploader;
    var now = DateTime(2026, 12, 13, 12);
    String? user;

    setUp(() {
      now = DateTime(2026, 12, 13, 12);
      user = 'u1';
      transactions = MockTransactionRepository();
      pending = InMemoryPendingReceipts(clock: () => now);
      storage = MockReceiptStorage();
      uploader = ReceiptUploader(
        pending: pending,
        storage: storage,
        transactions: transactions,
        userId: () => user,
        clock: () => now,
      );
    });

    Future<String> addTransaction() async => (await transactions.add(
          AppTransaction(
            id: '',
            walletId: 'w-cash',
            type: EntryType.expense,
            amount: 10,
            note: 'x',
            occurredAt: now,
          ),
        ))
            .id;

    Future<void> keep(String id, [String userId = 'u1']) =>
        pending.keep(userId: userId, transactionId: id, photoPath: '/tmp/photo.jpg');

    test('uploads into the user\'s folder and links the transaction', () async {
      final id = await addTransaction();
      await keep(id);

      expect(await uploader.run(), 1);

      final path = 'u1/${id}__${now.millisecondsSinceEpoch}.jpg';
      expect(storage.uploaded, [path]);
      final saved = (await transactions.getById(id))!;
      expect(saved.receiptUrl, path);
      expect(saved.amount, 10);
      expect(saved.note, 'x');
      expect(await pending.list('u1'), isEmpty);
    });

    test('offline: the photo stays and goes up later', () async {
      final id = await addTransaction();
      await keep(id);
      storage.failWith = const RemoteUnavailable('no internet');

      expect(await uploader.run(), 0);
      expect(await pending.list('u1'), hasLength(1));
      expect((await transactions.getById(id))!.receiptUrl, isNull);

      storage.failWith = null;
      expect(await uploader.run(), 1);
    });

    test('a refused upload is kept', () async {
      await keep(await addTransaction());
      storage.failWith = const RemoteRejected('not allowed');

      expect(await uploader.run(), 0);
      expect(await pending.list('u1'), hasLength(1));
    });

    test('another account on the phone does not upload it', () async {
      await keep(await addTransaction());
      user = 'u2';
      expect(await uploader.run(), 0);
      user = null;
      expect(await uploader.run(), 0);
      expect(storage.uploaded, isEmpty);
    });

    test('a missing transaction keeps its photo for 30 days', () async {
      await keep('gone');
      expect(await uploader.run(), 0);
      expect(await pending.list('u1'), hasLength(1));

      now = now.add(const Duration(days: 31));
      await uploader.run();
      expect(await pending.list('u1'), isEmpty);
      expect(storage.uploaded, isEmpty);
    });
  });

  test('the file queue keeps a copy and replaces an older photo', () async {
    final root = await Directory.systemTemp.createTemp('receipts');
    addTearDown(() => root.delete(recursive: true));
    final photo = await File('${root.path}/shot.png').writeAsBytes([1, 2, 3]);
    final queue = FilePendingReceipts(() async => root);

    await queue.keep(userId: 'u1', transactionId: 'a-b', photoPath: photo.path);
    await Future<void>.delayed(const Duration(milliseconds: 5));
    await queue.keep(userId: 'u1', transactionId: 'a-b', photoPath: photo.path);
    await photo.delete(); // the camera's temporary file goes away

    final waiting = await queue.list('u1');
    expect(waiting, hasLength(1));
    expect(waiting.single.transactionId, 'a-b');
    expect(waiting.single.fileName, endsWith('.png'));
    expect(await File(waiting.single.localPath).readAsBytes(), [1, 2, 3]);
    expect(await queue.list('u2'), isEmpty);

    await queue.remove(waiting.single);
    expect(await queue.list('u1'), isEmpty);
  });

  testWidgets('saving a scanned receipt uploads its photo', (tester) async {
    tester.view.physicalSize = const Size(800, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final storage = MockReceiptStorage();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          useMocksProvider.overrideWithValue(true),
          receiptScannerProvider.overrideWithValue(_FakeScanner()),
          receiptStorageProvider.overrideWithValue(storage),
        ],
        child: const FinTrackApp(),
      ),
    );
    await tester.pumpAndSettle();

    Future<void> tap(Finder finder) async {
      await tester.tap(finder);
      await tester.pumpAndSettle();
    }

    await tap(find.byKey(const Key('home-add-transaction')));
    await tap(find.byKey(const Key('scan-receipt')));
    await tap(find.byKey(const Key('receipt-gallery')));
    await tap(find.byKey(const Key('receipt-use')));
    expect(find.byKey(const Key('receipt-attached')), findsOneWidget);

    await tap(find.widgetWithText(ChoiceChip, 'Food & Drinks'));
    await tap(find.byKey(const Key('tx-save')));
    expect(storage.uploaded, hasLength(1));

    // Opening it again shows that it has a receipt.
    await tap(find.text('SHOP'));
    expect(find.text('Receipt photo saved'), findsOneWidget);
  });
}
