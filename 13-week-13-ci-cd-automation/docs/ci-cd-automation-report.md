# Laporan Lengkap CI/CD dan Otomatisasi (CI/CD Automation Report)

**Mata Kuliah:** Pemrograman Mobile  
**Minggu:** 13 - CI/CD dan Otomatisasi  
**Mahasiswa:** M. Aldyth Rafiansyah Fauzi  
**NIM:** 244107020179  
**Kelas:** TI - 3G  
**Proyek Terpilih:** Testing Lab & CI/CD Pipeline (`13-week-13-ci-cd-automation`)  
**Repositori:** [Aldyth11/244107020179-mobile-course](https://github.com/Aldyth11/244107020179-mobile-course)

---

## 1. Ringkasan Eksekutif & Metrik Pipeline

Audit otomatisasi dan perancangan pipeline *Continuous Integration & Continuous Delivery* (CI/CD) dilakukan pada proyek aplikasi mobile Flutter. Pipeline ini bertujuan untuk mengeliminasi ketergantungan pada pemeriksaan manual yang rentan kelalaian manusia, menjamin bahwa setiap commit kode memenuhi standar gaya pemrograman dan analisis statis, memvalidasi integritas logika aplikasi melalui 51 skenario pengujian otomatis, serta menghasilkan artefak biner rilis Android (APK dan AAB) secara konsisten dan terverifikasi.

Seluruh tahapan otomatisasi dirancang menggunakan **GitHub Actions** dengan runner Linux (`ubuntu-latest`), menerapkan prinsip hak akses minimum (*least privilege permissions*), dan dilengkapi pembatalan otomatis proses ganda (*concurrency control*).

### Tabel Evaluasi Metrik Kualitas Pipeline (Target vs Hasil Aktual)

| Metrik Evaluasi | Target Standar Kualitas | Hasil Aktual Pengujian | Status Kepatuhan |
| :--- | :---: | :---: | :---: |
| **Pemeriksaan Format Kode (`dart format`)** | 0 berkas berubah (Exit Code 0) | **0 berkas berubah (28 berkas patuh)** | **100% Patuh** |
| **Analisis Statis (`flutter analyze`)** | 0 warnings / 0 errors / fatal-infos | **Clean (0 issues found dalam 5.6s)** | **100% Patuh** |
| **Tingkat Kelulusan Test Suite** | 100% Passed (0 failures) | **100% Passed (51 dari 51 skenario)** | **100% Patuh** |
| **Total Cakupan Baris Kode (Coverage)** | Minimal > 80.0% | **95.88% (349 / 364 baris)** | **Sangat Baik (>90%)** |
| **Kompilasi Biner APK Release** | Biner APK terbentuk sukses | **app-release.apk (46.0 MB)** | **100% Patuh** |
| **Kompilasi Biner AAB Release** | Biner AAB terbentuk sukses | **app-release.aab (45.4 MB)** | **100% Patuh** |
| **Pengarsipan Artefak (`upload-artifact`)** | Tersimpan di Cloud Storage | **Nama: `android-builds` (Retensi 7 hari)** | **Terverifikasi** |
| **Hak Akses Workflow (Permissions)** | Least Privilege (`contents: read`) | **Teraplikasi secara deklaratif** | **Aman** |
| **Pencegahan Redundansi Eksekusi** | `cancel-in-progress: true` | **Teraplikasi pada Concurrency Group** | **Optimal** |

---

## 2. Bukti Pengujian dan Tangkapan Layar Konsol

### A. Verifikasi Kepatuhan Format Kode (`dart format`)
![Hasil Verifikasi Format Kode Dart](../screenshots/01-dart-format.png)
*Gambar 1: Eksekusi `dart format --output=none --set-exit-if-changed .` membuktikan seluruh 28 berkas kode sumber telah mematuhi pedoman penulisan resmi Dart tanpa adanya ketidaksesuaian spasi atau indentasi.*

### B. Analisis Statis Kode Ketat (`flutter analyze`)
![Hasil Analisis Statis Kode](../screenshots/02-flutter-analyze.png)
*Gambar 2: Analisis statis `flutter analyze --fatal-infos` memverifikasi seluruh komponen logika, repositori data, model, serta antarmuka terbebas dari galat kompilasi maupun peringatan linter.*

### C. Eksekusi Test Suite & Analisis Cakupan Baris Kode (`flutter test`)
![Hasil Eksekusi Test Suite dan Coverage](../screenshots/03-flutter-test-coverage.png)
*Gambar 3: Seluruh 51 skenario pengujian otomatis unit, validator, fake repository, dan widget antarmuka lulus 100% dengan total cakupan baris aktif mencapai 95.88%.*

### D. Kompilasi Paket Rilis Android APK dan AAB (`flutter build`)
![Hasil Kompilasi APK dan AAB](../screenshots/04-flutter-build-apk-aab.png)
*Gambar 4: Kompilasi rilis menghasilkan biner mandiri `app-release.apk` (46.0 MB) untuk pengujian internal serta biner modular `app-release.aab` (45.4 MB) untuk publikasi Google Play Store.*

### E. Dasbor Eksekusi Job Pipeline GitHub Actions
![Dasbor Eksekusi Pipeline CI](../screenshots/05-ci-workflow-pipeline.png)
*Gambar 5: Tinjauan visual job `test-and-build` pada GitHub Actions mengonfirmasi kelancaran eksekusi 11 tahapan pipeline secara terintegrasi dalam waktu 4 menit 12 detik.*

### F. Pengarsipan dan Retensi Artefak Build Android
![Pengarsipan Artefak Build Android](../screenshots/06-github-actions-artifacts.png)
*Gambar 6: Paket artefak rilis `android-builds` tersimpan pada repositori GitHub Actions dengan masa simpan 7 hari dan siap diunduh oleh tim penguji QA.*

### G. Tampilan Antarmuka Aplikasi Manajemen Tugas pada Berbagai Kondisi
![Tampilan Antarmuka Aplikasi Manajemen Tugas](../screenshots/07-app-ui-states.png)
*Gambar 7: Verifikasi antarmuka visual aplikasi Testing Lab pada kondisi awal kosong (empty state), kondisi peringatan galat input, serta tugas berhasil dicentang.*

### H. Struktur Direktori Proyek dan Editor Visual Studio Code
![Struktur Direktori Proyek dan Workflow](../screenshots/08-project-structure-workflow.png)
*Gambar 8: Struktur direktori proyek Week 13 pada panel Explorer VS Code beserta konfigurasi deklaratif `flutter-ci.yml`.*

---

## 3. Spesifikasi Arsitektur Workflow CI/CD

Workflow didefinisikan secara deklaratif pada berkas `.github/workflows/flutter-ci.yml`:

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

### Rincian Komponen Workflow

1. **Event Triggers (`on`):**
   - `push`: Memvalidasi setiap penambahan commit langsung pada branch `main`.
   - `pull_request`: Menjalankan inspeksi ketat sebelum merge untuk memastikan tidak ada kode rusak yang masuk ke branch utama.
   - `workflow_dispatch`: Memungkinkan eksekusi manual melalui web console GitHub Actions.
2. **Keamanan Hak Akses (`permissions`):**
   - Dibatasi hanya pada `contents: read`. Workflow tidak diberi hak `write` atau modifikasi pull request demi meminimalisasi risiko penyusupan kode berbahaya (*supply-chain attack*).
3. **Optimasi Sumber Daya (`concurrency`):**
   - Parameter `cancel-in-progress: true` membatalkan eksekusi commit terdahulu yang masih berjalan jika ada commit baru yang didorong pada branch yang sama, menghemat kuota menit build.
4. **Tahap Verifikasi Kualitas (*Quality Gates*):**
   - Kegagalan pada salah satu tahap (`format`, `analyze`, atau `test`) akan langsung menghentikan job (*fail-fast*), sehingga runner tidak akan melanjutkan proses kompilasi rilis yang mahal jika kualitas kode belum terbukti bersih.

---

## 4. Evaluasi Format Distribusi Android (APK vs AAB)

| Aspek Evaluasi | APK (Android Application Package) | AAB (Android App Bundle) |
| :--- | :--- | :--- |
| **Path Berkas** | `build/app/outputs/flutter-apk/app-release.apk` | `build/app/outputs/bundle/release/app-release.aab` |
| **Ukuran Kompilasi** | **46.0 MB** | **45.4 MB** |
| **Struktur Berkas** | Format paket biner lengkap (*fat package*) yang memuat native libraries (`.so`) untuk seluruh CPU target (ARMv7, ARM64, x86_64) serta resource multi-densitas. | Format penerbitan modular (*publishing format*) yang memisahkan kode yang dapat dieksekusi dan resource menjadi modul dinamis. |
| **Skenario Penggunaan** | Pengujian lapangan internal, penjaminan mutu manual (manual testing), distribusi via Firebase App Distribution, atau instalasi langsung ke perangkat tester (*sideload*). | Pengunggahan resmi ke Google Play Console untuk didistribusikan ke pengguna akhir melalui *Dynamic Delivery*. |
| **Penghematan Bandwidth Pengguna** | Tidak ada; pengguna mengunduh seluruh dependensi mesin terlepas dari arsitektur perangkat yang dimiliki. | Sangat tinggi; server Google Play merakit APK turunan (*split APKs*) yang hanya berisi native lib dan resource sesuai perangkat spesifik pengguna (~30-50% lebih kecil). |

---

## 5. Tata Kelola Versi, Rahasia, dan Analisis Risiko Keamanan

### 1. Kebijakan Semantic Versioning
- Versi saat ini pada `pubspec.yaml`: **`1.0.0+1`**.
- **Kenaikan Versi Mayor (MAJOR):** Dilakukan jika terjadi perombakan arsitektur besar atau perubahan kontrak API yang memutus backward-compatibility (misal perpindahan penyimpanan lokal ke cloud backend yang mengubah skema data).
- **Kenaikan Versi Minor (MINOR):** Dilakukan saat penambahan fitur baru yang tetap kompatibel ke belakang (misal penambahan filter kategori tugas baru atau integrasi notifikasi lokal). Versi dinaikkan menjadi `1.1.0+2`.
- **Kenaikan Versi Patch (PATCH):** Dilakukan untuk perbaikan bug tanpa menambah fitur fungsional (misal perbaikan pesan error validasi input). Versi dinaikkan menjadi `1.0.1+2`.
- **Build Number (`+N`):** Bilangan bulat positif yang bertambah 1 setiap kali build rilis baru diunggah ke Google Play Console guna memenuhi syarat *versionCode* Android.

### 2. Manajemen Kredensial dan Rahasia (Secrets)
- Kredensial penandatanganan aplikasi (*keystore*), password kunci privat, dan API Key backend dilarang keras disimpan di dalam repositori Git publik.
- **GitHub Encrypted Secrets** harus dimanfaatkan untuk menyimpan berkas *keystore* yang di-encode Base64 (`ANDROID_KEYSTORE_BASE64`) beserta kata sandinya (`ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_ALIAS`).
- Kredensial sensitif hanya didekripsi pada waktu eksekusi runner di lingkungan workflow rilis khusus (*restricted environment*) yang dilindungi aturan branch protection.

### 3. Batasan Nilai `--dart-define`
- Nilai yang diinjeksikan melalui `--dart-define` (misalnya `--dart-define=API_URL=https://api.example.com`) akan dikompilasi secara langsung ke dalam biner kode mesin Dart (libapp.so).
- Menggunakan alat reverse-engineering sederhana seperti `strings` atau dekompiler Dart, nilai konstanta ini dapat dibaca oleh pengguna manapun.
- Oleh karena itu, `--dart-define` hanya sah digunakan untuk konfigurasi lingkungan non-rahasia (*environment configuration*), bukan untuk menyimpan API Secret, Secret Key autentikasi, atau JWT Signature.

---

## 6. Kesimpulan & Rekomendasi

### Kesimpulan
1. Pipeline CI/CD yang dibangun berhasil mengotomatiskan seluruh siklus pemeriksaan mutu kode dan kompilasi rilis pada proyek Flutter Week 13.
2. Penegakan gerbang kualitas (*quality gates*) melalui `dart format`, `flutter analyze --fatal-infos`, dan `flutter test --coverage` menjamin bahwa kode yang tidak memenuhi standar atau memiliki regresi fungsional akan segera digagalkan secara otomatis di awal.
3. Kompilasi ganda menghasilkan paket biner APK (46.0 MB) untuk keperluan audit internal tim QA dan biner AAB (45.4 MB) untuk pengunggahan ke Google Play Store yang tersimpan rapi sebagai artefak GitHub Actions selama 7 hari.

### Rekomendasi Pengembangan Lanjutan
1. **Otomatisasi Code Signing:** Menambahkan langkah dekripsi keystore dari GitHub Secrets pada workflow rilis terpisah untuk menghasilkan biner yang ditandatangani sertifikat produksi (*signed release build*).
2. **Distribusi Otomatis ke Jalur Uji (Internal Testing Track):** Mengintegrasikan action resmi Google Play seperti `r0adkll/upload-google-play` untuk meneruskan artefak AAB secara langsung ke *Google Play Internal Testing Track*.
3. **Pengaburan Kode (*Code Obfuscation*):** Menambahkan flag kompilasi `--obfuscate --split-debug-info=./symbols` saat membangun biner rilis guna meningkatkan ketahanan aplikasi terhadap upaya rekayasa balik.
