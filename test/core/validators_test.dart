import 'package:fintrack/core/validation/validators.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Validators.amount', () {
    test('accepts positive amounts with up to 2 decimals', () {
      expect(Validators.amount('10'), isNull);
      expect(Validators.amount('10.5'), isNull);
      expect(Validators.amount('10.55'), isNull);
    });

    test('rejects empty, zero, negative and 3 decimals', () {
      expect(Validators.amount(''), isNotNull);
      expect(Validators.amount('0'), isNotNull);
      expect(Validators.amount('-5'), isNotNull);
      expect(Validators.amount('1.234'), isNotNull);
      expect(Validators.amount('abc'), isNotNull);
    });
  });

  test('Egyptian phone numbers', () {
    expect(Validators.egyptianPhone(''), isNull); // optional
    expect(Validators.egyptianPhone('1012345678'), isNull);
    expect(Validators.egyptianPhone('01112345678'), isNull);
    expect(Validators.egyptianPhone('12345'), isNotNull);
    expect(Validators.toEgyptE164('01012345678'), '+201012345678');
  });

  test('date in the future is rejected', () {
    expect(Validators.notInFuture(DateTime.now().add(const Duration(days: 1))), isNotNull);
    expect(Validators.notInFuture(DateTime.now().subtract(const Duration(days: 1))), isNull);
  });
}
