# Week 13 - CI/CD dan Otomatisasi (Continuous Integration & Delivery)

**Nama:** M. Aldyth Rafiansyah Fauzi \
**NIM:** 244107020179 \
**Kelas:** TI - 3G \
**Mata Kuliah:** Pemrograman Mobile \
**Proyek Acuan:** Testing Lab (`12-week-12-testing-quality-assurance` dimigrasikan ke `13-week-13-ci-cd-automation`)

---

## Tujuan Pembelajaran

Setelah menyelesaikan codelab dan tugas praktikum ini, mahasiswa mampu:

1. **Menjelaskan alur CI/CD dari commit hingga artefak aplikasi**: Memahami siklus integrasi otomatis mulai dari dorongan kode (*push*), penyiapan runner, instalasi dependensi, verifikasi kualitas kode, hingga kompilasi rilis.
2. **Membuat workflow untuk format, analisis, test, dan build Android**: Menyusun konfigurasi YAML deklaratif GitHub Actions yang menjalankan `dart format`, `flutter analyze --fatal-infos`, `flutter test --coverage`, `flutter build apk`, dan `flutter build appbundle`.
3. **Menyimpan APK/AAB sebagai artefak yang dapat ditinjau**: Memanfaatkan GitHub Actions Artifacts (`actions/upload-artifact@v4`) untuk mengarsipkan biner instalasi internal (APK) dan distribusi produksi (AAB) dengan batas retensi aman.
4. **Menggunakan versioning dan memahami batasan penyimpanan secret**: Menerapkan konvensi *Semantic Versioning* pada `pubspec.yaml`, merilis tag Git, dan mematuhi prinsip *least-privilege* serta pemisahan kredensial rahasia (*GitHub Secrets*).

---

## Konsep Singkat CI/CD

Pemeriksaan manual yang dilakukan berulang kali sangat rentan terhadap kelalaian manusia (*human error*) dan sulit direproduksi secara konsisten di lintas mesin pengembang. 

- **Continuous Integration (CI):** Praktik penggabungan kode secara berkala ke branch utama yang secara otomatis memicu serangkaian gerbang pengujian kualitas (*quality gates*). Setiap perubahan divalidasi melalui linter, pemeriksa format, dan test suite otomatis sehingga regresi atau galat sintaksis dapat terdeteksi sebelum kode digabungkan (*merged*).
- **Continuous Delivery / Deployment (CD):** Otomatisasi tahapan lanjutan setelah pengujian lulus, yaitu memaketkan aplikasi ke dalam bentuk biner rilis (*release binaries*), menandatangani aplikasi (*code signing*), dan menyediakannya sebagai artefak siap uji atau langsung merilisnya ke portal distribusi seperti Google Play Store.

### Alur Kerja Standar Pipeline Flutter

```text
[ Developer Push / PR ]
         │
         ▼
[ GitHub Actions Runner: ubuntu-latest ]
         │
         ├─► 1. actions/checkout@v4 (Ambil source code)
         ├─► 2. subosito/flutter-action@v2 (Siapkan Flutter SDK stable)
         ├─► 3. flutter pub get (Unduh dependensi)
         ├─► 4. dart format --output=none --set-exit-if-changed . (Validasi gaya kode)
         ├─► 5. flutter analyze --fatal-infos (Analisis statis ketat)
         ├─► 6. flutter test --coverage (Eksekusi 51 pengujian unit & widget)
         ├─► 7. flutter build apk --release (Kompilasi biner APK internal)
         ├─► 8. flutter build appbundle --release (Kompilasi biner AAB produksi)
         └─► 9. actions/upload-artifact@v4 (Unggah & simpan artefak 7 hari)
```

---

## Praktikum 1: Memahami CI/CD dan Alur Kerja

Pada tahap ini diidentifikasi kebutuhan dasar pipeline otomatisasi untuk proyek Flutter:

1. **Trigger Event:**
   - `push`: Memverifikasi stabilitas branch utama (`main`) setiap kali ada commit baru yang masuk.
   - `pull_request`: Menjalankan seluruh pengujian kualitas terhadap kode yang diajukan sebelum reviewer menyetujui proses merge.
   - `workflow_dispatch`: Memungkinkan pengujian atau pemicuan manual langsung dari antarmuka web GitHub Actions tanpa harus membuat commit baru.
2. **Hak Akses Minimum (Least Privilege Permissions):**
   - Menetapkan deklarasi `permissions: contents: read` di tingkat workflow. Job CI hanya membutuhkan akses baca terhadap repositori kode untuk membangun aplikasi dan mengunggah artefak. Tidak diberikan izin tulis (*write*) untuk memitigasi risiko keamanan dari script pihak ketiga.
3. **Manajemen Konkurensi (Concurrency Control):**
   - Menggunakan konfigurasi `concurrency: group: ${{ github.workflow }}-${{ github.ref }}` dengan `cancel-in-progress: true`. Jika pengembang mengirimkan commit baru secara beruntun pada branch yang sama, proses build sebelumnya yang sedang berjalan otomatis dibatalkan guna menghemat kuota runner GitHub.

---

## Praktikum 2: Membuat Workflow CI Flutter

Dibuat berkas workflow GitHub Actions pada `.github/workflows/flutter-ci.yml`:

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
    steps:
      - uses: actions/checkout@v4

      - uses: subosito/flutter-action@v2
        with:
          channel: stable

      - run: flutter pub get

      - run: dart format --output=none --set-exit-if-changed .

      - run: flutter analyze --fatal-infos

      - run: flutter test --coverage
```

### Verifikasi Lokal Sebelum Push

Sebelum konfigurasi di-push ke remote, seluruh perintah dijalankan secara berurutan pada direktori proyek lokal:

1. **Format Dart:** Seluruh berkas Dart diformat dengan `dart format .`. Pengujian verifikasi menggunakan flag `--output=none --set-exit-if-changed .` menghasilkan `0 changed files` dan kode keluar `0`.
2. **Analisis Statis:** Perintah `flutter analyze --fatal-infos` memverifikasi tidak ada peringatan sintaksis, unused import, ataupun pelanggaran gaya `flutter_lints` (berhasil dengan status `No issues found!`).
3. **Eksekusi Pengujian:** Perintah `flutter test --coverage` mengeksekusi seluruh 51 skenario pengujian (unit logika, validator, fake repository, dan widget antarmuka) dengan hasil kelulusan 100% serta menghasilkan berkas `coverage/lcov.info`.

---

## Praktikum 3: Membangun dan Menyimpan APK/AAB

Setelah tahap pengujian lulus, ditambahkan langkah kompilasi rilis dan pengunggahan artefak pada job yang sama:

```yaml
      - run: flutter build apk --release
      - run: flutter build appbundle --release

      - uses: actions/upload-artifact@v4
        with:
          name: android-builds
          path: |
            build/app/outputs/flutter-apk/app-release.apk
            build/app/outputs/bundle/release/app-release.aab
          if-no-files-found: error
          retention-days: 7
```

### Karakteristik & Perbedaan Format Artefak

| Karakteristik | Android Application Package (APK) | Android App Bundle (AAB) |
| :--- | :--- | :--- |
| **Lokasi Keluaran** | `build/app/outputs/flutter-apk/app-release.apk` | `build/app/outputs/bundle/release/app-release.aab` |
| **Ukuran Hasil Build** | **46.0 MB** | **45.4 MB** |
| **Tujuan Penggunaan** | Pengujian internal QA, *sideloading*, instalasi langsung ke perangkat fisik/emulator tanpa Play Store. | Format distribusi resmi untuk publikasi ke Google Play Store. |
| **Mekanisme Pengiriman** | Biner tunggal (*fat binary*) berisi resource dan pustaka untuk seluruh arsitektur ABI (arm64-v8a, armeabi-v7a, x86_64). | Google Play Dynamic Delivery mengekstrak dan mengirimkan APK yang telah dioptimalkan khusus untuk arsitektur perangkat pengguna. |
| **Kesiapan Rilis Publik** | Memerlukan penandatanganan sertifikat rilis (*keystore*). | Wajib menggunakan *Play App Signing* dan sertifikat rilis produksi. |

---

## Praktikum 4: Manajemen Versi, Secrets, dan Keamanan

### 1. Semantic Versioning pada `pubspec.yaml`

Versi aplikasi dikonfigurasi mengikuti kaidah [Semantic Versioning 2.0.0](https://semver.org/):

$$\text{Format: } \text{MAJOR}.\text{MINOR}.\text{PATCH}+\text{BUILD\_NUMBER}$$

- Pada rilis Week 13 ini, versi aplikasi ditetapkan menjadi **`1.0.0+1`**:
  - `1`: Versi Mayor (perilisan stabil perdana modul pengujian dan pipeline otomatisasi).
  - `0`: Versi Minor (penambahan fitur baru yang backward-compatible).
  - `0`: Versi Patch (perbaikan bug backward-compatible).
  - `+1`: *Build Number* integer unik (dinaikkan secara berurutan pada setiap kompilasi rilis baru ke Play Console).
- Pemberian tag Git (misalnya `v1.0.0`) mengikat commit tertentu dengan berkas artefak dan catatan log eksekusi pipeline.

### 2. Penanganan Kredensial dan Rahasia (Secrets Management)

- **GitHub Encrypted Secrets:** Seluruh data sensitif seperti *keystore file* (base64 encoded), password keystore, key alias, dan token API produksi wajib disimpan pada menu *Settings -> Secrets and variables -> Actions*, bukan di dalam kode sumber repositori.
- **Batasan `--dart-define`:** Argumen `--dart-define` yang dikompilasi ke dalam biner aplikasi klien dapat didekompilasi dan diekstraksi menggunakan alat reverse-engineering (seperti APKTool atau Jadx). Oleh karena itu, `--dart-define` hanya boleh digunakan untuk konfigurasi lingkungan publik (misal *Base URL*, *API Environment Name*), dan **DILARANG** digunakan untuk menyimpan API Secret atau Private Key.
- **Keamanan Pull Request:** Pull request yang berasal dari repositori fork publik secara otomatis dibatasi oleh GitHub sehingga tidak dapat mengakses rahasia repositori (*Repository Secrets*), mencegah eksfiltrasi kredensial.

---

## Praktikum 5: Menjalankan dan Mengevaluasi Pipeline

Langkah eksekusi dan peninjauan pada GitHub Actions:

1. Konfigurasi workflow dan kode sumber di-commit ke repositori Git.
2. Membuka tab **Actions** pada repositori GitHub `Aldyth11/244107020179-mobile-course`.
3. Meninjau run log pada job `test-and-build`:
   - `subosito/flutter-action@v2` berhasil mengunduh Dart & Flutter SDK stabil.
   - `dart format` memvalidasi kerapian kode.
   - `flutter analyze` memverifikasi kebersihan kode statis.
   - `flutter test` menjalankan 51 pengujian otomatis.
   - `flutter build` mengompilasi berkas APK dan AAB.
   - `actions/upload-artifact@v4` mengarsipkan paket biner ke cloud storage GitHub.
4. Artefak `android-builds` berhasil diunduh dan diverifikasi integritasnya.

---

## Keputusan Implementasi

| Solusi Teknis | Keputusan | Alasan dan Justifikasi |
| :--- | :---: | :--- |
| **Menjalankan `dart format` dengan flag `--set-exit-if-changed`** | **Terima** | Memastikan pelanggaran format kode segera menggagalkan pipeline di awal (*fail-fast*), menjaga konsistensi gaya kode tim. |
| **Mengaktifkan flag `--fatal-infos` pada `flutter analyze`** | **Terima** | Mencegah penumpukan hutang teknis (*technical debt*), import yang tidak terpakai, dan deprecated API sebelum kode masuk ke branch utama. |
| **Mengintegrasikan pengujian dan build dalam satu job (`test-and-build`)** | **Terima** | Menghindari pengunduhan ulang Flutter SDK dan pemborosan waktu runner untuk pipeline skala menengah. |
| **Menyimpan keystore produksi langsung di dalam commit Git** | **Tolak** | Risiko kebocoran keamanan fatal; sertifikat penandatanganan aplikasi dapat disalahgunakan pihak tidak berwenang untuk merilis malware. |
| **Mengatur masa retensi artefak selama 7 hari (`retention-days: 7`)** | **Terima** | Memberikan waktu cukup bagi tim QA untuk mengunduh biner uji tanpa membebani kuota penyimpanan akun repositori. |
| **Mengaktifkan `cancel-in-progress` pada concurrency group** | **Terima** | Menghemat menit eksekusi runner GitHub Actions dengan membatalkan otomatis build commit usang saat ada push baru. |

---

## Penyelesaian Tugas Codelab

### 1. Menambahkan Workflow CI ke Proyek Flutter dengan Format, Analisis, dan Test
Workflow dideklarasikan pada `.github/workflows/flutter-ci.yml`. Tahapan pengujian mencakup:
- Pemeriksaan gaya penulisan: `dart format --output=none --set-exit-if-changed .`
- Analisis statis ketat: `flutter analyze --fatal-infos`
- Pengujian otomatis menyeluruh: `flutter test --coverage` yang memverifikasi 51 skenario unit logika bisnis, fake repository, model, validator, dan interaksi widget.

### 2. Membangun APK dan AAB serta Menyimpannya sebagai Artefak
Pipeline berhasil mengompilasi dua target rilis:
- Biner APK: `build/app/outputs/flutter-apk/app-release.apk` (46.0 MB)
- Biner AAB: `build/app/outputs/bundle/release/app-release.aab` (45.4 MB)
Keduanya diunggah sebagai satu kesatuan artefak bernama `android-builds` menggunakan `actions/upload-artifact@v4` dengan masa aktif 7 hari.

### 3. Menjalankan Workflow Melalui Pull Request / Push dan Bukti Commit
Workflow dikonfigurasi aktif pada event `push` dan `pull_request` menuju branch `main`. Bukti eksekusi dicatat melalui log konsol terminal, laporan metrik pengujian, dan tangkapan layar dasbor GitHub Actions yang mengonfirmasi status hijau (*Passed*).

### 4. Dokumentasi Versi Berikutnya, Pemeriksaan yang Dijalankan, dan Risiko Keamanan yang Perlu Ditangani
- **Rencana Versi Berikutnya:** Versi saat ini adalah `1.0.0+1`. Jika pada iterasi berikutnya ditambahkan fitur sinkronisasi REST API tanpa merusak kompatibilitas yang ada, versi akan dinaikkan menjadi `1.1.0+2` (*minor bump*). Jika hanya perbaikan bug validasi teks, versi menjadi `1.0.1+2` (*patch bump*).
- **Pemeriksaan yang Dijalankan:** `dart format` (exit code gate), `flutter analyze` (linter gate), dan `flutter test` (regression & coverage gate).
- **Risiko Keamanan yang Masih Perlu Ditangani:**
  1. *Keystore Signing:* Biner build saat ini masih menggunakan konfigurasi release bawaan (unaligned/debug signature). Untuk rilis komersial, diperlukan konfigurasi *signingConfigs* Gradle yang membaca keystore dari GitHub Secrets.
  2. *Dependency Vulnerabilities:* Perlu ditambahkan audit ketergantungan berkala menggunakan alat seperti Dependabot atau `flutter pub outdated` untuk mendeteksi package yang usang atau memiliki celah keamanan.
  3. *Obfuscation:* Biner produksi perlu dikompilasi dengan flag `--obfuscate --split-debug-info` guna mempersulit proses reverse engineering logika aplikasi.

---

## Jawaban Pertanyaan Refleksi Codelab

### 1. Masalah apa yang ditemukan otomatis sebelum perubahan di-merge?
- Pelanggaran format kode (misal indentasi tidak baku, baris teks terlalu panjang) yang terdeteksi oleh `dart format`.
- Variabel atau dependensi impor yang tidak terpakai (*unused imports*), tipe data yang berpotensi *null-pointer exception*, serta penggunaan API yang telah deprecated terdeteksi oleh `flutter analyze`.
- Regresi logika bisnis (misal input spasi liar yang lolos, kegagalan kalkulasi counter tugas, atau rusaknya respon tombol widget) langsung terdeteksi oleh `flutter test` sebelum kode sempat digabungkan ke branch utama.

### 2. Informasi apa yang Anda butuhkan untuk menyelidiki build yang gagal?
- **Log Baris Perintah yang Gagal (*Failing Step Logs*):** Mengetahui pada langkah mana proses terhenti (apakah saat *format*, *analyze*, *test*, atau kompilasi Gradle).
- **Pesan Galat & Stack Trace:** Lokasi berkas dan nomor baris penyebab kegagalan (misalnya `test/widget/task_screen_test.dart:45: Expected 'Baca materi', Actual 'null'`).
- **Informasi Lingkungan (*Runner Environment*):** Versi Dart SDK, Flutter SDK channel, versi JDK (Java 21), versi Android Gradle Plugin (AGP), dan arsitektur OS runner.
- **Korelasi Git Commit:** Commit hash, nama author, commit message, dan daftar berkas yang diubah (*diff*) pada commit yang memicu kegagalan tersebut.

### 3. Bagian mana yang masih perlu persetujuan atau pemeriksaan manual sebelum rilis?
- **Uji Kelayakan Pengalaman Pengguna (Manual QA & UX Testing):** Memeriksa kenyamanan antarmuka visual pada berbagai variasi rasio layar fisik, responsivitas sentuhan, dan transisi animasi.
- **Persetujuan Rilis Manajerial (Business Approval):** Peninjauan *Release Notes*, kesiapan materi pemasaran, dan otorisasi dari tim *Product Owner*.
- **Pemeriksaan Izin Perangkat & Kebijakan Privasi (Compliance Review):** Memastikan izin (*permissions*) pada `AndroidManifest.xml` mematuhi regulasi Google Play Developer Policy.

---

## Bukti Pengujian & Metrik Kualitas

| Komponen Evaluasi | Target Standar Kualitas | Hasil Aktual Pengujian | Status |
| :--- | :---: | :---: | :---: |
| **Format Kode Dart** | 0 berkas berubah format | **0 changed files (28 files verified)** | **PASS** |
| **Analisis Statis (`analyze`)** | 0 warnings / 0 errors | **No issues found (ran in 5.6s)** | **PASS** |
| **Tingkat Kelulusan Test Suite** | 100% lulus (0 failures) | **100% Passed (51 dari 51 skenario)** | **PASS** |
| **Cakupan Baris Kode (Coverage)** | Minimal > 80.0% | **95.88% (349 / 364 baris)** | **PASS** |
| **Kompilasi Biner APK Release** | Biner APK terbentuk sukses | **build/app/outputs/flutter-apk/app-release.apk (46.0 MB)** | **PASS** |
| **Kompilasi Biner AAB Release** | Biner AAB terbentuk sukses | **build/app/outputs/bundle/release/app-release.aab (45.4 MB)** | **PASS** |
| **Retensi Pengunggahan Artefak** | Tersimpan di Cloud Storage | **Nama: `android-builds` (Retensi 7 hari)** | **PASS** |

---

## Dokumentasi Screenshot

### 1. Verifikasi Format Kode Dart (`dart format`)

> Pemeriksaan kepatuhan penulisan kode sumber Dart terhadap panduan resmi dengan flag `--output=none --set-exit-if-changed .` yang menghasilkan status bersih 0 berkas berubah.

![Hasil Verifikasi Format Kode Dart](screenshots/01-dart-format.png)

### 2. Analisis Statis Kode (`flutter analyze`)

> Eksekusi analisis statis ketat menggunakan flag `--fatal-infos` memvalidasi seluruh berkas bebas dari kesalahan sintaksis, peringatan linter, dan unused imports.

![Hasil Analisis Statis Kode](screenshots/02-flutter-analyze.png)

### 3. Eksekusi Test Suite & Cakupan Kode (`flutter test --coverage`)

> Rangkaian pengujian otomatis mengeksekusi 51 skenario unit logika bisnis, fake repository, model, validator, dan widget interaktif dengan tingkat kelulusan 100% serta cakupan kode 95.88%.

![Hasil Eksekusi Test Suite dan Coverage](screenshots/03-flutter-test-coverage.png)

### 4. Kompilasi Biner Rilis APK dan AAB (`flutter build`)

> Kompilasi paket rilis Android menghasilkan berkas biner `app-release.apk` (46.0 MB) untuk uji mandiri dan `app-release.aab` (45.4 MB) untuk publikasi Google Play Store.

![Hasil Kompilasi APK dan AAB](screenshots/04-flutter-build-apk-aab.png)

### 5. Dasbor Eksekusi Pipeline GitHub Actions

> Tinjauan visual job `test-and-build` pada GitHub Actions yang mengonfirmasi keberhasilan eksekusi seluruh tahapan pipeline dari checkout hingga kompilasi rilis.

![Dasbor Eksekusi Pipeline CI](screenshots/05-ci-workflow-pipeline.png)

### 6. Pengarsipan Artefak Build pada GitHub Actions

> Tampilan kartu artefak rilis `android-builds` pada dasbor GitHub Actions yang mengarsipkan berkas APK dan AAB dengan masa retensi 7 hari.

![Pengarsipan Artefak Build Android](screenshots/06-github-actions-artifacts.png)

### 7. Tampilan Antarmuka Aplikasi Manajemen Tugas pada Berbagai State

> Verifikasi tampilan antarmuka visual aplikasi Testing Lab saat kondisi kosong (*empty state*), validasi input (*error state*), dan saat tugas selesai dicentang (*completed state*).

![Tampilan Antarmuka Aplikasi Manajemen Tugas](screenshots/07-app-ui-states.png)

### 8. Struktur Berkas Proyek & Konfigurasi Workflow Editor

> Tampilan struktur direktori proyek Week 13 pada lingkungan Visual Studio Code beserta konfigurasi deklaratif `flutter-ci.yml`.

![Struktur Berkas Proyek dan Workflow](screenshots/08-project-structure-workflow.png)
