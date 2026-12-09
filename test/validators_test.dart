import 'package:flutter_test/flutter_test.dart';
import 'package:my_app/core/utils/validators.dart';

void main() {
  group('Validators.normalizeMobile', () {
    test('accepts national format with a leading zero', () {
      expect(Validators.normalizeMobile('0300 1234567'), '3001234567');
    });

    test('accepts +92 international format', () {
      expect(Validators.normalizeMobile('+92 300 1234567'), '3001234567');
    });

    test('accepts plain ten digit format', () {
      expect(Validators.normalizeMobile('3001234567'), '3001234567');
    });

    test('strips the 0092 prefix', () {
      expect(Validators.normalizeMobile('0092 300 1234567'), '3001234567');
    });
  });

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

  group('Validators.mobile', () {
    test('rejects empty input', () {
      expect(Validators.mobile(''), 'Mobile number is required.');
    });

    test('rejects an invalid number', () {
      expect(Validators.mobile('12345'), isNotNull);
      expect(Validators.mobile('2001234567'), isNotNull);
    });

    test('accepts valid Pakistani formats', () {
      expect(Validators.mobile('3001234567'), isNull);
      expect(Validators.mobile('0300 1234567'), isNull);
      expect(Validators.mobile('+92 300 1234567'), isNull);
    });
  });

  group('Validators.otp', () {
    test('rejects empty and short codes', () {
      expect(Validators.otp(''), 'Please enter the OTP.');
      expect(Validators.otp('123'), isNotNull);
    });

    test('accepts a six digit code', () {
      expect(Validators.otp('123456'), isNull);
    });
  });

  group('Validators.formatMobile', () {
    test('formats a mobile number for display', () {
      expect(
        Validators.formatMobile('03001234567'),
        '+92 300 1234567',
      );
    });
  });
}
