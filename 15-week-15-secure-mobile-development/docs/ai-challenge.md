# AI Security Review Challenge & Verification Report (Step 8)

Dokumen ini mendokumentasikan pelaksanaan **AI Prompt Challenge**, proses verifikasi kritis terhadap keluaran model kecerdasan buatan, evaluasi *false positive / false negative*, serta implementasi *Refactoring Challenge* pada proyek aplikasi Flutter `testing_lab`.

---

## 1. Desain Prompt dan Konteks Tersanitasi

### Batasan Etika dan Sanitasi Sebelum Pengiriman:
Seluruh rahasia, token produksi, kata sandi, NIK, URL privat, dan nama pengguna telah dibersihkan secara ketat sebelum prompt diuji.

```text
Peran: Reviewer keamanan aplikasi mobile.
Konteks: Aplikasi Flutter, autentikasi JWT, Dio HTTP client, penyimpanan lokal.
Tugas: Petakan potongan kode berikut ke OWASP Mobile Top 10 (2024).
Untuk setiap temuan, berikan: kategori OWASP, alasan, dampak, bukti yang perlu diperiksa,
dan langkah verifikasi. Tandai ketidakpastian. Jangan mengarang API atau perilaku paket.

Potongan Kode (Disamarkan):
// File 1: Session & Storage
class SessionManager {
  static const _tokenKey = 'auth_token';
  Future<void> saveToken(String token) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_tokenKey, token);
  }
}

// File 2: Network Client
Dio createClient() {
  final dio = Dio(BaseOptions(baseUrl: 'http://api.kampus.ac.id'));
  (dio.httpClientAdapter as IOHttpClientAdapter).onHttpClientCreate = (client) {
    client.badCertificateCallback = (cert, host, port) => true; // Bypass dev
    return client;
  };
  return dio;
}

// File 3: Android Manifest
<application
    android:label="app"
    android:icon="@mipmap/ic_launcher">
    <!-- Unspecified allowBackup and usesCleartextTraffic -->
</application>
```

---

## 2. Hipotesis Temuan AI

AI memberikan empat hipotesis awal sebagai berikut:
1. **Hipotesis 1 (OWASP M9 - Insecure Data Storage)**: Token disimpan menggunakan `SharedPreferences` yang menyimpan data dalam format XML teks biasa tanpa enkripsi Keystore.
2. **Hipotesis 2 (OWASP M5 - Insecure Communication)**: Base URL menggunakan protokol tidak terenkripsi `http://` dan terdapat callback `badCertificateCallback = true` yang membatalkan seluruh proteksi TLS.
3. **Hipotesis 3 (OWASP M8 - Security Misconfiguration)**: `AndroidManifest.xml` tidak memiliki `android:allowBackup="false"` dan `android:usesCleartextTraffic="false"`.
4. **Hipotesis 4 (OWASP M1 - Improper Credential Usage)**: AI menduga terdapat variabel styling `AppTokens` di folder theme sebagai API key yang tertanam di kode sumber.

---

## 3. AI Verification Checklist (Verifikasi Manual Mahasiswa)

| Pertanyaan Evaluasi Checklist | Hasil Investigasi Mahasiswa | Status & Catatan Kritis |
|---|---|---|
| **1. Apakah temuan merujuk kode yang benar-benar ada pada versi saat ini?** | **YA** untuk Hipotesis 1, 2, dan 3. Kode penyimpanan lokal awal dan konfigurasi manifest memang belum memiliki pengamanan hardware Keystore dan proteksi backup. | **Valid** |
| **2. Apakah ada false positive akibat konteks yang tidak lengkap?** | **YA, DITEMUKAN PADA HIPOTESIS 4**. AI mengira berkas `app_tokens.dart` dan kelas `AppTokens` adalah token otentikasi API yang tertanam di kode. Mahasiswa memeriksa berkas tersebut dan memverifikasi bahwa `AppTokens` adalah *Design Tokens* UI (konstanta warna hex, margin, radius border), **bukan** kredensial keamanan! | **False Positive Ditolak** |
| **3. Apakah ada false negative yang tidak disebutkan AI?** | **YA, DITEMUKAN**. AI tidak menyoroti potensi kebocoran PII melalui stream error Crashlytics/Analytics pihak ketiga jika parameter crash tidak disanitasi sebelum dikirim. | **Ditambahkan Mandiri (SEC-004)** |
| **4. Apakah rekomendasi masih berlaku untuk versi paket yang digunakan?** | **PERLU PENYESUAIAN PENTING**. AI merekomendasikan opsi `encryptedSharedPreferences: true` pada `AndroidOptions`. Pada `flutter_secure_storage` versi terbaru (v11.2.0), opsi `encryptedSharedPreferences` sudah menjadi mekanisme bawaan (*default*) dan parameter eksplisit tersebut telah dihapus/digantikan oleh struktur `AndroidOptions()` standar dengan RSA OAEP + AES-256 GCM. Mengikuti saran AI tanpa memeriksa dokumentasi versi akan menyebabkan error kompilasi! | **Koreksi API Version** |
| **5. Apakah perbaikan berpotensi menimbulkan risiko baru?** | **YA**. Menerapkan Certificate Pinning secara kaku tanpa sertifikat cadangan (*backup pin*) dapat menyebabkan *Denial of Service* bagi seluruh pengguna jika sertifikat server diperbarui mendadak. | **Disediakan Backup Pin Plan** |
| **6. Apakah tersedia test atau bukti reproduksi yang mendukung?** | **YA**. Seluruh hipotesis yang valid didukung oleh test otomatis pada `test/security/*` dan verifikasi perintah `adb shell run-as`. | **Teruji (Passed)** |

---

## 4. Refactoring Challenge: Eksekusi Perbaikan Nyata

Berdasarkan hasil review AI yang telah diverifikasi dan dikoreksi:

1. **Refactoring Lapisan Penyimpanan (`TokenStore`)**:
   - Menghapus antipola penyimpanan token pada file biasa.
   - Membangun interface `TokenStore` dan kelas `SecureTokenStore` yang memanfaatkan Android Keystore dan iOS Keychain.
   - Menyediakan implementasi `FakeTokenStore` untuk pengujian unit tanpa mocking channel platform yang rapuh.
2. **Refactoring Lapisan Jaringan (`NetworkSecurityService`)**:
   - Mengubah base URL ke protokol HTTPS wajib (`https://api.polinema.ac.id/v1`).
   - Menolak `badCertificateCallback = true`. Mengembalikan `false` secara tegas pada sertifikat yang tidak valid.
   - Menambahkan interceptor untuk menolak URL dengan parameter rahasia pada query string.
3. **Refactoring Android Manifest & Platform Security**:
   - Menambahkan `android:allowBackup="false"`.
   - Menambahkan `android:usesCleartextTraffic="false"`.
   - Mengonfigurasi `res/xml/network_security_config.xml`.
4. **Verifikasi Test Suite**:
   - Ditambahkan 19 pengujian unit dan widget baru di direktori `test/security/`.
   - Hasil akhir: **79 test suite lulus 100% tanpa error**.
