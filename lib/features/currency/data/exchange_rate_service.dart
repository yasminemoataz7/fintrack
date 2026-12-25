import 'dart:convert';

import 'package:http/http.dart' as http;

/// The value of one unit of [base] in Egyptian pounds.
class ExchangeRate {
  const ExchangeRate({required this.base, required this.egpPerUnit, required this.updatedAt});

  final String base;
  final double egpPerUnit;
  final DateTime updatedAt;

  /// Parses the answer of `GET /v6/latest/<base>`. Throws a
  /// [FormatException] when it is not what was expected.
  factory ExchangeRate.fromJson(Map<String, dynamic> json) {
    if (json['result'] != 'success') throw const FormatException('The rate service refused');
    final base = json['base_code'];
    final rates = json['rates'];
    final seconds = json['time_last_update_unix'];
    final egp = rates is Map ? rates['EGP'] : null;
    if (base is! String || egp is! num || egp <= 0 || seconds is! int) {
      throw const FormatException('Unexpected answer from the rate service');
    }
    return ExchangeRate(
      base: base,
      egpPerUnit: egp.toDouble(),
      updatedAt: DateTime.fromMillisecondsSinceEpoch(seconds * 1000, isUtc: true),
    );
  }
}

/// Why a rate could not be fetched, so the screen can say something useful.
enum RateProblem { noConnection, badAnswer }

class RateException implements Exception {
  const RateException(this.problem);

  final RateProblem problem;
}

abstract class ExchangeRateService {
  /// Throws a [RateException].
  Future<ExchangeRate> rateToEgp(String currency);
}

/// The free REST API of exchangerate-api.com: no key and no account.
class HttpExchangeRateService implements ExchangeRateService {
  HttpExchangeRateService(this._client, {this.timeout = const Duration(seconds: 10)});

  final http.Client _client;
  final Duration timeout;

  @override
  Future<ExchangeRate> rateToEgp(String currency) async {
    final http.Response response;
    try {
      response = await _client
          .get(Uri.https('open.er-api.com', '/v6/latest/$currency'))
          .timeout(timeout);
    } catch (_) {
      // Offline, DNS failure or the timeout above.
      throw const RateException(RateProblem.noConnection);
    }
    // 429 (too many requests) and server errors land here.
    if (response.statusCode != 200) throw const RateException(RateProblem.badAnswer);
    try {
      return ExchangeRate.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
    } catch (_) {
      throw const RateException(RateProblem.badAnswer);
    }
  }
}

/// Mock mode and tests: fixed rates, no network.
class MockExchangeRateService implements ExchangeRateService {
  static const _rates = {'USD': 50.0, 'EUR': 55.0, 'GBP': 64.0, 'SAR': 13.3, 'AED': 13.6};

  /// Set to make every request fail with this.
  RateProblem? failWith;

  @override
  Future<ExchangeRate> rateToEgp(String currency) async {
    if (failWith != null) throw RateException(failWith!);
    return ExchangeRate(
      base: currency,
      egpPerUnit: _rates[currency]!,
      updatedAt: DateTime.utc(2026),
    );
  }
}
