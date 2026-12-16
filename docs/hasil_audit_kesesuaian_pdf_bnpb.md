# Hasil Audit Kesesuaian Kandidat TES/TEA dengan PDF BNPB

**Tanggal audit:** 5 Desember 2026  
**Sumber utama:** `backend/referensi_evakuasi_padang.pdf`, tabel identifikasi pada PDF p.14–18 (lembar 1/5–5/5).  
**Sumber pembanding:** tabel aktual `evacuation_point_candidates`, `docs/daftar_calon_titik_evakuasi.md`, `docs/rekonsiliasi_jumlah_tes.md`, dan `docs/verifikasi_koordinat_tea.md`.

## 1. Ringkasan jumlah

Tabel database diperiksa secara read only. Jumlah yang ditemukan:

| Jenis | Database | PDF | Hasil |
|---|---:|---:|---|
| TES | 184 | 184 | Jumlah cocok |
| TEA | 12 | 12 | Jumlah cocok |
| **Total** | **196** | **196** | **Jumlah cocok** |

Semua baris database memiliki `source_document` `referensi_evakuasi_padang.pdf` dan nomor halaman sumber. Pemeriksaan mencakup kode, nama, jenis, sektor, zona, `source_status`, dokumen, dan halaman. Untuk TES, pembandingan rinci menggunakan halaman PDF 14–18 dan rekonsiliasi dokumenter yang dirujuk di atas. Untuk TEA, daftar 12 kode A1–I1 dan rincian nama/sektor/halaman dibandingkan dengan tabel sumber dan daftar dokumentasi.

PDF menyebut 184 pada total TES; ini jumlah baris fasilitas, bukan jumlah kode unik. PDF memiliki kode TES yang berulang.

## 2. Hasil pencocokan TES

Dari 184 baris TES yang tersimpan, **181 sesuai pada atribut yang dapat dicocokkan**, sedangkan **3 baris memiliki zona kosong yang tidak cocok dengan kelompok zona yang ditunjukkan PDF**. Kode, nama fasilitas, jenis TES, sektor, status sumber, dan halaman ketiga baris tersebut cocok.

| Kode | Nama DB | Sektor DB/PDF | Zona DB | Zona pada PDF | Status sumber dan halaman |
|---|---|---|---|---|---|
| 154 | SMP PERTIWI | E / E | kosong | 54 (kelompok Zona 54, PDF p.15) | Bangunan yang diusulkan; PDF p.15 |
| 165 | SDN 01 KOTO TANGAH | C / C | kosong | 93 (kelompok Zona 93, PDF p.14) | Bangunan yang diusulkan; PDF p.14 |
| 165 | SDN 20 Tunggul Hitam | D / D | kosong | 80 (kelompok Zona 80, PDF p.15) | Bangunan yang diusulkan; PDF p.15 |

Untuk TES lain, zona yang tidak dapat ditetapkan satu per satu dari tata letak tabel PDF disimpan kosong di database dan didokumentasikan sebagai belum terbaca; ini tidak dihitung sebagai perbedaan. Zona yang tercetak dan dapat dicocokkan pada entri lainnya cocok dengan dokumentasi sumber.

### Kode yang diminta diperiksa secara khusus

- **TES 70 — DPRD SUMATERA BARAT V:** DB memuat Sektor E, Zona 59, `source_status` kosong, PDF p.16. PDF menampilkan nama tersebut pada kelompok Zona 59 dan tidak mencantumkan keterangan dalam tanda kurung. **Sesuai PDF.** Baris ini tidak hilang dari database.
- **TES 154:** DB memuat dua baris bernama **SMP PERTIWI** (Sektor E, PDF p.15) dan **SWALAYAN SJS** (Sektor E, Zona 62, PDF p.16). Keduanya tampak terpisah pada PDF dengan kode sama. Baris SWALAYAN SJS cocok; zona SMP PERTIWI perlu dilengkapi menjadi kelompok Zona 54 seperti tercantum di PDF. Keabsahan nomor yang berulang sebagai identitas lokasi tetap belum dapat dipastikan hanya dari PDF.
- **TES 165:** DB memuat **SDN 01 KOTO TANGAH** (Sektor C, PDF p.14) dan **SDN 20 Tunggul Hitam** (Sektor D, PDF p.15). PDF menunjukkan keduanya sebagai fasilitas berbeda pada kelompok Zona 93 dan 80. Nama, sektor, kode, status, dan halaman cocok, tetapi zona DB kosong pada kedua baris. PDF memastikan ada dua baris sumber berbeda, namun tidak membuktikan bahwa kode 165 adalah identitas lokasi unik yang sah di sistem penomoran.

Tidak ditemukan kode/nama TES yang hilang dari cakupan 184 baris PDF atau baris tambahan yang tidak mempunyai pasangan sumber dalam daftar yang diaudit. Kode berulang 154 dan 165 bukan duplikasi baris identik: fasilitas dan/atau sektornya berbeda sebagaimana pada PDF.

## 3. Hasil pencocokan TEA

**12 dari 12** kandidat TEA cocok sebagai baris sumber untuk kode A1, A2, B1, B2, C1, D1, D2, E1, F1, G1, H1, dan I1. Nama serta sektor sesuai daftar pada PDF; halaman sumber tersimpan, termasuk rentang halaman ketika tabel/rute berlanjut ke halaman berikutnya.

Status sumber pada TEA disimpan sebagai klasifikasi yang dinormalisasi. Sebelas kandidat berketerangan rekomendasi disimpan sebagai `rekomendasi`. Kode **A2** tidak memiliki keterangan status eksplisit pada nama TEA di PDF, sehingga DB membiarkan `source_status` kosong; ini sesuai sumber dan tidak boleh dianggap status fisik terverifikasi.

PDF dan dokumentasi memberi konteks halaman p.14–18. `source_page` berisi nomor atau rentang halaman sumber untuk seluruh 12 baris. Tidak ditemukan TEA hilang, kode TEA ganda, atau kandidat TEA tambahan.

## 4. Daftar data tidak sesuai

Berikut perbedaan yang terkonfirmasi antara nilai database dan PDF:

| Jenis/kode | Nilai database | Nilai PDF BNPB | Dampak |
|---|---|---|---|
| TES 154 — SMP PERTIWI | Zona `NULL` | Sektor E, kelompok Zona 54, p.15 | Zona belum diisi |
| TES 165 — SDN 01 KOTO TANGAH | Zona `NULL` | Sektor C, kelompok Zona 93, p.14 | Zona belum diisi |
| TES 165 — SDN 20 Tunggul Hitam | Zona `NULL` | Sektor D, kelompok Zona 80, p.15 | Zona belum diisi |

Di luar tiga nilai zona tersebut, tidak ditemukan ketidaksesuaian atribut sumber yang dapat dipastikan pada baris yang diperiksa. Ejaan kapitalisasi beberapa nama berbeda dari cara PDF mencetaknya (misalnya huruf besar/kecil), tetapi teks nama substantif cocok dan perbedaan kapitalisasi tidak dicatat sebagai kesalahan nama.

## 5. Data belum dapat dipastikan

1. **Keunikan/validitas kode TES 154 dan 165:** PDF sendiri mencetak kode yang sama untuk fasilitas berbeda. Database mereproduksi dua baris sesuai sumber. Pemeriksaan ini tidak dapat menentukan apakah pengulangan kode merupakan kesalahan penomoran di sumber atau kode yang memang tidak unik.
2. **Status fisik/operasional lokasi:** label `Eksisting`, `Bangunan yang diusulkan`, `Lahan yang direkomendasikan`, atau ketiadaan label hanya menggambarkan keterangan PDF. Audit ini tidak memverifikasi kondisi terkini atau kesiapan lokasi.
3. **Identitas dan batas zona untuk baris lain yang tidak terhubung satu per satu secara jelas:** saat kaitan fasilitas-zona tidak terbaca dengan cukup pasti dari tata letak PDF, nilai database kosong. Nilai kosong tersebut dicatat sebagai belum diketahui, bukan diisi dengan dugaan.
4. **Nama/kode TES 70:** PDF menyebut `DPRD SUMATERA BARAT V` tanpa status dalam tanda kurung. Nama dan ketiadaan status di database sesuai teks sumber, tetapi arti akhiran “V” dan status faktual lokasi tidak diterangkan PDF.
5. **A2 TEA:** DB mengosongkan status sumber eksplisit. Teks PDF menyebut `A2 BUKIT ANAK AIA` tanpa keterangan status pada label TEA; kapasitas rekomendasi yang ada di konteks PDF tidak menjadikan status fisik lokasi terverifikasi.

## 6. Kesimpulan

**Belum seluruh atribut 196 kandidat sepenuhnya sesuai PDF.** Jumlah dan cakupan baris cocok: database berisi 184 TES dan 12 TEA, sama dengan 184 baris TES dan 12 baris TEA di PDF. Nama, kode, jenis, sektor, status/keterangan sumber, dan halaman cocok pada baris yang diperiksa, dengan catatan kode TES 154 dan 165 berulang di PDF itu sendiri.

Namun, **tiga nilai zona TES perlu diperbaiki secara dokumentatif** karena database mengosongkannya sementara PDF menunjukkan kelompok Zona 54, 93, dan 80 pada baris terkait. Laporan ini hanya mencatat temuan; tidak ada data yang diubah.

### Batas dan metode pemeriksaan

- Tabel kandidat diperiksa melalui query SELECT pada aplikasi yang terhubung ke database aktif; tidak ada operasi tulis.
- PDF diperiksa pada halaman tabel identifikasi p.14–18 menggunakan ekstraksi teks dengan tata letak halaman, lalu dirujuk bersama dokumentasi rekonsiliasi untuk kasus kode ganda dan pembacaan zona.
- Baris yang konteks zona atau identitas fisiknya tidak dapat dibuktikan dari sumber ditandai belum dapat dipastikan, bukan diasumsikan cocok.
- Tidak ada migration/seeder yang dijalankan. Tidak ada perubahan pada database, `.env`, API, Flutter, atau tabel `evacuation_points`.
