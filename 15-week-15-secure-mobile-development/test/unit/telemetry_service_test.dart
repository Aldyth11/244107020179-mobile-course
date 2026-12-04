import 'package:flutter_test/flutter_test.dart';
import 'package:testing_lab/services/telemetry_service.dart';

void main() {
  group('TelemetryService Tests', () {
    late TelemetryService telemetryService;

    setUp(() async {
      telemetryService = TelemetryService.instance;
      telemetryService.clearAuditLogs();
      await telemetryService.initialize(forceMock: true);
    });

    test(
      'TelemetryService inisialisasi berhasil dan mencatat log internal',
      () {
        expect(telemetryService.isInitialized, isTrue);
        expect(telemetryService.auditLogs.isNotEmpty, isTrue);
        final initLog = telemetryService.auditLogs.first;
        expect(initLog.name, 'telemetry_service_initialized');
        expect(initLog.parameters['app_version'], '1.1.0+2');
      },
    );

    test('logEvent mencatat event non-sensitif ke dalam audit log', () async {
      await telemetryService.logEvent(
        name: 'beta_feedback_sent',
        parameters: {
          'screen_name': 'home',
          'feedback_category': 'performance',
          'sentiment': 'positive',
        },
      );

      final latestLog = telemetryService.auditLogs.first;
      expect(latestLog.type, TelemetryLogType.event);
      expect(latestLog.name, 'beta_feedback_sent');
      expect(latestLog.parameters['screen_name'], 'home');
      expect(latestLog.parameters['feedback_category'], 'performance');
      expect(latestLog.typeLabel, 'ANALYTICS EVENT');
    });

    test('sanitizeParameters menyamarkan data sensitif / PII secara ketat', () {
      final dirtyParams = <String, Object>{
        'screen_name': 'profile_page',
        'user_email': 'mahasiswa@polinema.ac.id',
        'auth_token': 'secret-jwt-token-12345',
        'user_password': 'SuperSecretPassword!',
        'credit_card': '4111-2222-3333-4444',
        'item_count': 5,
      };

      final cleanParams = telemetryService.sanitizeParameters(dirtyParams);

      expect(cleanParams['screen_name'], 'profile_page');
      expect(cleanParams['item_count'], 5);
      expect(cleanParams['user_email'], '[REDACTED_SENSITIVE_DATA]');
      expect(cleanParams['auth_token'], '[REDACTED_SENSITIVE_DATA]');
      expect(cleanParams['user_password'], '[REDACTED_SENSITIVE_DATA]');
      expect(cleanParams['credit_card'], '[REDACTED_SENSITIVE_DATA]');
    });

    test(
      'recordNonFatalError mencatat pengecualian dan stack trace dengan alasan',
      () async {
        try {
          throw FormatException('Simulasi kesalahan format biner');
        } catch (e, stack) {
          await telemetryService.recordNonFatalError(
            e,
            stack,
            reason: 'Verifikasi pelaporan Crashlytics pada beta candidate',
            information: {
              'module': 'task_sync',
              'session_token': 'unauthorized-token',
            },
          );
        }

        final errorLog = telemetryService.auditLogs.first;
        expect(errorLog.type, TelemetryLogType.nonFatalError);
        expect(errorLog.typeLabel, 'NON-FATAL ERROR');
        expect(
          errorLog.parameters['reason'],
          'Verifikasi pelaporan Crashlytics pada beta candidate',
        );
        expect(errorLog.parameters['module'], 'task_sync');
        expect(
          errorLog.parameters['session_token'],
          '[REDACTED_SENSITIVE_DATA]',
        );
      },
    );

    test('clearAuditLogs membersihkan seluruh antrean log audit', () async {
      await telemetryService.logEvent(name: 'event_to_delete');
      expect(telemetryService.auditLogs.isNotEmpty, isTrue);

      telemetryService.clearAuditLogs();
      expect(telemetryService.auditLogs.isEmpty, isTrue);
    });
  });
}
