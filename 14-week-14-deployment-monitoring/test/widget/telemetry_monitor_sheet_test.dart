import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:testing_lab/services/telemetry_service.dart';
import 'package:testing_lab/widgets/telemetry_monitor_sheet.dart';

void main() {
  group('TelemetryMonitorSheet Widget Tests', () {
    setUp(() async {
      await TelemetryService.instance.initialize(forceMock: true);
      TelemetryService.instance.clearAuditLogs();
    });

    testWidgets('menampilkan judul, badge versi beta, dan deskripsi panel', (
      tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(home: Scaffold(body: TelemetryMonitorSheet())),
      );
      await tester.pumpAndSettle();

      expect(find.text('Telemetry & Beta Monitor'), findsOneWidget);
      expect(find.text('v1.1.0+2 Beta'), findsOneWidget);
      expect(find.byKey(const Key('btn-trigger-analytics')), findsOneWidget);
      expect(find.byKey(const Key('btn-trigger-non-fatal')), findsOneWidget);
      expect(find.byKey(const Key('btn-trigger-crash')), findsOneWidget);
    });

    testWidgets(
      'menekan tombol Event Analytics mencatat event dan menampilkan SnackBar',
      (tester) async {
        await tester.pumpWidget(
          const MaterialApp(home: Scaffold(body: TelemetryMonitorSheet())),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('btn-trigger-analytics')));
        await tester.pumpAndSettle();

        expect(
          find.text(
            "Event 'beta_feedback_sent' berhasil dicatat ke telemetry!",
          ),
          findsOneWidget,
        );
        expect(find.text('beta_feedback_sent'), findsWidgets);
      },
    );

    testWidgets(
      'menekan tombol Non-Fatal Error mencatat error dan menampilkan SnackBar',
      (tester) async {
        await tester.pumpWidget(
          const MaterialApp(home: Scaffold(body: TelemetryMonitorSheet())),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('btn-trigger-non-fatal')));
        await tester.pumpAndSettle();

        expect(
          find.text(
            'Error non-fatal buatan berhasil dilaporkan ke Crashlytics!',
          ),
          findsOneWidget,
        );
        expect(find.text('NON-FATAL ERROR'), findsWidgets);
      },
    );

    testWidgets('menekan tombol Fatal Crash memunculkan dialog konfirmasi', (
      tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(home: Scaffold(body: TelemetryMonitorSheet())),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('btn-trigger-crash')));
      await tester.pumpAndSettle();

      expect(find.text('Simulasi Fatal Crash'), findsOneWidget);
      expect(find.text('Batal'), findsOneWidget);
      expect(find.text('Crash Sekarang'), findsOneWidget);

      await tester.tap(find.text('Batal'));
      await tester.pumpAndSettle();

      expect(find.text('Simulasi Fatal Crash'), findsNothing);
    });
  });
}
