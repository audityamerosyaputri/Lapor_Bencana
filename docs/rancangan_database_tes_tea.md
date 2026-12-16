# Rancangan Database TES dan TEA

## 1. Kondisi database saat ini

Pemeriksaan ini membaca migration dan kode backend, bukan schema MySQL yang sedang aktif. Karena itu, kesimpulan struktur di bawah adalah struktur yang didefinisikan oleh migration proyek; status migration pada database aktif tidak diverifikasi.

Migration `backend/database/migrations/2026_11_01_100006_create_evacuation_points_table.php` mendefinisikan tabel `evacuation_points` dengan:

| Kolom | Tipe/aturan pada migration | Catatan |
| --- | --- | --- |
| `id` | Primary key | ID titik operasional |
| `name` | string, wajib | Nama titik |
| `description` | text, nullable | Deskripsi |
| `address` | text, wajib | Alamat |
| `latitude`, `longitude` | decimal(10,7), wajib | Koordinat tidak dapat NULL pada schema saat ini |
| `capacity` | unsigned integer, nullable | Satu kapasitas tanpa penanda rekomendasi/aktual |
| `current_occupancy` | unsigned integer, default 0, non-null | Nilai 0 tidak membedakan belum diukur dengan benar-benar kosong |
| `contact_person`, `contact_phone` | nullable | Kontak |
| `is_active` | boolean, default true, indexed | Baris baru dapat aktif secara default |
| timestamps | nullable sesuai konvensi Laravel | Waktu pembuatan/perubahan |

Migration juga memberi index pada `latitude` dan `longitude`. Model `EvacuationPoint` mengisi atribut tabel tersebut secara mass-assignment dan meng-cast koordinat serta `is_active`; belum ada field/model khusus TES/TEA, sektor, zona, verifikasi, sumber, atau pemisahan kapasitas rekomendasi dan aktual.

Controller mengirim data titik melalui serialisasi langsung, bukan Resource khusus yang ditemukan. Route publik `GET /api/evacuation-points` dan `GET /api/evacuation-points/{evacuationPoint}` tidak berada di grup autentikasi. Route admin berada di `auth:sanctum` dan `role:admin_petugas`. Endpoint publik hanya menyertakan titik aktif; endpoint admin memiliki CRUD yang tersedia pada route saat ini. Detail publik titik nonaktif menghasilkan 404.

Dokumentasi `docs/audit_kesiapan_data_evakuasi.md` dan daftar sumber di `docs/daftar_calon_titik_evakuasi.md` menyebut 183 entri TES dan 12 TEA (195 kandidat). Itu adalah daftar calon, bukan inventaris titik operasional yang terverifikasi. Seluruh kandidat masih memerlukan pemeriksaan koordinat, status terkini, dan kapasitas aktual. Hasil verifikasi koordinat TEA ada di `docs/verifikasi_koordinat_tea.md`; status manual di dokumen itu tidak sama dengan verifikasi operasional.

## 2. Kebutuhan data TES dan TEA

Skema perlu membedakan dua lapisan informasi:

1. **Referensi/perencanaan:** identitas lokasi dalam dokumen, TES atau TEA, kode sumber, sektor/zona, klasifikasi sumber (eksisting/usulan bangunan/rekomendasi lahan), kapasitas rekomendasi, halaman/tanggal/sumber, dan catatan verifikasi.
2. **Operasional:** alamat yang sudah dikonfirmasi, koordinat terverifikasi, status kesiapan/operasional, kapasitas aktual, okupansi yang benar-benar diukur, kontak, serta apakah lokasi boleh ditampilkan kepada publik.

Ringkasan data sumber yang diperiksa:

- TES: 183 entri. Per sektor: A 24, B 9, C 6, D 20, E 31, F 5, G 52, H 14, I 22.
- TEA: 12 kode (A1, A2, B1, B2, C1, D1, D2, E1, F1, G1, H1, I1), tersebar satu atau dua per sektor.
- Label sumber TES: 14 “Eksisting”, 142 “Bangunan yang diusulkan”, 27 “Lahan yang direkomendasikan”. Label tersebut adalah klasifikasi dalam dokumen perencanaan, bukan bukti status saat ini.
- Kode TES 154 memiliki dua nama berbeda, “SMP PERTIWI” dan “SWALAYAN SJS”. Keduanya harus tetap menjadi entri terpisah sampai instansi mengonfirmasi identitas/kodenya.
- Sebanyak 106 zona TES ditandai belum terbaca pada hasil ekstraksi.
- Kapasitas rekomendasi TEA yang tercantum berjumlah 437.861. Angka ini adalah rekomendasi dokumen, bukan kapasitas aktual.
- Dokumen tidak menyediakan koordinat terverifikasi untuk seluruh kandidat. Kapasitas aktual, okupansi terkini, dan status operasi saat ini juga belum diketahui. Kapasitas TES per lokasi tidak boleh diturunkan dari rekomendasi tingkat zona tanpa sumber yang menyatakan alokasinya.

## 3. Perbandingan pendekatan

| Aspek | A. Memperluas `evacuation_points` | B. Tabel referensi terpisah dan titik operasional |
| --- | --- | --- |
| Bentuk | Menambah kolom tipe, kode/sektor/zona, status verifikasi, kapasitas rekomendasi/aktual, sumber, dan status operasi pada tabel yang sama | Menyimpan kandidat dokumen di tabel referensi; `evacuation_points` tetap menjadi daftar lokasi operasional yang layak dipublikasikan |
| Kelebihan | Satu record dan satu tempat pengelolaan; lebih sedikit relasi dan UI admin dapat lebih sederhana | Kandidat yang belum pasti tidak tercampur dengan titik aktif; kontrak publik lama dapat dipertahankan; riwayat sumber dan verifikasi lebih jelas; satu referensi dapat melahirkan nol atau beberapa titik operasional bila hasil pemeriksaan menunjukkan lokasi berbeda |
| Kekurangan | Banyak kolom NULL dan status campuran; endpoint publik harus diberi aturan ketat agar kandidat tidak bocor; record lama perlu interpretasi dan pemetaan | Perlu alur verifikasi/promosi dan relasi tambahan; data identitas muncul di dua lapisan; butuh kebijakan sinkronisasi yang eksplisit |
| Risiko migrasi | Risiko tinggi bila kolom koordinat wajib diubah, kapasitas/okupansi ditafsir ulang, atau default aktif diterapkan pada kandidat; risiko salah klasifikasi data lama | Risiko lebih terkendali jika tabel baru bersifat additive dan endpoint lama tetap membaca tabel operasional; tetap perlu audit record lama sebelum mengaitkan referensi |
| Dampak API | Kemungkinan perubahan validator, serializer, filter publik/admin, dan kontrak Flutter; perlu memastikan endpoint publik hanya mengirim lokasi terverifikasi | Endpoint publik dan model Flutter dapat tetap memakai `evacuation_points`; endpoint admin verifikasi/import baru mungkin dibutuhkan kemudian, tetapi tidak dirancang atau dibuat pada tahap ini |
| Dampak Flutter | Model dan UI berpotensi perlu memahami status/type serta nullable coordinate/capacity; daftar kandidat tidak boleh langsung dipetakan | Flutter Peta Siaga tetap menampilkan titik operasional yang sudah ada; UI verifikasi kandidat dapat dibuat terpisah pada tahap berikutnya |

## 4. Rancangan tabel dan kolom

### 4.1 Tabel referensi yang disarankan: `evacuation_site_references`

Satu baris mewakili satu entri sumber/kandidat. Jangan menetapkan unique constraint pada `source_code) saja karena kode 154 memiliki dua nama berbeda. Gunakan ID internal sebagai primary key; kode sumber disimpan sebagai teks dan dapat berulang. Jika kelak dibutuhkan deduplikasi, gunakan identitas komposit yang ditinjau manusia, bukan kode tunggal.

| Kolom rancangan | Tipe konseptual | Nullable/default | Tujuan |
| --- | --- | --- | --- |
| `id` | bigint PK | wajib | Identitas internal |
| `location_type` | string terbatas: `tes`/`tea` | wajib | Jenis lokasi |
| `source_code` | string | nullable | Nomor/kode pada dokumen; tidak unik sendirian |
| `sector_code` | string pendek | nullable | Sektor A–I |
| `zone_code` | string | nullable | Zona; NULL bila tidak tersedia/terbaca |
| `source_name` | string | nullable | Nama persis seperti sumber |
| `official_name` | string | nullable | Nama resmi setelah konfirmasi |
| `source_address` | text | nullable | Wilayah/alamat sebagaimana sumber |
| `verified_address` | text | nullable | Alamat lengkap hasil verifikasi |
| `latitude`, `longitude` | decimal(10,7) | nullable | Koordinat terverifikasi; jangan isi perkiraan |
| `coordinate_verification_status` | string terbatas | default `unverified` | Misalnya `unverified`, `manual_review`, `verified` |
| `data_verification_status` | string terbatas | default `unverified` | Verifikasi identitas/alamat/sumber secara keseluruhan |
| `source_classification` | string terbatas | nullable | Label perencanaan: eksisting/usulan bangunan/rekomendasi lahan |
| `operational_status` | string terbatas | default `unknown` | `operational`, `not_operational`, `repurposed`, `unknown` |
| `readiness_status` | string terbatas | nullable | Hasil penilaian kesiapan; definisi nilai perlu disepakati |
| `recommended_capacity` | unsigned integer | nullable | Rekomendasi dari dokumen; bukan kapasitas aktual |
| `actual_capacity` | unsigned integer | nullable | Kapasitas aktual yang diverifikasi |
| `current_occupancy` | unsigned integer | nullable | Okupansi hasil pengukuran; NULL berarti belum diketahui |
| `occupancy_measured_at` | timestamp | nullable | Waktu pengukuran okupansi |
| `area_hectares` | decimal | nullable | Luas jika dikonfirmasi |
| `boundary_geojson` | JSON/text spasial | nullable | Batas area jika tersedia dan tervalidasi |
| `source_title` | string | nullable | Judul dokumen sumber |
| `source_url` | text | nullable | URL/sumber digital bila tersedia |
| `source_page` | string | nullable | Halaman; dapat berupa rentang atau catatan |
| `source_version_date` | date | nullable | Tanggal versi dokumen |
| `verification_notes` | text | nullable | Bukti, ketidakpastian, dan catatan |
| `verified_by` | FK users | nullable | Petugas yang melakukan verifikasi |
| `verified_at` | timestamp | nullable | Waktu verifikasi |
| timestamps | timestamp | standar | Audit perubahan |

Untuk status, gunakan validasi aplikasi dan/atau constraint sesuai versi MySQL yang benar-benar digunakan. Jangan mengasumsikan dukungan native enum atau constraint tanpa memeriksa versi server.

### 4.2 Tabel operasional `evacuation_points`

Pertahankan kontrak dasar yang saat ini dipakai API publik. Jika lokasi operasional perlu dilacak ke kandidat sumber, tambahkan kolom nullable `site_reference_id` sebagai foreign key ke tabel referensi. Field operasional yang memerlukan pengukuran (koordinat, kapasitas, okupansi) perlu mengizinkan NULL bila memang belum diverifikasi. Perubahan nullable tersebut memerlukan penyesuaian validasi, serializer, dan parser Flutter secara terkoordinasi; jangan dilakukan sebagai bagian rancangan ini.

Jangan memakai satu kolom `capacity` untuk dua arti. Pilih nama eksplisit `recommended_capacity` dan `actual_capacity` pada lapisan yang sesuai. Jika mempertahankan `capacity` demi kompatibilitas API, definisikan dengan tegas bahwa API lama mengembalikan kapasitas aktual yang telah diverifikasi; jangan memetakan kapasitas rekomendasi ke field tersebut.

## 5. Relasi antar tabel

- `evacuation_site_references` memiliki nol atau lebih `evacuation_points`; setiap titik operasional dapat memiliki nol atau satu referensi sumber melalui `site_reference_id) nullable.
- Penghapusan referensi sebaiknya dibatasi atau memakai `ON DELETE SET NULL`, bukan cascade yang menghapus titik operasional.
- `verified_by` mengacu ke `users.id) nullable; penghapusan akun tidak seharusnya menghapus rekam referensi.
- Jangan mengunci identitas hanya pada `source_code`; entri TES 154 perlu tetap dapat disimpan terpisah.
- Jangan membuat foreign key ke sektor/zona sebelum daftar kode bakunya disepakati. Untuk tahap awal, simpan kode sebagai string sumber agar data yang belum jelas tidak hilang.

## 6. Aturan default dan validasi

1. Kandidat baru: status verifikasi `unverified`, status operasi `unknown`; tidak otomatis aktif.
2. Koordinat: NULL sampai bukti lokasi spesifik diperiksa. Validasi pasangan koordinat: keduanya NULL atau keduanya tersedia; latitude −90..90 dan longitude −180..180.
3. Publikasi: hanya titik operasional yang identitas, koordinat, dan status operasinya telah diverifikasi serta secara eksplisit aktif yang boleh tampil di peta publik.
4. Kapasitas: `recommended_capacity` dan `actual_capacity` terpisah; keduanya NULL jika tidak diketahui.
5. Okupansi: NULL berarti belum diukur. Nilai 0 hanya boleh dicatat setelah pengukuran menyatakan kosong.
6. Kapasitas aktual dan okupansi tidak boleh diisi dari angka rekomendasi dokumen.
7. `source_classification` menjelaskan pernyataan dokumen, bukan status terkini.
8. Zona yang belum terbaca disimpan NULL dengan catatan sumber, bukan ditebak.
9. Pertahankan dua entri nomor 154; tandai untuk konfirmasi, tanpa deduplikasi otomatis.
10. Perubahan status/koordinat/kapasitas sebaiknya menyimpan aktor, waktu, dan sumber bukti agar dapat ditelusuri.

## 7. Dampak terhadap backend/API

- Jangan mengubah endpoint publik yang ada pada tahap rancangan. Jadikan `evacuation_points` sebagai sumber daftar operasional publik.
- Pertahankan filter publik aktif dan pastikan publikasi mensyaratkan koordinat valid serta status verifikasi yang sesuai.
- Endpoint admin CRUD saat ini memakai validasi koordinat wajib dan memiliki default aktif pada schema; ini tidak cocok untuk memasukkan kandidat yang koordinatnya belum diketahui. Kandidat sebaiknya dikelola pada tabel dan alur verifikasi terpisah.
- Tahap implementasi kelak perlu menentukan endpoint/aksi admin untuk meninjau kandidat, mengisi bukti, memverifikasi, dan mempromosikan lokasi. Endpoint baru tidak termasuk rancangan ini.
- Serializer harus menyatakan kapasitas operasional secara konsisten. Jangan mengirim angka rekomendasi seolah-olah kapasitas aktual.
- Periksa kembali transaksi, audit perubahan, role admin, dan validasi pada saat implementasi; tidak ada perubahan backend yang dilakukan di sini.

## 8. Dampak terhadap frontend

- Flutter Peta Siaga saat ini memakai `GET /api/evacuation-points`, mengambil halaman melalui `next_page_url`, dan menampilkan titik yang aktif serta koordinatnya valid. Model publik mengharuskan koordinat tersedia; kapasitas/okupansi nullable.
- Pisahnya tabel referensi memungkinkan API peta mempertahankan kontrak dan parser Flutter yang ada: hanya titik yang sudah dipromosikan ke tabel operasional dikirim.
- UI admin verifikasi nantinya akan memerlukan model kandidat terpisah untuk TES/TEA, sektor/zona, status verifikasi, sumber, dan kapasitas rekomendasi.
- Jika API operasional mengubah koordinat atau arti `capacity/current_occupancy), parser dan tampilan peta harus diperbarui bersamaan. Jangan menampilkan kandidat dengan marker koordinat perkiraan.
- Implementasi repository publik memiliki batas maksimum 10 halaman × 100 item (hingga 1.000 titik); jika jumlah operasional dapat melampaui batas itu, pagination harus ditangani sebelum mengklaim seluruh titik termuat. Ini terpisah dari rancangan skema.

## 9. Strategi migrasi data lama

1. Ambil dan tinjau backup serta inventaris record lama sebelum menulis migration. Tahap ini tidak memeriksa database aktif dan tidak mengubah data.
2. Buat tabel referensi baru secara additive; jangan menimpa atau mengganti `evacuation_points`.
3. Masukkan 195 kandidat hanya ke lapisan referensi setelah sumber dan jumlahnya divalidasi. Jangan otomatis membuat titik operasional dari kandidat.
4. Jangan mengisi koordinat dengan titik kelurahan, centroid, atau perkiraan; biarkan NULL sampai verifikasi lokasi spesifik selesai.
5. Jangan menyalin kapasitas rekomendasi ke `capacity` operasional. Pertahankan kapasitas aktual dan okupansi sebagai NULL jika tidak diketahui.
6. Jangan mengubah record lama menjadi tidak aktif/terverifikasi secara massal tanpa inventaris dan persetujuan pemilik data. Periksa record yang sudah aktif karena default lama adalah true dan koordinat diwajibkan oleh schema.
7. Tambahkan relasi referensi ke record operasional hanya setelah pencocokan manual berdasar nama, alamat, bukti, dan persetujuan; jangan melakukan match otomatis berdasarkan nama yang mirip.
8. Jalankan migrasi normal dan validasi bertahap di lingkungan yang disetujui, bukan `migrate:fresh`; rencanakan rollback non-destruktif yang tidak menghapus data operasional.

## 10. Rekomendasi implementasi berikutnya

**Rekomendasi: pendekatan B, tabel referensi kandidat terpisah dari `evacuation_points` operasional.** Ini paling sesuai dengan kode saat ini karena API publik dan Flutter sudah memperlakukan `evacuation_points` sebagai titik aktif yang dapat dipetakan, sedangkan 195 baris sumber masih berupa kandidat dengan koordinat/status/kapasitas aktual yang belum dipastikan. Pemisahan mencegah data perencanaan otomatis menjadi marker operasional dan memungkinkan kontrak publik lama tetap stabil.

Urutan implementasi yang disarankan untuk tahap berikutnya:

1. Sepakati kamus status verifikasi, kesiapan, dan operasional bersama BPBD/pemilik data.
2. Validasi kembali 195 entri, termasuk duplikasi kode 154 dan zona TES yang belum terbaca.
3. Tinjau schema database aktif dan versi MySQL di lingkungan yang berwenang; pemeriksaan itu belum dilakukan dalam tahap ini.
4. Rancang migration additive untuk tabel referensi dan relasi nullable tanpa mengubah data operasional.
5. Bangun alur admin verifikasi/promosi dengan jejak sumber dan audit yang memadai.
6. Uji serializer publik dan Flutter supaya hanya titik aktif, terverifikasi, dan berkoordinat sah yang menjadi marker.

Tahap ini hanya menghasilkan rancangan dokumentasi. Tidak ada migration, seeder, database, API, konfigurasi, atau kode Flutter yang diubah.
