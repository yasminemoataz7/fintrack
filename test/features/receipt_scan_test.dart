import 'package:fintrack/app.dart';
import 'package:fintrack/core/providers.dart';
import 'package:fintrack/features/receipts/data/receipt_scanner.dart';
import 'package:fintrack/features/receipts/logic/receipt_providers.dart';
import 'package:fintrack/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// Returns [text] as if it was read from a photo; [text] null = the user
/// closed the camera, [error] = the photo could not be read.
class _FakeScanner implements ReceiptScanner {
  _FakeScanner({this.text, this.error});

  final String? text;
  final Object? error;

  @override
  Future<ReceiptScan?> scan(ReceiptSource source) async {
    if (error != null) throw error!;
    return text == null ? null : ReceiptScan(text: text!, imagePath: '/fake/receipt.jpg');
  }
}

void main() {
  final t = lookupAppLocalizations(const Locale('en'));

  String today() {
    final d = DateTime.now();
    return '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';
  }

  Future<void> openAddScreen(WidgetTester tester, ReceiptScanner scanner) async {
    tester.view.physicalSize = const Size(800, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          useMocksProvider.overrideWithValue(true),
          receiptScannerProvider.overrideWithValue(scanner),
        ],
        child: const FinTrackApp(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('home-add-transaction')));
    await tester.pumpAndSettle();
  }

  Future<void> scan(WidgetTester tester) async {
    await tester.tap(find.byKey(const Key('scan-receipt')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('receipt-gallery')));
    await tester.pumpAndSettle();
  }

  String fieldText(WidgetTester tester, Key key) =>
      tester.widget<TextFormField>(find.byKey(key)).controller!.text;

  testWidgets('scans a receipt, lets the user check it, fills the form and saves', (tester) async {
    await openAddScreen(
      tester,
      _FakeScanner(text: 'KOSHARY TAHRIR\nDate ${today()}\nSubtotal 40.00\nTOTAL 45.50\n'),
    );
    await scan(tester);

    // What was found is shown for checking, and can be corrected.
    expect(find.text(t.receiptConfirmTitle), findsOneWidget);
    expect(fieldText(tester, const Key('receipt-amount')), '45.50');
    expect(fieldText(tester, const Key('receipt-merchant')), 'KOSHARY TAHRIR');
    await tester.enterText(find.byKey(const Key('receipt-amount')), '46');
    await tester.tap(find.byKey(const Key('receipt-use')));
    await tester.pumpAndSettle();

    expect(fieldText(tester, const Key('tx-amount')), '46');
    expect(fieldText(tester, const Key('tx-note')), 'KOSHARY TAHRIR');

    await tester.tap(find.widgetWithText(ChoiceChip, 'Food & Drinks'));
    await tester.pump();
    await tester.tap(find.byKey(const Key('tx-save')));
    await tester.pumpAndSettle();
    expect(find.text('KOSHARY TAHRIR'), findsOneWidget);
  });

  testWidgets('no amount found: says so and needs one typed in', (tester) async {
    await openAddScreen(tester, _FakeScanner(text: 'Some shop\nThank you'));
    await scan(tester);

    expect(find.text(t.receiptNoAmount), findsOneWidget);
    await tester.tap(find.byKey(const Key('receipt-use')));
    await tester.pumpAndSettle();
    expect(find.text(t.receiptConfirmTitle), findsOneWidget); // still open

    await tester.enterText(find.byKey(const Key('receipt-amount')), '12.5');
    await tester.tap(find.byKey(const Key('receipt-use')));
    await tester.pumpAndSettle();
    expect(fieldText(tester, const Key('tx-amount')), '12.50');
  });

  testWidgets('closing the camera changes nothing', (tester) async {
    await openAddScreen(tester, _FakeScanner());
    await tester.enterText(find.byKey(const Key('tx-amount')), '10');
    await scan(tester);

    expect(find.text(t.receiptConfirmTitle), findsNothing);
    expect(fieldText(tester, const Key('tx-amount')), '10');
  });

  testWidgets('a photo that cannot be read gives a friendly message', (tester) async {
    await openAddScreen(tester, _FakeScanner(error: Exception('camera denied')));
    await scan(tester);

    expect(find.text(t.receiptScanFailed), findsOneWidget);
    expect(find.text(t.receiptConfirmTitle), findsNothing);
  });
}
