import 'package:flutter_test/flutter_test.dart';
import 'package:testing_lab/security/security_logger.dart';

void main() {
  group('SecurityLogger & Data Minimization Tests (OWASP M1, M6, UU PDP)', () {
    test('meredaksi Bearer token otentikasi dari string log', () {
      const rawLog = 'HTTP Header Authorization: Bearer eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.payload.sig';
      final sanitized = SecurityLogger.sanitize(rawLog);

      expect(sanitized, contains('Bearer [REDACTED_JWT_TOKEN]'));
      expect(sanitized, isNot(contains('eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9')));
    });

    test('meredaksi parameter password dan secret key', () {
      const rawLog = 'User login payload: password: mySecretPassword123, api_key: AIzaSyD98234712';
      final sanitized = SecurityLogger.sanitize(rawLog);

      expect(sanitized, contains('password: [REDACTED]'));
      expect(sanitized, contains('api_key: [REDACTED]'));
      expect(sanitized, isNot(contains('mySecretPassword123')));
      expect(sanitized, isNot(contains('AIzaSyD98234712')));
    });

    test('meredaksi 16 digit NIK atau Nomor Kartu Kredit/Debit', () {
      const rawLog = 'Verifikasi identitas NIK: 3507123456780001 untuk mahasiswa';
      final sanitized = SecurityLogger.sanitize(rawLog);

      expect(sanitized, contains('****************'));
      expect(sanitized, isNot(contains('3507123456780001')));
    });

    test('mempertahankan log non-sensitif tanpa perubahan', () {
      const rawLog = 'Screen task_list loaded with 15 items';
      final sanitized = SecurityLogger.sanitize(rawLog);

      expect(sanitized, equals(rawLog));
    });
  });
}
