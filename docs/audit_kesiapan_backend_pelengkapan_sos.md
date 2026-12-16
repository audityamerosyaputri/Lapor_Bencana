# Audit Kesiapan Backend untuk Pelengkapan Informasi SOS

**Tanggal audit:** 5 Desember 2026  
**Cakupan:** pembacaan route, controller, model, dan migration backend Laravel. Tidak ada file, konfigurasi, atau data yang diubah; tidak ada migration atau seeder yang dijalankan.

## Kesimpulan

**SIAP DENGAN PERUBAHAN.** Backend sudah mempunyai skema dan serialisasi dasar untuk kategori, uraian, korban, kebutuhan bantuan, foto, dan komentar. Detail laporan pemilik serta API admin dapat membaca data terkait. Namun tidak ada endpoint yang membolehkan pemilik memperbarui laporan yang sudah dibuat. Pengunggahan foto hanya tersedia saat POST laporan baru, dan kebutuhan bantuan pasca-pembuatan hanya dapat ditambahkan admin. Karena itu, alur SOS yang disepakati belum dapat melengkapi laporan yang sama.

## 1. Endpoint yang ditemukan

Semua route di bawah berprefix `/api` dari `backend/routes/api.php`.

| Method dan endpoint | Akses | Fungsi dan catatan |
|---|---|---|
| `POST /reports` | `auth:sanctum`, role `masyarakat` | Membuat laporan baru. Validasi mencakup kategori aktif, judul, uraian, lokasi dan koordinat wajib; dapat sekaligus menerima korban, kebutuhan bantuan, dan maksimal 10 foto. Balasan HTTP 201 berisi data laporan. Ini bukan endpoint untuk melengkapi laporan yang telah ada. |
| `GET /reports` | `auth:sanctum`, role `masyarakat` | Daftar laporan milik pengguna yang sedang login; query dibatasi dengan `user_id`. |
| `GET /reports/{report}` | `auth:sanctum`, role `masyarakat` | Detail laporan. Controller mengembalikan 404 bila `user_id` laporan bukan pengguna yang login. Memuat foto, kebutuhan, kondisi korban, kelompok rentan, status, dan kategori. |
| `GET /admin/reports` | `auth:sanctum`, role `admin_petugas` | Daftar laporan untuk dashboard admin; memuat kategori, pemilik, foto, kebutuhan, kondisi korban, kelompok rentan, dan status. |
| `GET /admin/reports/{report}` | `auth:sanctum`, role `admin_petugas` | Detail lengkap laporan untuk admin. |
| `PATCH /admin/reports/{report}/priority` | `auth:sanctum`, role `admin_petugas` | Memperbarui prioritas laporan. |
| `PUT /admin/reports/{report}/status` | `auth:sanctum`, role `admin_petugas` | Memvalidasi transisi status dan mencatat riwayat/audit. Ini bukan pembaruan isi laporan. |
| `GET /reports/{report}/statuses` | `auth:sanctum`, role `masyarakat` | Riwayat status pemilik laporan. Route admin status terpisah tersedia di bawah `/admin/reports/...`. |
| `GET /reports/{report}/comments` | `auth:sanctum` | Daftar komentar; controller menerima admin atau pemilik laporan. |
| `POST /reports/{report}/comments` | `auth:sanctum` | Menambah komentar ke laporan yang dapat diakses pengguna. Komentar bukan field terstruktur untuk kategori, korban, atau kebutuhan. Admin diberi notifikasi untuk komentar baru dari masyarakat. |
| `PUT /reports/{report}/comments/{comment}` | `auth:sanctum` | Mengubah komentar. Controller memastikan komentar memang milik report pada URL dan membatasi masyarakat ke komentar miliknya sendiri; admin dapat mengelola. |
| `DELETE /reports/{report}/comments/{comment}` | `auth:sanctum` | Menghapus komentar dengan pemeriksaan report induk dan kepemilikan/role. |
| `GET /reports/{report}/aid-needs` | `auth:sanctum` | Membaca kebutuhan bantuan; controller mengizinkan pemilik atau admin. |
| `GET /admin/reports/{report}/aid-needs` | `auth:sanctum`, role `admin_petugas` | Membaca kebutuhan bantuan di tampilan admin. |
| `POST /admin/reports/{report}/aid-needs` | `auth:sanctum`, role `admin_petugas` | Admin menambahkan item bantuan. Masyarakat tidak memiliki route tulis pasca-pembuatan. |
| `PUT /admin/reports/{report}/aid-needs/{aidNeed}` | `auth:sanctum`, role `admin_petugas` | Admin mengubah item; controller memeriksa item tersebut milik report pada URL. |
| `PATCH /admin/reports/{report}/aid-needs/{aidNeed}/status` | `auth:sanctum`, role `admin_petugas` | Admin mengubah status kebutuhan dengan validasi transisi. |
| `DELETE /admin/reports/{report}/aid-needs/{aidNeed}` | `auth:sanctum`, role `admin_petugas` | Admin menghapus item setelah memeriksa relasi report. |
| `GET /public-reports` | Publik | Feed laporan publik. Mengembalikan sebagian data, koordinat, kategori, foto, dan kebutuhan yang statusnya `dibutuhkan` atau `diproses`. Bukan endpoint pembaruan. |
| `GET /report-photos/{filename}` | Publik | Mengambil file foto dari disk `public`; route tidak memakai middleware autentikasi. |

Tidak ditemukan `PUT`/`PATCH /reports/{report}` untuk pemilik, endpoint upload foto tambahan, atau endpoint unggah foto yang menargetkan report yang sudah ada.

## 2. Struktur tabel dan relasi

Skema berikut disimpulkan dari migration, bukan dari inspeksi database runtime.

| Tabel | Kolom relevan yang didefinisikan migration | Relasi/model |
|---|---|---|
| `reports` | `id`, `user_id` (FK users), `category_id` (FK disaster_categories), `report_number` (unik), `title`, `description`, `location_address`, `latitude` dan `longitude` (`decimal(10,7)`), `incident_date` nullable, `status`, `verified_by` nullable, `verified_at` nullable, timestamps. Migration lanjutan menambah `victim_count` unsigned nullable, `victim_condition` string nullable, `additional_notes` text nullable, serta `priority` nullable/default `sedang`. | `Report` belongsTo `User`, `DisasterCategory`; hasMany foto, status, komentar, aid needs, victim conditions, vulnerable groups. Model casts korban ke integer dan koordinat ke decimal 7 digit. |
| `report_photos` | `id`, `report_id` FK cascade delete, `photo_path`, `original_name` nullable, timestamps. | `ReportPhoto` belongsTo report. Foto dibuat pada `ReportController::store`; disimpan pada disk `public`. |
| `aid_needs` | `id`, `report_id` FK cascade delete, `item_name`, `description` nullable, `quantity` unsigned nullable, `unit` nullable, `status` default `dibutuhkan`, timestamps. | `AidNeed` belongsTo report. `POST /reports` dapat membuat kebutuhan awal dari array `needs`; setelah report dibuat, route create/update/delete hanya tersedia untuk admin. |
| `report_comments` | `id`, `report_id` FK cascade delete, `user_id` FK users, `comment`, timestamps. | `ReportComment` belongsTo report dan user. Komentar memiliki kontrol kepemilikan, tetapi hanya berupa teks bebas. |
| `report_victim_conditions` | `id`, `report_id` FK cascade delete, `condition`, `count` unsigned, timestamps; unique `(report_id, condition)`. | `Report` hasMany victim conditions. Saat create, controller menerima kondisi seperti `baik`, `luka_ringan`, `luka_sedang`, `luka_berat`, `meninggal`, `belum_diketahui`; totalnya harus sama dengan `victim_count`. |
| `report_vulnerable_groups` | `id`, `report_id` FK cascade delete, `group`, `count` unsigned, timestamps; unique `(report_id, group)`. | `Report` hasMany vulnerable groups; pilihan meliputi anak, bayi/balita, lansia, disabilitas, dan ibu hamil. |
| `report_statuses` | `id`, `report_id` FK cascade delete, `changed_by` nullable FK users, `status`, `note` nullable, timestamps. | Relasi status dan riwayat status laporan. |

Migration dasar laporan: `2026_11_01_100003_create_reports_table.php`. Field tambahan: `2026_11_02_100000_add_victim_count_to_reports_table.php`, `2026_11_02_110000_add_victim_condition_to_reports_table.php`, `2026_11_02_120000_add_additional_notes_to_reports_table.php`, dan `2026_11_24_150000_add_priority_to_reports_table.php`. Tabel relasi dibuat oleh migration `2026_11_01_100004` sampai `100008` serta `2026_11_17_100000` dan `100001`.

## 3. Kemampuan yang sudah tersedia

- **Buat laporan awal:** tersedia dan mengikat pemilik dari `$request->user()`; `user_id` tidak dipercaya dari payload klien.
- **Baca detail pemilik:** tersedia dengan pembatasan kepemilikan eksplisit. Detail memuat kategori, `victim_condition`, `victim_count`, kondisi korban terstruktur, `additional_notes`, kebutuhan, foto, status, koordinat, dan waktu.
- **Baca detail admin:** API daftar dan detail admin memuat field laporan tambahan, pemilik, kategori, foto, kebutuhan, kondisi korban, dan kelompok rentan. Dengan demikian, jika informasi tambahan ditulis ke relasi/kolom yang ada, serialisasi backend admin saat ini pada dasarnya dapat menyajikannya.
- **Kategori bencana:** laporan awal mengacu `category_id`; backend memvalidasi kategori ada dan aktif. Tidak ada endpoint pemilik untuk mengubahnya setelah dibuat.
- **Korban dan kondisi:** struktur `victim_count`, `victim_condition`, dan tabel `report_victim_conditions` sudah tersedia. Validasi penjumlahan kondisi korban hanya berjalan saat array `victim_conditions` disertakan pada request create.
- **Keterangan:** `description` dan `additional_notes` tersedia, tetapi tidak dapat diubah oleh pemilik setelah create.
- **Kebutuhan bantuan:** dapat ditambahkan pada request laporan awal; CRUD pasca-pembuatan yang ditemukan saat ini adalah operasi admin.
- **Foto:** request create menerima maksimal 10 gambar JPG/JPEG/PNG/WebP, masing-masing maksimal 5120 KB, menyimpannya di storage publik dan mengaitkannya dalam transaksi. Belum ada operasi append foto ke laporan yang sudah ada.
- **Notifikasi admin:** saat laporan awal berhasil dibuat, backend mengirim notifikasi bertipe `new_report` dengan nomor dan ID laporan. Komentar baru dari masyarakat juga mengirim `new_comment`. Tidak ditemukan notifikasi khusus ketika informasi SOS pelengkap dikirim karena endpoint pelengkapan belum ada.

## 4. Kemampuan yang belum tersedia untuk alur SOS

| Kebutuhan pelengkapan setelah SOS awal | Kondisi saat ini |
|---|---|
| Mengubah kategori/jenis bencana pada report yang sama | Belum ada endpoint update untuk pemilik. `category_id` hanya divalidasi dan disimpan oleh POST create. |
| Mengubah kondisi atau keterangan | Kolom/relasi tersedia, tetapi tidak ada endpoint pemilik untuk memperbaruinya. `description` dan `additional_notes` juga tak dapat diubah setelah create. |
| Mengubah ada/tidaknya korban dan jumlah korban | Kolom jumlah dan kondisi tersedia; tidak ada endpoint pemilik. Belum ada field eksplisit `has_victims`; status tidak ada korban kemungkinan perlu direpresentasikan konsisten oleh kontrak baru, tidak diasumsikan dari nilai nol/null. |
| Menambahkan jenis bantuan setelah create | Tidak tersedia untuk masyarakat. `POST /reports` menerima kebutuhan pada create, tetapi route pasca-create berada dalam grup admin. |
| Mengunggah foto tambahan | Tidak tersedia. Upload hanya sebagai bagian `POST /reports`, yang akan membuat report baru. |
| Memperbarui SOS tanpa membuat report baru | Tidak tersedia. Satu-satunya POST report adalah create; PUT/PATCH report yang dapat dipakai pemilik tidak ditemukan. |
| Menandai/mengenali SOS secara kuat | Tidak ada kolom atau field sumber khusus seperti `is_sos`/`source`. Judul berawalan “SOS” bisa menjadi konvensi tampilan sementara, tetapi mudah berubah dan tidak cukup andal sebagai identitas data/admin. |
| Memberi tahu admin tentang pelengkapan | Belum ada event notifikasi pelengkapan. Admin dapat membaca nilai setelah tersimpan dan membuka/memuat ulang daftar atau detail, tetapi tidak ada notifikasi perubahan khusus. |

## 5. Risiko keamanan dan validasi kepemilikan

- **Laporan:** `show()` memeriksa `report.user_id` terhadap pengguna terautentikasi dan mengembalikan 404 untuk laporan pengguna lain. `index()` membatasi query ke pemilik. Route create dibatasi role masyarakat dan pemilik diambil dari token.
- **Kebutuhan bantuan:** baca oleh masyarakat memeriksa kepemilikan report. Tulis yang tersedia dibatasi role admin; perubahan item memeriksa `aidNeed.report_id` cocok dengan `{report}`. Belum ada route tulis untuk pemilik.
- **Komentar:** route memerlukan auth. Masyarakat harus pemilik report untuk membaca/menambah, dan hanya penulis komentar untuk mengubah/menghapus; controller juga memastikan komentar berada pada report URL. Admin dapat mengelola.
- **Foto:** URL file publik tidak melakukan pemeriksaan kepemilikan maupun login. Semua response report/admin menyusun URL foto yang sama. Foto SOS tambahan berpotensi mengandung data sensitif; kebijakan akses dan retensi harus diputuskan sebelum menambahkan upload tersebut.
- **Kategori/korban:** create memvalidasi keberadaan kategori dan memeriksa kategori aktif. Nilai kondisi korban dibatasi ke daftar yang dikenal, dan total kondisi harus cocok dengan jumlah korban. Tidak ada validasi silang untuk konsep boolean “ada korban” karena field tersebut belum ada.
- **Pembaruan di masa depan:** endpoint baru wajib memeriksa pemilik report pada setiap request (atau memakai policy), mengizinkan field yang dibutuhkan saja, tidak menerima `user_id`, `status`, `priority`, `verified_by`, atau identitas admin dari klien, memeriksa ID kebutuhan/foto sebagai child dari report yang sama, dan mengunci aturan apakah report yang sudah diverifikasi/selesai boleh diubah.
- **Duplikasi SOS:** endpoint create tidak menunjukkan kunci idempotensi. Bila request SOS berhasil commit tetapi respons hilang, retry POST dapat membuat report kedua. Ini terpisah dari pelengkapan, tetapi relevan untuk keamanan alur SOS satu ketukan.

## 6. Rekomendasi perubahan minimal

1. Tambahkan operasi khusus pelengkapan SOS pada report yang sudah ada, misalnya `PATCH /reports/{report}/sos-details`, dengan autentikasi Sanctum, role masyarakat, pemeriksaan bahwa report milik pemohon, serta allowlist dan validasi field secara ketat. Jangan mengarahkan halaman pelengkapan ke `POST /reports`.
2. Dalam operasi yang sama atau endpoint anak terpisah yang sama-sama owner-scoped, dukung penambahan kebutuhan bantuan melalui relasi `aid_needs` dan foto baru melalui `report_photos`. Batasi tipe, ukuran, jumlah, serta pastikan proses file/database rollback atau cleanup aman.
3. Tetapkan representasi eksplisit untuk ada/tidaknya korban dan validasi konsistensi dengan `victim_count` serta rincian kondisi. Jangan menyimpulkan semantik nol/null tanpa kontrak yang disepakati.
4. Tambahkan penanda SOS yang stabil (misalnya `is_sos` atau `source`) agar API/dashboard admin tidak mengandalkan awalan judul. Sertakan penanda tersebut di response pemilik dan admin; pertimbangkan idempotency key unik untuk create SOS agar timeout/retry tidak membuat duplikat.
5. Kirim notifikasi admin setelah transaksi pelengkapan berhasil, dengan event khusus yang menunjuk report ID/nomor. Pastikan kegagalan notifikasi tidak mengubah laporan yang sudah tersimpan menjadi respons seolah-olah gagal/menyebabkan klien mengulang POST.
6. Putuskan apakah foto SOS boleh diakses publik. Jika tidak, jangan gunakan URL publik yang ada tanpa kontrol akses; sediakan aturan akses foto yang sesuai kebutuhan privasi.
7. Tambahkan test backend untuk update pemilik sendiri (berhasil), akses report orang lain (ditolak), field terlarang, validasi kategori aktif dan data korban, penambahan kebutuhan/foto, laporan non-SOS, transaksi, dan serialisasi/notifikasi admin.

## 7. File yang kemungkinan perlu diubah pada tahap implementasi

Daftar ini perkiraan minimal berdasar struktur saat ini; tidak ada file berikut yang diubah dalam audit.

- `backend/routes/api.php` — route owner-only untuk detail SOS dan/atau upload anak laporan.
- `backend/app/Http/Controllers/ReportController.php` — validasi, pemeriksaan pemilik, transaksi pembaruan, respons detail; atau controller baru khusus pelengkapan SOS.
- `backend/app/Http/Controllers/AidNeedController.php` — bila operasi tambah kebutuhan pemilik dipisahkan dari update report.
- `backend/app/Models/Report.php` dan `backend/app/Models/ReportPhoto.php` — hanya bila penanda SOS/relasi/fillable/cast perlu diperluas.
- Migration baru di `backend/database/migrations/` — hanya bila menambah penanda SOS, idempotency key, atau field eksplisit korban.
- `backend/app/Services/AdminNotificationService.php` dan/atau `backend/app/Notifications/AdminSystemNotification.php` — kemungkinan tidak perlu perubahan struktural; service dan notification saat ini sudah menerima tipe event, judul, isi, ID, dan nomor report.
- Test backend terkait controller/API, misalnya `backend/tests/Feature/ReportTest.php` (periksa nama/struktur test yang tersedia sebelum implementasi).
- Bila admin perlu menampilkan label SOS secara visual, konsumen dashboard admin juga perlu disesuaikan; itu berada di luar audit backend ini.

## File yang diperiksa

- `backend/routes/api.php`
- `backend/app/Http/Controllers/ReportController.php`
- `backend/app/Http/Controllers/ReportCommentController.php`
- `backend/app/Http/Controllers/AidNeedController.php`
- `backend/app/Models/Report.php`, `ReportPhoto.php`, `ReportComment.php`, `AidNeed.php`
- Migration reports, photos, statuses, needs, comments, victim conditions, vulnerable groups, additional notes, victim fields, dan priority.

Pemeriksaan bersifat read-only pada source code dan migration. Tidak ada endpoint baru, perubahan file backend, akses `.env`, atau operasi database yang dijalankan.
