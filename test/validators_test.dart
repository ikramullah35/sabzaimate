import 'package:flutter_test/flutter_test.dart';
import 'package:my_app/core/utils/validators.dart';

void main() {
  group('Validators.name', () {
    test('rejects empty names', () {
      expect(Validators.name(''), 'Please enter your full name.');
      expect(Validators.name('   '), 'Please enter your full name.');
    });
    test('rejects a single character', () {
      expect(Validators.name('A'), isNotNull);
    });
    test('accepts a normal name', () {
      expect(Validators.name('Ali Khan'), isNull);
    });
  });

  group('Validators.email', () {
    test('rejects empty/invalid email', () {
      expect(Validators.email(''), 'Email address is required.');
      expect(Validators.email('not-an-email'), isNotNull);
    });
    test('accepts valid email', () {
      expect(Validators.email('ali@example.com'), isNull);
    });
  });

  group('Validators.password', () {
    test('rejects empty/short password', () {
      expect(Validators.password(''), 'Password is required.');
      expect(Validators.password('12345'), isNotNull);
    });
    test('accepts valid password', () {
      expect(Validators.password('123456'), isNull);
    });
  });

  group('Validators.confirmPassword', () {
    test('rejects mismatch', () {
      expect(Validators.confirmPassword('123456', '654321'), isNotNull);
    });
    test('accepts match', () {
      expect(Validators.confirmPassword('123456', '123456'), isNull);
    });
  });
}
