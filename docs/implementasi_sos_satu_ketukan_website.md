# Implementasi SOS Satu Ketukan — Website Lapor Bencana

**Tanggal:** 5 Desember 2026

## Ringkasan audit sebelum perubahan

- Sebelumnya belum ada tombol atau alur SOS pada Beranda; pencarian seluruh file Dart tidak menemukan teks “SAYA BUTUH BANTUAN” maupun pengiriman SOS.
- Form laporan biasa mengirim laporan melalui `POST /reports` memakai `ApiClient.postMultipart`, token dari `AuthState`, dan respons sukses `data.report.id` serta `data.report.report_number`.
- Kategori dimuat dari `GET /disaster-categories`. Seeder backend mencantumkan **Bencana Lainnya**, tetapi GET lokal `http://localhost:8000/api/disaster-categories` saat pemeriksaan timeout. Karena itu, ketersediaan aktif di server yang sedang berjalan tidak dapat dipastikan. Fitur memilih hanya kategori **Bencana Lainnya** yang diterima dari respons API sebagai aktif; bila tidak ada, request dihentikan.
- `ReportStore` adalah map in-memory untuk laporan yang telah berhasil dikirim dan data simulasi. Tidak ditemukan penyimpanan offline persisten yang aman untuk laporan belum terkirim.
- Route login dan detail laporan sudah tersedia. Detail laporan dibuka melalui `/report/detail/{id}`.

## File yang diubah atau dibuat

- `lib/home_page.dart` — menambahkan tombol **SOS SAYA BUTUH BANTUAN** pada banner Beranda.
- `lib/main.dart` — menambahkan route `/sos` dan melindunginya dengan guard pengguna masyarakat yang sudah login.
- `lib/sos/sos_page.dart` — layar darurat, instruksi izin lokasi, status pengiriman, konfirmasi retry, dan layar sukses.
- `lib/sos/sos_flow_controller.dart` — hitung mundur, pengambilan GPS dan kategori paralel, validasi, pembatalan, penguncian request, dan retry.
- `lib/services/report_submission_api.dart` — helper pengiriman bersama yang mengekstrak alur POST laporan yang digunakan form biasa dan SOS.
- `lib/report_flow_page.dart` — form laporan biasa memakai helper yang sama; field dan upload foto yang sebelumnya digunakan tetap diteruskan.
- `test/sos_flow_controller_test.dart` — test untuk alur SOS, payload, error API, retry, dan helper pengiriman.
- `docs/implementasi_sos_satu_ketukan_website.md` — laporan ini.

## Alur SOS

1. Pengguna masyarakat yang sudah login membuka SOS dari Beranda.
2. Layar merah **SOS DARURAT** menampilkan hitung mundur lima detik dan tombol **BATAL**. GPS browser dan daftar kategori mulai dimuat bersamaan.
3. Pembatalan menghentikan timer dan menandai alur batal. Jika hasil GPS tiba sesudah pembatalan, hasil tersebut diabaikan dan tidak memulai request. Tombol batal tidak ditampilkan setelah request dimulai.
4. Setelah hitung mundur, alur memerlukan koordinat GPS valid dan kategori aktif bernama/berslug **Bencana Lainnya**. Jika lokasi, kategori, atau validasi gagal, request tidak dikirim.
5. Pengiriman memakai helper yang sama dengan form laporan biasa. Sukses hanya ditampilkan setelah HTTP 201 mengembalikan ID dan `report_number`.
6. **Tambah rincian** membuka route detail laporan yang sudah ada menggunakan ID dari server. HTTP 401 ditangani oleh callback unauthorized `ApiClient` yang menghapus sesi dan mengarahkan pengguna ke Login.

## Kategori dan field API

Kategori dipilih dari respons runtime `GET /disaster-categories`, dengan pencocokan kategori aktif **Bencana Lainnya**. Seeder mencantumkan kategori tersebut, tetapi pemeriksaan GET lokal timeout; implementasi tidak mengasumsikan ID tetap. Jika kategori aktif tidak ada, layar menjelaskan masalah dan tidak mengirim memakai kategori lain.

Endpoint Laravel yang ada menerima `category_id`, `victim_count`, dan `location_address`; ia tidak menerima `kind` atau `victims`. Karena larangan mengarang field API, payload SOS menggunakan kontrak yang sudah ada:

| Field API | Nilai |
|---|---|
| `category_id` | ID kategori aktif Bencana Lainnya dari API |
| `title` | `SOS - Butuh bantuan segera` |
| `description` | `SOS satu ketukan. Pengirim membutuhkan bantuan segera. Rincian belum diisi.` |
| `victim_count` | `0` |
| `latitude`, `longitude` | Koordinat GPS aktual yang tervalidasi |
| `location_address` | `Koordinat: lat, lng` dengan koordinat aktual |
| `needs` | Tidak dikirim; endpoint menganggapnya opsional, sehingga tidak ada kebutuhan yang dibuat |

Rincian korban, kelompok rentan, dan kebutuhan tidak dikarang atau disertakan.

## GPS, error, dan penyimpanan lokal

- Menggunakan `DeviceLocationService` yang sudah dipakai project, tanpa koordinat perkiraan.
- Izin ditolak memberi petunjuk untuk mengizinkan Lokasi melalui pengaturan situs Chrome. Lokasi tidak tersedia atau koordinat di luar rentang juga menghentikan pengiriman.
- Alamat manual tidak ditawarkan sebagai pengganti GPS: endpoint tetap mewajibkan latitude dan longitude. Alamat saja tidak akan dikirim.
- HTTP 422 menampilkan pesan validasi dari server. Timeout, koneksi gagal, dan server error tidak menampilkan status sukses.
- Tidak ada penyimpanan offline persisten yang aman. SOS gagal tidak disimpan dan UI menyatakan bahwa laporan tidak disimpan secara lokal.
- Endpoint belum menyediakan idempotency key. Percobaan ulang setelah timeout dapat membuat laporan duplikat apabila server sebenarnya sudah menerima request. Tombol retry memerlukan konfirmasi yang menjelaskan risiko ini; request serentak tetap dicegah. Jaminan anti-duplikasi setelah respons hilang memerlukan dukungan backend, yang berada di luar batas perubahan ini.

## Hasil pengujian

| Pemeriksaan | Hasil |
|---|---|
| `flutter test test/sos_flow_controller_test.dart` | Lulus, 13 test |
| `flutter test test/sos_flow_controller_test.dart test/safety_map_logic_test.dart test/evacuation_point_candidate_test.dart` | Lulus, 26 test |
| `flutter analyze` | Exit code 0; `No issues found!` |
| `flutter build web --no-pub` | Exit code 0; `Built build\\web` (129.6 s) |
| GET `http://localhost:8000/api/disaster-categories` | Timeout setelah 5 s; ketersediaan kategori aktif server lokal belum terverifikasi |

Build menampilkan peringatan Wasm dry-run karena beberapa file project yang telah ada mengimpor `dart:html`. Build web reguler tetap berhasil. Tidak dilakukan pengujian langsung Chrome atau pengiriman ke server aktif.

## Batas perubahan

Tidak ada perubahan backend Laravel, database, migration, `.env`, atau project `lapor_bencana_file_terpisah`. Halaman login, riwayat, detail laporan, Peta Bencana, dan form laporan biasa tidak diubah perilakunya; fungsi request laporan bersama diekstrak agar SOS menggunakan endpoint yang sama dan upload foto laporan biasa tetap diteruskan.
