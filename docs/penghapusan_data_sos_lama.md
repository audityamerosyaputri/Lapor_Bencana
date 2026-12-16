# Audit dan Penghapusan Laporan SOS Lama

**Tanggal pemeriksaan:** 5 Desember 2026  
**Status:** laporan ID 11 telah dihapus setelah konfirmasi pengguna; verifikasi pascapenghapusan selesai.

## Hasil pemeriksaan

Database lokal `lapor_bencana` berisi 8 laporan. Query read-only terhadap `reports.is_sos = 1` menghasilkan **0 baris**. Kolom tersebut sudah tersedia, tetapi dua laporan lama memiliki judul dan deskripsi signature SOS yang digunakan alur lama serta kategori/relasi yang menunjukkan keduanya mungkin laporan percobaan SOS. Keduanya bernilai `is_sos = 0`, sesuai default kolom baru; karena itu penanda saja tidak cukup untuk memilih target.

Petunjuk “kategori Bencana Lainnya dengan gambar error” belum cocok secara unik dengan data tersimpan:

| ID | Nomor laporan | Dibuat | Pemilik | Kategori | Koordinat | Foto tersimpan | Status/keterangan |
|---:|---|---|---|---|---|---:|---|
| 11 | `LBR-20261204210517-BB3CZT` | 2026-12-04 21:05:17 | ID 1, Aya Puspita | Bencana Lainnya (ID 8) | -0.8821643, 100.3588337 | 0 | Status menunggu; prioritas sedang; `is_sos=0`. Cocok dengan kategori yang disebut, tetapi tidak memiliki foto di `report_photos`. |
| 12 | `LBR-20261205080204-KU1TJH` | 2026-12-05 08:02:04 | ID 1, Aya Puspita | Tanah Longsor (ID 3) | -0.8818536, 100.3614344 | 1 | Status menunggu; prioritas sedang; `is_sos=0`. Memiliki foto `images (6).jpg`; file `storage/app/public/report-photos/jb4IEN8ChAs1adJSBNNLYNhrqlLoNrTMNpSuMySV.jpg` saat ini ada di disk. Kategorinya berbeda dari petunjuk. |

Kedua baris memiliki judul `SOS - Butuh bantuan segera` dan deskripsi awal SOS yang sama. Jadi keduanya kandidat legacy, bukan laporan yang dapat dibedakan dengan aman dari penanda `is_sos`.

## Data terkait

| Relasi | Laporan 11 | Laporan 12 |
|---|---:|---:|
| `report_photos` | 0 | 1 |
| `report_statuses` | 1 | 1 |
| `report_comments` | 0 | 0 |
| `report_victim_conditions` | 0 | 0 |
| `report_vulnerable_groups` | 0 | 0 |
| `aid_needs` | 0 | 1 |
| Notifikasi yang merujuk ke `report_id` | 1 | 2 |
| Audit log dengan auditable report | 0 | 0 |

Foreign key relasi foto, status, komentar, rincian korban, kelompok rentan, dan kebutuhan bantuan memakai cascade saat parent report dihapus. Notifikasi Laravel menyimpan `report_id` di JSON tanpa foreign key; ada 1 notifikasi terkait ID 11 dan 2 terkait ID 12. Audit log menggunakan referensi polymorphic tanpa cascade. File foto ID 12 ada di disk; belum dihapus dan harus diperiksa lagi terhadap referensi lain jika laporan itu kelak dipilih.

## Penghapusan terkonfirmasi

Pengguna mengonfirmasi penghapusan tepat **ID 11**, nomor `LBR-20261204210517-BB3CZT`. Tepat sebelum penghapusan, ID dan nomor laporan dicocokkan ulang di dalam transaksi database dengan penguncian baris; nomor laporan juga dipastikan unik. Penghapusan dibatasi pada pasangan ID dan nomor tersebut.

Relasi yang terhapus:

| Data terkait ID 11 | Sebelum | Hasil |
|---|---:|---|
| `report_statuses` | 1 | Terhapus melalui foreign key cascade |
| `report_photos` | 0 | Tidak ada data foto |
| `report_comments` | 0 | Tidak ada |
| `report_victim_conditions` | 0 | Tidak ada |
| `report_vulnerable_groups` | 0 | Tidak ada |
| `aid_needs` | 0 | Tidak ada |
| Notifikasi yang merujuk `report_id` 11 | 1 | Dihapus secara spesifik |
| Audit log terkait laporan | 0 | Tidak ada |
| File foto | 0 | Tidak ada file terkait yang perlu dihapus |

Tidak ada file foto yang dihapus. Relasi foto ID 12 dan file fotonya tidak disentuh.

## Verifikasi pascapenghapusan

| Pemeriksaan | Hasil |
|---|---|
| ID 11 sudah tidak ada di database | Ya |
| Nomor `LBR-20261204210517-BB3CZT` sudah tidak ada | Ya |
| ID 12 masih ada | Ya |
| Laporan selain ID 11 tidak berubah pada pemeriksaan sebelum/sesudah | Ya |
| Jumlah laporan | 8 sebelum, 7 sesudah |
| GET `http://127.0.0.1:8000/api/public-reports` | HTTP 200, JSON sukses, 7 laporan dikembalikan |
| ID 11 muncul di respons API publik | Tidak; ID yang dikembalikan: 12, 10, 9, 8, 7, 6, 5 |

Penghapusan database dilakukan dalam transaksi. Foreign key cascade menangani relasi laporan yang memiliki cascade; notifikasi yang menyimpan `report_id` dalam JSON dihapus dengan pencocokan spesifik. Verifikasi API dilakukan setelah transaksi selesai.
