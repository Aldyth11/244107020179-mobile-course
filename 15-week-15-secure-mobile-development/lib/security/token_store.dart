import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Abstraksi penyimpanan token dan kredensial sesi yang aman.
/// Mengikuti prinsip OWASP M1 & M9 untuk memisahkan logika penyimpanan
/// dari implementasi platform tertentu sehingga mudah diuji (testable).
abstract interface class TokenStore {
  Future<void> save(String access, String refresh);
  Future<String?> readAccess();
  Future<String?> readRefresh();
  Future<void> clear();
  Future<bool> hasValidSession();
}

/// Implementasi produksi menggunakan [FlutterSecureStorage] yang terintegrasi
/// dengan Android Keystore (EncryptedSharedPreferences) dan iOS Keychain.
class SecureTokenStore implements TokenStore {
  SecureTokenStore({FlutterSecureStorage? storage})
      : _storage = storage ??
            const FlutterSecureStorage(
              aOptions: AndroidOptions(),
              iOptions: IOSOptions(
                accessibility: KeychainAccessibility.first_unlock,
              ),
            );

  final FlutterSecureStorage _storage;

  static const String _accessKey = 'sec_access_token_v1';
  static const String _refreshKey = 'sec_refresh_token_v1';

  @override
  Future<void> save(String access, String refresh) async {
    await _storage.write(key: _accessKey, value: access);
    await _storage.write(key: _refreshKey, value: refresh);
  }

  @override
  Future<String?> readAccess() async {
    try {
      return await _storage.read(key: _accessKey);
    } catch (e) {
      debugPrint('Error reading access token from secure storage: $e');
      return null;
    }
  }

  @override
  Future<String?> readRefresh() async {
    try {
      return await _storage.read(key: _refreshKey);
    } catch (e) {
      debugPrint('Error reading refresh token from secure storage: $e');
      return null;
    }
  }

  @override
  Future<void> clear() async {
    await _storage.delete(key: _accessKey);
    await _storage.delete(key: _refreshKey);
  }

  @override
  Future<bool> hasValidSession() async {
    final token = await readAccess();
    return token != null && token.isNotEmpty;
  }
}

/// Implementasi in-memory untuk pengujian unit dan mock environment
/// tanpa dependensi pada platform channel Keystore/Keychain.
class FakeTokenStore implements TokenStore {
  String? _access;
  String? _refresh;

  @override
  Future<void> save(String access, String refresh) async {
    _access = access;
    _refresh = refresh;
  }

  @override
  Future<String?> readAccess() async => _access;

  @override
  Future<String?> readRefresh() async => _refresh;

  @override
  Future<void> clear() async {
    _access = null;
    _refresh = null;
  }

  @override
  Future<bool> hasValidSession() async =>
      _access != null && _access!.isNotEmpty;
}
