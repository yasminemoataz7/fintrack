import 'dart:convert';

import 'package:fintrack/app.dart';
import 'package:fintrack/core/providers.dart';
import 'package:fintrack/features/currency/data/exchange_rate_service.dart';
import 'package:fintrack/features/currency/logic/currency_providers.dart';
import 'package:fintrack/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  String body({String result = 'success', Object? egp = 53.5}) => jsonEncode({
        'result': result,
        'base_code': 'USD',
        'time_last_update_unix': 1798156951,
        'rates': {'USD': 1, 'EGP': egp},
      });

  Matcher throwsProblem(RateProblem p) =>
      throwsA(isA<RateException>().having((e) => e.problem, 'problem', p));

  Future<ExchangeRate> fetch(Future<http.Response> Function(http.Request) handler) =>
      HttpExchangeRateService(MockClient(handler)).rateToEgp('USD');

  group('HttpExchangeRateService', () {
    test('asks for the currency and reads the pound rate', () async {
      late Uri asked;
      final rate = await fetch((request) async {
        asked = request.url;
        return http.Response(body(), 200);
      });
      expect(asked.toString(), 'https://open.er-api.com/v6/latest/USD');
      expect(rate.egpPerUnit, 53.5);
      expect(rate.updatedAt.year, 2026);
    });

    test('a failed request means no connection', () {
      expect(
        fetch((_) async => throw http.ClientException('offline')),
        throwsProblem(RateProblem.noConnection),
      );
    });

    test('a slow server counts as no connection', () {
      final service = HttpExchangeRateService(
        MockClient((_) async {
          await Future<void>.delayed(const Duration(milliseconds: 200));
          return http.Response(body(), 200);
        }),
        timeout: const Duration(milliseconds: 10),
      );
      expect(service.rateToEgp('USD'), throwsProblem(RateProblem.noConnection));
    });

    test('bad status, bad JSON, refusal and a missing rate are bad answers', () async {
      for (final response in [
        http.Response('too many requests', 429),
        http.Response('<html>', 200),
        http.Response(body(result: 'error'), 200),
        http.Response(body(egp: null), 200),
      ]) {
        await expectLater(fetch((_) async => response), throwsProblem(RateProblem.badAnswer));
      }
    });
  });

  group('converter sheet', () {
    final t = lookupAppLocalizations(const Locale('en'));

    Future<void> open(WidgetTester tester, MockExchangeRateService service) async {
      tester.view.physicalSize = const Size(800, 1800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            useMocksProvider.overrideWithValue(true),
            exchangeRateServiceProvider.overrideWithValue(service),
          ],
          child: const FinTrackApp(),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('home-add-transaction')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('tx-convert')));
      await tester.pumpAndSettle();
    }

    Future<void> convert(WidgetTester tester, String amount) async {
      await tester.enterText(find.byKey(const Key('convert-amount')), amount);
      await tester.tap(find.byKey(const Key('convert-run')));
      await tester.pumpAndSettle();
    }

    testWidgets('the converted amount fills the amount field', (tester) async {
      await open(tester, MockExchangeRateService());
      await convert(tester, '10');
      await tester.tap(find.byKey(const Key('convert-use')));
      await tester.pumpAndSettle();
      final field = tester.widget<TextFormField>(find.byKey(const Key('tx-amount')));
      expect(field.controller!.text, '500');
    });

    testWidgets('shows why it failed', (tester) async {
      await open(tester, MockExchangeRateService()..failWith = RateProblem.noConnection);
      await convert(tester, '10');
      expect(find.text(t.rateNoConnection), findsOneWidget);
      expect(find.byKey(const Key('convert-use')), findsNothing);
    });

    testWidgets('needs a number, and changing it drops the old result', (tester) async {
      await open(tester, MockExchangeRateService());
      await convert(tester, '');
      expect(find.text('Enter an amount'), findsOneWidget);
      await convert(tester, '10');
      expect(find.byKey(const Key('convert-result')), findsOneWidget);
      await tester.enterText(find.byKey(const Key('convert-amount')), '11');
      await tester.pump();
      expect(find.byKey(const Key('convert-result')), findsNothing);
    });
  });
}
