import 'dart:io';
import 'package:dio/dio.dart';
import 'package:dio/io.dart';
import 'package:flutter/services.dart';
import 'package:testing_lab/security/app_config.dart';
import 'package:testing_lab/security/security_logger.dart';

/// Service untuk menangani keamanan komunikasi jaringan, penolakan cleartext traffic,
/// dan implementasi certificate pinning berlapis (OWASP M5).
class NetworkSecurityService {
  NetworkSecurityService._();
  static final NetworkSecurityService instance = NetworkSecurityService._();

  /// Membangun instance [Dio] yang dikonfigurasi dengan TLS Certificate Pinning.
  /// Menolak seluruh koneksi yang tidak menyajikan sertifikat CA yang dipercaya.
  Dio buildPinnedDio(List<int> pinnedCaBytes) {
    final context = SecurityContext(withTrustedRoots: false)
      ..setTrustedCertificatesBytes(pinnedCaBytes);

    final dio = Dio(
      BaseOptions(
        baseUrl: AppConfig.apiBaseUrl,
        connectTimeout: const Duration(seconds: 10),
        receiveTimeout: const Duration(seconds: 10),
      ),
    );

    dio.httpClientAdapter = IOHttpClientAdapter(
      createHttpClient: () {
        final client = HttpClient(context: context);
        // Menolak seluruh sertifikat tidak valid atau self-signed palsu
        client.badCertificateCallback = (cert, host, port) {
          SecurityLogger.log(
            'Peringatan Keamanan Jaringan: Percobaan koneksi sertifikat ditolak untuk host $host:$port',
            category: 'tls_pinning',
          );
          return false;
        };
        return client;
      },
    );

    // Tambahkan interceptor untuk sanitasi request/response logging
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          // Validasi keamanan URL
          if (!AppConfig.isSecureUrl(options.uri.toString())) {
            return handler.reject(
              DioException(
                requestOptions: options,
                error: 'Security Exception: Cleartext HTTP tidak diizinkan!',
                type: DioExceptionType.unknown,
              ),
            );
          }

          if (AppConfig.hasForbiddenQueryParameters(options.uri.toString())) {
            return handler.reject(
              DioException(
                requestOptions: options,
                error: 'Security Exception: Parameter kredensial dilarang pada URL query string!',
                type: DioExceptionType.unknown,
              ),
            );
          }

          SecurityLogger.log(
            'API Request -> ${options.method} ${options.path}',
            category: 'api_client',
          );
          return handler.next(options);
        },
        onResponse: (response, handler) {
          SecurityLogger.log(
            'API Response <- [${response.statusCode}] ${response.requestOptions.path}',
            category: 'api_client',
          );
          return handler.next(response);
        },
        onError: (DioException error, handler) {
          SecurityLogger.log(
            'API Error <- [${error.response?.statusCode}] ${error.message}',
            category: 'api_client',
          );
          return handler.next(error);
        },
      ),
    );

    return dio;
  }

  /// Memuat sertifikat CA lokal dari aset aplikasi
  Future<List<int>> loadLocalCaCert({String assetPath = 'assets/certs/api_ca.pem'}) async {
    try {
      final byteData = await rootBundle.load(assetPath);
      return byteData.buffer.asUint8List();
    } catch (e) {
      SecurityLogger.log('Gagal memuat cert aset: $e', category: 'cert_load');
      return [];
    }
  }
}
