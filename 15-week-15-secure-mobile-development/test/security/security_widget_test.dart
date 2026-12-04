import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:testing_lab/security/token_store.dart';
import 'package:testing_lab/services/telemetry_service.dart';
import 'package:testing_lab/widgets/telemetry_monitor_sheet.dart';

void main() {
  group('SecurityHardening UI & Session Interaction Tests', () {
    late TokenStore fakeTokenStore;

    setUp(() async {
      await TelemetryService.instance.initialize(forceMock: true);
      fakeTokenStore = FakeTokenStore();
    });

    testWidgets('menampilkan header kontrol keamanan dan status awal belum terotentikasi', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: TelemetryMonitorSheet(tokenStore: fakeTokenStore),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Security Hardening Controls (Week 15)'), findsOneWidget);
      expect(find.text('Sesi: Belum terotentikasi (Token Kosong)'), findsOneWidget);
      expect(find.byKey(const Key('btn-save-secure-token')), findsOneWidget);
      expect(find.byKey(const Key('btn-read-secure-token')), findsOneWidget);
      expect(find.byKey(const Key('btn-clear-secure-token')), findsOneWidget);
      expect(find.byKey(const Key('btn-test-sanitize-log')), findsOneWidget);
      expect(find.byKey(const Key('btn-test-tls-validation')), findsOneWidget);
    });

    testWidgets('menekan tombol Simulasi Login menyimpan token dan memperbarui status UI', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: TelemetryMonitorSheet(tokenStore: fakeTokenStore),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('btn-save-secure-token')));
      await tester.pumpAndSettle();

      expect(
        find.text('Sesi: Aktif (Access Token tersimpan terenkripsi di Keystore/Keychain)'),
        findsOneWidget,
      );
      expect(await fakeTokenStore.hasValidSession(), isTrue);
      expect(find.text('JWT disimpan aman ke Hardware Keystore/Keychain (AES-256 GCM)'), findsOneWidget);
    });

    testWidgets('menekan tombol Periksa Token menampilkan indikasi token termasker', (
      tester,
    ) async {
      await fakeTokenStore.save('eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.token', 'refresh123');

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: TelemetryMonitorSheet(tokenStore: fakeTokenStore),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('btn-read-secure-token')));
      await tester.pumpAndSettle();

      expect(find.textContaining('[MASKED_ENCRYPTED_KEYSTORE]'), findsOneWidget);
    });

    testWidgets('menekan tombol Logout menghapus token dari store dan mereset status UI', (
      tester,
    ) async {
      await fakeTokenStore.save('token', 'refresh');

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: TelemetryMonitorSheet(tokenStore: fakeTokenStore),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('btn-clear-secure-token')));
      await tester.pumpAndSettle();

      expect(find.text('Sesi: Belum terotentikasi (Token Dihapus / Kosong)'), findsOneWidget);
      expect(await fakeTokenStore.hasValidSession(), isFalse);
    });

    testWidgets('menekan tombol Uji Redaksi Log menampilkan blok teks tersanitasi', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: TelemetryMonitorSheet(tokenStore: fakeTokenStore),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('btn-test-sanitize-log')));
      await tester.pumpAndSettle();

      expect(find.textContaining('[REDACTED]'), findsWidgets);
      expect(find.textContaining('****************'), findsOneWidget);
    });

    testWidgets('menekan tombol Uji TLS & Pinning memunculkan dialog verifikasi keamanan', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: TelemetryMonitorSheet(tokenStore: fakeTokenStore),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('btn-test-tls-validation')));
      await tester.pumpAndSettle();

      expect(find.text('Hasil Pengujian TLS & URL'), findsOneWidget);
      expect(find.textContaining('HTTP Cleartext'), findsOneWidget);
      expect(find.textContaining('DITOLAK (AMAN - OWASP M5)'), findsOneWidget);
      expect(find.textContaining('HTTPS TLS 1.3'), findsOneWidget);

      await tester.tap(find.text('Tutup'));
      await tester.pumpAndSettle();

      expect(find.text('Hasil Pengujian TLS & URL'), findsNothing);
    });
  });
}
