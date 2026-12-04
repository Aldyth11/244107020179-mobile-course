# Mini Project / Industry Challenge: Security Review Sistem Akademik & Presensi Kampus

Tantangan industri ini menganalisis skenario nyata: **Sistem Presensi Digital dan Manajemen Tugas Akademik Mahasiswa Politeknik Negeri Malang (Polinema)**.

---

## 1. Tiga Aset Paling Kritis dan Ancaman Terkait

1. **Token Sesi & Kredensial SSO Mahasiswa (JWT Access/Refresh Token)**
   - *Sensitivitas*: Sangat Rahasia (Kredensial Autentikasi).
   - *Ancaman Terkait*: Pencurian token dari perangkat yang hilang atau di-root (*Credential Hijacking*), manipulasi sesi untuk memalsukan kehadiran kuliah mahasiswa lain (*Proxy Attendance Fraud*).
2. **Data Biometrik & Validasi Geolocation Presensi Mahasiswa**
   - *Sensitivitas*: Terbatas / Konfidensial (Data Pribadi Spesifik UU PDP).
   - *Ancaman Terkait*: Spoofing koordinat GPS (*Mock Location Injection*), pemalsuan foto selfie kehadiran menggunakan injeksi kamera virtual pada build tidak terproteksi.
3. **Integritas Nilai Tugas & Riwayat Akademik (Transkrip Digital)**
   - *Sensitivitas*: Konfidensial (Integritas Data Institusi).
   - *Ancaman Terkait*: Serangan *Insecure Direct Object Reference* (IDOR) melalui API backend yang tidak memvalidasi kepemilikan NIM mahasiswa terhadap resource nilai yang diminta.

---

## 2. Dua Kontrol Wajib dan Dua Risiko yang Diterima

### Dua Kontrol yang Wajib Diterapkan:
1. **Hardware-Backed Keystore & Enkripsi Storage Sesi (Wajib)**:
   Token sesi JWT wajib disimpan pada Android Keystore (MasterKey AES-256 GCM) dan iOS Keychain. Penyimpanan pada `SharedPreferences` biasa dilarang keras. Saat sesi logout atau kedaluwarsa, kredensial wajib dibersihkan secara atomik.
2. **Enforce HTTPS TLS 1.3 & Network Security Configuration (Wajib)**:
   Transmisi data presensi dan nilai dilarang keras menggunakan HTTP cleartext (`cleartextTrafficPermitted="false"`). Server backend menerapkan otorisasi ketat berbasis token pada level endpoint (menolak trust ke klien semata).

### Dua Risiko yang Secara Sadar Diterima:
1. **Risiko Ekstraksi Memori pada Perangkat Rooted/Jailbroken (Diterima)**:
   - *Justifikasi*: Pertahanan anti-root total sering kali menyebabkan *false positive* pada mahasiswa pengguna custom ROM Android (misal LineageOS/PixelExperience).
   - *Kompensasi Kontrol*: Access token dibuat berumur sangat pendek (15 menit), dan refresh token memerlukan rotasi satu kali pakai (*one-time rotation*).
2. **Risiko Pembaruan Sertifikat SSL Kampus Tanpa Dynamic Leaf Pinning (Diterima)**:
   - *Justifikasi*: Menerapkan leaf pinning kaku berisiko mematikan aplikasi ribuan mahasiswa secara serentak (*denial of service*) saat sertifikat SSL kampus dirotasi mendadak oleh UPT TIK.
   - *Kompensasi Kontrol*: Menerapkan *Intermediate CA pinning* dan membatasi trust anchor hanya pada sertifikat resmi sistem operasi Android.

---

## 3. Rencana Verifikasi Keamanan dalam Satu Sprint (2 Minggu)

| Hari Kerja | Aktivitas Pengujian & Verifikasi | Bukti / Output |
|---|---|---|
| **Hari 1--3** | **Static Security Linting & SAST**: Menjalankan automated scanner (MobSF, GitGuardian secret scanning, `flutter analyze`) pada CI pipeline. | Laporan SAST tanpa *critical/high vulnerabilities*. |
| **Hari 4--6** | **Storage & ADB Backup Verification**: Membangun build debug dan release untuk menguji proteksi via `adb shell run-as` dan `adb backup`. | Bukti SharedPreferences bersih dari plaintext token; adb backup ditolak. |
| **Hari 7--8** | **Network Interception Testing**: Menguji transmisi aplikasi melalui proxy Burp Suite / OWASP ZAP. | Konfirmasi bahwa HTTP ditolak, dan koneksi TLS dengan untrusted rogue certificate digagalkan. |
| **Hari 9--10** | **Automated Security Unit & Widget Regression Tests**: Menjalankan test suite 79 kasus uji pada runner CI/CD. | Seluruh unit test sesi, redaksi PII, dan validasi URL lulus 100%. |

---

## 4. Analisis Trade-off: Keamanan, Kegunaan, dan Jadwal Rilis

```mermaid
flowchart TD
    A["Trade-off Pengembangan Keamanan"] --> B["Keamanan (Security)"]
    A --> C["Pengalaman Pengguna (Usability)"]
    A --> D["Jadwal Rilis (Schedule)"]
    
    B --> B1["Enkripsi Keystore & Obfuscation"]
    C --> C1["Sesi Tidak Terputus & UI Responsif"]
    D --> D1["Rilis Tepat Waktu Menjelang UTS"]
    
    B1 -.->|"Prioritas Utama: Nol Kompromi pada Kredensial"| A
```

- **Keamanan vs Kegunaan (Usability)**:
  Jika sesi dipaksa logout setiap 2 menit demi keamanan ekstrim, mahasiswa akan frustrasi saat presensi di ruang kuliah. Solusinya: Access token berdurasi 15 menit dengan mekanisme *Silent Token Refresh* di latar belakang menggunakan refresh token terenkripsi Keystore.
- **Keamanan vs Jadwal Pengembangan (Schedule)**:
  Mengembangkan deteksi tampering biometrik tingkat lanjut membutuhkan waktu riset berbulan-bulan yang dapat menunda jadwal rilis semester ganjil. Keputusannya adalah memprioritaskan kontrol fundamental (Keystore, TLS, Manifest hardening, Obfuscation) yang dapat diselesaikan dalam 1 sprint tanpa mengorbankan stabilitas fungsionalitas utama.
