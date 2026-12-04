# Security Review & Hardening Report - Testing Lab (Week 15)

Dokumen ini memuat temuan hasil audit keamanan statis dan dinamis pada aplikasi Flutter `testing_lab`, langkah hardening kode program, serta verifikasi pengujian berdasarkan panduan praktikum Minggu 15.

---

## 1. Alur Kerja Review

1. **Inventarisasi Aset**: Memetakan seluruh endpoint API, data sesi (access & refresh token), perizinan Android, dan dependensi pustaka pihak ketiga.
2. **Review Statis**:
   - Menjalankan analisis linting kode: `flutter analyze --fatal-infos`.
   - Melakukan pemindaian ekspresi reguler untuk mendeteksi *hardcoded credentials*, API key, dan rahasia:
     `grep -RIn --exclude-dir=build --exclude-dir=.dart_tool -E "(api[_-]?key|secret|password|token)" lib`
   - Memeriksa file `AndroidManifest.xml` terhadap miskonfigurasi flag keamanan.
   - Mengaudit rantai pasok dependensi: `flutter pub outdated` dan `flutter pub deps --style=compact`.
3. **Uji Dinamis**:
   - Menguji persistensi penyimpanan data lokal pada build debug (`adb shell run-as`).
   - Menguji transmisi jaringan pada protokol HTTP cleartext vs HTTPS TLS 1.3.
   - Menguji pembersihan kredensial saat skenario logout dan masa kedaluwarsa token.
4. **Hardening**: Mengimplementasikan perbaikan arsitektur kode pada lapisan penyimpanan, komunikasi jaringan, manajemen konfigurasi, dan platform manifest.
5. **Uji Ulang (Regression Testing)**: Menjalankan 79 test suite otomatis dan membangun biner rilis dengan obfuscation.

---

## 2. Temuan Audit Keamanan (Security Findings)

### Temuan SEC-001: Penyimpanan Token Sesi Tanpa Enkripsi Hardware
- **ID**: `SEC-001`
- **Temuan**: Token autentikasi pengguna (JWT Access Token & Refresh Token) belum disimpan pada secure storage yang dilindungi perangkat keras sistem operasi, melainkan berpotensi disimpan pada penyimpanan biasa (`SharedPreferences`) atau in-memory state tanpa enkripsi Keystore.
- **Bukti**: Sebelum hardening, belum ada modul enkripsi Keystore; file `FlutterSharedPreferences.xml` pada perangkat Android yang di-root dapat dibaca dalam bentuk teks biasa (plaintext) menggunakan perintah `adb shell run-as com.example.testing_lab cat shared_prefs/FlutterSharedPreferences.xml`.
- **Dampak**: Penyerang dengan akses fisik ke perangkat yang di-root atau melalui malware lokal dapat mencuri token sesi dan melakukan pembajakan akun (*Session Hijacking*) tanpa otentikasi ulang.
- **Kemungkinan**: Sedang
- **Severity**: **TINGGI** (OWASP M1, M9)
- **Mitigasi**: Membangun abstraksi `TokenStore` dan implementasi `SecureTokenStore` yang memanfaatkan `flutter_secure_storage` dengan enkripsi Android Keystore (AES-256 GCM) dan iOS Keychain. Seluruh kredensial dihapus seketika dari Keystore saat logout.
- **Status**: **DIPERBAIKI (RESOLVED)**

---

### Temuan SEC-002: Lalu Lintas Data Tidak Terenkripsi (Cleartext Traffic) Diizinkan
- **ID**: `SEC-002`
- **Temuan**: Konfigurasi jaringan platform Android tidak secara eksplisit melarang protokol HTTP biasa (*cleartext traffic*), membuka celah transmisi data tanpa enkripsi TLS.
- **Bukti**: Pada `AndroidManifest.xml`, atribut `android:usesCleartextTraffic` belum didefinisikan (nilai default sistem dapat mengizinkan HTTP), serta tidak tersedianya file `res/xml/network_security_config.xml`.
- **Dampak**: Lalu lintas jaringan rentan terhadap penyadapan (*sniffing*) dan serangan *Man-in-the-Middle* (MitM) saat aplikasi digunakan pada jaringan publik atau WiFi kampus.
- **Kemungkinan**: Tinggi
- **Severity**: **TINGGI** (OWASP M5)
- **Mitigasi**: Menambahkan atribut `android:usesCleartextTraffic="false"` pada `AndroidManifest.xml`, membuat `res/xml/network_security_config.xml` dengan aturan `cleartextTrafficPermitted="false"` dan trust anchor sistem OS, serta menambahkan validasi `AppConfig.isSecureUrl()` dan TLS Pinning adapter pada `NetworkSecurityService`.
- **Status**: **DIPERBAIKI (RESOLVED)**

---

### Temuan SEC-003: Fitur Cadangan Data Aplikasi Terbuka (ADB Backup Enabled)
- **ID**: `SEC-003`
- **Temuan**: Atribut `android:allowBackup` tidak dideklarasikan pada elemen `<application>`, sehingga secara default bernilai `true` pada platform Android.
- **Bukti**: Berkas `android/app/src/main/AndroidManifest.xml` baris 2-5 tidak memiliki flag `android:allowBackup="false"`.
- **Dampak**: Seluruh data internal aplikasi (termasuk cache database dan file lokal) dapat diekstraksi ke komputer desktop melalui perintah `adb backup` tanpa memerlukan hak akses root.
- **Kemungkinan**: Sedang
- **Severity**: **SEDANG** (OWASP M8, M9)
- **Mitigasi**: Menambahkan konfigurasi eksplisit `android:allowBackup="false"` pada elemen `<application>` di `AndroidManifest.xml`.
- **Status**: **DIPERBAIKI (RESOLVED)**

---

### Temuan SEC-004: Potensi Kebocoran Data Pribadi dan Token Melalui Log Konsol
- **ID**: `SEC-004`
- **Temuan**: Pesan log konsol debug dan error handler berpotensi mencetak kredensial otentikasi (Authorization Bearer), kata sandi, atau NIK pengguna yang dapat disadap melalui `adb logcat`.
- **Bukti**: Pemanggilan log standar Flutter `print()` atau logger tanpa sanitasi mencetak payload mentah ke stream logcat perangkat.
- **Dampak**: Kebocoran data pribadi (PII) dan pelanggaran kepatuhan UU No. 27 Tahun 2022 tentang Pelindungan Data Pribadi.
- **Kemungkinan**: Sedang
- **Severity**: **SEDANG** (OWASP M1, M6)
- **Mitigasi**: Mengimplementasikan `SecurityLogger.sanitize()` yang secara otomatis mengganti token Bearer, kata sandi, NIK 16 digit, dan email dengan label `[REDACTED]`, serta membungkus seluruh aktivitas logging dalam guard `kDebugMode`.
- **Status**: **DIPERBAIKI (RESOLVED)**

---

### Temuan SEC-005: Biner Rilis Rentan Terhadap Dekompilasi Simbolik
- **ID**: `SEC-005`
- **Temuan**: Biner rilis standar menyertakan informasi simbolik lengkap yang memudahkan reverse engineering terhadap nama method, kelas, dan struktur logika bisnis.
- **Bukti**: Perintah build biasa `flutter build apk --release` mempertahankan simbol DWARF dan nama kelas Dart di dalam library `libapp.so`.
- **Dampak**: Aktor jahat dapat membedah logika otorisasi klien, menemukan celah bypass pengecekan, atau mengekstrak string konfigurasi.
- **Kemungkinan**: Sedang
- **Severity**: **SEDANG** (OWASP M7)
- **Mitigasi**: Menerapkan instruksi build terobfuscasi:
  `flutter build apk --release --obfuscate --split-debug-info=build/symbols`. Seluruh simbol dipisahkan ke direktori `build/symbols` dan biner APK dibersihkan dari simbol teks biasa.
- **Status**: **DIPERBAIKI (RESOLVED)**

---

## 3. Ringkasan Status Hardening

| ID Temuan | Kategori OWASP | Tingkat Risiko Awal | Langkah Perbaikan | Status Akhir |
|---|---|---|---|---|
| SEC-001 | M1, M9 | **TINGGI** | Implementasi `SecureTokenStore` (Keystore AES-256 GCM) | **DIPERBAIKI** |
| SEC-002 | M5 | **TINGGI** | `usesCleartextTraffic="false"`, `network_security_config.xml`, TLS Pinning | **DIPERBAIKI** |
| SEC-003 | M8, M9 | **SEDANG** | `android:allowBackup="false"` di AndroidManifest | **DIPERBAIKI** |
| SEC-004 | M1, M6 | **SEDANG** | `SecurityLogger.sanitize()` regex redaksi PII + `kDebugMode` | **DIPERBAIKI** |
| SEC-005 | M7 | **SEDANG** | Kompilasi `--obfuscate` & `--split-debug-info=build/symbols` | **DIPERBAIKI** |

Seluruh 5 temuan prioritas telah diperbaiki dan diverifikasi melalui 79 automated test suite yang lulus 100%.
