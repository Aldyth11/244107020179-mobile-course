import 'dart:developer' as developer;
import 'package:flutter/foundation.dart';

/// Sistem logging tersanitasi untuk mencegah kebocoran data sensitif (PII/Kredensial).
/// Mematuhi OWASP Mobile M1, M6, dan UU PDP No. 27 Tahun 2022.
class SecurityLogger {
  SecurityLogger._();

  static const String _logTag = 'app.security';

  /// Membersihkan teks dari pola kredensial dan data pribadi sensitif.
  static String sanitize(String message) {
    var sanitized = message;

    // Redaksi Bearer token
    sanitized = sanitized.replaceAllMapped(
      RegExp(r'(Bearer\s+)[A-Za-z0-9_\-\.]+', caseSensitive: false),
      (match) => '${match.group(1)}[REDACTED_JWT_TOKEN]',
    );

    // Redaksi key-value credentials
    sanitized = sanitized.replaceAllMapped(
      RegExp(r'(password|token|secret|access_token|refresh_token|api_key|apiKey)(\s*[:=]\s*)([^\s,]+)', caseSensitive: false),
      (match) => '${match.group(1)}${match.group(2)}[REDACTED]',
    );

    // Redaksi NIK / No Kartu 16 digit
    sanitized = sanitized.replaceAllMapped(
      RegExp(r'\b\d{16}\b'),
      (match) => '****************',
    );

    return sanitized;
  }

  /// Mencatat log kejadian hanya pada mode Debug dan setelah tersanitasi secara ketat.
  static void log(String message, {String? category, Object? error, StackTrace? stackTrace}) {
    if (kDebugMode) {
      final safeMessage = sanitize(message);
      developer.log(
        safeMessage,
        name: category != null ? '$_logTag.$category' : _logTag,
        error: error,
        stackTrace: stackTrace,
      );
    }
  }

  /// Mencatat event audit keamanan
  static void auditEvent(String eventName, {Map<String, dynamic>? details}) {
    if (kDebugMode) {
      final buffer = StringBuffer('AUDIT: $eventName');
      if (details != null && details.isNotEmpty) {
        buffer.write(' | Details: $details');
      }
      developer.log(sanitize(buffer.toString()), name: '$_logTag.audit');
    }
  }
}
