# Audit Database Aktif TES dan TEA

**Tanggal pemeriksaan:** 4 Desember 2026  
**Metode:** pemeriksaan read-only melalui perintah Laravel `db:show`, `db:table`, dan `migrate:status`, serta peninjauan migration/model/controller/routes dan dokumentasi terkait. Tidak dilakukan query perubahan data atau schema.

## 1. Kondisi lingkungan Laragon

Proses Laragon dan proses `mysqld` terdeteksi berjalan. Perintah Laravel berhasil membuka koneksi database; karena itu MySQL yang dikonfigurasi untuk aplikasi dapat dijangkau saat pemeriksaan. Tidak ada konfigurasi Laragon atau MySQL yang diubah.

## 2. Hasil koneksi database

Laravel melaporkan platform **MySQL 8.4.3**, dengan satu koneksi terbuka. Database yang benar-benar terhubung bernama **`lapor_bencana`**, sesuai nama yang diharapkan. Informasi kredensial koneksi tidak dicantumkan di dokumen ini.

## 3. Nama database aktif

**`lapor_bencana`**.

## 4. Hasil pemeriksaan tabel `evacuation_points`

Tabel tersedia, memakai InnoDB dan collation `utf8mb4_unicode_ci`. Hasil `db:show --counts` menunjukkan **0 baris**.

| Pemeriksaan | Hasil |
| --- | ---: |
| Total data | 0 |
| Aktif | 0 |
| Nonaktif | 0 |
| Koordinat dalam rentang valid | 0 |
| Baris dengan koordinat NULL | 0 |
| Grup duplikat nama + koordinat yang terdeteksi | 0 |

Karena tabel kosong, nilai aktif/nonaktif, validitas koordinat, dan duplikasi tidak menunjukkan kualitas calon data—hanya berarti belum ada record untuk diperiksa. Tidak ditemukan data lama pada tabel aktif ini yang perlu dipertahankan di database yang diperiksa.

### Struktur aktual

| Kolom | Tipe aktual | Nullable/default yang dilaporkan |
| --- | --- | --- |
| `id` | bigint unsigned | primary key, auto increment |
| `name` | varchar(255) | NOT NULL |
| `description` | text | NULL |
| `address` | text | NOT NULL |
| `latitude` | decimal(10,7) | NOT NULL |
| `longitude` | decimal(10,7) | NOT NULL |
| `capacity` | int unsigned | NULL |
| `current_occupancy` | int unsigned | NOT NULL, default 0 |
| `contact_person` | varchar(255) | NULL |
| `contact_phone` | varchar(30) | NULL |
| `is_active` | tinyint(1) | NOT NULL, default 1 |
| `created_at` | timestamp | NULL |
| `updated_at` | timestamp | NULL |

Index aktual: primary key `id`; index `evacuation_points_is_active_index`; index gabungan `evacuation_points_latitude_longitude_index`. Tidak ada foreign key pada tabel tersebut. Pencarian kode migration dan aplikasi juga tidak menemukan kolom relasi `evacuation_point_id` atau hubungan Eloquent yang mengacu ke titik evakuasi. Controller tetap menggunakan tabel ini sebagai sumber endpoint titik publik dan admin.

## 5. Perbandingan migration dan schema aktif

Migration `backend/database/migrations/2026_11_01_100006_create_evacuation_points_table.php` berstatus **Ran**. Kolom, tipe, nullable/default, primary key, dan index yang diperiksa pada MySQL aktif sesuai dengan definisi migration. Tidak ditemukan foreign key pada tabel, dan migration juga tidak mendefinisikannya.

`php artisan migrate:status --no-interaction` menunjukkan seluruh migration yang terdaftar berstatus **Ran**; tidak ada migration Pending. Pemeriksaan ini tidak menjalankan migration.

Dibandingkan dengan `docs/rancangan_database_tes_tea.md`, kondisi aktif mengonfirmasi masalah rancangan yang dicatat: belum ada pembedaan TES/TEA, kode/sektor/zona, status verifikasi, status operasional, sumber/catatan verifikasi, atau pemisahan kapasitas rekomendasi dan aktual. Koordinat wajib, `current_occupancy` default 0, dan `is_active` default true masih berisiko menyamarkan data yang belum diketahui jika kandidat dimasukkan langsung.

## 6. Data lama yang ditemukan

Tabel aktif kosong, sehingga tidak ada record operasional lama di database ini dan tidak ada relasi tabel yang ditemukan yang bergantung pada `evacuation_points`. Endpoint API tetap tersedia:

- Publik: `GET /api/evacuation-points` dan `GET /api/evacuation-points/{evacuationPoint}`; hanya titik aktif ditampilkan, detail nonaktif disembunyikan dari publik.
- Admin: endpoint daftar, detail, tambah, edit, dan ubah status berada di bawah autentikasi Sanctum dan role `admin_petugas`.

Respons publik memakai `evacuation_points` dalam paginator Laravel. Parser Flutter masyarakat mengambil halaman melalui `next_page_url` dan menolak record yang tidak aktif atau koordinatnya tidak valid. Maka kandidat yang belum diverifikasi tidak boleh diimpor ke tabel operasional atau diaktifkan otomatis.

## 7. Validasi rancangan TES dan TEA

Rekomendasi tabel referensi kandidat terpisah tetap sesuai, dan semakin didukung oleh schema aktif serta tabel kosong:

- Simpan entri dokumen sebagai referensi/perencanaan, dengan tipe TES/TEA, kode sumber (boleh berulang), sektor/zona, nama persis sumber, klasifikasi sumber, halaman/sumber dokumen, dan catatan verifikasi.
- Biarkan koordinat NULL sampai titik lokasi spesifik diverifikasi. Terapkan aturan pasangan koordinat: keduanya NULL atau keduanya valid.
- Pisahkan kapasitas rekomendasi dari kapasitas aktual. Keduanya NULL bila belum diketahui.
- `current_occupancy` harus nullable pada desain data yang memungkinkan “belum diukur” berbeda dari “0 penghuni”.
- Kandidat baru berstatus verifikasi belum selesai dan operasional belum diketahui; kandidat bukan titik publik aktif.
- Pertahankan dua entri TES bernomor 154 sampai instansi mengonfirmasi; kode sumber tunggal tidak dapat menjadi unique key.
- Simpan jejak sumber, verifikator, waktu verifikasi, dan waktu pengukuran okupansi bila tersedia.

Semua ini rancangan, bukan perubahan schema yang dilakukan pada tahap audit.

## 8. Risiko integrasi

1. **Default aktif lama:** migration menetapkan `is_active=true`. Pembuatan kandidat di tabel operasional berisiko membuatnya langsung terlihat publik.
2. **Koordinat wajib:** model data lama tidak dapat mewakili lokasi yang koordinatnya belum diketahui tanpa perubahan schema/API.
3. **Okupansi semu:** default `current_occupancy=0` dapat dibaca sebagai hasil ukur kosong padahal belum ada pengukuran.
4. **Arti kapasitas kabur:** `capacity` tidak menyatakan apakah angka tersebut rekomendasi atau kapasitas aktual.
5. **Kontrak Flutter:** model Flutter mengharuskan koordinat, sementara kapasitas/okupansi dapat nullable; perubahan response atau arti field perlu koordinasi.
6. **Jumlah kandidat:** 195 entri referensi tidak seharusnya otomatis sama dengan 195 marker operasional.
7. **Pagination Flutter:** repository publik membatasi pengambilan hingga 10 halaman dengan maksimum 100 item per halaman; bila jumlah titik operasional nanti melebihi 1.000, sebagian tidak termuat.
8. Tidak ditemukan foreign key dari tabel lain ke `evacuation_points` dalam migration yang diperiksa. Database aktif juga melaporkan daftar foreign key tabel kosong.

## 9. Rekomendasi implementasi berikutnya

Urutan yang aman:

1. Sepakati kamus jenis, status verifikasi, kesiapan, dan status operasi dengan BPBD/pemilik data.
2. Validasi 183 TES dan 12 TEA, termasuk kode 154 yang berulang dan zona TES yang belum terbaca.
3. Buat migration additive untuk tabel referensi kandidat saja; jangan mengubah atau menghapus tabel operasional.
4. Masukkan data sumber ke tabel referensi dengan koordinat, kapasitas aktual, okupansi, dan status operasi tetap NULL/belum diketahui saat belum ada bukti.
5. Buat alur admin untuk melengkapi bukti dan memverifikasi kandidat; hanya lokasi yang memenuhi syarat dipromosikan secara eksplisit ke `evacuation_points`.
6. Sebelum mengubah schema/tata kelola tabel operasional, tinjau jumlah record kembali pada lingkungan target dan rencanakan kompatibilitas API.
7. Uji endpoint publik serta Peta Siaga setelah integrasi; pastikan hanya titik aktif dengan koordinat sah yang menjadi marker.

## 10. Kesimpulan

**Koneksi database aktif berhasil; database yang terhubung adalah `lapor_bencana`.** Tabel `evacuation_points` tersedia, kosong, dan schema/index-nya sesuai dengan migration yang telah dijalankan. Tidak ada data lama pada tabel ini di database yang diperiksa. Rancangan referensi TES/TEA terpisah layak dilanjutkan secara additive dan tidak perlu mengubah atau mengimpor kandidat ke tabel operasional sebelum verifikasi.

Pemeriksaan ini tidak mengubah database, migration, backend/API, CORS, `.env`, konfigurasi Laragon, atau Flutter.
