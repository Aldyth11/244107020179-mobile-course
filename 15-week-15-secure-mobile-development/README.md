# Week 15 - Secure Mobile Development

Nama: M. Aldyth Rafiansyah Fauzi \
NIM: 244107020179 \
Kelas: TI - 3G

## Tujuan Pembelajaran

Setelah menyelesaikan modul praktikum ini, mahasiswa diharapkan mampu:

- Menjelaskan kategori risiko pada *Open Web Application Security Project* (OWASP) Mobile Top 10 tahun 2024 serta memetakan ancaman tersebut pada aplikasi Flutter yang telah dibuat.
- Menyimpan kredensial sesi dan data sensitif menggunakan fitur penyimpanan aman bawaan sistem operasi.
- Mengelola konfigurasi aplikasi dan data rahasia tanpa menanamkannya langsung pada kode sumber maupun riwayat Git.
- Menerapkan pengamanan komunikasi *Application Programming Interface* (API), teknik penyematan sertifikat (*certificate pinning*), dan penguatan biner rilis.
- Melakukan tinjauan privasi, menerapkan pembatasan pengumpulan data (*data minimization*), serta menyusun dokumen daftar risiko (*risk register*).
- Memanfaatkan bantuan kecerdasan buatan untuk audit kode awal dengan tetap melakukan verifikasi mandiri secara kritis.

## Konsep Singkat

Aplikasi mobile beroperasi pada perangkat pengguna yang berada di luar kendali penuh pengembang. Kondisi lingkungan ini membuat aplikasi rentan terhadap berbagai ancaman fisik maupun jaringan, seperti perangkat yang telah di-*root*, penyadapan pada jaringan publik, hingga pembongkaran biner instalasi. Oleh karena itu, arsitektur keamanan perangkat bergerak harus berpegang pada prinsip nol kepercayaan pada klien (*Zero-Trust Client*), di mana setiap masukan dan hak akses wajib divalidasi kembali oleh peladen.

Penyimpanan lokal konvensional seperti *SharedPreferences* atau berkas JSON biasa menyimpan data dalam bentuk teks terbuka sehingga tidak layak digunakan untuk menampung token sesi. Untuk mengatasi masalah tersebut, aplikasi memanfaatkan pustaka `flutter_secure_storage` yang terhubung langsung ke perangkat keras Android Keystore dengan enkripsi *Advanced Encryption Standard* (AES) 256-bit dan iOS Keychain. Kunci enkripsi dikelola secara mandiri oleh sistem operasi sehingga data tetap aman meskipun berkas aplikasi disalin keluar.

Pada lapisan komunikasi, seluruh pertukaran data diwajibkan menggunakan protokol HTTPS dengan standar keamanan TLS 1.3. Konfigurasi keamanan jaringan Android diatur agar menolak seluruh lalu lintas data tanpa enkripsi (*cleartext* HTTP). Selain itu, privasi pengguna dijaga sesuai amanat Undang-Undang Perlindungan Data Pribadi (UU PDP) Nomor 27 Tahun 2022 melalui penyaringan log otomatis, sedangkan biner rilis disamarkan menggunakan teknik *obfuscation* untuk menyulitkan proses rekayasa balik (*reverse engineering*).

## Lingkungan Pengujian dan Perangkat

Pengujian fungsional dan penguatan keamanan aplikasi dijalankan pada lingkungan komputasi berikut:

- Sistem Operasi Komputer: Windows 11 Pro 64-bit dengan arsitektur x64.
- Flutter SDK dan Bahasa Pemrograman: Flutter versi 3.47.1 kanal stabil dan Dart SDK versi 3.13.1 dengan dukungan *null safety*.
- Java Development Kit: OpenJDK versi 17 melalui Gradle Daemon versi 8.
- Target Sistem Operasi: Android 14 dengan API level 34.
- Pustaka Utama: `flutter_secure_storage` versi 11.2.0 dan pustaka HTTP client `dio` versi 5.11.1.
- Perangkat Pengujian: Emulator Android Virtual Device tipe *Medium Phone* API 36.1 dan *headless test runner* Flutter untuk pengujian otomatis.

## Praktikum 1: Pemodelan Ancaman dan OWASP Mobile Top 10

Praktikum pertama berfokus pada identifikasi aset penting serta jalur serangan potensial yang mengacu pada kerangka OWASP Mobile Top 10 tahun 2024. Analisis dilakukan dengan menjawab empat pertanyaan dasar:

1. Aset yang perlu dilindungi mencakup token autentikasi *JSON Web Token* (JWT), data tugas perkuliahan, serta integritas transmisi data mahasiswa.
2. Pihak yang berpotensi menjadi ancaman antara lain penyerang di jaringan nirkabel publik, pengguna tidak sah yang memegang perangkat fisik yang telah di-*root*, serta perangkat lunak berbahaya di lingkungan lokal Android.
3. Jalur penyerangan dapat terjadi melalui pembacaan berkas XML penyimpanan lokal, penyadapan transmisi data jaringan tanpa enkripsi, pembongkaran biner APK menggunakan alat dekompilasi, serta penyalinan basis data melalui fitur pencadangan *Android Debug Bridge* (ADB).
4. Kontrol mitigasi yang diterapkan meliputi enkripsi penyimpanan berbasis perangkat keras, penolakan lalu lintas data *cleartext*, penutupan izin *ADB backup*, pembersihan rekaman log sensitif, dan penyamaran kode program pada biner rilis.

## Praktikum 2: Pengelolaan Kredensial dan Penyimpanan Aman

Pengujian awal membuktikan bahwa berkas `FlutterSharedPreferences.xml` dapat dibaca secara langsung dalam bentuk teks terbuka melalui perintah `adb shell run-as` pada aplikasi mode *debug*. Kelemahan ini ditangani dengan menyusun abstraksi antarmuka `TokenStore` pada berkas `lib/security/token_store.dart`.

Kelas `SecureTokenStore` mengimplementasikan antarmuka tersebut menggunakan pustaka `flutter_secure_storage`. Data token disimpan dengan algoritma enkripsi AES-256 GCM pada Android dan Keychain pada iOS. Seluruh alur kerja sesi diatur agar token pembaru (*refresh token*) tersimpan aman, sedangkan token akses memiliki masa kedaluwarsa yang pendek. Ketika pengguna menekan tombol keluar (*logout*), fungsi `tokenStore.clear()` akan dipanggil untuk menghapus seluruh data sesi dari memori maupun penyimpanan terenkripsi.

## Praktikum 3: Pemisahan Data Rahasia dan Nilai Konfigurasi

Data rahasia seperti kunci privat dan kredensial peladen tidak boleh disimpan pada repositori kode sumber maupun riwayat *commit* Git. Sebaliknya, nilai konfigurasi umum seperti alamat dasar API dipisahkan secara eksplisit pada kelas `AppConfig` menggunakan konstanta `String.fromEnvironment`.

Pendekatan ini memungkinkan pengembang menentukan alamat peladen saat kompilasi aplikasi berlangsung melalui argumen `--dart-define`. Berkas konfigurasi lokal, sertifikat penandatanganan aplikasi, dan berkas kunci privat didaftarkan ke dalam berkas `.gitignore`. Hasil pemindaian statis membuktikan bahwa tidak ada token otentikasi maupun kata sandi yang tertinggal di dalam repositori proyek.

## Praktikum 4: Keamanan Jalur Komunikasi dan Penyematan Sertifikat

Komunikasi jaringan diamankan agar terhindar dari serangan perantara (*Man-in-the-Middle*). Pengaturan dilakukan pada berkas `android/app/src/main/AndroidManifest.xml` dengan menambahkan atribut `android:usesCleartextTraffic="false"`.

Selain itu, dibuat berkas konfigurasi baru pada `android/app/src/main/res/xml/network_security_config.xml`. Berkas konfigurasi ini melarang seluruh koneksi data tidak terenkripsi dan membatasi sertifikat otoritas yang dipercaya hanya pada sertifikat resmi sistem operasi Android. Pada lapisan kode Dart, kelas `NetworkSecurityService` mengonfigurasi klien `Dio` dengan adapter khusus yang menolak sertifikat tidak sah secara tegas melalui fungsi panggilan balik `badCertificateCallback` bernilai *false*.

## Praktikum 5: Penguatan Biner Rilis dan Pemeriksaan Pustaka

Biner rilis aplikasi diperkuat agar struktur logika bisnis di dalamnya tidak mudah dianalisis oleh pihak luar. Proses kompilasi dilakukan dengan menjalankan perintah:

```powershell
flutter build apk --release --obfuscate --split-debug-info=build/symbols
```

Perintah tersebut menyamarkan nama kelas dan nama fungsi menjadi karakter acak, serta memisahkan simbol penelusuran galat ke dalam folder `build/symbols/`. Berkas keluaran biner `app-release.apk` berukuran 46.1 MB berhasil dihasilkan tanpa memuat simbol teks biasa. Selanjutnya, kesehatan pustaka pendukung diperiksa menggunakan perintah `flutter pub outdated` dan `flutter pub deps` untuk memastikan seluruh dependensi tetap mutakhir dan terhindar dari kerentanan rantai pasok.

## Praktikum 6: Pembatasan Data dan Penyaringan Rekaman Log

Penerapan prinsip pembatasan data dilakukan dengan merancang kelas pembantu `SecurityLogger` pada berkas `lib/security/security_logger.dart`. Komponen ini memanfaatkan pola ekspresi reguler untuk mendeteksi token Bearer, kata sandi, alamat surel, dan 16 digit nomor induk kependudukan.

Ketika pola tersebut ditemukan pada teks log, sistem otomatis mengganti teks asli dengan label samaran sebelum teks tersebut dicetak ke konsol sistem. Seluruh proses pencatatan log juga dibungkus menggunakan kondisi `kDebugMode` sehingga aplikasi mode rilis tidak akan mengeluarkan pesan internal apa pun ke konsol sistem operasi. Pengaturan manifest juga dilengkapi atribut `android:allowBackup="false"` untuk mencegah penggandaan data aplikasi lewat kabel data komputer.

## Praktikum 7: Skenario Pengujian dan Hasil Verifikasi

Seluruh pengujian keamanan dan regresi fungsionalitas aplikasi dijalankan secara otomatis dengan hasil sebagai berikut:

| ID | Kategori | Skenario Pengujian dan Tugas | Hasil Aktual Pengujian | Status |
| :--- | :--- | :--- | :--- | :---: |
| **SEC-01** | Audit Statis | Analisis kode menggunakan perintah `flutter analyze --fatal-infos`. | Kode program bersih dan nol masalah ditemukan dalam waktu 3.8 detik. | **PASS** |
| **SEC-02** | Pemindaian Rahasia | Pencarian pola kredensial dan kata sandi pada direktori `lib/`. | Repositori bersih dan tidak ditemukan kunci rahasia yang tertanam di kode. | **PASS** |
| **SEC-03** | Rantai Pasok | Pemeriksaan dependensi melalui perintah `flutter pub outdated`. | Seluruh pustaka utama dan pustaka pengujian berada pada versi terbaru. | **PASS** |
| **SEC-04** | Unit Token Store | Pengujian penyimpanan, pembacaan, dan pengecekan sesi pada `TokenStore`. | Seluruh skenario pengujian unit penyimpanan token berhasil dieksekusi. | **PASS** |
| **SEC-05** | Siklus Hidup Sesi | Pengujian pembersihan token sesi saat alur keluar akun dijalankan. | Token terhapus tuntas dan sesi pengguna kembali bernilai tidak aktif. | **PASS** |
| **SEC-06** | Penyaringan Log | Uji redaksi ekspresi reguler terhadap token Bearer, kata sandi, dan NIK. | Informasi sensitif berhasil disamarkan menjadi tanda bintang dan label khusus. | **PASS** |
| **SEC-07** | Validasi Jaringan | Pengujian penolakan alamat HTTP biasa dan penerimaan alamat HTTPS. | Alamat HTTP biasa ditolak otomatis sedangkan alamat HTTPS diterima dengan baik. | **PASS** |
| **SEC-08** | Antarmuka Pengujian | Verifikasi interaksi tombol aksi keamanan pada lembar kontrol aplikasi. | Perubahan status sesi dan respon notifikasi antarmuka tampil dengan benar. | **PASS** |
| **SEC-09** | Konfigurasi Manifest | Pemeriksaan nilai `allowBackup` dan pengaturan keamanan jaringan Android. | Konfigurasi penolakan *cleartext* dan pencadangan data aktif sesuai standar. | **PASS** |
| **SEC-10** | Biner Terobfuscasi | Kompilasi paket APK rilis dengan flag penyamaran simbol kode program. | Berkas instalasi rilis dan berkas pemetaan simbol berhasil dihasilkan. | **PASS** |
| **SEC-11** | Regresi Menyeluruh | Eksekusi seluruh rangkaian pengujian unit, *widget*, dan modul keamanan. | Sebanyak 79 skenario pengujian otomatis berhasil diselesaikan dengan sukses. | **PASS** |

## Keputusan Implementasi

| Gagasan Solusi | Keputusan | Alasan Pertimbangan |
| :--- | :--- | :--- |
| Mengganti penyimpanan biasa dengan `FlutterSecureStorage` berbasis Keystore. | **Terima** | Menghilangkan kerentanan teks terbuka pada berkas konfigurasi lokal dan memanfaatkan perlindungan perangkat keras bawaan gawai. |
| Menetapkan atribut `android:allowBackup="false"` pada berkas manifest. | **Terima** | Mencegah pihak luar menyalin basis data lokal dan berkas privat aplikasi menggunakan perintah pencadangan kabel data komputer. |
| Melarang lalu lintas data tanpa enkripsi lewat atribut `usesCleartextTraffic="false"`. | **Terima** | Memastikan seluruh komunikasi data berjalan di atas jalur HTTPS aman dan terlindung dari penyadapan pada jaringan publik. |
| Menerapkan fungsi penyaringan otomatis pada komponen pencatat log. | **Terima** | Memenuhi kepatuhan perlindungan data pribadi dengan mencegah kebocoran nomor identitas dan kredensial pengguna ke konsol gawai. |
| Mengaktifkan penyamaran kode program dan pemisahan simbol pada biner rilis. | **Terima** | Meningkatkan pertahanan aplikasi terhadap upaya rekayasa balik dengan menyulitkan pembacaan alur logika pada biner instalasi. |
| Menerapkan pemblokiran total perangkat pengguna yang terdeteksi memiliki akses *root*. | **Tolak atau Alternatif** | Deteksi yang terlalu kaku kerap menimbulkan salah deteksi pada gawai mahasiswa dengan sistem operasi kustom, sehingga mitigasi dialihkan ke pembatasan masa aktif token sesi. |
| Memasang penyematan sertifikat kaku tanpa menyediakan sertifikat cadangan. | **Tolak atau Alternatif** | Tindakan ini dapat memutus akses seluruh mahasiswa jika sertifikat peladen diperbarui mendadak, sehingga dipilih penyematan berbasis sertifikat otoritas perantara. |

## Bukti Pengujian

Perintah pengujian yang dijalankan pada terminal PowerShell:

```powershell
# Menjalankan analisis statis kode sumber
flutter analyze --fatal-infos

# Memindai potensi kredensial yang tertinggal di kode program
grep -RIn --exclude-dir=build --exclude-dir=.dart_tool -E "(api[_-]?key|secret|password|token)" lib

# Memeriksa status pembaruan pustaka dependensi
flutter pub outdated
flutter pub deps --style=compact

# Menjalankan seluruh pengujian unit, widget, dan modul keamanan
flutter test

# Mengompilasi biner rilis mandiri dengan penyamaran simbol
flutter build apk --release --obfuscate --split-debug-info=build/symbols
```

Catatan ringkas dari hasil eksekusi pengujian:

- Analisis statis `flutter analyze --fatal-infos` selesai dalam 3.8 detik tanpa menemukan kesalahan maupun peringatan gaya penulisan kode.
- Seluruh 79 skenario pengujian otomatis pada perintah `flutter test` lulus tanpa ada pengujian yang gagal atau dilewati.
- Berkas instalasi `app-release.apk` berukuran 46.1 MB berhasil dibuat dengan berkas simbol penelusuran galat tersimpan terpisah pada direktori `build/symbols/`.

---

### Hasil Pemeriksaan Format Kode dan Pemindaian Kredensial Statis

> Hasil eksekusi `flutter analyze --fatal-infos` membuktikan kualitas kode bersih dari kesalahan, sedangkan pemindaian ekspresi reguler memastikan tidak ada kata sandi atau token rahasia yang tersimpan di kode program.

![Hasil Pemeriksaan Format Kode dan Pemindaian Kredensial Statis](screenshots/01-static-security-audit-analyze.png)

### Hasil Eksekusi Test Suite Keamanan dan Regresi

> Sebanyak 79 kasus uji otomatis diselesaikan dengan hasil sukses untuk memvalidasi fungsi penyimpanan token, pembersihan saat keluar akun, penyaringan teks log sensitif, dan pengujian komponen tampilan.

![Hasil Eksekusi Test Suite Keamanan dan Regresi](screenshots/02-flutter-test-security-suite.png)

### Hasil Kompilasi Biner Rilis Terobfuscasi dan Pemisahan Simbol Debug

> Perintah pembangunan aplikasi rilis berhasil menyamarkan nama kelas serta mengekstrak simbol penelusuran galat ke folder khusus guna mencegah dekompilasi kode sumber.

![Hasil Kompilasi Biner Rilis Terobfuscasi dan Pemisahan Simbol Debug](screenshots/03-release-build-obfuscation.png)

### Konfigurasi Hardening Platform Android dan Network Security Config

> Konfigurasi pada berkas manifest dan aturan keamanan jaringan membuktikan bahwa izin pencadangan data dinonaktifkan serta lalu lintas HTTP biasa dilarang secara menyeluruh.

![Konfigurasi Hardening Platform Android dan Network Security Config](screenshots/04-network-security-config-xml.png)

### Arsitektur Abstraksi TokenStore dan Enkripsi Keystore

> Tinjauan kode pada berkas `lib/security/token_store.dart` memperlihatkan abstraksi antarmuka penyimpanan dan penerapan enkripsi perangkat keras Keystore AES-256 GCM.

![Arsitektur Abstraksi TokenStore dan Enkripsi Keystore](screenshots/05-secure-token-store-code.png)

### Tampilan Antarmuka Panel Kontrol Keamanan Mobile

> Tampilan lembar kontrol aplikasi pada emulator Android menyajikan status sesi aktif, rincian enkripsi perangkat keras, serta tombol aksi untuk menguji fungsi keamanan secara langsung.

![Tampilan Antarmuka Panel Kontrol Keamanan Mobile](screenshots/06-security-panel-ui.png)

### Verifikasi Siklus Hidup Token: Penyimpanan, Masking, dan Logout

> Bukti pengujian siklus sesi memperlihatkan bahwa token tersimpan secara terenkripsi di Keystore, ditampilkan secara tersamar pada antarmuka, dan terhapus bersih saat keluar akun.

![Verifikasi Siklus Hidup Token: Penyimpanan, Masking, dan Logout](screenshots/07-secure-token-lifecycle-demo.png)

### Hasil Pengujian Sanitasi dan Redaksi Data Sensitif

> Pengujian fungsi redaksi membuktikan bahwa token otorisasi, kata sandi, dan nomor identitas kependudukan otomatis digantikan oleh label khusus demi menjaga privasi pengguna.

![Hasil Pengujian Sanitasi dan Redaksi Data Sensitif](screenshots/08-log-sanitization-redaction-demo.png)

### Hasil Pengujian Penolakan Cleartext HTTP dan Enforce HTTPS

> Antarmuka pengujian menampilkan penolakan sistem terhadap permintaan data berbasis HTTP biasa, sedangkan permintaan data melalui jalur aman HTTPS TLS 1.3 dapat diterima.

![Hasil Pengujian Penolakan Cleartext HTTP dan Enforce HTTPS](screenshots/09-network-tls-pinning-validation-demo.png)

### Dokumentasi AI Prompt Challenge dan Matriks Verifikasi Kritis

> Catatan evaluasi penggunaan kecerdasan buatan menyajikan proses penelaahan potongan kode, penolakan hasil salah deteksi pada kelas tema antarmuka, dan penyesuaian versi pustaka.

![Dokumentasi AI Prompt Challenge dan Matriks Verifikasi Kritis](screenshots/10-ai-prompt-challenge-verification.png)

### Matriks Manajemen Risiko Residual dan Risk Register

> Daftar tabel pemetaan risiko mendokumentasikan penurunan tingkat keparahan risiko setelah perbaikan diimplementasikan serta alasan formal atas risiko yang diterima secara sadar.

![Matriks Manajemen Risiko Residual dan Risk Register](screenshots/11-risk-register-matrix.png)

---

## Refleksi

1. **Risiko keamanan apa yang paling berdampak pada aplikasi Anda dan mengapa?**  
   Risiko yang paling berbahaya adalah penyimpanan token autentikasi tanpa enkripsi dan penggunaan koneksi HTTP biasa. Token JWT merupakan bukti identitas sesi pengguna, sehingga kebocoran berkas *SharedPreferences* pada gawai yang telah di-*root* memungkinkan penyerang mengambil alih akun tanpa perlu mengetahui kata sandi korban. Selain itu, ketiadaan enkripsi pada jaringan nirkabel publik membuka peluang terjadinya penyadapan data mahasiswa secara langsung.

2. **Kontrol mana yang gagal atau belum ada, dan bagaimana Anda memprioritaskan perbaikannya?**  
   Sebelum perbaikan dilakukan, aplikasi belum memanfaatkan enkripsi bawaan sistem operasi dan belum melarang lalu lintas data *cleartext*. Prioritas utama diarahkan pada pengamanan token sesi lewat Keystore karena dampaknya menyangkut otorisasi akun pengguna. Setelah kredensial terlindungi, perbaikan dilanjutkan dengan menutup celah komunikasi HTTP biasa, menonaktifkan fitur pencadangan data *ADB backup*, dan menerapkan fungsi redaksi otomatis pada rekaman log.

3. **Bagian mana dari hasil AI yang Anda tolak setelah verifikasi, dan apa alasannya?**  
   Saya menolak saran kecerdasan buatan yang menganggap kelas `AppTokens` sebagai kredensial rahasia yang tertanam di kode program. Berkas tersebut murni berisi konstanta desain antarmuka seperti kode warna dan ukuran jarak elemen, bukan token otentikasi. Selain itu, rekomendasi penambahan parameter `encryptedSharedPreferences` pada versi pustaka `flutter_secure_storage` terbaru sudah tidak diperlukan karena enkripsi Keystore telah aktif secara otomatis.

4. **Risiko sisa apa yang Anda terima, dan dengan justifikasi apa?**  
   Aplikasi menerima risiko pembuangan memori (*memory dumping*) saat aplikasi dijalankan pada perangkat yang telah di-*root*. Proteksi anti-*root* yang terlalu ketat di sisi klien berisiko menimbulkan salah deteksi pada gawai mahasiswa yang menggunakan sistem operasi kustom. Sebagai langkah pengimbang, kendali dialihkan ke peladen dengan membatasi masa aktif token akses hanya selama 15 menit dan mewajibkan rotasi token pembaru secara berkala.
