import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

import '../../../core/providers.dart';
import '../data/exchange_rate_service.dart';

/// Currencies a student is likely to be paid in.
const convertibleCurrencies = ['USD', 'EUR', 'GBP', 'SAR', 'AED'];

final exchangeRateServiceProvider = Provider<ExchangeRateService>((ref) {
  if (ref.watch(useMocksProvider)) return MockExchangeRateService();
  final client = http.Client();
  ref.onDispose(client.close);
  return HttpExchangeRateService(client);
});
