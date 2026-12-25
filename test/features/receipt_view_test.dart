import 'package:fintrack/app.dart';
import 'package:fintrack/core/providers.dart';
import 'package:fintrack/features/receipts/data/receipt_scanner.dart';
import 'package:fintrack/features/receipts/data/receipt_storage.dart';
import 'package:fintrack/features/receipts/logic/receipt_providers.dart';
import 'package:fintrack/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeScanner implements ReceiptScanner {
  @override
  Future<ReceiptScan?> scan(ReceiptSource source) async =>
      const ReceiptScan(text: 'SHOP\nTOTAL 25.00', imagePath: '/fake/receipt.jpg');
}

void main() {
  Future<void> openApp(WidgetTester tester, Size size) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          useMocksProvider.overrideWithValue(true),
          receiptScannerProvider.overrideWithValue(_FakeScanner()),
        ],
        child: const FinTrackApp(),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('a scanned photo shows as a thumbnail until it is removed', (tester) async {
    await openApp(tester, const Size(800, 1800));
    await tester.tap(find.byKey(const Key('home-add-transaction')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('receipt-thumbnail')), findsNothing);

    await tester.tap(find.byKey(const Key('scan-receipt')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('receipt-gallery')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('receipt-use')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('receipt-thumbnail')), findsOneWidget);

    await tester.tap(find.byTooltip(lookupAppLocalizations(const Locale('en')).removeReceiptPhoto));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('receipt-thumbnail')), findsNothing);
  });

  group('saved receipt', () {
    ProviderContainer container() {
      final c = ProviderContainer(overrides: [useMocksProvider.overrideWithValue(true)]);
      addTearDown(c.dispose);
      return c;
    }

    Future<SavedReceipt?> read(ProviderContainer c, String? remotePath) {
      final provider = savedReceiptProvider((transactionId: 'tx1', remotePath: remotePath));
      c.listen(provider, (_, __) {});
      return c.read(provider.future);
    }

    test('nothing to show without a photo', () async {
      expect(await read(container(), null), isNull);
    });

    test('an uploaded receipt is read through a link', () async {
      final saved = await read(container(), 'u1/a.jpg');
      expect(saved!.url, endsWith('u1/a.jpg'));
      expect(saved.localPath, isNull);
    });

    test('a failed link is an error', () async {
      final c = container();
      (c.read(receiptStorageProvider) as MockReceiptStorage).failWith = StateError('offline');
      await expectLater(read(c, 'u1/a.jpg'), throwsStateError);
    });
  });

  testWidgets('Home can be pulled down to refresh', (tester) async {
    await openApp(tester, const Size(400, 800));
    await tester.fling(find.byKey(const Key('home-total')), const Offset(0, 400), 1000);
    await tester.pump();
    expect(find.byType(RefreshProgressIndicator), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.byType(RefreshProgressIndicator), findsNothing);
  });

  testWidgets('landscape puts the summary beside the list', (tester) async {
    await openApp(tester, const Size(800, 360));
    final total = tester.getTopLeft(find.byKey(const Key('home-total')));
    final list = tester.getTopLeft(find.byType(ListView));
    expect(total.dx, lessThan(list.dx));
    expect(tester.takeException(), isNull);
  });

  testWidgets('portrait keeps the summary at the top of the list', (tester) async {
    await openApp(tester, const Size(400, 800));
    expect(
      find.descendant(of: find.byType(ListView), matching: find.byKey(const Key('home-total'))),
      findsOneWidget,
    );
  });
}
