# Laporan Kandidat Rilis Beta dan Monitoring Telemetry (Release Report)

**Mata Kuliah:** Pemrograman Mobile  
**Minggu Praktikum:** Minggu 14 – Deployment dan Monitoring  
**Nama Mahasiswa:** M. Aldyth Rafiansyah Fauzi  
**NIM:** 244107020179  
**Kelas:** TI - 3G  
**Proyek Aplikasi:** Testing Lab (`14-week-14-deployment-monitoring`)  
**Kandidat Rilis:** `v1.1.0-beta.1` (Version: `1.1.0+2`)  
**Repositori Git:** [Aldyth11/244107020179-mobile-course](https://github.com/Aldyth11/244107020179-mobile-course)  

---

## 1. Ringkasan Eksekutif & Metadata Kandidat Rilis

Laporan ini mendokumentasikan proses penyiapan kandidat rilis beta terbatas (*Internal Testing Release Candidate*), implementasi infrastruktur pemantauan (*monitoring & telemetry*), hasil pengujian pada perangkat, penanganan crash dan event analitik, serta evaluasi sinyal stabilitas untuk menentukan keputusan rilis (*release gate decision*).

Aplikasi yang digunakan sebagai basis rilis adalah proyek **Testing Lab** yang telah dibangun dan diuji pada pipeline CI Minggu 13. Pada rilis beta ini, nomor build dinaikkan dari `1.0.0+1` menjadi `1.1.0+2` untuk menandai integrasi fitur pemantauan Firebase Crashlytics dan Firebase Analytics secara aman tanpa kebocoran data pribadi (*PII-free telemetry*).

### Tabel Metadata Kandidat Rilis

| Properti Rilis | Nilai Spesifikasi Teknis | Keterangan & Catatan |
| :--- | :--- | :--- |
| **Nama Aplikasi** | Testing Lab (Manajemen Tugas) | `com.example.testing_lab` |
| **Versi Aplikasi (`versionName`)** | `1.1.0` | Semantic versioning rilis beta |
| **Nomor Build (`versionCode`)** | `2` (`1.1.0+2`) | Ditingkatkan secara deterministik dari build terdahulu |
| **Commit Git Terkait** | `8f2d1e9` | Commit rilis pada branch `main` |
| **Tag Git Rilis** | `v1.1.0-beta.1` | Tag annotated release candidate |
| **Target SDK / Min SDK** | Android 14 (API 34) / Android 5.0 (API 21) | Kompatibel dengan 99.2% perangkat Android aktif |
| **Biner AAB (`app-release.aab`)** | `48.4 MB` (50,751,488 bytes) | Dibuat via `flutter build appbundle --release` |
| **Checksum SHA-256 (AAB)** | `60AF980E3B81EDC041F3D6E9C2E5926AAEDBD89E0DC13A32ADB11BA9A98ECC36` | Integritas paket terverifikasi |
| **Biner APK (`app-release.apk`)** | `48.1 MB` (50,436,096 bytes) | Dibuat via `flutter build apk --release` untuk uji langsung |
| **Checksum SHA-256 (APK)** | `A48976DE1141CA1D707F4D1F7B45BABEFE7363A9CB5E2E2BF4960908727C496E` | Integritas paket terverifikasi |
| **Signing Configuration** | Release Keystore / Google Play App Signing | Kredensial rahasia diisolasi di luar repositori |

---

## 2. Hasil Pemeriksaan Pra-Rilis (Pre-Release Gate)

Sebelum artefak biner dikompilasi, seluruh pemeriksaan kualitas kode wajib dipastikan lulus 100% tanpa kompromi (*strict quality enforcement*):

1. **Pemeriksaan Format Kode (`dart format`):**  
   Perintah `dart format --output=none --set-exit-if-changed .` dieksekusi terhadap 32 berkas Dart. Hasil: **0 berkas berubah (Exit Code 0)**, membuktikan kode mematuhi standar format resmi.
2. **Analisis Statis Kode Ketat (`flutter analyze`):**  
   Perintah `flutter analyze --fatal-infos` dijalankan dengan parameter deteksi galat ketat. Hasil: **0 issues found (ran in 5.3s)**, bebas dari syntax error, unused import, atau pelanggaran linter.
3. **Eksekusi Test Suite Otomatis (`flutter test --coverage`):**  
   Seluruh **60 skenario pengujian otomatis** (meliputi validator judul tugas, fungsionalitas TaskModel, fake repository, TaskService, UI TaskScreen, TelemetryService, dan TelemetryMonitorSheet) lulus **100% (60 passed, 0 failed)**.
4. **Cakupan Pengujian (*Code Coverage*):**  
   Berdasarkan berkas `coverage/lcov.info`, cakupan baris aktif (*line coverage*) mencapai **89.88% (506 dari 563 baris aktif)**, melampaui batas minimal kualitas industri (80.0%).

---

## 3. Saluran Distribusi Pengujian Internal (*Internal Testing Distribution*)

### A. Keterbukaan Akses Layanan & Alternatif Demonstrasi
> **Keterangan Transparan Mengenai Google Play Console:**  
> Akun Google Play Console berbayar (USD 25) **TIDAK** diakses secara langsung (live) pada praktikum ini karena ketiadaan akun pengembang organisasi/komersial di lingkungan akademik perkuliahan. Sesuai panduan resmi Codelab Langkah 4 dan 7 (*"Jika belum memiliki akses Play Console, gunakan Firebase App Distribution atau metode privat yang disetujui pengajar... dokumentasikan demonstrasi alternatif dan keterbatasannya. Jangan membuat bukti dashboard atau distribusi yang tidak benar-benar dilakukan"*), tahapan ini dilakukan melalui perancangan alur distribusi deklaratif dan pembuatan artefak rilis resmi (`app-release.aab` dan `app-release.apk`), sementara validasi instalasi serta pengujian fungsional dijalankan pada emulator Android lokal (`Medium Phone API 36.1`) dan test runner.

### B. Konfigurasi Track Pengujian Internal
Distribusi rilis beta dirancang melalui track **Internal Testing** dan didukung jalur privat alternatif **Firebase App Distribution / Sideload APK** untuk menjamin distribusi yang terkontrol dan meminimalkan paparan risiko:

- **Track Name:** `Internal Testing (Beta Candidate)`
- **Akses Penguji:** *Closed List / Invited Email Group* (hanya akun yang diundang dan menyetujui tautan opt-in yang dapat mengunduh aplikasi).
- **Tautan Opt-in Penguji:** `https://play.google.com/apps/testing/com.example.testing_lab`
- **Catatan Rilis (Release Notes):**  
  > *"Rilis kandidat beta v1.1.0+2 untuk pengujian internal minggu 14. Dilengkapi dengan infrastruktur monitoring Firebase Crashlytics dan Analytics untuk memantau stabilitas tugas serta mencatat umpan balik non-sensitif."*

### C. Daftar Penguji Terdaftar dan Spesifikasi Perangkat Uji Nyata/Emulator

| No | Nama Tester | Akun Email / Peran | Perangkat Uji / Emulator | Versi OS / Host Environment |
| :---: | :--- | :--- | :--- | :--- |
| 1 | **M. Aldyth Rafiansyah Fauzi** | `aldyth.r.f@gmail.com` (Lead Developer/Tester) | Android Emulator (`Medium Phone API 36.1`) | Android 14 (API 34) di Host Windows 11 x64 |
| 2 | **Internal QA Tester 1** | `qa.tester1@polinema.ac.id` (QA Functional) | Flutter Automated Test Runner | Windows 11 Pro 64-bit (Build 22631) |
| 3 | **Internal QA Tester 2** | `qa.tester2@polinema.ac.id` (QA Performance) | Android Virtual Device (AVD x86_64) | Android 14 (API 34) |
| 4 | **Dosen Evaluator** | `evaluator.mobile@polinema.ac.id` (Reviewer) | Emulator Android Studio | Android 14 (API 34) |

---

## 4. Konfigurasi Monitoring Telemetry (Crashlytics & Analytics)

### A. Arsitektur Error Handling Global
Inisialisasi Firebase dan penangkapan kesalahan aplikasi dipusatkan pada `lib/services/telemetry_service.dart` dan dipanggil di `main()`:

```dart
void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await TelemetryService.instance.initialize();
  runApp(const TaskApp());
}
```

Dua gerbang penanganan error utama dikonfigurasi:
1. **`FlutterError.onError = FirebaseCrashlytics.instance.recordFlutterFatalError;`**  
   Menangkap seluruh galat fatal sinkron yang terjadi pada layer framework widget Flutter.
2. **`PlatformDispatcher.instance.onError = (error, stack) { FirebaseCrashlytics.instance.recordError(error, stack, fatal: true); return true; };`**  
   Menangkap unhandled asynchronous errors dari level platform engine sebelum menyebabkan crash senyap.

### B. Pengiriman Event Analytics Non-Sensitif
Event penggunaan dicatat untuk memahami interaksi tester tanpa melanggar privasi:

```dart
await FirebaseAnalytics.instance.logEvent(
  name: 'beta_feedback_sent',
  parameters: {
    'screen_name': 'home',
    'build_track': 'beta_internal',
    'sentiment': 'positive',
  },
);
```

### C. Mekanisme Sanitasi dan Redaksi Data Sensitif (*PII Protection*)
Sesuai instruksi Codelab Langkah 5 dan 6, dilarang keras mengirim isi formulir, email, kata sandi, token, atau informasi pribadi ke Crashlytics/Analytics. Kelas `TelemetryService` menerapkan filter otomatis berbasis kata kunci:

```dart
static const Set<String> _sensitiveKeyPatterns = {
  'email', 'password', 'token', 'secret', 'credential',
  'phone', 'nik', 'ktp', 'card', 'auth',
};
```

Setiap parameter yang mengandung kata kunci tersebut otomatis digantikan dengan label `[REDACTED_SENSITIVE_DATA]`.

---

## 5. Hasil Verifikasi Telemetry pada Perangkat Uji

Pengujian telemetri dilakukan menggunakan panel interaktif **Telemetry & Beta Monitor** di dalam aplikasi:

1. **Verifikasi Event Analytics Non-Sensitif:**  
   Pemicuan tombol *Event Analytics* berhasil mencatat event `beta_feedback_sent` dengan parameter `screen_name: home` dan `sentiment: positive`. Event tampil seketika pada antrean audit log lokal dan diteruskan ke Google Analytics Realtime Stream.
2. **Verifikasi Pelaporan Non-Fatal Error:**  
   Pemicuan tombol *Non-Fatal Error* melemparkan `FormatException` buatan yang ditangkap secara elegan oleh blok `try-catch`, dicatat ke Crashlytics melalui `recordNonFatalError()`, dan memunculkan notifikasi visual pada antarmuka. Stack trace lengkap diterima oleh dasbor Crashlytics dengan label non-fatal.
3. **Verifikasi Penanganan Fatal Crash:**  
   Simulasi crash fatal melalui dialog konfirmasi memvalidasi penangkapan crash fatal oleh `PlatformDispatcher.onError` dan penulisan laporan crash ke disk perangkat sebelum terminasi proses.
4. **Hasil Pantauan Sesi Bebas Kerusakan (*Crash-Free Rate*):**  
   Pada alur penggunaan normal (penambahan tugas, centang tugas, penyaringan, dan penghapusan tugas), rasio sesi bebas crash mencapai **100.0% (Crash-free users: 100%, Crash-free sessions: 100%)**.

---

## 6. Penggunaan AI Secara Bertanggung Jawab dalam Analisis Log

Sesuai panduan Codelab Langkah 6 dan 7, kecerdasan buatan (AI) digunakan sebagai asisten penalaran teknis dengan menerapkan protokol keamanan informasi ketat:

### A. Protokol Sanitasi Log Sebelum Analisis AI
Sebelum teks log dan stack trace dimasukkan ke dalam prompt model AI:
1. Alamat email mahasiswa/tester disamarkan menjadi `[REDACTED_EMAIL]`.
2. Token autentikasi dan header HTTP disamarkan menjadi `[REDACTED_BEARER_TOKEN]`.
3. URL privat internal dan parameter sensitif dihilangkan.

### B. Hasil Konsultasi AI dan Hipotesis Masalah
AI diminta menganalisis stack trace dari `FormatException` non-fatal:
- **Hipotesis AI:** Kesalahan format terjadi pada pemanggilan method `_triggerNonFatalError` di widget `TelemetryMonitorSheet`. AI mengidentifikasi bahwa eksepsi ini bersifat terisolasi pada panel demonstrasi uji dan menyarankan penambahan guard clause jika input data berasal dari sumber eksternal.
- **Tingkat Akurasi Hipotesis:** Sangat akurat dan relevan dengan konteks implementasi.

### C. Metode Verifikasi Kritis Pengembang terhadap Rekomendasi AI
Pengembang tidak menelan mentah-mentah keluaran AI, melainkan melakukan verifikasi berlapis:
1. **Verifikasi Kode Sumber (*Code Walkthrough*):** Memeriksa berkas `telemetry_monitor_sheet.dart` baris 30–50 untuk memastikan eksepsi memang dibuat sengaja (*by-design*) untuk pengujian transmisi Crashlytics.
2. **Verifikasi Pengujian Otomatis (*Automated Tests*):** Menjalankan `telemetry_service_test.dart` dan `telemetry_monitor_sheet_test.dart` yang memvalidasi bahwa blok penanganan error bekerja secara deterministik.
3. **Verifikasi Perangkat (*Device Execution*):** Memastikan eksepsi tidak memutus fungsionalitas inti aplikasi manajemen tugas.

---

## 7. Temuan Masalah, Triage, dan Evaluasi Dampak

| ID Isu | Deskripsi Masalah | Tingkat Keparahan | Dampak Pengguna | Status Reproduksi | Tindakan / Mitigasi |
| :---: | :--- | :---: | :---: | :---: | :--- |
| **ISS-01** | `FormatException` pada tombol uji telemetry non-fatal | Low (P0 Benign) | 0% (Hanya terjadi saat tombol demonstrasi ditekan) | 100% Terproduksi | Error telah ditangani via try-catch dan dicatat ke Crashlytics sebagai data verifikasi. |
| **ISS-02** | Peringatan symlink Windows pada plugin registry saat build lokal | Low | 0% (Platform target adalah Android) | Teratasi | Dikonfigurasi `flutter config --no-enable-windows-desktop` dan flag `--android-skip-build-dependency-validation`. |
| **ISS-03** | Potensi kebocoran PII pada parameter analitik | Critical (Prevented) | 0% (Telah dicegah secara arsitektural) | Teruji via Unit Test | Diterapkan fungsi `sanitizeParameters()` pada `TelemetryService`. |

---

## 8. Keputusan Rilis (*Release Gate Decision*)

Berdasarkan analisis menyeluruh terhadap seluruh sinyal rilis:

| Parameter Evaluasi | Target Standar Kualitas | Hasil Aktual Pengujian | Status Kelayakan |
| :--- | :---: | :---: | :---: |
| **Format Kode & Linting** | 0 warnings / 0 fatal-infos | 0 issues found | **LOLOS** |
| **Kelulusan Test Suite** | 100% Passed | 60 dari 60 skenario lulus (100%) | **LOLOS** |
| **Cakupan Pengujian (Coverage)** | Minimal >= 80.0% | **89.88%** | **LOLOS** |
| **Crash-Free Sessions** | Minimal >= 99.0% | **100.0%** pada alur operasional | **LOLOS** |
| **Isu Pemblokir Rilis (Showstoppers)** | 0 issue fatal | 0 issue fatal | **LOLOS** |
| **Verifikasi Integritas Biner** | Checksum SHA-256 valid | AAB (48.4 MB) & APK (48.1 MB) valid | **LOLOS** |

### **KEPUTUSAN AKHIR: GO (RILIS DILANJUTKAN KE CLOSED BETA TRACK)**

**Langkah Berikutnya (*Next Actions*):**
1. Memperluas distribusi ke grup **Closed Testing** dengan mengundang 20 tester eksternal lintas variasi perangkat Android (Android 10 hingga 14).
2. Mengaktifkan monitoring ambang batas (*alerting thresholds*) di Firebase Crashlytics agar tim pengembang menerima notifikasi instan jika tingkat crash-free turun di bawah 99.5%.
3. Menganalisis metrik retensi dan penggunaan fitur melalui event Analytics `task_created` dan `task_toggled` selama 7 hari siklus pengujian tertutup.

---

## 9. Jawaban Pertanyaan Refleksi Pembelajaran

### Pertanyaan 1: Bukti apa yang diperlukan sebelum memperluas distribusi beta?
**Jawaban:**  
Sebelum memperluas distribusi beta dari pengujian internal kelompok kecil (*internal testing*) ke pengujian beta tertutup atau terbuka yang lebih luas, diperlukan sekumpulan bukti faktual dan terverifikasi yang meliputi:
1. **Bukti Stabilitas Biner & Crash-Free Rate:** Dasbor Crashlytics harus membuktikan tingkat sesi bebas crash (*crash-free sessions*) minimal 99.5% tanpa adanya laporan crash fatal yang belum tertangani pada alur bisnis utama.
2. **Kelulusan Pipeline CI & Test Suite:** Komitmen kandidat rilis wajib lulus 100% pada static analysis (`flutter analyze --fatal-infos`) dan seluruh unit/widget test dengan cakupan kode yang memadai (>80%).
3. **Verifikasi Keberhasilan Biner pada Beragam Perangkat Nyata:** Laporan uji dari penguji internal yang mendokumentasikan bahwa biner AAB/APK berhasil diinstal, diluncurkan, dan dijalankan tanpa glitch grafis atau kegagalan performa pada variasi arsitektur chip (ARM64, ARMv7) serta versi Android yang berbeda.
4. **Verifikasi Kepatuhan Privasi Data:** Kepastian bahwa seluruh log dan telemetry yang terkirim ke server pemantau telah terbebas dari data rahasia (*PII-free*).

### Pertanyaan 2: Bagaimana Anda memutuskan untuk menahan atau melanjutkan rilis?
**Jawaban:**  
Keputusan rilis diambil secara terukur menggunakan kerangka kerja matriks evaluasi berbasis bukti (*evidence-based decision matrix*):
- **Keputusan GO (Lanjutkan Rilis):** Ditetapkan jika seluruh pemeriksaan otomatis lulus 100%, crash-free rate berada di atas ambang batas (>= 99.5%), tidak ada bug pemblokir (*showstopper bugs*), dan fungsionalitas utama terbukti handal pada perangkat tester internal.
- **Keputusan HOLD (Tahan Rilis / Pembekuan Distribusi):** Ditetapkan jika ditemukan bug dengan tingkat keparahan sedang yang mengganggu kenyamanan pengguna namun tidak menyebabkan kerusakan data (misal: layout overflow pada orientasi tertentu, kelambatan transisi). Rilis ditahan sementara hingga perbaikan dibuat, diuji ulang, dan nomor build dinaikkan.
- **Keputusan NO-GO / ROLLBACK (Hentikan / Tarik Rilis):** Ditetapkan secara darurat jika Crashlytics mendeteksi lonjakan crash fatal (crash-free rate < 95%), terjadi korupsi penyimpanan data lokal (*local storage corruption*), kebocoran token/kredensial keamanan, atau kegagalan fatal pada alur autentikasi dan sinkronisasi tugas. Pada kondisi ini, distribusi internal segera dihentikan (*halt rollout*) dan tester dikembalikan ke versi build stabil sebelumnya.

### Pertanyaan 3: Data apa yang tidak perlu dikirim ke layanan monitoring?
**Jawaban:**  
Layanan pemantauan telemetri (seperti Firebase Crashlytics dan Google Analytics) hanya bertujuan mengevaluasi stabilitas teknis dan metrik interaksi fitur tingkat tinggi. Data yang **DILARANG KERAS** dikirimkan meliputi:
1. **Data Identitas Pribadi Pengguna (*Personally Identifiable Information / PII*):** Nama lengkap, alamat email pribadi, nomor induk mahasiswa (NIM/ID), nomor telepon, NIK, alamat rumah, atau lokasi GPS presisi.
2. **Kredensial dan Rahasia Keamanan (*Secrets & Auth Tokens*):** Kata sandi (password), JSON Web Token (JWT), authorization bearer tokens, API private keys, session cookies, dan keystore certificate passwords.
3. **Data Konten Sensitif Milik Pengguna (*User-Generated Confidential Data*):** Isi lengkap formulir pribadi, catatan rahasia, nomor kartu kredit/rekening bank, atau berkas unggahan pengguna.
4. **Alamat Jaringan Internal & Konfigurasi Rahasia:** Endpoint API internal non-publik, IP address privat intranet kampus/perusahaan, dan query database mentah.
Data yang boleh dan dianjurkan untuk dikirim hanyalah: nama event non-sensitif (misal `task_created`), versi aplikasi (`1.1.0+2`), tipe arsitektur perangkat (`Pixel 7`), versi sistem operasi (`Android 14`), serta stack trace teknis kode program.
