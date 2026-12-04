import 'package:flutter_test/flutter_test.dart';
import 'package:testing_lab/security/app_config.dart';

void main() {
  group('NetworkSecurity & URL Validation Tests (OWASP M5)', () {
    test('isSecureUrl menerima protokol HTTPS', () {
      expect(AppConfig.isSecureUrl('https://api.polinema.ac.id/v1/tasks'), isTrue);
      expect(AppConfig.isSecureUrl('https://staging-api.polinema.ac.id'), isTrue);
    });

    test('isSecureUrl menolak protokol HTTP unencrypted cleartext', () {
      expect(AppConfig.isSecureUrl('http://insecure-api.polinema.ac.id/v1'), isFalse);
      expect(AppConfig.isSecureUrl('ftp://ftp.polinema.ac.id/files'), isFalse);
    });

    test('isSecureUrl menolak URL dengan format tidak valid', () {
      expect(AppConfig.isSecureUrl('not-a-valid-url'), isFalse);
    });

    test('hasForbiddenQueryParameters mendeteksi parameter token atau secret di query string', () {
      expect(
        AppConfig.hasForbiddenQueryParameters('https://api.polinema.ac.id/v1/tasks?token=secret123'),
        isTrue,
      );
      expect(
        AppConfig.hasForbiddenQueryParameters('https://api.polinema.ac.id/v1/tasks?access_token=jwt_xyz'),
        isTrue,
      );
      expect(
        AppConfig.hasForbiddenQueryParameters('https://api.polinema.ac.id/v1/tasks?password=admin'),
        isTrue,
      );
    });

    test('hasForbiddenQueryParameters mengizinkan query parameter aman non-sensitif', () {
      expect(
        AppConfig.hasForbiddenQueryParameters('https://api.polinema.ac.id/v1/tasks?page=1&limit=20&filter=active'),
        isFalse,
      );
    });
  });
}
