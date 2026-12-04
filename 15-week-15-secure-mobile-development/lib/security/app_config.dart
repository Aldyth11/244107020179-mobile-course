/// Manajemen konfigurasi eksplisit dan pemisahan environment aplikasi.
/// Mematuhi rekomendasi OWASP Mobile Top 10 M1 & M8:
/// Nilai rahasia (secrets) tidak boleh di-hardcode ke dalam kode atau Dart define.
class AppConfig {
  AppConfig._();

  /// Base URL API yang diambil dari environment saat compile time (`--dart-define`).
  /// Default mengarah ke environment staging/mocking yang aman.
  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://staging-api.polinema.ac.id/v1',
  );

  /// Environment saat ini: development, staging, atau production.
  static const String environment = String.fromEnvironment(
    'APP_ENV',
    defaultValue: 'development',
  );

  /// Menandakan apakah aplikasi berjalan dalam mode produksi ketat.
  static bool get isProduction => environment.toLowerCase() == 'production';

  /// Validasi apakah base URL memenuhi standar keamanan (HTTPS).
  static bool isSecureUrl(String url) {
    final uri = Uri.tryParse(url);
    if (uri == null) return false;
    // Tolak protokol selain HTTPS untuk komunikasi produksi
    return uri.scheme.toLowerCase() == 'https';
  }

  /// Memeriksa apakah URL memiliki parameter sensitif yang terlarang
  /// (misal token atau password diletakkan pada query string).
  static bool hasForbiddenQueryParameters(String url) {
    final uri = Uri.tryParse(url);
    if (uri == null) return false;

    const forbiddenKeys = {'token', 'access_token', 'password', 'secret', 'key'};
    for (final key in uri.queryParameters.keys) {
      if (forbiddenKeys.contains(key.toLowerCase())) {
        return true;
      }
    }
    return false;
  }
}
