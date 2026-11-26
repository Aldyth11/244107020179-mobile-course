import 'package:flutter/material.dart';
import 'package:testing_lab/services/telemetry_service.dart';
import 'package:testing_lab/theme/app_tokens.dart';

class TelemetryMonitorSheet extends StatefulWidget {
  const TelemetryMonitorSheet({super.key});

  @override
  State<TelemetryMonitorSheet> createState() => _TelemetryMonitorSheetState();
}

class _TelemetryMonitorSheetState extends State<TelemetryMonitorSheet> {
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
                'Panel pengujian telemetry untuk memverifikasi transmisi sinyal Crashlytics dan event Analytics non-sensitif ke pipeline monitoring sebelum memperluas rilis beta.',
                style: TextStyle(fontSize: 12, color: AppTokens.inkMuted),
              ),
            ),
            const SizedBox(height: 14),

            // Action Buttons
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
                      'Hapus Log',
                      style: TextStyle(fontSize: 12, color: Colors.blue),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),

            SizedBox(
              height: 180,
              child: auditLogs.isEmpty
                  ? const Center(
                      child: Text(
                        'Belum ada telemetry yang dipicu.',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppTokens.inkMuted,
                        ),
                      ),
                    )
                  : ListView.separated(
                      shrinkWrap: true,
                      itemCount: auditLogs.length,
                      separatorBuilder: (_, _) => const Divider(height: 1),
                      itemBuilder: (context, index) {
                        final log = auditLogs[index];
                        final isEvent = log.type == TelemetryLogType.event;
                        final isError =
                            log.type == TelemetryLogType.nonFatalError;
                        final color = isEvent
                            ? Colors.blue.shade700
                            : (isError
                                  ? Colors.amber.shade900
                                  : Colors.red.shade700);

                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: color.withValues(alpha: 0.12),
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
                                    child: Text(
                                      log.name,
                                      style: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                      ),
                                      maxLines: 1,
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
                              if (log.parameters.isNotEmpty)
                                Padding(
                                  padding: const EdgeInsets.only(
                                    top: 2,
                                    left: 4,
                                  ),
                                  child: Text(
                                    log.parameters.toString(),
                                    style: const TextStyle(
                                      fontSize: 10,
                                      fontFamily: 'monospace',
                                      color: AppTokens.inkMuted,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                            ],
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
