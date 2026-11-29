import 'package:fixly/core/utils/validators.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Validators.email', () {
    test('accepts valid emails', () {
      expect(Validators.email('moaz@fixly.com'), isNull);
    });
    test('rejects empty / malformed', () {
      expect(Validators.email(''), isNotNull);
      expect(Validators.email('moaz@'), isNotNull);
      expect(Validators.email('not-an-email'), isNotNull);
    });
  });

  group('Validators.phone', () {
    test('accepts Egyptian mobiles', () {
      expect(Validators.phone('01012345678'), isNull);
      expect(Validators.phone('+201112345678'), isNull);
      expect(Validators.phone('0151 234 5678'), isNull);
    });
    test('rejects others', () {
      expect(Validators.phone(''), isNotNull);
      expect(Validators.phone('01312345678'), isNotNull);
      expect(Validators.phone('12345'), isNotNull);
    });
  });

  group('Validators.password', () {
    test('enforces minimum length', () {
      expect(Validators.password(''), isNotNull);
      expect(Validators.password('1234567'), isNotNull);
      expect(Validators.password('12345678'), isNull);
    });
  });

  group('Validators.emailOrPhone', () {
    test('accepts either', () {
      expect(Validators.emailOrPhone('a@b.co'), isNull);
      expect(Validators.emailOrPhone('01012345678'), isNull);
    });
    test('rejects garbage', () {
      expect(Validators.emailOrPhone('abc'), isNotNull);
    });
  });
}
