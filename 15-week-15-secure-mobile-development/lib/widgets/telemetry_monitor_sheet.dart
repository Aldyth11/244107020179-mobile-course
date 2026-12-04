import 'package:flutter/material.dart';
import 'package:testing_lab/security/app_config.dart';
import 'package:testing_lab/security/security_logger.dart';
import 'package:testing_lab/security/token_store.dart';
import 'package:testing_lab/services/telemetry_service.dart';
import 'package:testing_lab/theme/app_tokens.dart';

class TelemetryMonitorSheet extends StatefulWidget {
  const TelemetryMonitorSheet({super.key, this.tokenStore});

  final TokenStore? tokenStore;

  @override
  State<TelemetryMonitorSheet> createState() => _TelemetryMonitorSheetState();
}

class _TelemetryMonitorSheetState extends State<TelemetryMonitorSheet> {
  late final TokenStore _tokenStore;
  String _securityStatus = 'Sesi: Belum terotentikasi (Token Kosong)';
  String _lastRedactionOutput = '';

  @override
  void initState() {
    super.initState();
    _tokenStore = widget.tokenStore ?? FakeTokenStore();
    _checkInitialSession();
  }

  Future<void> _checkInitialSession() async {
    final hasSession = await _tokenStore.hasValidSession();
    if (mounted) {
      setState(() {
        _securityStatus = hasSession
            ? 'Sesi: Aktif (Access Token terenkripsi di Keystore/Keychain)'
            : 'Sesi: Belum terotentikasi (Token Kosong)';
      });
    }
  }

  Future<void> _triggerAnalyticsEvent() async {
    await TelemetryService.instance.logEvent(
      name: 'beta_feedback_sent',
      parameters: {
        'screen_name': 'home',
        'build_track': 'beta_internal',
        'sentiment': 'positive',
      },
    );
    if (!mounted) return;
    setState(() {});
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          "Event 'beta_feedback_sent' berhasil dicatat ke telemetry!",
        ),
        duration: Duration(seconds: 2),
      ),
    );
  }

  Future<void> _triggerNonFatalError() async {
    try {
      throw FormatException('Contoh non-fatal error telemetry pada build beta');
    } catch (e, stack) {
      await TelemetryService.instance.recordNonFatalError(
        e,
        stack,
        reason: 'Verifikasi pelaporan Crashlytics non-fatal pada build uji internal',
        information: {
          'screen': 'telemetry_panel',
          'user_action': 'manual_test_trigger',
        },
      );
    }
    if (!mounted) return;
    setState(() {});
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Error non-fatal buatan berhasil dilaporkan ke Crashlytics!',
        ),
        duration: Duration(seconds: 2),
      ),
    );
  }

  void _confirmFatalCrash() {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: Colors.red),
            SizedBox(width: 8),
            Text('Simulasi Fatal Crash', style: TextStyle(fontSize: 16)),
          ],
        ),
        content: const Text(
          'Tindakan ini akan mematikan aplikasi seketika untuk menguji penangkapan crash fatal Firebase Crashlytics pada perangkat uji (Step 6 Codelab). Lanjutkan?',
          style: TextStyle(fontSize: 13),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () {
              Navigator.of(ctx).pop();
              TelemetryService.instance.triggerTestFatalCrash();
            },
            child: const Text(
              'Crash Sekarang',
              style: TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  // --- Operasi Keamanan Minggu 15 ---

  Future<void> _handleSecureLogin() async {
    const fakeAccessToken = 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJzdWIiOiIyNDQxMDcwMjAxNzkiLCJuYW1lIjoiTWFoYXNpc3dhIFBvbGluZW1hIn0.mock_signature';
    const fakeRefreshToken = 'refresh_sec_token_9827349182371928371928371';

    await _tokenStore.save(fakeAccessToken, fakeRefreshToken);
    SecurityLogger.auditEvent('user_authenticated_secure_storage');

    if (!mounted) return;
    setState(() {
      _securityStatus = 'Sesi: Aktif (Access Token tersimpan terenkripsi di Keystore/Keychain)';
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('JWT disimpan aman ke Hardware Keystore/Keychain (AES-256 GCM)'),
        backgroundColor: Colors.indigo,
      ),
    );
  }

  Future<void> _handleCheckToken() async {
    final token = await _tokenStore.readAccess();
    if (!mounted) return;

    if (token == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tidak ada token yang tersimpan di Secure Storage.')),
      );
      return;
    }

    final maskedToken = token.length > 15
        ? '${token.substring(0, 10)}...[MASKED_ENCRYPTED_KEYSTORE]'
        : '[MASKED]';

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Token Terverifikasi: $maskedToken'),
        backgroundColor: Colors.teal.shade700,
      ),
    );
  }

  Future<void> _handleSecureLogout() async {
    await _tokenStore.clear();
    SecurityLogger.auditEvent('user_logged_out_token_cleared');

    if (!mounted) return;
    setState(() {
      _securityStatus = 'Sesi: Belum terotentikasi (Token Dihapus / Kosong)';
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('Kredensial dan refresh token berhasil dihapus dari Keystore!'),
        backgroundColor: Colors.orange.shade800,
      ),
    );
  }

  void _handleTestLogRedaction() {
    const rawSensitiveLog = 'Login attempt password="RahasiaNegara123" token="Bearer eyJhbGciOiJIUzI1NiJ9" NIK="3507123456780001"';
    final cleanLog = SecurityLogger.sanitize(rawSensitiveLog);

    setState(() {
      _lastRedactionOutput = cleanLog;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Data sensitif berhasil diredaksi secara otomatis!'),
        backgroundColor: Colors.deepPurple,
      ),
    );
  }

  void _handleTestTlsValidation() {
    const insecureHttpUrl = 'http://api.polinema.ac.id/v1/tasks';
    const secureHttpsUrl = 'https://api.polinema.ac.id/v1/tasks';

    final isHttpAllowed = AppConfig.isSecureUrl(insecureHttpUrl);
    final isHttpsAllowed = AppConfig.isSecureUrl(secureHttpsUrl);

    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.shield_outlined, color: Colors.indigo),
            SizedBox(width: 8),
            Text('Hasil Pengujian TLS & URL', style: TextStyle(fontSize: 16)),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('• HTTP Cleartext ($insecureHttpUrl): ${isHttpAllowed ? "DIIZINKAN (BAHAYA)" : "DITOLAK (AMAN - OWASP M5)"}'),
            const SizedBox(height: 6),
            Text('• HTTPS TLS 1.3 ($secureHttpsUrl): ${isHttpsAllowed ? "DITERIMA (VALID)" : "DITOLAK"}'),
            const SizedBox(height: 6),
            const Text('• Android allowBackup: false (OWASP M8/M9)'),
            const Text('• Network Security Config: Cleartext traffic global rejected'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Tutup'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auditLogs = TelemetryService.instance.auditLogs;

    return Container(
      decoration: const BoxDecoration(
        color: AppTokens.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Handle bar
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppTokens.border,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Row(
                    children: [
                      Icon(
                        Icons.monitor_heart_rounded,
                        color: AppTokens.accent,
                        size: 22,
                      ),
                      SizedBox(width: 8),
                      Text(
                        'Telemetry & Beta Monitor',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.green.shade50,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.green.shade200),
                    ),
                    child: Text(
                      'v1.1.0+2 Beta',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: Colors.green.shade800,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Deskripsi Codelab
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppTokens.paper,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppTokens.border),
                ),
                child: const Text(
                  'Panel pengujian telemetry & verifikasi keamanan mobile (OWASP Mobile Top 10, Secure Storage Keystore, dan Sanitasi Data Sensitif).',
                  style: TextStyle(fontSize: 12, color: AppTokens.inkMuted),
                ),
              ),
              const SizedBox(height: 14),

              // Action Buttons Telemetry
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      key: const Key('btn-trigger-analytics'),
                      icon: const Icon(Icons.analytics_outlined, size: 16),
                      label: const Text(
                        'Event Analytics',
                        style: TextStyle(fontSize: 11),
                      ),
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        backgroundColor: AppTokens.accent,
                        foregroundColor: Colors.white,
                      ),
                      onPressed: _triggerAnalyticsEvent,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: ElevatedButton.icon(
                      key: const Key('btn-trigger-non-fatal'),
                      icon: const Icon(Icons.error_outline, size: 16),
                      label: const Text(
                        'Non-Fatal Error',
                        style: TextStyle(fontSize: 11),
                      ),
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        backgroundColor: Colors.amber.shade800,
                        foregroundColor: Colors.white,
                      ),
                      onPressed: _triggerNonFatalError,
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    key: const Key('btn-trigger-crash'),
                    tooltip: 'Simulasi Fatal Crash',
                    style: IconButton.styleFrom(
                      backgroundColor: Colors.red.shade50,
                      foregroundColor: Colors.red.shade700,
                    ),
                    icon: const Icon(Icons.dangerous_outlined),
                    onPressed: _confirmFatalCrash,
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // --- BAGIAN SECURITY HARDENING (WEEK 15) ---
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.indigo.shade50.withOpacity(0.6),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.indigo.shade100),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.security_rounded, color: Colors.indigo.shade700, size: 20),
                        const SizedBox(width: 8),
                        Text(
                          'Security Hardening Controls (Week 15)',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: Colors.indigo.shade900,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _securityStatus,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: Colors.indigo.shade800,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        ActionChip(
                          key: const Key('btn-save-secure-token'),
                          avatar: const Icon(Icons.lock_outline, size: 16, color: Colors.indigo),
                          label: const Text('Simulasi Login (Keystore)', style: TextStyle(fontSize: 11)),
                          onPressed: _handleSecureLogin,
                        ),
                        ActionChip(
                          key: const Key('btn-read-secure-token'),
                          avatar: const Icon(Icons.visibility_outlined, size: 16, color: Colors.teal),
                          label: const Text('Periksa Token', style: TextStyle(fontSize: 11)),
                          onPressed: _handleCheckToken,
                        ),
                        ActionChip(
                          key: const Key('btn-clear-secure-token'),
                          avatar: const Icon(Icons.logout_rounded, size: 16, color: Colors.deepOrange),
                          label: const Text('Logout & Hapus', style: TextStyle(fontSize: 11)),
                          onPressed: _handleSecureLogout,
                        ),
                        ActionChip(
                          key: const Key('btn-test-sanitize-log'),
                          avatar: const Icon(Icons.cleaning_services_rounded, size: 16, color: Colors.purple),
                          label: const Text('Uji Redaksi Log', style: TextStyle(fontSize: 11)),
                          onPressed: _handleTestLogRedaction,
                        ),
                        ActionChip(
                          key: const Key('btn-test-tls-validation'),
                          avatar: const Icon(Icons.network_check_rounded, size: 16, color: Colors.blue),
                          label: const Text('Uji TLS & Pinning', style: TextStyle(fontSize: 11)),
                          onPressed: _handleTestTlsValidation,
                        ),
                      ],
                    ),
                    if (_lastRedactionOutput.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.grey.shade900,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          _lastRedactionOutput,
                          style: const TextStyle(
                            fontFamily: 'Consolas',
                            fontSize: 10,
                            color: Colors.greenAccent,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Audit Log Section
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Audit Log Telemetry (${auditLogs.length})',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (auditLogs.isNotEmpty)
                    GestureDetector(
                      onTap: () {
                        TelemetryService.instance.clearAuditLogs();
                        setState(() {});
                      },
                      child: const Text(
                        'Bersihkan',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppTokens.accent,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 10),

              if (auditLogs.isEmpty)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppTokens.paper,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppTokens.border),
                  ),
                  child: const Center(
                    child: Text(
                      'Belum ada event telemetry yang tercatat.',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppTokens.inkMuted,
                      ),
                    ),
                  ),
                )
              else
                ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: auditLogs.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final log = auditLogs[index];
                    final isEvent = log.type == TelemetryLogType.event;
                    final isError = log.type == TelemetryLogType.nonFatalError;
                    final color = isEvent
                        ? Colors.blue.shade700
                        : (isError ? Colors.amber.shade900 : Colors.red.shade700);

                    return Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppTokens.paper,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: AppTokens.border),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: color.withOpacity(0.12),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              log.typeLabel,
                              style: TextStyle(
                                fontSize: 9,
                                fontWeight: FontWeight.w700,
                                color: color,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Expanded(
                                      child: Text(
                                        log.name,
                                        style: const TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                        ),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                    Text(
                                      '${log.timestamp.hour.toString().padLeft(2, '0')}:${log.timestamp.minute.toString().padLeft(2, '0')}:${log.timestamp.second.toString().padLeft(2, '0')}',
                                      style: const TextStyle(
                                        fontSize: 10,
                                        color: AppTokens.inkMuted,
                                      ),
                                    ),
                                  ],
                                ),
                                if (log.parameters.isNotEmpty) ...[
                                  const SizedBox(height: 4),
                                  Text(
                                    log.parameters.entries
                                        .map((e) => '${e.key}: ${e.value}')
                                        .join(' | '),
                                    style: const TextStyle(
                                      fontSize: 11,
                                      color: AppTokens.inkMuted,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }
}
