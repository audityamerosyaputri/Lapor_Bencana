# Implementasi Backend Pelengkapan Informasi SOS

**Tanggal:** 5 Desember 2026

## Ringkasan

Backend menyediakan endpoint terautentikasi untuk melengkapi laporan SOS yang sudah tersimpan. Endpoint memperbarui report yang sama, menambahkan kebutuhan dan foto tanpa menghapus data lama, serta tidak menerima perubahan status maupun prioritas. Tidak diperlukan migration karena kolom dan relasi yang dipakai sudah tersedia.

## Endpoint

`POST /api/reports/{report}/sos-details`

Endpoint berada di dalam middleware `auth:sanctum` dan role `masyarakat`.

Request JSON atau `multipart/form-data`:

| Field | Aturan |
|---|---|
| `category_id` | Wajib, ID kategori aktif |
| `victim_condition` | Wajib, string maksimal 255 karakter |
| `has_victims` | Wajib, boolean |
| `victim_count` | Jika ada korban wajib angka minimal 1; jika tidak ada korban hanya boleh 0 atau tidak dikirim |
| `victim_conditions` | Opsional; jumlah per kondisi harus sama dengan `victim_count` |
| `needs[]` | Opsional, maksimal 20 kebutuhan; duplikat yang sudah ada tidak ditambahkan lagi |
| `additional_notes` | Opsional, maksimal 10.000 karakter |
| `photos[]` | Opsional; JPG/JPEG/PNG/WebP, maksimal 5 MB per foto dan maksimal 10 foto total pada report |

Sukses mengembalikan HTTP 200 dengan `data.report` yang memuat ID report yang sama beserta kategori, data korban, kebutuhan dan foto. Input yang tidak valid menghasilkan HTTP 422. Pengguna anonim mendapat HTTP 401. Report milik orang lain atau report yang bukan SOS menghasilkan HTTP 404; role admin ditolak oleh middleware role pada route ini.

## Penyimpanan, keamanan, dan integrasi admin

- Kategori, kondisi umum korban, jumlah korban, dan keterangan disimpan pada kolom report yang sudah ada.
- Rincian kondisi korban disimpan melalui relasi `report_victim_conditions`; kebutuhan bantuan ditambahkan melalui relasi `aid_needs`.
- Foto disimpan pada disk `public` di `report-photos/` dan dicatat lewat relasi `report_photos`. Foto lama tetap dipertahankan.
- Seluruh perubahan database dilakukan dalam transaksi. Jika penyimpanan/insert foto gagal, transaksi dibatalkan dan file baru yang sempat disimpan dihapus.
- Endpoint hanya mengubah field pelengkapan yang diizinkan. `status`, `priority`, pemilik, nomor, judul dan deskripsi tidak dapat diubah dari request pelengkapan.
- Pemeriksaan pemilik dan penanda SOS dilakukan sebelum validasi dan diulang saat report dikunci dalam transaksi.
- Endpoint detail admin yang sudah ada memuat relasi kategori, korban, kebutuhan dan foto; perubahan ini terlihat pada detail report yang sama. Setelah transaksi berhasil, notifikasi admin `sos_details_completed` dikirim.
- Foto mengikuti mekanisme URL publik yang telah dipakai API report saat ini.

Untuk mengenali report SOS, implementasi mencocokkan judul dan deskripsi awal yang saat ini dibuat oleh alur SOS website. Ini menghindari migration pada tahap ini, tetapi penanda berbasis teks rentan jika teks pembuka SOS berubah. Rekomendasi lanjutan adalah menambahkan penanda SOS yang stabil pada skema/report API setelah perubahan tersebut disepakati.

## File yang dibuat atau diubah

- `backend/routes/api.php` — route baru di dalam middleware autentikasi dan role masyarakat.
- `backend/app/Http/Controllers/ReportController.php` — validasi, pembatasan kepemilikan/SOS, transaksi, update relasi, penambahan foto dan notifikasi admin.
- `backend/tests/Feature/SosReportCompletionApiTest.php` — test feature pelengkapan SOS dan skenario keamanan/kegagalan.

Tidak ada file migration baru dan tidak ada migration yang dijalankan. Tidak ada perubahan Flutter, `.env`, atau database aktif.

## Pengujian

Pengujian dijalankan dari `backend`; konfigurasi PHPUnit menggunakan SQLite `:memory:` dan `RefreshDatabase`, bukan database aplikasi.

Perintah khusus:

```text
php artisan test --filter=SosReportCompletionApiTest
```

Hasil: **7 test lulus, 50 assertions**.

Regresi report dan admin:

```text
php artisan test tests/Feature/SosReportCompletionApiTest.php tests/Feature/ReportApiTest.php tests/Feature/ReportStatusApiTest.php tests/Feature/ReportCommentApiTest.php tests/Feature/AdminReportPriorityApiTest.php tests/Feature/AdminNotificationTest.php
```

Hasil: **46 test lulus, 239 assertions**.

Test mencakup pelengkapan report yang sama, akses anonim/non-pemilik/admin, penolakan report biasa, validasi kategori/data korban/foto, penambahan foto tanpa menghilangkan foto lama, batas 10 foto total, status/prioritas tetap, visibilitas detail pada API admin, dan rollback serta penghapusan file baru ketika insert foto gagal.

## Catatan

Backend pelengkapan siap digunakan oleh integrasi frontend. Frontend belum diubah. Karena endpoint menggunakan multipart `POST`, client perlu mengirim field array sesuai format multipart Laravel (`needs[0]`, `photos[0]`, dan seterusnya) atau format yang sudah didukung helper HTTP aplikasi.
