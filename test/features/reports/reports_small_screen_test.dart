import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'report_test_app.dart';

/// Keeps the Reports tab free of overflow on a small phone with large text.
///
/// 320x568 is the smallest common phone size (iPhone SE, 1st generation),
/// and 1.6 is a large accessibility text size. A layout overflow is
/// reported as an exception, so the test scrolls through the whole tab and
/// checks for one after every step.
void main() {
  const smallPhone = Size(320, 568);
  const largeText = 1.6;

  Future<void> expectNoOverflow(
    WidgetTester tester, {
    required Locale locale,
    required DateTime month,
  }) async {
    tester.platformDispatcher.textScaleFactorTestValue = largeText;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    await pumpReportsScreen(
      tester,
      locale: locale,
      month: month,
      logicalSize: smallPhone,
    );

    expect(tester.takeException(), isNull);

    final list = find.byType(ListView);
    expect(list, findsOneWidget);

    final position = tester
        .state<ScrollableState>(
          find.descendant(of: list, matching: find.byType(Scrollable)).first,
        )
        .position;

    // Scroll to the end one screen at a time, so every card and chart is
    // built and laid out at least once.
    var steps = 0;
    while (position.pixels < position.maxScrollExtent && steps < 50) {
      await tester.drag(list, const Offset(0, -300));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      steps++;
    }

    expect(position.pixels, position.maxScrollExtent);
  }

  for (final locale in const [Locale('en'), Locale('ar')]) {
    group('Reports at 320x568 with 160% text (${locale.languageCode})', () {
      testWidgets('this month, with the forecast card', (tester) async {
        await expectNoOverflow(tester, locale: locale, month: currentMonth);
      });

      testWidgets('last month', (tester) async {
        await expectNoOverflow(tester, locale: locale, month: previousMonth);
      });

      testWidgets('a month with no transactions', (tester) async {
        await expectNoOverflow(tester, locale: locale, month: emptyMonth);
      });
    });
  }
}
