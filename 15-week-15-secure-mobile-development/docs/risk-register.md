# Risk Register & Residual Risk Management - Testing Lab (Week 15)

Dokumen ini memuat daftar inventaris risiko (*Risk Register*), evaluasi efektivitas mitigasi, tingkat risiko residual (risiko sisa), serta keputusan formal institusional terkait risiko yang diterima secara sadar (*risk acceptance*).

---

## 1. Matriks Pengukuran Risiko Residual

Tingkat risiko dihitung menggunakan formula:
$$\text{Risk Score} = \text{Likelihood (1--5)} \times \text{Impact (1--5)}$$

- **1 s.d. 6**: Risiko Rendah (Low) - Dapat diterima / dimonitor.
- **8 s.d. 12**: Risiko Sedang (Medium) - Diperlukan kontrol mitigasi standar.
- **15 s.d. 25**: Risiko Tinggi / Kritis (High / Extreme) - Wajib dimitigasi sebelum rilis publik.

---

## 2. Tabel Risk Register

| ID Risiko | Deskripsi Risiko | Kategori OWASP | Likelihood Awal | Impact Awal | Skor Awal | Mitigasi yang Diterapkan | Likelihood Sisa | Impact Sisa | Skor Sisa | Status Keputusan |
|---|---|---|---|---|---|---|---|---|---|---|
| **RISK-01** (SEC-001) | Pembajakan sesi akibat pencurian token JWT dari unencrypted local storage. | M1, M9 | 3 | 5 | **15 (TINGGI)** | Migrasi ke `SecureTokenStore` berbasis Android Keystore (EncryptedSharedPreferences AES-256) & Keychain. Token di-wipe saat logout. | 1 | 2 | **2 (RENDAH)** | **MITIGASI SELESAI** |
| **RISK-02** (SEC-002) | Penyadapan data dan serangan MitM melalui lalu lintas jaringan unencrypted HTTP. | M5 | 4 | 4 | **16 (TINGGI)** | Menerapkan `usesCleartextTraffic="false"`, `network_security_config.xml`, dan Dio certificate pinning adapter. | 1 | 2 | **2 (RENDAH)** | **MITIGASI SELESAI** |
| **RISK-03** (SEC-003) | Ekstraksi file privat database / cache melalui antarmuka `adb backup`. | M8, M9 | 3 | 3 | **9 (SEDANG)** | Menerapkan deklarasi eksplisit `android:allowBackup="false"` di `AndroidManifest.xml`. | 1 | 1 | **1 (RENDAH)** | **MITIGASI SELESAI** |
| **RISK-04** (SEC-004) | Kebocoran PII (NIK, kata sandi, token) melalui logcat atau telemetri Crashlytics. | M1, M6 | 3 | 3 | **9 (SEDANG)** | Sanitasi otomatis via `SecurityLogger.sanitize()` dengan regex redaksi token/password/NIK serta guard `kDebugMode`. | 1 | 1 | **1 (RENDAH)** | **MITIGASI SELESAI** |
| **RISK-05** (SEC-005) | Reverse engineering biner APK untuk menganalisis kode sumber Dart. | M7 | 3 | 3 | **9 (SEDANG)** | Kompilasi release terobfuscasi: `--obfuscate --split-debug-info=build/symbols` + ProGuard/R8 minification. | 1 | 2 | **2 (RENDAH)** | **MITIGASI SELESAI** |
| **RISK-06** | Ekstraksi memori runtime (memory dumping) oleh pengguna pada perangkat yang di-root dengan Frida/Xposed. | M9 | 2 | 3 | **6 (SEDANG)** | Access token dibatasi berumur pendek (15 menit TTL), refresh token dirotasi oleh server, deteksi root dasar. | 2 | 2 | **4 (RENDAH)** | **RISIKO DITERIMA (ACCEPTED)** |
| **RISK-07** | Sertifikat CA publik kedaluwarsa atau dirotasi oleh infrastruktur kampus sebelum update aplikasi. | M5 | 2 | 4 | **8 (SEDANG)** | Penyiapan sertifikat cadangan (backup pin) dan prosedur rotasi terjadwal. | 1 | 3 | **3 (RENDAH)** | **RISIKO DITERIMA (ACCEPTED)** |

---

## 3. Justifikasi Eksplisit Risiko yang Diterima (Risk Acceptance)

### Justifikasi RISK-06: Ekstraksi Memori Runtime pada Perangkat yang Di-Root
- **Alasan Penerimaan**:
  1. *Prinsip Zero-Trust Client*: Mengingat kode berjalan di perangkat pengguna (*untrusted client environment*), pertahanan absolut terhadap pengguna yang memiliki akses fisik dan kontrol penuh terhadap kernel perangkat yang di-root adalah mustahil secara matematis tanpa merusak pengalaman pengguna sah.
  2. *Mitigasi Pengimbang di Server*: Access token dirancang memiliki masa aktif sangat pendek (*Time-To-Live* 15 menit), dan refresh token memerlukan rotasi satu kali pakai (*refresh token rotation*). Jika terjadi kebocoran memori, masa jendela eksploitasi sangat sempit.
  3. *Penolakan False Positive*: Pustaka pendeteksi root yang terlalu agresif kerap memblokir mahasiswa yang menggunakan perangkat dengan custom ROM atau emulator akademik yang sah. Oleh karena itu, kontrol dialihkan ke otorisasi ketat di sisi server (Least Privilege API).

### Justifikasi RISK-07: Risiko Rotasi Sertifikat pada Certificate Pinning
- **Alasan Penerimaan**:
  1. Melakukan hard-pinning terhadap satu sertifikat leaf berisiko mematikan seluruh akses aplikasi pengguna (*denial of service*) apabila tim infrastruktur kampus memperbarui sertifikat SSL secara mendadak.
  2. Aplikasi menerapkan strategi *intermediate CA pinning* dengan fallback trust anchor sistem operasi resmi yang diverifikasi oleh `network_security_config.xml`, serta merencanakan rilis pembaruan berkala sebelum masa berlaku sertifikat berakhir.
