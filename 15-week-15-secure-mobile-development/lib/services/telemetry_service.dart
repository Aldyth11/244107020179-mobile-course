import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';

/// Service untuk menangani telemetry, pengumpulan crash via Crashlytics,
/// dan pengiriman event penggunaan non-sensitif via Analytics.
class TelemetryService {
  TelemetryService._();
  static final TelemetryService instance = TelemetryService._();

  bool _isInitialized = false;
  bool _firebaseAvailable = false;
  final List<TelemetryLogEntry> _auditLogs = [];

  bool get isInitialized => _isInitialized;
  bool get isFirebaseAvailable => _firebaseAvailable;
  List<TelemetryLogEntry> get auditLogs => List.unmodifiable(_auditLogs);

  // Blacklist kata kunci sensitif agar PII tidak pernah terkirim ke server monitoring
  static const Set<String> _sensitiveKeyPatterns = {
    'email',
    'password',
    'token',
    'secret',
    'credential',
    'phone',
    'nik',
    'ktp',
    'card',
    'auth',
  };

  /// Inisialisasi Firebase Core, Crashlytics error handlers, dan Analytics
  Future<void> initialize({bool forceMock = false}) async {
    if (_isInitialized) return;

    if (!forceMock) {
      try {
        // Coba inisialisasi Firebase Core jika tersedia
        await Firebase.initializeApp();
        _firebaseAvailable = true;

        // Sambungkan FlutterError ke Crashlytics fatal error reporter
        FlutterError.onError = (FlutterErrorDetails details) {
          _recordInternal(
            type: TelemetryLogType.fatalCrash,
            name: details.exceptionAsString(),
            parameters: {'library': details.library ?? 'unknown'},
          );
          FirebaseCrashlytics.instance.recordFlutterFatalError(details);
        };

        // Sambungkan PlatformDispatcher ke Crashlytics unhandled error reporter
        PlatformDispatcher.instance.onError = (error, stack) {
          _recordInternal(
            type: TelemetryLogType.fatalCrash,
            name: error.toString(),
            parameters: {'source': 'PlatformDispatcher'},
          );
          FirebaseCrashlytics.instance.recordError(error, stack, fatal: true);
          return true;
        };

        // Aktifkan koleksi crashlytics
        await FirebaseCrashlytics.instance.setCrashlyticsCollectionEnabled(
          true,
        );
      } catch (e) {
        // Lingkungan testing atau offline tanpa Google Services JSON
        _firebaseAvailable = false;
        debugPrint(
          'Firebase not available in this environment. Telemetry fallback active: $e',
        );
      }
    }

    _isInitialized = true;
    _recordInternal(
      type: TelemetryLogType.event,
      name: 'telemetry_service_initialized',
      parameters: {
        'firebase_available': _firebaseAvailable,
        'app_version': '1.1.0+2',
      },
    );
  }

  /// Membersihkan/sanitasi parameter agar tidak ada data sensitif / PII yang terkirim
  Map<String, Object> sanitizeParameters(Map<String, Object>? parameters) {
    if (parameters == null) return {};
    final sanitized = <String, Object>{};

    parameters.forEach((key, value) {
      final lowerKey = key.toLowerCase();
      final isSensitive = _sensitiveKeyPatterns.any(lowerKey.contains);

      if (isSensitive) {
        sanitized[key] = '[REDACTED_SENSITIVE_DATA]';
      } else {
        sanitized[key] = value;
      }
    });

    return sanitized;
  }

  /// Mencatat event Analytics yang tidak sensitif
  Future<void> logEvent({
    required String name,
    Map<String, Object>? parameters,
  }) async {
    final sanitized = sanitizeParameters(parameters);

    _recordInternal(
      type: TelemetryLogType.event,
      name: name,
      parameters: sanitized,
    );

    if (_firebaseAvailable) {
      try {
        await FirebaseAnalytics.instance.logEvent(
          name: name,
          parameters: sanitized,
        );
      } catch (e) {
        debugPrint('Gagal mengirim event ke FirebaseAnalytics: $e');
      }
    }
  }

  /// Mengirimkan laporan error non-fatal buatan atau tertangkap ke Crashlytics
  Future<void> recordNonFatalError(
    dynamic exception,
    StackTrace? stack, {
    String? reason,
    Map<String, Object>? information,
  }) async {
    final sanitizedInfo = sanitizeParameters(information);
    final errorParams = <String, Object>{...sanitizedInfo};
    if (reason != null) {
      errorParams['reason'] = reason;
    }

    _recordInternal(
      type: TelemetryLogType.nonFatalError,
      name: exception.toString(),
      parameters: errorParams,
    );

    if (_firebaseAvailable) {
      try {
        if (reason != null) {
          await FirebaseCrashlytics.instance.log('Reason: $reason');
        }
        await FirebaseCrashlytics.instance.recordError(
          exception,
          stack,
          fatal: false,
          reason: reason,
        );
      } catch (e) {
        debugPrint('Gagal mencatat non-fatal error ke Crashlytics: $e');
      }
    }
  }

  /// Memicu crash fatal untuk pengujian perangkat uji (Step 6 Codelab)
  void triggerTestFatalCrash() {
    _recordInternal(
      type: TelemetryLogType.fatalCrash,
      name: 'FirebaseCrashlytics.testCrash()',
      parameters: {
        'reason': 'Simulasi crash fatal perangkat uji (Beta Candidate)',
      },
    );

    if (_firebaseAvailable) {
      FirebaseCrashlytics.instance.crash();
    } else {
      throw StateError(
        'Simulasi Fatal Crash untuk Pengujian Beta (Firebase Crashlytics)',
      );
    }
  }

  void _recordInternal({
    required TelemetryLogType type,
    required String name,
    required Map<String, Object> parameters,
  }) {
    _auditLogs.insert(
      0,
      TelemetryLogEntry(
        timestamp: DateTime.now(),
        type: type,
        name: name,
        parameters: parameters,
      ),
    );
    if (_auditLogs.length > 50) {
      _auditLogs.removeLast();
    }
  }

  void clearAuditLogs() {
    _auditLogs.clear();
  }
}

enum TelemetryLogType { event, nonFatalError, fatalCrash }

class TelemetryLogEntry {
  final DateTime timestamp;
  final TelemetryLogType type;
  final String name;
  final Map<String, Object> parameters;

  TelemetryLogEntry({
    required this.timestamp,
    required this.type,
    required this.name,
    required this.parameters,
  });

  String get typeLabel {
    switch (type) {
      case TelemetryLogType.event:
        return 'ANALYTICS EVENT';
      case TelemetryLogType.nonFatalError:
        return 'NON-FATAL ERROR';
      case TelemetryLogType.fatalCrash:
        return 'FATAL CRASH';
    }
  }
}
