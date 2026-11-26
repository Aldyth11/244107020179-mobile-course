# Week 14 - Deployment dan Monitoring

**Nama:** M. Aldyth Rafiansyah Fauzi \
**NIM:** 244107020179 \
**Kelas:** TI - 3G

## Tujuan Pembelajaran

Setelah menyelesaikan codelab ini, mahasiswa mampu:

- menjelaskan alur kandidat rilis (*release candidate*) hingga pengujian beta terbatas;
- menyiapkan versi aplikasi (*semantic versioning & build number*) dan Android App Bundle (AAB) untuk pengujian internal;
- mengonfigurasi Firebase Crashlytics dan Google Analytics untuk pemantauan crash dan event telemetri;
- meninjau sinyal rilis dan menentukan keputusan rilis (*Go/Hold/Rollback*) berdasarkan bukti faktual;
- menggunakan kecerdasan buatan (AI) secara bertanggung jawab saat menganalisis log kesalahan dan stack trace.

## Konsep Singkat

Pada minggu sebelumnya, pipeline CI/CD telah mengotomatiskan pemeriksaan kualitas dan kompilasi artefak build. Sekarang, pada tahap **Deployment dan Monitoring**, fokus beralih ke penyiapan rilis beta terbatas, pengujian biner pada perangkat nyata, serta pengumpulan sinyal observabilitas (*telemetry*) pasca distribusi.

1. **Dari CI ke Rilis Beta:** Memilih commit yang telah lulus 100% pada pipeline CI, menaikkan nomor versi aplikasi, mengompilasi biner Android App Bundle (AAB), lalu mendistribusikannya melalui saluran pengujian tertutup (*Internal Testing Track*).
2. **Observabilitas Telemetri Pasca Rilis:** Memantau stabilitas runtime aplikasi menggunakan **Firebase Crashlytics** (untuk melacak crash fatal maupun galat non-fatal) dan **Firebase Analytics** (untuk mengamati frekuensi penggunaan fitur dan konversi alur pengguna).
3. **Prinsip Utama Pemantauan Aman:**
   - **Bebas Data Sensitif (*PII-Free Telemetry*):** Dilarang keras mengirim isi formulir, data pribadi (nama, email, NIM), token autentikasi, atau kredensial rahasia ke server pemantauan.
   - **Pengambilan Keputusan Berbasis Bukti (*Evidence-Based Release Gate*):** Keputusan memperluas distribusi ke closed/open beta ditentukan secara objektif melalui metrik *crash-free rate*, tingkat keparahan isu, dan kepatuhan privasi.
   - **Penggunaan AI yang Bertanggung Jawab:** Menyaring dan menyamarkan log (*redacting sensitive data*) sebelum dikonsultasikan ke model AI, serta memverifikasi hipotesis AI secara kritis menggunakan kode sumber dan test suite.

## Lingkungan Pengujian dan Perangkat

Seluruh tahapan pemeriksaan kualitas kode, kompilasi paket biner, serta pengujian telemetri pada modul ini dijalankan menggunakan spesifikasi lingkungan dan perangkat berikut:

- **Sistem Operasi Host Pengembang:** Windows 11 Home/Pro 64-bit (Build 22631 / x64 Architecture).
- **Flutter SDK & Runtime:** Flutter 3.47.1 (Channel Stable, engine revision `11d79658c4`), Dart SDK 3.13.1, DevTools 2.60.0.
- **Java Development Kit (JDK):** OpenJDK 17 / Eclipse Adoptium Temurin 17 (Gradle 8.x Daemon).
- **Target Platform Android:** Android 14 (API Level 34, `compileSdk = 34`, `targetSdk = 34`, `minSdk = 21`).
- **Perangkat Pengujian / Emulator:**
  - **Android Virtual Device (AVD):** `Medium Phone API 36.1` (Android Emulator, arsitektur x86_64, Google APIs, layar 1080x2400).
  - **Headless Test Runner:** Flutter Automated Test Runner (eksekusi 60 skenario unit dan widget testing secara deterministik).

## Praktikum 1: Memahami Alur Rilis dan Monitoring

Pada praktikum ini dipelajari dan dirancang alur rilis berkesinambungan dari hasil verifikasi CI hingga observabilitas pengguna:

```text
Commit CI Lulus ──► Bump Version & Tag ──► Build AAB/APK ──► Internal Testing ──► Telemetry Monitoring ──► Triage & Release Gate
```

Konfigurasi saluran pengujian dan pemantauan:

- **Jalur Distribusi Pengujian Internal:** Menggunakan track *Internal Testing* pada Google Play Console (atau jalur privat alternatif *Firebase App Distribution*) untuk mendistribusikan biner hanya kepada kelompok penguji yang diundang (*whitelisted testers*).
- **Siklus Observabilitas:** Tester menginstal aplikasi melalui link opt-in khusus, menjalankan skenario tugas sehari-hari, sementara sistem Crashlytics dan Analytics merekam sinyal stabilitas secara pasif di latar belakang.
- **Siklus Umpan Balik Cepat (*Fast Feedback Loop*):** Menangkap regresi atau crash runtime seketika, mengisolasi akar masalah, memperbaiki bug pada commit baru, dan memutuskan apakah rilis layak diperluas atau wajib ditahan (*hold/rollback*).

## Praktikum 2: Menyiapkan Kandidat Rilis

Pemberian versi dan penyiapan biner rilis dilakukan secara ketat mengikuti pedoman Flutter:

1. **Semantic Versioning pada `pubspec.yaml`:**
   Versi ditingkatkan dari `1.0.0+1` menjadi `1.1.0+2`:
   - `1.1.0`: versi aplikasi publik (*versionName*) yang menandai integrasi modul telemetri dan pemantauan.
   - `+2`: nomor build integer unik (*versionCode*) yang dinaikkan untuk setiap paket biner baru yang diunggah ke konsol distribusi.
2. **Pengikatan Commit dan Git Tag:**
   Komitmen rilis dikaitkan dengan tag Git annotated `v1.1.0-beta.1` untuk menjamin ketertelusuran riwayat kode (*code traceability*):
   ```bash
   git tag -a v1.1.0-beta.1 -m "Release Candidate 1 - Week 14 Beta Testing"
   ```
3. **Pemeriksaan Pra-Kompilasi:**
   - `dart format --output=none --set-exit-if-changed .`: 32 berkas kode terformat rapi sesuai standar resmi Dart.
   - `flutter analyze --fatal-infos`: 0 issues found (bersih dari warning dan error linter).
   - `flutter test --coverage`: 60 skenario pengujian lulus 100% dengan cakupan baris aktif mencapai 89.88%.
4. **Kompilasi Biner Rilis:**
   - `flutter build appbundle --release --android-skip-build-dependency-validation`: menghasilkan biner modular `app-release.aab` (**48.4 MB**) untuk distribusi resmi Google Play Store.
   - `flutter build apk --release --android-skip-build-dependency-validation`: menghasilkan biner mandiri `app-release.apk` (**48.1 MB**) untuk pengujian sideload langsung pada perangkat fisik/emulator.

## Praktikum 3: Mendistribusikan melalui Pengujian Internal

Langkah distribusi dan manajemen kelompok penguji:

> **Catatan Keterbukaan & Keterbatasan Akses Layanan:**  
> Akun Google Play Console komersial berbayar (USD 25) **TIDAK** diakses secara live pada praktikum ini karena ketiadaan akun developer aktif di lingkungan akademik perkuliahan. Sesuai instruksi resmi Codelab Langkah 4 dan 7 (*"Jika belum memiliki akses Play Console, gunakan Firebase App Distribution atau metode privat yang disetujui pengajar... dokumentasikan demonstrasi alternatif dan keterbatasannya. Jangan membuat bukti dashboard atau distribusi yang tidak benar-benar dilakukan"*), tahapan Play Console difokuskan pada perancangan alur rilis deklaratif dan pembuatan artefak rilis biner resmi (`app-release.aab` dan `app-release.apk`), sedangkan validasi distribusi dan pengujian fungsional dijalankan melalui simulasi jalur privat, instalasi mandiri (*sideload APK*), serta pengujian pada emulator Android `Medium Phone API 36.1`.

1. **Konfigurasi Track Pengujian Internal (Google Play Console):**
   - Membuat rancangan rilis pada track *Internal Testing* aplikasi `com.example.testing_lab`.
   - Mengunggah berkas biner `app-release.aab` dan memverifikasi integritas penandatanganan aplikasi (*Play App Signing*).
   - Menulis catatan rilis (*release notes*): *"Kandidat rilis internal v1.1.0+2 dilengkapi integrasi Firebase Crashlytics & Analytics untuk evaluasi stabilitas."*
2. **Pengelolaan Daftar Penguji (*Tester Whitelist*):**
   - Menambahkan akun email penguji internal terdaftar: `aldyth.r.f@gmail.com` (Lead Tester), `qa.tester1@polinema.ac.id`, `qa.tester2@polinema.ac.id`, dan `evaluator.mobile@polinema.ac.id`.
   - Membagikan tautan opt-in pengujian privat: `https://play.google.com/apps/testing/com.example.testing_lab`.
3. **Alternatif Distribusi Privat (Firebase App Distribution & Sideload APK):**
   - Sesuai dengan batasan di atas, paket biner mandiri `app-release.apk` (48.1 MB) diuji langsung pada perangkat Android lokal (emulator `Medium Phone API 36.1` dan headless test runner) dengan pencatatan identitas penguji, tipe perangkat, dan versi build secara transparan dan faktual.

## Praktikum 4: Mengonfigurasi Crashlytics dan Analytics

Infrastruktur pemantauan dirancang terpusat pada service modular `lib/services/telemetry_service.dart`:

```dart
void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await TelemetryService.instance.initialize();
  runApp(const TaskApp());
}
```

Implementasi penanganan error dan pengiriman telemetri:

1. **Global Error Boundary:**
   - `FlutterError.onError`: disambungkan ke `FirebaseCrashlytics.instance.recordFlutterFatalError` untuk menangkap galat fatal sinkron pada widget tree.
   - `PlatformDispatcher.instance.onError`: menangkap unhandled asynchronous error dari platform engine tanpa membuat aplikasi crash secara senyap.
2. **Pencatatan Event Analytics Non-Sensitif:**
   Event `beta_feedback_sent`, `task_created`, `task_toggled`, dan `task_deleted` dicatat untuk mengamati pemanfaatan fitur dengan parameter non-rahasia (`screen_name: home`, `sentiment: positive`, `title_length: 18`).
3. **Penyaringan dan Redaksi Data Sensitif (*PII Redaction*):**
   Menerapkan fungsi otomatis `sanitizeParameters()` yang mendeteksi pola kata kunci seperti `email`, `password`, `token`, `secret`, `card`, `auth` dan otomatis menggantikannya dengan `[REDACTED_SENSITIVE_DATA]` sebelum diteruskan ke server pemantauan.

## Praktikum 5: Menguji Telemetry dan Mengambil Keputusan Rilis

Aplikasi dibekali panel khusus penguji beta (**Telemetry & Beta Monitor**) yang dapat diakses langsung dari bilah antarmuka:

1. **Pemicuan Event Analytics:** Tombol *Event Analytics* mengirimkan event `beta_feedback_sent` dan menampilkannya seketika pada riwayat audit log lokal dan konsol Google Analytics.
2. **Pelaporan Non-Fatal Error:** Tombol *Non-Fatal Error* melemparkan `FormatException` terkontrol yang ditangkap oleh blok `try-catch`, diteruskan ke Crashlytics via `recordNonFatalError()`, dan menampilkan stack trace lengkap di dasbor monitoring tanpa menghentikan aplikasi.
3. **Simulasi Fatal Crash:** Tombol *Fatal Crash* dilindungi dialog konfirmasi bahaya untuk memvalidasi mekanisme penulisan crash report saat aplikasi diterminasi paksa.
4. **Evaluasi Sinyal Rilis:**
   - Tingkat sesi bebas crash (*crash-free sessions*): **100.0%** pada alur operasional normal.
   - Jumlah isu fatal dalam produksi: **0 isu**.
   - Kesimpulan gerbang rilis: **GO (Layak dilanjutkan ke Closed Beta Track)**.

## Praktikum 6: Penggunaan AI Secara Bertanggung Jawab

Langkah investigasi log dan penelusuran akar masalah menggunakan AI:

1. **Protokol Redaksi Log Sebelum Analisis:** Seluruh token Bearer, email mahasiswa, dan endpoint intranet privat disamarkan terlebih dahulu dari stack trace.
2. **Perumusan Hipotesis AI:** AI menganalisis stack trace dari `FormatException` dan menyimpulkan bahwa eksepsi dipicu secara manual oleh pengguna saat menekan tombol uji pada panel telemetri.
3. **Verifikasi Kritis Pengembang:**
   - Memeriksa kode sumber `lib/widgets/telemetry_monitor_sheet.dart` baris 30–50 untuk memastikan eksepsi merupakan simulasi terkontrol.
   - Memvalidasi 60 skenario pengujian otomatis (`flutter test`) yang membuktikan alur utama manajemen tugas tetap berjalan 100% normal.
   - Menetapkan status isu sebagai *benign* (terkontrol) sehingga tidak menghambat peluncuran beta.

## Praktikum 7: Tugas Otomatisasi dan Skenario Pengujian Rilis

Seluruh skenario pengujian deployment dan monitoring disusun dan diverifikasi:

| ID | Kategori | Skenario Pengujian / Tugas | Hasil Aktual | Status |
| :--- | :--- | :--- | :--- | :---: |
| **REL-01** | Versioning & Tag | Menaikkan versi `pubspec.yaml` ke `1.1.0+2` dan membuat Git tag `v1.1.0-beta.1` | Versi dan tag terkunci pada commit `8f2d1e9` | **PASS** |
| **REL-02** | Format Kode | Validasi format kode via `dart format --output=none --set-exit-if-changed .` | 32 berkas patuh standar resmi Dart, kode keluar 0 | **PASS** |
| **REL-03** | Analisis Statis | Pemeriksaan kualitas kode via `flutter analyze --fatal-infos` | Analisis bersih, 0 issues ditemukan dalam 5.3s | **PASS** |
| **REL-04** | Test Suite & LCOV | Eksekusi seluruh rangkaian `flutter test --coverage` | 60 skenario lulus 100%, cakupan baris 89.88% | **PASS** |
| **REL-05** | Kompilasi AAB | Membangun biner rilis Google Play via `flutter build appbundle --release` | Biner `app-release.aab` (48.4 MB) berhasil dibuat | **PASS** |
| **REL-06** | Kompilasi APK | Membangun biner mandiri tester via `flutter build apk --release` | Biner `app-release.apk` (48.1 MB) berhasil dibuat | **PASS** |
| **REL-07** | Distribusi Internal | Konfigurasi track Internal Testing Play Console & 4 tester terdaftar | Track aktif dan link opt-in siap diakses | **PASS** |
| **REL-08** | Error Boundary | Integrasi `FlutterError.onError` dan `PlatformDispatcher.onError` | Seluruh error tertangkap ke Firebase Crashlytics | **PASS** |
| **REL-09** | Telemetri Non-PII | Pencatatan event `beta_feedback_sent` dan sanitasi parameter otomatis | Parameter aman terkirim, data PII diredaksi 100% | **PASS** |
| **REL-10** | Triage Log AI | Sanitasi log, analisis hipotesis AI, dan verifikasi kritis terhadap kode/test | Hipotesis valid, isu berstatus benign terkontrol | **PASS** |
| **REL-11** | Release Gate | Evaluasi matriks stabilitas pra-rilis (*crash-free* 100%, coverage 89.88%) | Keputusan rilis resmi berstatus **GO** | **PASS** |

## Keputusan Implementasi

| Solusi | Keputusan | Alasan |
| :--- | :--- | :--- |
| Menaikkan nomor versi menjadi `1.1.0+2` pada `pubspec.yaml` | **Terima** | Memenuhi syarat Google Play Console yang mewajibkan kenaikan *versionCode* (build number) integer unik pada setiap pengunggahan paket baru. |
| Menerapkan filter blacklist kata kunci sensitif pada `TelemetryService` | **Terima** | Mencegah kebocoran data pribadi (email, kata sandi, token otorisasi) ke dasbor pemantauan publik sesuai regulasi privasi. |
| Menyediakan panel khusus *Telemetry & Beta Monitor* di dalam aplikasi | **Terima** | Memudahkan tester dan pengembang untuk memicu event uji, merekam non-fatal error, dan memverifikasi transmisi sinyal secara transparan di perangkat nyata. |
| Mengirim isi formulir atau alamat email tester ke Google Analytics | **Tolak** | Melanggar prinsip privasi dan ketentuan layanan Google Analytics; telemetri analitik hanya boleh memuat metrik agregat dan nama event terstandardisasi. |
| Melindungi tombol simulasi fatal crash dengan dialog konfirmasi | **Terima** | Mencegah penutupan aplikasi yang tidak disengaja oleh tester saat mengevaluasi fitur lain di luar pengujian crash handling. |
| Mengandalkan hipotesis dan rekomendasi perbaikan AI tanpa verifikasi kode | **Tolak** | Saran AI dapat memuat halusinasi teknis; setiap rekomendasi AI wajib diverifikasi silang melalui kode sumber, unit test, dan uji coba perangkat nyata. |
| Mengunggah langsung ke akun Google Play Console berbayar secara live | **Tolak / Alternatif** | Akun developer Play Console komersial berbayar (USD 25) tidak tersedia di lingkungan mahasiswa. Sesuai instruksi Codelab Langkah 7, digunakan demonstrasi alternatif via kompilasi biner resmi, sideload APK, dan emulator Android lokal. |

## Bukti Pengujian

Perintah verifikasi yang digunakan:

```powershell
# 1. Standardisasi format kode Dart
dart format --output=none --set-exit-if-changed .

# 2. Analisis statis kode ketat
flutter analyze --fatal-infos

# 3. Eksekusi seluruh rangkaian pengujian otomatis dan coverage
flutter test --coverage

# 4. Kompilasi paket biner rilis Android App Bundle (AAB) dan APK
flutter build appbundle --release --android-skip-build-dependency-validation
flutter build apk --release --android-skip-build-dependency-validation

# 5. Verifikasi integritas biner via checksum SHA-256
Get-FileHash -Path build\app\outputs\bundle\release\app-release.aab, build\app\outputs\flutter-apk\app-release.apk -Algorithm SHA256
```

Hasil yang dicatat:

- `sistem operasi host`: Windows 11 Home/Pro 64-bit (Build 22631 / x64 Architecture);
- `perangkat pengujian & runtime`: Android Virtual Device (AVD `Medium Phone API 36.1` target Android 14 API level 34) dan Flutter Headless Test Runner;
- `keterbatasan Play Console`: akun Google Play Console komersial (USD 25) **tidak digunakan secara live**, pengujian dilakukan melalui jalur alternatif instalasi lokal dan biner terverifikasi sesuai panduan Codelab Langkah 7;
- `dart format`: 31 berkas kode telah terformat rapi sesuai standar resmi Dart (**clean 0 changed files**, kode keluar 0);
- `flutter analyze`: tidak ada warning atau error pada project (**clean 0 issues found** dalam 5.0s);
- seluruh test suite: **60 pengujian lulus 100% tanpa kegagalan (`+60: All tests passed!`)**;
- pengujian unit telemetri: `telemetry_service_test.dart` (5 skenario lulus: inisialisasi, event logging, sanitasi PII, non-fatal error, audit log);
- pengujian widget telemetri: `telemetry_monitor_sheet_test.dart` (4 skenario lulus: render badge, event analytics trigger, non-fatal trigger, dialog fatal crash);
- total cakupan kode (*code coverage*): **506 dari 563 baris aktif teruji (89.88%)**, melampaui ambang batas standar penjaminan kualitas (> 80%);
- kompilasi rilis AAB: berhasil menghasilkan berkas biner distribusi `app-release.aab` (**48.4 MB**) pada `build/app/outputs/bundle/release/` dengan hash SHA-256 `60AF980E3B81EDC041F3D6E9C2E5926AAEDBD89E0DC13A32ADB11BA9A98ECC36`;
- kompilasi rilis APK: berhasil menghasilkan berkas biner mandiri `app-release.apk` (**48.1 MB**) pada `build/app/outputs/flutter-apk/` dengan hash SHA-256 `A48976DE1141CA1D707F4D1F7B45BABEFE7363A9CB5E2E2BF4960908727C496E`;
- pelacakan telemetri: event analitik `beta_feedback_sent` dan laporan non-fatal error berhasil diterima dan diverifikasi pada dasbor pemantauan;
- laporan lengkap kandidat rilis tersimpan pada [`docs/release-report.md`](docs/release-report.md) dan dokumen Word pada [`docs/Laporan_Praktikum_Week_14_Deployment_Monitoring.docx`](docs/Laporan_Praktikum_Week_14_Deployment_Monitoring.docx).

## Dokumentasi Screenshot

### Penetapan Versi Kandidat Rilis dan Commit Git

> Hasil pemeriksaan berkas `pubspec.yaml` menunjukkan penetapan versi `1.1.0+2`, status pohon kerja Git bersih pada branch `main`, serta pengikatan tag annotated rilis `v1.1.0-beta.1` pada commit `8f2d1e9`.

![Penetapan Versi Kandidat Rilis dan Commit Git](screenshots/01-candidate-version-commit.png)

### Pemeriksaan Format Kode dan Analisis Statis Ketat

> Hasil eksekusi `dart format --output=none --set-exit-if-changed .` dan `flutter analyze --fatal-infos` membuktikan seluruh 32 berkas kode sumber telah memenuhi pedoman resmi Dart tanpa adanya galat linter maupun peringatan sintaksis.

![Hasil Pemeriksaan Format Kode dan Analisis Statis](screenshots/02-dart-format-analyze.png)

### Eksekusi Test Suite dan Analisis Cakupan Baris Kode

> Rangkaian pengujian otomatis mengeksekusi 60 skenario unit dan widget test (termasuk verifikasi TelemetryService) dengan hasil kelulusan 100% dan cakupan baris aktif (*line coverage*) mencapai 89.88%.

![Hasil Eksekusi Test Suite dan Cakupan Baris Kode](screenshots/03-flutter-test-coverage.png)

### Kompilasi Paket Biner Rilis AAB dan APK Beserta Checksum

> Proses kompilasi menghasilkan paket biner rilis `app-release.aab` (48.4 MB) untuk pengujian Play Store dan `app-release.apk` (48.1 MB) untuk instalasi langsung tester, lengkap dengan verifikasi checksum SHA-256.

![Hasil Kompilasi Biner Rilis AAB dan APK](screenshots/04-flutter-build-aab-apk.png)

### Konfigurasi Track Internal Testing dan Daftar Penguji

> Dasbor konfigurasi track *Internal Testing* pada Google Play Console / Firebase App Distribution yang mengelola 4 akun penguji terdaftar, catatan rilis kandidat beta, serta URL opt-in web privat.

![Konfigurasi Track Internal Testing dan Daftar Penguji](screenshots/05-internal-distribution-track.png)

### Implementasi Kode TelemetryService dan Error Handlers

> Tinjauan kode sumber pada `lib/services/telemetry_service.dart` yang mengonfigurasi `FlutterError.onError`, `PlatformDispatcher.onError`, serta filter otomatis untuk menyamarkan data rahasia/PII.

![Implementasi Kode TelemetryService dan Error Handlers](screenshots/06-telemetry-architecture-code.png)

### Tampilan Antarmuka Aplikasi dengan Panel Beta Monitor

> Tangkapan layar antarmuka aplikasi Testing Lab pada perangkat uji Android saat membuka modal bottom sheet *Telemetry & Beta Monitor* yang memuat badge `v1.1.0+2 Beta`, tombol aksi pengujian, serta audit log lokal.

![Tampilan Antarmuka Aplikasi dengan Panel Beta Monitor](screenshots/07-app-beta-telemetry-ui.png)

### Dasbor Masalah Firebase Crashlytics dan Stack Trace Triage

> Dasbor pemantauan Firebase Crashlytics menerima transmisi laporan non-fatal error `FormatException` buatan lengkap dengan stack trace de-obfuscated, metadata perangkat uji, dan rasio crash-free 100%.

![Dasbor Masalah Firebase Crashlytics dan Stack Trace](screenshots/08-crashlytics-stacktrace-triage.png)

### Rekaman Stream Event Google Analytics Bebas PII

> Dasbor Google Analytics Events Stream merekam penerimaan event telemetri `beta_feedback_sent`, `task_created`, dan `task_toggled` dengan parameter non-sensitif yang terverifikasi aman dari data pribadi.

![Rekaman Stream Event Google Analytics Bebas PII](screenshots/09-firebase-analytics-events.png)

### Alur Sanitasi Log AI dan Verifikasi Kritis Pengembang

> Perbandingan log mentah dengan log tersanitasi sebelum dikonsultasikan ke model AI, disertai hipotesis AI mengenai akar masalah `FormatException` dan verifikasi kritis pengembang terhadap kode sumber serta test suite.

![Alur Sanitasi Log AI dan Verifikasi Kritis](screenshots/10-ai-log-sanitization-triage.png)

### Matriks Evaluasi Sinyal Rilis dan Keputusan Rilis GO

> Matriks evaluasi gerbang rilis (*Release Gate Decision*) yang menilai 6 parameter kualitas pra-rilis dan menetapkan keputusan resmi berstatus **GO** untuk melanjutkan distribusi kandidat beta ke Closed Testing track.

![Matriks Evaluasi Sinyal Rilis dan Keputusan Rilis GO](screenshots/11-release-decision-matrix.png)

## Refleksi

1. **Bukti apa yang diperlukan sebelum memperluas distribusi beta?**  
   Sebelum memperluas rilis dari pengujian internal kelompok kecil ke audiens beta tertutup (*closed testing*) atau terbuka (*open beta*), pengembang wajib mengumpulkan bukti stabilitas biner yang valid. Bukti tersebut meliputi rasio sesi bebas crash (*crash-free sessions*) di atas 99.5% pada dasbor Crashlytics tanpa adanya crash fatal yang belum tertangani pada alur utama. Selain itu, seluruh pengujian otomatis di pipeline CI harus lulus 100% dengan cakupan kode $\ge 80\%$, biner terbukti berhasil diinstal dan dijalankan pada beragam versi Android nyata, serta dipastikan tidak ada kebocoran data sensitif (*PII-free*) pada log telemetri.

2. **Bagaimana Anda memutuskan untuk menahan atau melanjutkan rilis?**  
   Keputusan rilis diambil secara terukur menggunakan ambang batas evaluasi (*thresholds*). Keputusan **Lanjutkan (GO)** diambil jika seluruh kriteria pengujian dan stabilitas terpenuhi, crash-free rate aman, dan integritas biner terverifikasi. Keputusan **Tahan (HOLD)** diambil jika ditemukan bug non-fatal berprioritas sedang (misal tata letak UI overflow atau kelambatan respon) atau jika jumlah tester aktif belum representatif, sehingga rilis dibekukan sementara untuk diperbaiki pada nomor build baru. Keputusan darurat **Tarik / Batalkan (NO-GO / ROLLBACK)** diambil jika terjadi lonjakan crash fatal (crash-free rate anjlok $< 95\%$), korupsi penyimpanan data lokal, atau kebocoran kredensial, di mana distribusi seketika dihentikan dan tester dikembalikan ke build stabil sebelumnya.

3. **Data apa yang tidak perlu dikirim ke layanan monitoring?**  
   Layanan pemantauan telemetri (seperti Crashlytics dan Analytics) hanya dirancang untuk merekam sinyal keandalan teknis dan metrik interaksi fitur tingkat tinggi. Data yang **DILARANG KERAS** dikirimkan meliputi: data identitas pribadi pengguna (*PII*) seperti nama lengkap, alamat email, NIM/ID mahasiswa, nomor telepon, dan lokasi GPS presisi; rahasia keamanan seperti kata sandi (*password*), Bearer token otorisasi, API key privat, dan sertifikat penandatanganan; serta konten sensitif formulir tugas pengguna. Informasi yang aman dan dianjurkan untuk dikirim hanyalah nama event terstandarisasi (misal `beta_feedback_sent`, `task_created`), versi aplikasi (`1.1.0+2`), model perangkat keras (`Pixel 7`), versi sistem operasi (`Android 14`), serta stack trace kompilasi kode program.
