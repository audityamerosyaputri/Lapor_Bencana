# Perbaikan Fitur SOS Satu Ketukan

**Tanggal pemeriksaan:** 5 Desember 2026  
**Cakupan:** Flutter Web SOS, kontrak API baca-saja, serta test/build lokal. Tidak ada POST laporan dan tidak ada perubahan database/backend.

## Temuan dan perbaikan

| Temuan | Penyebab | Perbaikan |
|---|---|---|
| Respons token 401 tidak selalu membawa pengguna ke login. | Halaman SOS memberi `ApiClient` callback `clearLocalSession`, yang membersihkan token tetapi tidak menjalankan navigasi login seperti handler internal `AuthState`. | Halaman SOS kini mengalihkan pengguna ke `/login` setelah controller menerima 401. Jika token memang kosong sebelum POST, pengalihan yang sudah ada tetap digunakan. |
| Retry setelah timeout/koneksi putus berisiko membuat laporan ganda. | `POST /reports` tidak memiliki kunci idempotensi. Klien tidak bisa mengetahui apakah server telah commit saat respons hilang. | Retry POST dinonaktifkan setelah request dimulai. Pesan meminta pengguna memeriksa Riwayat. Retry tetap tersedia untuk kegagalan sebelum POST, seperti lokasi atau pemuatan kategori. Controller juga menolak `retrySend()` setelah ada satu percobaan. |
| Sebagian pesan status SOS berisi teks ellipsis rusak. | Teks UI pada dua pesan status memakai karakter yang tampil sebagai mojibake. | Teks status dirapikan agar tampil normal. |

## Audit alur dan API

- Tombol SOS pada beranda membuka route terlindungi `/sos`; role tetap `masyarakat` dan login tidak dilonggarkan.
- Controller memulai hitung mundur lima detik dan meminta lokasi browser serta kategori secara paralel. Tombol **BATAL** menghentikan timer dan mencegah callback lokasi/kategori yang datang belakangan mengirim POST.
- `DeviceLocationService` memakai Geolocation API browser dengan high accuracy dan timeout 15 detik. Izin ditolak mendapat pesan khusus; koordinat null/tidak valid atau lokasi tidak tersedia menghentikan pengiriman. Tidak ada koordinat perkiraan.
- Kategori dipilih dari `GET /disaster-categories` berdasarkan nama `Bencana Lainnya` atau slug `bencana-lainnya`, dan harus aktif. ID tidak di-hardcode.
- SOS menggunakan `POST /reports`, `multipart/form-data` dengan `category_id`, `title`, `description`, `victim_count`, `location_address`, `latitude`, dan `longitude`. Respons hanya dianggap sukses pada HTTP 201 dengan ID serta `report_number` yang tidak kosong.
- Pembacaan API lokal menunjukkan 8 kategori, termasuk `Bencana Lainnya` aktif dengan ID 8. Nilai tersebut hanya observasi runtime; kode mengambil ID dari API.
- `GET /api/health` lokal merespons sukses. `GET /api/reports` dengan `Accept: application/json` menghasilkan HTTP 401 JSON `Unauthenticated.`. Tanpa header JSON, GET yang sama menghasilkan HTTP 500 `Route [login] not defined`; Flutter `ApiClient` mengirim `Accept: application/json`, jadi jalur API Flutter menerima 401. Backend tidak diubah.
- GET titik operasional menghasilkan paginator dengan `total: 0`; kandidat tetap endpoint dan tabel terpisah, dan tidak digunakan oleh SOS.
- Backend `ReportController::store` memvalidasi latitude/longitude, lalu membuat model `Report` pada transaksi dengan `user_id`, `category_id`, dan koordinat. Respons sukses HTTP 201 memuat nomor laporan. Tidak ada idempotency key pada kontrak ini.
- Pengiriman POST nyata sengaja tidak dilakukan karena akan menulis laporan SOS ke database. Karena itu, audit tidak dapat membuktikan bahwa satu laporan SOS nyata telah tercatat di tabel `reports`. Test menggunakan submitter/API palsu dan tidak membuat data.

## File yang berubah

- `lib/sos/sos_page.dart` — navigasi login pada 401, retry hanya sebelum POST, pesan dan status kegagalan yang tidak mengklaim sukses.
- `lib/sos/sos_flow_controller.dart` — menolak retry POST kedua dalam satu alur.
- `test/sos_flow_controller_test.dart` — test timeout ambigu tidak boleh mengulang POST dan lokasi tidak tersedia tidak boleh mengirim laporan.

Endpoint dan controller backend diperiksa sebagai referensi read-only; tidak ada file backend, database, `.env`, atau project mobile yang diubah. Helper pengiriman bersama dengan halaman laporan biasa tidak diubah pada pekerjaan ini.

## Hasil pengujian

| Perintah | Hasil |
|---|---|
| `flutter test test/sos_flow_controller_test.dart` | Lulus, 14 test. Termasuk sukses dengan nomor laporan, countdown dan lookup paralel, batal, izin ditolak, koordinat invalid, lokasi unavailable/timeout, kategori tidak ditemukan, 401, 422, timeout tanpa retry, dan pencegahan request serentak. |
| `flutter analyze` | Lulus, `No issues found!` (exit code 0). |
| `flutter test` | Gagal (exit code 1): 35 test melewati hasil, tetapi `test/widget_test.dart` gagal dikompilasi pada test VM karena `dart:html` yang digunakan sejumlah halaman web-only (`need_map_page.dart`, `report_flow_page.dart`, `map_navigation_utils.dart`, `map_location_services.dart`, `site_help_page.dart`, dan `site_profile_page.dart`). Ini bukan kegagalan test logika SOS; file platform tersebut tidak diubah. |
| `flutter build web --no-pub` | Lulus (exit code 0), menghasilkan `build/web`. Flutter memberi peringatan dry-run Wasm karena dependensi `dart:html`; build Web standar tetap selesai. |

## Skenario dan batas verifikasi

| Skenario | Hasil pemeriksaan |
|---|---|
| SOS berhasil | Test menerima respons simulasi HTTP 201, memeriksa payload GPS/kategori, dan memastikan nomor laporan ditampilkan sebagai hasil controller. Tidak dilakukan pengiriman ke DB. |
| BATAL | Test memastikan submitter tidak dipanggil walau lokasi selesai setelah pembatalan. |
| Izin lokasi ditolak | Test memastikan status gagal lokasi dan tidak ada POST. |
| Lokasi tidak tersedia/timeout | Test memastikan alur berhenti dan tidak ada POST. Timeout GPS browser dikonfigurasi 15 detik. |
| Backend tidak aktif/timeout | Test mensimulasikan exception koneksi; status tidak berubah menjadi sukses dan POST tidak otomatis dicoba ulang. |
| Token tidak valid | Test controller memastikan 401 gagal tanpa sukses; inspeksi kode memastikan sesi dibersihkan dan halaman dialihkan ke login. GET anonim API lokal mengembalikan 401 JSON jika header JSON dikirim. Tidak menguji token nyata. |
| Tombol ditekan berulang | Guard `_sending` dan test memastikan paling banyak satu request berjalan untuk satu controller. POST gagal tidak bisa diulang melalui tombol retry. Tanpa idempotency backend, duplikasi lintas refresh atau alur SOS baru tetap tidak dapat dijamin nol oleh klien. |
| Kategori tidak ditemukan | Test memastikan tidak ada POST. API lokal saat audit memiliki kategori aktif `Bencana Lainnya`. |
| Data tersimpan di `reports` | Belum dibuktikan untuk satu SOS nyata karena tidak melakukan POST. Implementasi backend menunjukkan transaksi dan field koordinat, tetapi kepastian satu baris produksi memerlukan pemeriksaan setelah pengiriman sah oleh pengguna. |

## Batasan yang tersisa

Pencegahan duplikat lintas halaman/refresh yang kuat memerlukan dukungan idempotensi pada server, sementara kontrak endpoint yang ada belum menyediakannya. Berdasarkan batasan untuk tidak mengubah backend tanpa persetujuan, perubahan ini mencegah retry otomatis dan retry manual dari halaman setelah POST, lalu menampilkan instruksi memeriksa Riwayat saat respons tidak pasti. Pengujian Chrome dengan izin GPS nyata dan pengiriman ke database belum dilakukan.
