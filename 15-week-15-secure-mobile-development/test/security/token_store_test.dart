import 'package:flutter_test/flutter_test.dart';
import 'package:testing_lab/security/token_store.dart';

void main() {
  group('TokenStore & Secure Session Tests (OWASP M1, M9)', () {
    late TokenStore tokenStore;

    setUp(() {
      tokenStore = FakeTokenStore();
    });

    test('kondisi awal: belum ada sesi dan pembacaan token bernilai null', () async {
      expect(await tokenStore.hasValidSession(), isFalse);
      expect(await tokenStore.readAccess(), isNull);
      expect(await tokenStore.readRefresh(), isNull);
    });

    test('login menyimpan access token dan refresh token dengan benar', () async {
      const access = 'mock.jwt.access_token_123';
      const refresh = 'mock.refresh_token_456';

      await tokenStore.save(access, refresh);

      expect(await tokenStore.hasValidSession(), isTrue);
      expect(await tokenStore.readAccess(), equals(access));
      expect(await tokenStore.readRefresh(), equals(refresh));
    });

    test('logout membersihkan seluruh token dan mengubah sesi menjadi tidak valid', () async {
      await tokenStore.save('access', 'refresh');
      expect(await tokenStore.hasValidSession(), isTrue);

      await tokenStore.clear();

      expect(await tokenStore.hasValidSession(), isFalse);
      expect(await tokenStore.readAccess(), isNull);
      expect(await tokenStore.readRefresh(), isNull);
    });

    test('pengujian negatif: penyimpanan token kosong tidak dianggap sebagai sesi valid', () async {
      await tokenStore.save('', '');
      expect(await tokenStore.hasValidSession(), isFalse);
    });
  });
}
