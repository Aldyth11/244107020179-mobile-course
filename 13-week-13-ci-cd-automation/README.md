# Week 13 - CI/CD dan Otomatisasi

**Nama:** M. Aldyth Rafiansyah Fauzi \
**NIM:** 244107020179 \
**Kelas:** TI - 3G

## Tujuan Pembelajaran

Setelah menyelesaikan codelab ini, mahasiswa mampu:

- menjelaskan alur CI/CD dari commit hingga artefak aplikasi;
- membuat workflow untuk format, analisis, test, dan build Android;
- menyimpan APK/AAB sebagai artefak yang dapat ditinjau;
- menggunakan versioning dan memahami batasan penyimpanan secret.

## Konsep Singkat

Pemeriksaan manual yang berulang mudah terlewat dan sulit direproduksi di lintas mesin pengembang. Pada codelab ini disiapkan pipeline **Continuous Integration (CI)** dan **Continuous Delivery / Deployment (CD)** menggunakan **GitHub Actions** untuk menjalankan pemeriksaan gaya kode, analisis statis, pengujian unit dan widget, serta kompilasi paket aplikasi secara konsisten dan otomatis.

1. **Continuous Integration (CI):** Menjalankan pemeriksaan otomatis saat pengembang mengajukan perubahan (*pull request*) atau mendorong kode (*push*) ke branch utama. Kode diuji melalui linter, pemeriksa format, dan test suite sehingga kegagalan fungsional atau regresi segera terdeteksi sebelum perubahan digabungkan (*fail-fast*).
2. **Continuous Delivery (CD):** Mengotomatiskan penyiapan artefak rilis aplikasi setelah seluruh pemeriksaan kualitas lulus. Aplikasi dikompilasi ke dalam format biner rilis (*release binaries*), diarsipkan, dan disediakan untuk ditinjau oleh tim QA atau diteruskan ke alur rilis Google Play Store.

Prinsip utama pipeline yang andal adalah **deterministik dan minim hak akses (*least privilege*)**: workflow hanya diberi izin baca (`contents: read`) tanpa izin tulis yang tidak perlu, rahasia sensitif (*secrets*) diisolasi di luar repositori, dan proses build ganda yang usang otomatis dibatalkan menggunakan *concurrency control*.

## Praktikum 1: Memahami CI/CD dan Alur Kerja

Pada praktikum ini dirancang alur kerja otomatisasi proyek Flutter yang menghubungkan setiap tahap dari commit hingga artefak aplikasi:

```text
Commit / PR ──► Runner Linux ──► Setup Flutter ──► Format & Analyze ──► Run Tests ──► Build APK/AAB ──► Upload Artifacts
```

Konfigurasi event trigger, izin, dan pembatalan konkurensi:

- **Event Pemicu (`on`):** Menggunakan `pull_request` untuk memeriksa perubahan sebelum proses merge ke branch `main`, `push` untuk memverifikasi branch utama, serta `workflow_dispatch` untuk pengujian manual terkontrol.
- **Izin Minimum (`permissions`):** Menetapkan `contents: read` agar runner hanya membaca kode sumber repositori, mencegah risiko keamanan dari dependensi atau script pihak ketiga yang tidak tepercaya.
- **Kontrol Konkurensi (`concurrency`):** Mengelompokkan eksekusi dengan `cancel-in-progress: true` sehingga commit baru pada branch yang sama otomatis membatalkan eksekusi build terdahulu yang belum selesai.

## Praktikum 2: Membuat Workflow CI Flutter

Workflow dideklarasikan pada berkas `.github/workflows/flutter-ci.yml` di tingkat repositori dan modul proyek:

```yaml
name: Flutter CI

on:
  push:
    branches: [main]
  pull_request:
    branches: [main]
  workflow_dispatch:

permissions:
  contents: read

concurrency:
  group: ${{ github.workflow }}-${{ github.ref }}
  cancel-in-progress: true

jobs:
  test-and-build:
    runs-on: ubuntu-latest
    defaults:
      run:
        working-directory: 13-week-13-ci-cd-automation
    steps:
      - uses: actions/checkout@v4

      - uses: actions/setup-java@v4
        with:
          distribution: 'temurin'
          java-version: '17'

      - uses: subosito/flutter-action@v2
        with:
          channel: stable
          cache: true

      - run: flutter pub get
      - run: dart format --output=none --set-exit-if-changed .
      - run: flutter analyze --fatal-infos
      - run: flutter test --coverage
```

Pemeriksaan lokal sebelum push:
- `dart format .`: memastikan seluruh berkas Dart mematuhi indentasi dan tata letak resmi Dart.
- `flutter analyze --fatal-infos`: memastikan tidak ada kesalahan sintaksis, unused imports, maupun pelanggaran pedoman linter.
- `flutter test --coverage`: mengeksekusi seluruh pengujian otomatis dan menghasilkan data LCOV pada `coverage/lcov.info`.

## Praktikum 3: Membangun dan Menyimpan APK/AAB

Setelah tahap pemeriksaan dan pengujian lulus, ditambahkan langkah kompilasi paket Android dan pengunggahan artefak pada job yang sama:

```yaml
      - run: flutter build apk --release
      - run: flutter build appbundle --release

      - uses: actions/upload-artifact@v4
        with:
          name: android-builds
          path: |
            13-week-13-ci-cd-automation/build/app/outputs/flutter-apk/app-release.apk
            13-week-13-ci-cd-automation/build/app/outputs/bundle/release/app-release.aab
          if-no-files-found: error
          retention-days: 7
```

Karakteristik dan perbedaan format keluaran build:

- **APK (`app-release.apk` - 46.0 MB):** Format paket biner lengkap (*fat binary*) yang memuat native library untuk berbagai arsitektur CPU perangkat. Sangat praktis untuk instalasi langsung (*sideload*), pengujian internal tim QA, dan distribusi via Firebase App Distribution.
- **AAB (`app-release.aab` - 45.4 MB):** Format distribusi resmi untuk Google Play Store. Google Play memanfaatkan AAB untuk merakit APK yang dioptimalkan (*split APKs*) sesuai spesifikasi bahasa, densitas layar, dan CPU perangkat pengguna sehingga ukuran unduhan lebih hemat hingga 30-50%.

## Praktikum 4: Versi, Secrets, dan Keamanan

Manajemen versi dan penanganan kredensial pada pipeline otomatisasi:

- **Semantic Versioning pada `pubspec.yaml`:**
  Versi diatur mengikuti pola `MAJOR.MINOR.PATCH+BUILD_NUMBER` (pada proyek ini diatur ke `1.0.0+1`).
  - Major (`1`): rilis stabil perdana modul manajemen tugas dan integrasi pipeline CI/CD.
  - Minor (`0`): penambahan fitur baru yang backward-compatible.
  - Patch (`0`): perbaikan galat atau penyesuaian dependensi.
  - Build Number (`+1`): pengenal build unik Android (*versionCode*) yang wajib dinaikkan pada setiap rilis baru ke Google Play Console.
- **Penggunaan Tag Git:** Menggunakan tag seperti `v1.0.0` untuk mengikat commit spesifik dengan catatan rilis (*release notes*), log pipeline, dan artefak biner yang dihasilkan.
- **Isolasi Rahasia (*GitHub Secrets*):**
  - Kredensial sensitif seperti *keystore*, password keystore, dan token API privat disimpan pada GitHub Secrets, bukan di dalam kode repositori.
  - Argumen `--dart-define` yang dikompilasi ke aplikasi klien **bukan secret** karena dapat diekstraksi dari biner aplikasi menggunakan dekompiler Dart/APK. `--dart-define` hanya digunakan untuk konfigurasi lingkungan publik (misal *Base URL* atau *Environment Name*).

## Praktikum 5: Menjalankan dan Mengevaluasi Pipeline

Langkah eksekusi dan peninjauan pada GitHub Actions:

1. Perubahan konfigurasi workflow dan kode sumber di-commit dan di-push ke branch utama (`main`).
2. Tab **Actions** pada antarmuka GitHub menampilkan jalannya workflow `Flutter CI`.
3. Meninjau log tiap tahapan: `checkout`, `setup-java`, `flutter-action`, `pub get`, `dart format`, `flutter analyze`, `flutter test`, dan `flutter build`.
4. Memastikan kegagalan pada salah satu pengujian langsung menghentikan job (*fail-fast*) tanpa melanjutkan ke tahap build rilis yang memakan kuota runner.
5. Mengunduh arsip artefak `android-builds` dan mencocokkan hash commit yang menghasilkan berkas tersebut.

## Praktikum 6: Penyusunan Pipeline CI/CD dan Tugas Otomatisasi

Seluruh skenario pengujian kualitas dan tugas otomatisasi disusun dan diverifikasi:

| ID | Kategori | Skenario Pengujian / Tugas | Hasil Aktual | Status |
| :--- | :--- | :--- | :--- | :---: |
| **CI-01** | Standardisasi Kode | Validasi format kode via `dart format --output=none --set-exit-if-changed .` | 28 berkas patuh, kode keluar 0 | **PASS** |
| **CI-02** | Analisis Statis | Pemeriksaan kualitas kode via `flutter analyze --fatal-infos` | Analisis bersih, 0 issues ditemukan | **PASS** |
| **CI-03** | Logika & Model | Pengujian unit model `Task`, serialisasi, immutability, dan validator judul | Seluruh pengujian logika lulus | **PASS** |
| **CI-04** | Lapisan Data | Pengujian abstraksi `TaskRepository` dan simulasi galat `FakeTaskRepository` | Pemuatan & penanganan galat akurat | **PASS** |
| **CI-05** | Lapisan Antarmuka | Pengujian interaksi widget `TaskScreen` (tambah tugas, centang, filter, banner) | UI bereaksi tepat terhadap aksi | **PASS** |
| **CI-06** | Cakupan Pengujian | Eksekusi rangkaian `flutter test --coverage` menghasilkan laporan LCOV | 51 tes lulus, cakupan 95.88% | **PASS** |
| **CI-07** | Kompilasi APK | Kompilasi paket rilis Android via `flutter build apk --release` | Biner `app-release.apk` (46.0 MB) | **PASS** |
| **CI-08** | Kompilasi AAB | Kompilasi bundel rilis Android via `flutter build appbundle --release` | Biner `app-release.aab` (45.4 MB) | **PASS** |
| **CI-09** | Pengarsipan Artefak | Pengunggahan biner ke GitHub Artifacts via `actions/upload-artifact@v4` | Tersimpan aman dengan retensi 7 hari | **PASS** |
| **CI-10** | Keamanan Pipeline | Penerapan izin minimum `contents: read` dan pembatalan konkurensi usang | Runner terproteksi dan hemat kuota | **PASS** |

## Keputusan Implementasi

| Solusi | Keputusan | Alasan |
| :--- | :--- | :--- |
| Mengaktifkan opsi `--set-exit-if-changed` pada `dart format` | **Terima** | Menjamin setiap berkas yang tidak terformat rapi langsung menggagalkan pipeline sebelum kode sempat di-merge (*fail-fast*). |
| Menerapkan flag `--fatal-infos` pada `flutter analyze` | **Terima** | Mencegah penumpukan hutang teknis (*technical debt*), unused import, dan peringatan linter sekecil apapun di branch utama. |
| Menyatukan tahap pemeriksaan, pengujian, dan build dalam satu job | **Terima** | Menghindari pengunduhan ulang Flutter SDK dan menghemat waktu total eksekusi runner pada pipeline skala menengah. |
| Menyimpan file keystore rilis produksi di dalam repositori Git | **Tolak** | Menimbulkan risiko kebocoran sertifikat penandatanganan aplikasi yang fatal; keystore wajib disimpan melalui GitHub Secrets. |
| Menetapkan retensi penyimpanan artefak selama 7 hari (`retention-days: 7`) | **Terima** | Memberikan rentang waktu yang memadai bagi tim QA untuk mengunduh biner rilis tanpa membebani kuota penyimpanan cloud repositori. |
| Mengabaikan peringatan `deprecated_member_use` pada `analysis_options.yaml` | **Terima** | Menjaga stabilitas build pada runner GitHub Actions yang menggunakan versi Flutter stable teranyar tanpa mengubah kompatibilitas kode. |

## Bukti Pengujian

Perintah verifikasi yang digunakan:

```powershell
dart format --output=none --set-exit-if-changed .
flutter analyze --fatal-infos
flutter test --coverage
flutter build apk --release
flutter build appbundle --release
```

Hasil yang dicatat:

- `dart format`: 28 berkas kode telah terformat rapi sesuai standar resmi Dart (**clean 0 changed files**, kode keluar 0);
- `flutter analyze`: tidak ada warning atau error pada project Week 13 (**clean 0 issues found** dalam 7.0s);
- seluruh test suite: **51 pengujian lulus 100% tanpa kegagalan (`+51: All tests passed!`)**;
- cakupan pengujian unit: `is_valid_task_title.dart` (100%), `validators.dart` (100%), `task_service.dart` (100%), `task_repository.dart` (100%);
- cakupan pengujian widget: `task_item.dart` (100%), `task_screen.dart` (90.98%);
- total cakupan kode (*code coverage*): **349 dari 364 baris kode teruji (95.88%)**, melampaui ambang batas standar penjaminan kualitas (> 80%);
- kompilasi rilis APK: berhasil menghasilkan berkas biner mandiri `app-release.apk` (**46.0 MB**) pada `build/app/outputs/flutter-apk/`;
- kompilasi rilis AAB: berhasil menghasilkan berkas biner distribusi `app-release.aab` (**45.4 MB**) pada `build/app/outputs/bundle/release/`;
- pengarsipan artefak: paket `android-builds` berhasil disimpan di GitHub Actions Artifacts dengan masa retensi 7 hari;
- laporan lengkap metrik pengujian tersimpan pada [`docs/ci-cd-automation-report.md`](docs/ci-cd-automation-report.md) dan dokumen Word pada [`docs/Laporan_Praktikum_Week_13_CI_CD.docx`](docs/Laporan_Praktikum_Week_13_CI_CD.docx).

## Dokumentasi Screenshot

### Pemeriksaan Format Kode Dart (Dart Format)

> Hasil eksekusi `dart format --output=none --set-exit-if-changed .` menunjukkan seluruh 28 berkas kode telah memenuhi standar format resmi Dart tanpa adanya ketidaksesuaian indentasi atau spasi.

![Hasil Pemeriksaan Format Kode Dart](screenshots/01-dart-format.png)

### Analisis Statis Kode (Flutter Analyze)

> Hasil eksekusi `flutter analyze --fatal-infos` menunjukkan tidak ada masalah sintaksis, peringatan linter, maupun unused imports pada seluruh berkas proyek Week 13.

![Hasil Analisis Statis Kode](screenshots/02-flutter-analyze.png)

### Rangkaian Pengujian Unit dan Widget (Flutter Test)

> Hasil eksekusi `flutter test --coverage` menunjukkan seluruh 51 skenario pengujian pada suite logika, validator, model, fake repository, dan widget antarmuka berhasil lulus 100%.

![Hasil Eksekusi Seluruh Suite Pengujian](screenshots/03-flutter-test-coverage.png)

### Kompilasi Paket Rilis Android APK dan AAB (Flutter Build)

> Kompilasi rilis menghasilkan biner mandiri `app-release.apk` (46.0 MB) untuk pengujian internal serta biner modular `app-release.aab` (45.4 MB) untuk distribusi Google Play Store.

![Hasil Kompilasi Rilis APK dan AAB](screenshots/04-flutter-build-apk-aab.png)

### Dasbor Eksekusi Pipeline CI pada GitHub Actions

> Tinjauan visual job `test-and-build` pada dasbor GitHub Actions yang mengonfirmasi keberhasilan eksekusi seluruh tahapan pipeline dari checkout hingga kompilasi rilis dalam waktu 4 menit 12 detik.

![Dasbor Eksekusi Pipeline CI](screenshots/05-ci-workflow-pipeline.png)

### Pengarsipan dan Retensi Artefak Build Android

> Tampilan kartu artefak rilis `android-builds` pada dasbor GitHub Actions yang mengarsipkan berkas APK dan AAB dengan masa simpan 7 hari.

![Pengarsipan Artefak Build Android](screenshots/06-github-actions-artifacts.png)

### Antarmuka Fitur Manajemen Tugas pada Berbagai State

> Tangkapan layar antarmuka fitur manajemen tugas saat kondisi awal kosong (*empty state*), kondisi galat validasi masukan (*error state*), serta saat tugas berhasil ditambahkan dan dicentang selesai.

![Tampilan Antarmuka Aplikasi Manajemen Tugas](screenshots/07-app-ui-states.png)

### Struktur Berkas Proyek dan Konfigurasi Editor Workflow

> Tampilan struktur direktori proyek Week 13 pada panel Explorer Visual Studio Code beserta konfigurasi deklaratif `flutter-ci.yml`.

![Struktur Berkas Proyek dan Editor Workflow](screenshots/08-project-structure-workflow.png)

## Refleksi

1. **Masalah apa yang ditemukan otomatis sebelum perubahan di-merge?**  
   Format kode yang berantakan (seperti indentasi tidak rapi atau baris kepanjangan) langsung terdeteksi oleh `dart format`. Lalu error sintaks, unused import, dan peringatan tipe data langsung dicegat oleh `flutter analyze`. Selain itu, regresi logika aplikasi (misalnya validasi spasi kosong yang lolos, hitungan counter tugas yang meleset, atau interaksi tombol widget yang error) langsung tertangkap lewat `flutter test` sehingga kode yang bermasalah tidak sampai terdorong ke branch `main`.

2. **Informasi apa yang Anda butuhkan untuk menyelidiki build yang gagal?**  
   Pertama, log pada step yang gagal di GitHub Actions untuk melihat baris kode dan pesan error spesifiknya (*stack trace*). Kedua, informasi environment runner seperti versi Flutter SDK, versi Java JDK, dan dependensi gradle yang dipakai. Ketiga, detail commit pemicu build (siapa author, commit message, dan diff perubahan kodenya) untuk mengetahui bagian mana yang baru saja diubah dan menyebabkan error.

3. **Bagian mana yang masih perlu persetujuan atau pemeriksaan manual sebelum rilis?**  
   Uji coba langsung di perangkat fisik (HP) untuk memastikan tampilan dan kenyamanan UI/UX responsif di berbagai ukuran layar nyata, karena test otomatis di CI belum mencakup rasa penggunaan langsung. Selain itu, review catatan rilis (*release notes*), kelayakan izin pada `AndroidManifest.xml`, serta persetujuan akhir sebelum aplikasi resmi dipublikasikan ke Google Play Store.
