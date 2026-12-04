# Threat Model Aplikasi Mobile - Testing Lab (Week 15)

Dokumen ini menyusun model ancaman (*threat model*) untuk aplikasi mobile Flutter `testing_lab` berdasarkan kerangka kerja **OWASP Mobile Top 10 (2024)**. Threat modeling dilakukan untuk mengidentifikasi aset kritis, potensi aktor ancaman, jalur serangan, dan kontrol keamanan yang diimplementasikan.

---

## 1. Empat Pertanyaan Inti Threat Modeling

1. **Apa yang kita bangun dan lindungi?**
   Aset utama mencakup token otentikasi pengguna (JWT Access Token & Refresh Token), integritas data tugas dan transaksi, kerahasiaan payload komunikasi jaringan, serta reputasi aplikasi institusi akademik.
2. **Apa yang bisa berjalan salah (potensi penyalahgunaan)?**
   Penyadapan lalu lintas jaringan pada WiFi publik (*Man-in-the-Middle*), pembajakan sesi akibat token dicuri dari unencrypted local storage atau log console, ekstraksi data via kabel USB (*ADB Backup*), dan dekompilasi binary APK (*reverse engineering*) untuk modifikasi logika otorisasi.
3. **Bagaimana jalur serangannya?**
   Penyimpanan lokal (*local storage*), jalur jaringan (*network transport*), pesan log konsol (*logcat*), pencadangan perangkat (*device backup*), papan klip (*clipboard*), dan biner terkompilasi (*compiled release binary*).
4. **Kontrol apa yang tersedia dan memadai?**
   *Hardware-backed Secure Storage* (Android Keystore / iOS Keychain), penolakan transmisi data tanpa enkripsi (*cleartext traffic disallowed*), *Network Security Configuration*, *Certificate Pinning Abstraction*, sanitasi log otomatis (*PII redaction*), serta proteksi biner (*R8/ProGuard obfuscation* dan pemisahan simbol debug).

---

## 2. Inventaris Aset dan Pemetaan Risiko

| No | Nama Aset | Kategori Data | Potensi Ancaman | Jalur Serangan | Kontrol Awal | Kontrol Baru (Hardened) | Severity Awal |
|---|---|---|---|---|---|---|---|
| 1 | **JWT Access & Refresh Token** | Kredensial / Sesi | Pencurian token sesi untuk impersonasi akun pengguna (*Session Hijacking*). | Storage lokal tidak terenkripsi (`SharedPreferences`), perangkat di-root, memory dumping. | Disimpan di memori biasa / berisiko tersimpan di shared prefs. | `SecureTokenStore` via Android Keystore (AES-256 GCM) & iOS Keychain; pembersihan tuntas saat logout. | **TINGGI** (OWASP M1, M9) |
| 2 | **Komunikasi API Backend** | Data Transit | Penyadapan lalu lintas (*Eavesdropping*) dan manipulasi respons data (*Man-in-the-Middle*). | Jaringan WiFi publik/kampus, sertifikat palsu / CA rogue terpasang di perangkat. | Konfigurasi default mengizinkan cleartext HTTP jika tidak dibatasi. | `android:usesCleartextTraffic="false"`, `network_security_config.xml`, `IOHttpClientAdapter` TLS pinning. | **TINGGI** (OWASP M5) |
| 3 | **Biner Aplikasi (APK/AAB)** | Kode / Logika Bisnis | Pembongkaran kode sumber (*reverse engineering*), ekstraksi algoritma, tampering logika verifikasi. | Dekompilasi APK via `apktool` / `jadx-gui`. | Build standar release tanpa simbol debug terpisah. | `flutter build --obfuscate --split-debug-info=build/symbols` + ProGuard/R8 minification. | **SEDANG** (OWASP M7) |
| 4 | **Log Konsol & Telemetry** | Privasi / PII | Kebocoran data pribadi (email, kata sandi, NIK, token) melalui log sistem atau crash report pihak ketiga. | `adb logcat`, scraping log oleh malware lokal, dasbor analytics publik. | Log dicetak apa adanya tanpa filter ketat. | `SecurityLogger.sanitize()` dengan regex redaksi token/password/NIK, dibatasi hanya pada `kDebugMode`. | **SEDANG** (OWASP M1, M6) |
| 5 | **File Konfigurasi & Cadangan Lokal** | Sistem / Konfigurasi | Ekstraksi file privat aplikasi dan cache SQLite/XML melalui antarmuka debug desktop. | Perintah `adb backup` via kabel USB pada perangkat target. | `android:allowBackup` tidak dideklarasikan (default `true` pada Android). | `android:allowBackup="false"` eksplisit di `AndroidManifest.xml`. | **SEDANG** (OWASP M8, M9) |

---

## 3. Matriks Penilaian Risiko Awal

Matriks risiko ditentukan oleh kombinasi *Likelihood* (kemungkinan) dan *Impact* (dampak):

| Dampak \ Kemungkinan | Rendah (Low) | Sedang (Medium) | Tinggi (High) |
|---|---|---|---|
| **Kritis (Critical)** | Sedang | Tinggi (Aset 2) | Ekstrim (Aset 1) |
| **Mayor (Major)** | Rendah | Tinggi (Aset 3, 5) | Tinggi (Aset 4) |
| **Moderat (Moderate)** | Rendah | Rendah | Sedang |

Berdasarkan matriks di atas, mitigasi difokuskan pada Aset 1 (JWT Session Token) dan Aset 2 (Komunikasi Jaringan API) sebagai prioritas utama (*High/Extreme Severity*), diikuti oleh Aset 3, 4, dan 5.
