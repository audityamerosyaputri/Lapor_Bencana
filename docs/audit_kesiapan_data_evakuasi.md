# Audit Kesiapan Data Evakuasi TES dan TEA — Peta Siaga

**Tanggal pemeriksaan:** 4 Desember 2026

## 1. Pendahuluan

Audit read-only ini menilai kesiapan data calon Tempat Evakuasi Sementara (TES) dan Tempat Evakuasi Akhir (TEA) untuk integrasi Peta Siaga. Pemeriksaan menggunakan dokumen hasil ekstraksi/verifikasi, PDF BNPB, migration dan model Laravel, route/controller API, serta parser/repository/halaman peta masyarakat. Tidak ada file sumber, database, backend, API, `.env`, atau Flutter yang diubah. Skema database aktif tidak diperiksa dengan koneksi langsung; bagian database di bawah merujuk migration dan kode saat ini.

### Sumber yang diperiksa

- `docs/daftar_calon_titik_evakuasi.md` — daftar hasil ekstraksi dan hitungan TES/TEA.
- `docs/verifikasi_koordinat_tea.md` — hasil pemeriksaan koordinat TEA.
- `docs/permintaan_verifikasi_data_evakuasi_padang.md` — daftar permintaan konfirmasi yang akan diajukan.
- `backend/referensi_evakuasi_padang.pdf` — tabel identifikasi fasilitas evakuasi, khususnya PDF halaman 14–18.
- `backend/database/migrations/2026_11_01_100006_create_evacuation_points_table.php`.
- `backend/app/Models/EvacuationPoint.php`.
- `backend/app/Http/Controllers/EvacuationPointController.php`.
- `backend/routes/api.php`.
- `lib/map/evacuation_point.dart`, `lib/repositories/evacuation_points_repository.dart`, `lib/map/safety_map_logic.dart`, `lib/map/osm_map_view.dart`, `lib/map/disaster_map_page.dart`, `lib/main.dart`, dan `lib/api_config.dart`.

## 2. Ringkasan jumlah data

| Kelompok | Jumlah | Catatan |
|---|---:|---|
| TES | 183 entri | Jumlah tabel ekstraksi sama dengan jumlah sektor A–I pada ringkasan sumber. |
| TEA | 12 lokasi/kode | Kode A1, A2, B1, B2, C1, D1, D2, E1, F1, G1, H1, I1. |
| Total entri calon | 195 | Belum berarti 195 titik fisik unik/aktif; perlu rekonsiliasi dan verifikasi. |

| Sektor | TES | TEA |
|:---:|---:|---:|
| A | 24 | 2 |
| B | 9 | 2 |
| C | 6 | 1 |
| D | 20 | 2 |
| E | 31 | 1 |
| F | 5 | 1 |
| G | 52 | 1 |
| H | 14 | 1 |
| I | 22 | 1 |
| **Total** | **183** | **12** |

Distribusi penanda/status perencanaan TES pada ekstraksi: **14 Eksisting**, **142 Bangunan yang diusulkan**, dan **27 Lahan yang direkomendasikan**. Penanda itu hanya menyatakan klasifikasi dalam dokumen lama, bukan status sekarang. TES nomor **154** tercatat untuk dua nama berbeda, `SMP PERTIWI` dan `SWALAYAN SJS`; keduanya tetap sebagai entri terpisah.

## 3. Hasil audit data TEA

Semua 12 TEA mempunyai kode, nama rujukan, sektor, kapasitas rekomendasi, dan halaman sumber. Tidak ada koordinat yang dapat ditetapkan sebagai titik TEA terverifikasi. Kapasitas rekomendasi berjumlah 437.861 jiwa, namun bukan kapasitas aktual. Status seluruh lokasi sekarang belum diketahui.

| Kode | Nama menurut BNPB | Sektor | Wilayah menurut sumber | Status/peruntukan dokumen | Kapasitas rekomendasi (jiwa) | Koordinat | Alamat/titik fisik | Kapasitas aktual & status operasi | Kesiapan data | Sumber |
|---|---|:---:|---|---|---:|---|---|---|---|---|
| A1 | Lahan Kosong di kelurahan Batipuh Panjang | A | Kelurahan Batipuh Panjang | Lahan yang direkomendasikan | 22,919 | Belum terverifikasi | Belum diketahui / lokasi rekomendasi perlu dipetakan | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.14 |
| A2 | BUKIT ANAK AIA | A | Tidak dirinci terpisah | Status fisik tidak dicantumkan secara eksplisit | 21,857 | Belum terverifikasi | Belum diketahui / lokasi rekomendasi perlu dipetakan | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.14 |
| B1 | Lahan Kosong di kelurahan Koto Pulai | B | Kelurahan Koto Pulai | Lahan yang direkomendasikan | 21,233 | Belum terverifikasi | Belum diketahui / lokasi rekomendasi perlu dipetakan | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.14 |
| B2 | Lahan didaerah Sungai Bangek, Kelurahan Balai Gadang | B | Kelurahan Balai Gadang | Lahan yang direkomendasikan | 6,603 | Belum terverifikasi | Belum diketahui / lokasi rekomendasi perlu dipetakan | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.14–15 |
| C1 | Lahan Kosong di Kelurahan Koto Panjang Ikua Koto | C | Kelurahan Koto Panjang Ikua Koto | Lahan yang direkomendasikan | 12,614 | Belum terverifikasi | Belum diketahui / lokasi rekomendasi perlu dipetakan | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.14–15 |
| D1 | Areal Kantor Walikota, daerah By Pass | D | Daerah By Pass | Lokasi rekomendasi; status fisik tidak dirinci | 18,801 | Belum terverifikasi | Belum diketahui / lokasi rekomendasi perlu dipetakan | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.15 |
| D2 | Areal Kantor TVRI, daerah by pass | D | Daerah By Pass | Lokasi rekomendasi; status fisik tidak dirinci | 56,398 | Belum terverifikasi | Belum diketahui / lokasi rekomendasi perlu dipetakan | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.15 |
| E1 | Gunung Pangilun | E | Gunung Pangilun | Lokasi rekomendasi; status fisik tidak dirinci | 80,684 | Belum terverifikasi | Belum diketahui / lokasi rekomendasi perlu dipetakan | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.15–16 |
| F1 | Lahan kosong di Kelurahan Sungai Sapih | F | Kelurahan Sungai Sapih | Lahan yang direkomendasikan | 32,625 | Belum terverifikasi | Belum diketahui / lokasi rekomendasi perlu dipetakan | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.16 |
| G1 | Lahan kosong di Kelurahan Kubu Marapalam | G | Kelurahan Kubu Marapalam | Lahan yang direkomendasikan | 106,327 | Belum terverifikasi | Belum diketahui / lokasi rekomendasi perlu dipetakan | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.16–17 |
| H1 | Lahan kosong di kelurahan Teluk Kabung Utara | H | Kelurahan Teluk Kabung Utara | Lahan yang direkomendasikan | 16,411 | Belum terverifikasi | Belum diketahui / lokasi rekomendasi perlu dipetakan | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.17 |
| I1 | Lahan kosong di Kelurahan Banuaran nan XX | I | Kelurahan Banuaran nan XX | Lahan yang direkomendasikan | 41,389 | Belum terverifikasi | Belum diketahui / lokasi rekomendasi perlu dipetakan | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.17–18 |

Catatan: A2, D1, D2, dan E1 telah mendapat pemeriksaan manual tambahan, tetapi tetap memerlukan pemeriksaan lapangan/konfirmasi bidang. TEA D2 mempunyai kecocokan nama fasilitas TVRI pada alamat resmi, namun koordinat fasilitas tidak membuktikan titik TEA. Koordinat panorama Gunung Pangilun bukan titik TEA E1.

## 4. Hasil audit data TES

Tabel berikut mempertahankan seluruh 183 entri seperti hasil ekstraksi. Kode lokasi dan nama tidak dinormalisasi. Kapasitas rekomendasi per fasilitas tidak tersedia: sumber menempatkan angka rekomendasi pada tingkat zona, sehingga angka tersebut tidak dialokasikan ke lokasi TES individual. Kolom evaluasi merangkum kondisi yang berlaku pada tiap entri.

| No. ekstraksi | Nomor TES | Nama menurut BNPB | Sektor | Zona menurut ekstraksi | Status/peruntukan dalam dokumen | Kapasitas rekomendasi per lokasi | Koordinat/alamat terperinci | Kapasitas aktual/status operasi | Kesiapan data | Halaman |
|---:|---|---|:---:|---|---|---|---|---|---|---|
| 1 | 87 | PADANG EKPRES | A | Belum terbaca pada hasil ekstraksi | Bangunan yang diusulkan | Tidak dirinci per TES | Belum tersedia | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.14 |
| 2 | 88 | SAR KOTA PADANG | A | Belum terbaca pada hasil ekstraksi | Bangunan yang diusulkan | Tidak dirinci per TES | Belum tersedia | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.14 |
| 3 | 89 | SDN 28 PADANG SARAI | A | 133 | Bangunan yang diusulkan | Tidak dirinci per TES | Belum tersedia | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.14 |
| 4 | 90 | MESJID UKHWANUL MUHAJIRIN | A | 134 | Bangunan yang diusulkan | Tidak dirinci per TES | Belum tersedia | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.14 |
| 5 | 91 | RUSUNAWA LUBUK BUAYA | A | 127 | Bangunan yang diusulkan | Tidak dirinci per TES | Belum tersedia | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.14 |
| 6 | 92 | MUSHALLA | A | 128 | Bangunan yang diusulkan | Tidak dirinci per TES | Belum tersedia | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.14 |
| 7 | 93 | KANTOR CAMAT KOTO TANGAH | A | Belum terbaca pada hasil ekstraksi | Bangunan yang diusulkan | Tidak dirinci per TES | Belum tersedia | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.14 |
| 8 | 94 | PUSKESMAS Lubuk Buaya | A | 121 | Bangunan yang diusulkan | Tidak dirinci per TES | Belum tersedia | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.14 |
| 9 | 95 | MESJID JAMI AL AMIN | A | 111 | Bangunan yang diusulkan | Tidak dirinci per TES | Belum tersedia | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.14 |
| 10 | 96 | SMPN 34 Lubuk Buaya | A | Belum terbaca pada hasil ekstraksi | Bangunan yang diusulkan | Tidak dirinci per TES | Belum tersedia | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.14 |
| 11 | 97 | SDN 35 PADANG SARAI | A | 130 | Bangunan yang diusulkan | Tidak dirinci per TES | Belum tersedia | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.14 |
| 12 | 172 | SDN 38 Lubuk Buaya | A | Belum terbaca pada hasil ekstraksi | Bangunan yang diusulkan | Tidak dirinci per TES | Belum tersedia | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.14 |
| 13 | 173 | SDN 11 Lubuk Buaya | A | 119 | Bangunan yang diusulkan | Tidak dirinci per TES | Belum tersedia | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.14 |
| 14 | 174 | SDN 02 Lubuk Buaya | A | Belum terbaca pada hasil ekstraksi | Bangunan yang diusulkan | Tidak dirinci per TES | Belum tersedia | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.14 |
| 15 | 175 | SDN 27 Anak Air | A | 122 | Bangunan yang diusulkan | Tidak dirinci per TES | Belum tersedia | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.14 |
| 16 | 176 | SDLB | A | 123 | Bangunan yang diusulkan | Tidak dirinci per TES | Belum tersedia | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.14 |
| 17 | 177 | SMK 10 Padang | A | Belum terbaca pada hasil ekstraksi | Bangunan yang diusulkan | Tidak dirinci per TES | Belum tersedia | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.14 |
| 18 | 178 | SMPN 15 Padang | A | 126 | Bangunan yang diusulkan | Tidak dirinci per TES | Belum tersedia | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.14 |
| 19 | 179 | SMAN 7 Padang | A | 132 | Bangunan yang diusulkan | Tidak dirinci per TES | Belum tersedia | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.14 |
| 20 | 180 | UNP Kampus II | A | Belum terbaca pada hasil ekstraksi | Bangunan yang diusulkan | Tidak dirinci per TES | Belum tersedia | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.14 |
| 21 | 181 | SDN 15 Padang Sarai | A | 136 | Bangunan yang diusulkan | Tidak dirinci per TES | Belum tersedia | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.14 |
| 22 | 182 | SDN 56 Anak Air | A | 135 | Bangunan yang diusulkan | Tidak dirinci per TES | Belum tersedia | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.14 |
| 23 | 183 | SMPN 26 Padang | A | Belum terbaca pada hasil ekstraksi | Bangunan yang diusulkan | Tidak dirinci per TES | Belum tersedia | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.14 |
| 24 | 184 | SMAN 8 Padang | A | Belum terbaca pada hasil ekstraksi | Bangunan yang diusulkan | Tidak dirinci per TES | Belum tersedia | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.14 |
| 25 | 98 | PERTOKOAN | B | 108 | Bangunan yang diusulkan | Tidak dirinci per TES | Belum tersedia | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.14 |
| 26 | 99 | STIFI PERINTIS | B | 112 | Bangunan yang diusulkan | Tidak dirinci per TES | Belum tersedia | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.14 |
| 27 | 100 | RUMAH SAKIT TIARA ANGGREK | B | 105 | Bangunan yang diusulkan | Tidak dirinci per TES | Belum tersedia | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.14 |
| 28 | 101 | MESJID ALFISAHRIN | B | 99 | Bangunan yang diusulkan | Tidak dirinci per TES | Belum tersedia | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.14 |
| 29 | 102 | MESJID ALFURKON | B | 96 | Bangunan yang diusulkan | Tidak dirinci per TES | Belum tersedia | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.14 |
| 30 | 168 | SDN 49 Batang Kabung | B | 100 | Bangunan yang diusulkan | Tidak dirinci per TES | Belum tersedia | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.14 |
| 31 | 169 | SDN 48 Ganting | B | 103 | Bangunan yang diusulkan | Tidak dirinci per TES | Belum tersedia | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.14 |
| 32 | 170 | SDN 20 Ganting | B | Belum terbaca pada hasil ekstraksi | Bangunan yang diusulkan | Tidak dirinci per TES | Belum tersedia | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.14 |
| 33 | 171 | SDN 50 Kampung Jambak | B | 113 | Bangunan yang diusulkan | Tidak dirinci per TES | Belum tersedia | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.14 |
| 34 | 86 | MESJID MUHAJIRIN | C | Belum terbaca pada hasil ekstraksi | Eksisting | Tidak dirinci per TES | Belum tersedia | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.14 |
| 35 | 103 | MESJID RAYA IKUR KOTO | C | 98 | Bangunan yang diusulkan | Tidak dirinci per TES | Belum tersedia | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.15 |
| 36 | 104 | MESJID BAITURAHIM | C | 88 | Bangunan yang diusulkan | Tidak dirinci per TES | Belum tersedia | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.14 |
| 37 | 105 | ATIP | C | 93 | Bangunan yang diusulkan | Tidak dirinci per TES | Belum tersedia | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.14 |
| 38 | 165 | SDN 01 KOTO TANGAH | C | Belum terbaca pada hasil ekstraksi | Bangunan yang diusulkan | Tidak dirinci per TES | Belum tersedia | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.14 |
| 39 | 167 | SDN 18 Koto Tangah | C | 94 | Bangunan yang diusulkan | Tidak dirinci per TES | Belum tersedia | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.15 |
| 40 | 42 | DINAS PU PROP SUMATERA BARAT | D | Belum terbaca pada hasil ekstraksi | Bangunan yang diusulkan | Tidak dirinci per TES | Belum tersedia | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.15 |
| 41 | 43 | HOTEL IBIS | D | Belum terbaca pada hasil ekstraksi | Bangunan yang diusulkan | Tidak dirinci per TES | Belum tersedia | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.15 |
| 42 | 46 | MESJID ISTIQLAL | D | Belum terbaca pada hasil ekstraksi | Bangunan yang diusulkan | Tidak dirinci per TES | Belum tersedia | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.15 |
| 43 | 73 | HOTEL BASKO DAN PLAZA | D | Belum terbaca pada hasil ekstraksi | Bangunan yang diusulkan | Tidak dirinci per TES | Belum tersedia | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.15 |
| 44 | 74 | FAKULTAS SENI UNP | D | Belum terbaca pada hasil ekstraksi | Bangunan yang diusulkan | Tidak dirinci per TES | Belum tersedia | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.15 |
| 45 | 75 | MESJID AL Azhar UNP | D | 63 | Bangunan yang diusulkan | Tidak dirinci per TES | Belum tersedia | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.15 |
| 46 | 76 | FAKULTAS ILMU PENDIDIKAN UNP | D | Belum terbaca pada hasil ekstraksi | Bangunan yang diusulkan | Tidak dirinci per TES | Belum tersedia | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.15 |
| 47 | 77 | PASCA SARJANA UNP | D | Belum terbaca pada hasil ekstraksi | Bangunan yang diusulkan | Tidak dirinci per TES | Belum tersedia | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.15 |
| 48 | 78 | FAKULTAS EKONOMI UNP | D | 68 | Bangunan yang diusulkan | Tidak dirinci per TES | Belum tersedia | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.15 |
| 49 | 79 | STIKES SYEDZA | D | Belum terbaca pada hasil ekstraksi | Bangunan yang diusulkan | Tidak dirinci per TES | Belum tersedia | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.15 |
| 50 | 80 | MESJID BAITUSSALAM | D | 70 | Bangunan yang diusulkan | Tidak dirinci per TES | Belum tersedia | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.15 |
| 51 | 81 | SD SETIA | D | 76 | Bangunan yang diusulkan | Tidak dirinci per TES | Belum tersedia | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.15 |
| 52 | 82 | PT. WILMAR | D | 80 | Bangunan yang diusulkan | Tidak dirinci per TES | Belum tersedia | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.15 |
| 53 | 83 | PT AMP | D | 81 | Bangunan yang diusulkan | Tidak dirinci per TES | Belum tersedia | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.15 |
| 54 | 84 | STTIND | D | 83 | Bangunan yang diusulkan | Tidak dirinci per TES | Belum tersedia | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.15 |
| 55 | 85 | SMPN 13 PADANG | D | 84 | Bangunan yang diusulkan | Tidak dirinci per TES | Belum tersedia | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.15 |
| 56 | 160 | SDN 26 RIMBO KALUANG | D | Belum terbaca pada hasil ekstraksi | Bangunan yang diusulkan | Tidak dirinci per TES | Belum tersedia | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.15 |
| 57 | 163 | SDN 26 & 28 Air Tawar Timur | D | 77 | Bangunan yang diusulkan | Tidak dirinci per TES | Belum tersedia | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.15 |
| 58 | 164 | SDN 05 & 09 AIR TAWAR | D | Belum terbaca pada hasil ekstraksi | Bangunan yang diusulkan | Tidak dirinci per TES | Belum tersedia | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.15 |
| 59 | 165 | SDN 20 Tunggul Hitam | D | Belum terbaca pada hasil ekstraksi | Bangunan yang diusulkan | Tidak dirinci per TES | Belum tersedia | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.15 |
| 60 | 45 | UNIVERSITAS TAMAN SISWA | E | Belum terbaca pada hasil ekstraksi | Bangunan yang diusulkan | Tidak dirinci per TES | Belum tersedia | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.15 |
| 61 | 47 | MESJID MUHSININ | E | Belum terbaca pada hasil ekstraksi | Bangunan yang diusulkan | Tidak dirinci per TES | Belum tersedia | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.16 |
| 62 | 48 | BAPPEDA PROV SUMBAR | E | Belum terbaca pada hasil ekstraksi | Eksisting | Tidak dirinci per TES | Belum tersedia | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.15 |
| 63 | 49 | ERLANGGA | E | 47 | Bangunan yang diusulkan | Tidak dirinci per TES | Belum tersedia | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.15 |
| 64 | 50 | MESJID RAYA SUMBAR | E | Belum terbaca pada hasil ekstraksi | Eksisting | Tidak dirinci per TES | Belum tersedia | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.15 |
| 65 | 51 | STMIK INDONESIA | E | 51 | Bangunan yang diusulkan | Tidak dirinci per TES | Belum tersedia | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.15 |
| 66 | 52 | SMKN 5 PADANG | E | Belum terbaca pada hasil ekstraksi | Eksisting | Tidak dirinci per TES | Belum tersedia | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.15 |
| 67 | 53 | SMPN 7 PADANG (<500) | E | 49 | Eksisting | Tidak dirinci per TES | Belum tersedia | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.15 |
| 68 | 54 | SMK TEKNOLOGI | E | Belum terbaca pada hasil ekstraksi | Bangunan yang diusulkan | Tidak dirinci per TES | Belum tersedia | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.15 |
| 69 | 55 | SMAN 3 PADANG | E | 48 | Bangunan yang diusulkan | Tidak dirinci per TES | Belum tersedia | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.15 |
| 70 | 56 | SMAN 1 PADANG | E | 52 | Eksisting | Tidak dirinci per TES | Belum tersedia | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.15 |
| 71 | 57 | SMPN 25 PADANG | E | 53 | Eksisting | Tidak dirinci per TES | Belum tersedia | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.15 |
| 72 | 58 | SDN 15 LOLONG (<500) | E | Belum terbaca pada hasil ekstraksi | Eksisting | Tidak dirinci per TES | Belum tersedia | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.15 |
| 73 | 59 | TELKOMSEL | E | Belum terbaca pada hasil ekstraksi | Bangunan yang diusulkan | Tidak dirinci per TES | Belum tersedia | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.15 |
| 74 | 61 | DITJEN PERBENDAHARAAN PROV SUMBAR | E | Belum terbaca pada hasil ekstraksi | Bangunan yang diusulkan | Tidak dirinci per TES | Belum tersedia | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.15 |
| 75 | 62 | STIE AKBP | E | Belum terbaca pada hasil ekstraksi | Bangunan yang diusulkan | Tidak dirinci per TES | Belum tersedia | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.16 |
| 76 | 63 | STIKES ALIFAH | E | Belum terbaca pada hasil ekstraksi | Bangunan yang diusulkan | Tidak dirinci per TES | Belum tersedia | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.15 |
| 77 | 64 | PT SUKAFAJAR | E | Belum terbaca pada hasil ekstraksi | Bangunan yang diusulkan | Tidak dirinci per TES | Belum tersedia | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.16 |
| 78 | 65 | BPK | E | Belum terbaca pada hasil ekstraksi | Bangunan yang diusulkan | Tidak dirinci per TES | Belum tersedia | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.15 |
| 79 | 66 | MESJID DARUL MUKHISIN | E | 55 | Bangunan yang diusulkan | Tidak dirinci per TES | Belum tersedia | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.16 |
| 80 | 67 | PASCA SARJANA UBH | E | Belum terbaca pada hasil ekstraksi | Bangunan yang diusulkan | Tidak dirinci per TES | Belum tersedia | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.16 |
| 81 | 68 | GEDUNG SEKOLAH AL AZHAR 32 PADANG | E | Belum terbaca pada hasil ekstraksi | Eksisting | Tidak dirinci per TES | Belum tersedia | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.16 |
| 82 | 69 | GEDUNG DAIHATSU DAN ACC FINANCE | E | 56 | Bangunan yang diusulkan | Tidak dirinci per TES | Belum tersedia | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.16 |
| 83 | 71 | PSDA PROV SUMBAR | E | Belum terbaca pada hasil ekstraksi | Bangunan yang diusulkan | Tidak dirinci per TES | Belum tersedia | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.16 |
| 84 | 72 | VILLA HADIS | E | 60 | Bangunan yang diusulkan | Tidak dirinci per TES | Belum tersedia | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.16 |
| 85 | 151 | INSTITUT TEKNOLOGI PADANG | E | 67 | Bangunan yang diusulkan | Tidak dirinci per TES | Belum tersedia | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.16 |
| 86 | 152 | SMPN 12 PADANG | E | Belum terbaca pada hasil ekstraksi | Bangunan yang diusulkan | Tidak dirinci per TES | Belum tersedia | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.16 |
| 87 | 154 | SMP PERTIWI | E | Belum terbaca pada hasil ekstraksi | Bangunan yang diusulkan | Tidak dirinci per TES | Belum tersedia | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.15 |
| 88 | 154 | SWALAYAN SJS | E | 62 | Bangunan yang diusulkan | Tidak dirinci per TES | Belum tersedia | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.16 |
| 89 | 161 | SDN 14 BELANTI | E | Belum terbaca pada hasil ekstraksi | Bangunan yang diusulkan | Tidak dirinci per TES | Belum tersedia | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.16 |
| 90 | 162 | SD 20 BEROK BELANTI | E | Belum terbaca pada hasil ekstraksi | Bangunan yang diusulkan | Tidak dirinci per TES | Belum tersedia | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.16 |
| 91 | 106 | SMA N 12 PADANG | F | 58 | Bangunan yang diusulkan | Tidak dirinci per TES | Belum tersedia | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.16 |
| 92 | 155 | POLTEKES | F | Belum terbaca pada hasil ekstraksi | Bangunan yang diusulkan | Tidak dirinci per TES | Belum tersedia | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.16 |
| 93 | 156 | MASJID AN NUR | F | Belum terbaca pada hasil ekstraksi | Bangunan yang diusulkan | Tidak dirinci per TES | Belum tersedia | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.16 |
| 94 | 157 | MASJID | F | 65 | Bangunan yang diusulkan | Tidak dirinci per TES | Belum tersedia | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.16 |
| 95 | 158 | PUSKESMAS SITEBA | F | 64 | Bangunan yang diusulkan | Tidak dirinci per TES | Belum tersedia | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.16 |
| 96 | 4 | SMP N 3 PADANG | G | 22 | Bangunan yang diusulkan | Tidak dirinci per TES | Belum tersedia | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.16 |
| 97 | 5 | SMP N 4 PADANG | G | 25 | Eksisting | Tidak dirinci per TES | Belum tersedia | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.16 |
| 98 | 6 | SD AGNES | G | Belum terbaca pada hasil ekstraksi | Bangunan yang diusulkan | Tidak dirinci per TES | Belum tersedia | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.16 |
| 99 | 7 | SMP MARIA | G | Belum terbaca pada hasil ekstraksi | Bangunan yang diusulkan | Tidak dirinci per TES | Belum tersedia | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.16 |
| 100 | 8 | HOTEL BUMI MINANG | G | Belum terbaca pada hasil ekstraksi | Bangunan yang diusulkan | Tidak dirinci per TES | Belum tersedia | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.16 |
| 101 | 9 | HOTEL PANGERAN CITY | G | Belum terbaca pada hasil ekstraksi | Bangunan yang diusulkan | Tidak dirinci per TES | Belum tersedia | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.16 |
| 102 | 10 | HOTEL MARIANI INTERNATIONAL | G | Belum terbaca pada hasil ekstraksi | Bangunan yang diusulkan | Tidak dirinci per TES | Belum tersedia | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.16 |
| 103 | 11 | MASJID NURUL IMAN | G | Belum terbaca pada hasil ekstraksi | Bangunan yang diusulkan | Tidak dirinci per TES | Belum tersedia | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.16 |
| 104 | 12 | TK MARIA | G | Belum terbaca pada hasil ekstraksi | Bangunan yang diusulkan | Tidak dirinci per TES | Belum tersedia | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.16 |
| 105 | 13 | BANK NATIONAL INDONESIA (BNI) | G | 28 | Bangunan yang diusulkan | Tidak dirinci per TES | Belum tersedia | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.16 |
| 106 | 14 | SMKN 2 PADANG | G | Belum terbaca pada hasil ekstraksi | Bangunan yang diusulkan | Tidak dirinci per TES | Belum tersedia | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.17 |
| 107 | 15 | AKPER RANAH MINANG | G | 35 | Bangunan yang diusulkan | Tidak dirinci per TES | Belum tersedia | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.17 |
| 108 | 16 | PLN WILAYAH SUMBAR | G | Belum terbaca pada hasil ekstraksi | Bangunan yang diusulkan | Tidak dirinci per TES | Belum tersedia | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.17 |
| 109 | 17 | FAKULTAS KEDOKTERAN UNAND | G | Belum terbaca pada hasil ekstraksi | Bangunan yang diusulkan | Tidak dirinci per TES | Belum tersedia | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.17 |
| 110 | 18 | ADABIAH | G | 45 | Bangunan yang diusulkan | Tidak dirinci per TES | Belum tersedia | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.17 |
| 111 | 19 | KOMPLEK PGAI | G | 38 | Bangunan yang diusulkan | Tidak dirinci per TES | Belum tersedia | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.17 |
| 112 | 20 | HOTEL GRAND ZURI | G | Belum terbaca pada hasil ekstraksi | Bangunan yang diusulkan | Tidak dirinci per TES | Belum tersedia | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.16 |
| 113 | 21 | HOTEL AXANA | G | Belum terbaca pada hasil ekstraksi | Bangunan yang diusulkan | Tidak dirinci per TES | Belum tersedia | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.16 |
| 114 | 22 | SMPN 2 PADANG | G | Belum terbaca pada hasil ekstraksi | Eksisting | Tidak dirinci per TES | Belum tersedia | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.16 |
| 115 | 23 | TELKOM | G | Belum terbaca pada hasil ekstraksi | Bangunan yang diusulkan | Tidak dirinci per TES | Belum tersedia | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.16 |
| 116 | 24 | MASJID RAYA MUHAMMADIYAH | G | Belum terbaca pada hasil ekstraksi | Bangunan yang diusulkan | Tidak dirinci per TES | Belum tersedia | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.16 |
| 117 | 25 | BANK MANDIRI | G | Belum terbaca pada hasil ekstraksi | Bangunan yang diusulkan | Tidak dirinci per TES | Belum tersedia | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.16 |
| 118 | 26 | PASAR INPRES | G | Belum terbaca pada hasil ekstraksi | Eksisting | Tidak dirinci per TES | Belum tersedia | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.16 |
| 119 | 27 | KANTOR PAJAK | G | 34 | Bangunan yang diusulkan | Tidak dirinci per TES | Belum tersedia | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.16 |
| 120 | 28 | BANK RAKYAT INDONESIA (BRI) | G | Belum terbaca pada hasil ekstraksi | Bangunan yang diusulkan | Tidak dirinci per TES | Belum tersedia | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.16 |
| 121 | 29 | HOTEL ROCKY | G | Belum terbaca pada hasil ekstraksi | Bangunan yang diusulkan | Tidak dirinci per TES | Belum tersedia | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.16 |
| 122 | 30 | HOTEL DAIMA | G | Belum terbaca pada hasil ekstraksi | Bangunan yang diusulkan | Tidak dirinci per TES | Belum tersedia | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.16 |
| 123 | 31 | RSUP M JAMIL | G | Belum terbaca pada hasil ekstraksi | Bangunan yang diusulkan | Tidak dirinci per TES | Belum tersedia | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.17 |
| 124 | 32 | BANK INDONESIA | G | Belum terbaca pada hasil ekstraksi | Bangunan yang diusulkan | Tidak dirinci per TES | Belum tersedia | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.16 |
| 125 | 33 | RS SELAGURI | G | Belum terbaca pada hasil ekstraksi | Bangunan yang diusulkan | Tidak dirinci per TES | Belum tersedia | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.17 |
| 126 | 34 | UNIVERSITAS EKASAKTI | G | 37 | Bangunan yang diusulkan | Tidak dirinci per TES | Belum tersedia | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.17 |
| 127 | 35 | ESCAPE BUILDING KANTOR GEBERNUR | G | Belum terbaca pada hasil ekstraksi | Eksisting | Tidak dirinci per TES | Belum tersedia | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.17 |
| 128 | 36 | RS YOS SUDARSO | G | Belum terbaca pada hasil ekstraksi | Bangunan yang diusulkan | Tidak dirinci per TES | Belum tersedia | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.17 |
| 129 | 37 | POLDA SUMBAR | G | 43 | Bangunan yang diusulkan | Tidak dirinci per TES | Belum tersedia | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.17 |
| 130 | 38 | GEDUNG JASA RAHARJA | G | Belum terbaca pada hasil ekstraksi | Bangunan yang diusulkan | Tidak dirinci per TES | Belum tersedia | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.17 |
| 131 | 39 | BTN | G | 44 | Bangunan yang diusulkan | Tidak dirinci per TES | Belum tersedia | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.17 |
| 132 | 40 | SD N 23 / 24 UJUNG GURUN | G | Belum terbaca pada hasil ekstraksi | Eksisting | Tidak dirinci per TES | Belum tersedia | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.17 |
| 133 | 41 | GEDUNG PETERNAKAN | G | Belum terbaca pada hasil ekstraksi | Bangunan yang diusulkan | Tidak dirinci per TES | Belum tersedia | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.17 |
| 134 | 44 | DPRD KOTA PADANG | G | 36 | Bangunan yang diusulkan | Tidak dirinci per TES | Belum tersedia | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.17 |
| 135 | 60 | RS TENTARA | G | Belum terbaca pada hasil ekstraksi | Bangunan yang diusulkan | Tidak dirinci per TES | Belum tersedia | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.17 |
| 136 | 113 | SDN 15 BELAKANG PONDOK | G | Belum terbaca pada hasil ekstraksi | Bangunan yang diusulkan | Tidak dirinci per TES | Belum tersedia | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.16 |
| 137 | 114 | SDN 02, 04, 11 PASA GADANG | G | Belum terbaca pada hasil ekstraksi | Bangunan yang diusulkan | Tidak dirinci per TES | Belum tersedia | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.16 |
| 138 | 115 | SMPN 9 PADANG | G | 29 | Bangunan yang diusulkan | Tidak dirinci per TES | Belum tersedia | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.16 |
| 139 | 116 | SDN 01 & 08 & 18 & 20 & 36 & 37 ALANG LAWEH | G | Belum terbaca pada hasil ekstraksi | Bangunan yang diusulkan | Tidak dirinci per TES | Belum tersedia | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.16 |
| 140 | 117 | SMPN 8 PADANG | G | Belum terbaca pada hasil ekstraksi | Bangunan yang diusulkan | Tidak dirinci per TES | Belum tersedia | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.17 |
| 141 | 118 | SDN 02 DAN 04 PADANG TIMUR | G | Belum terbaca pada hasil ekstraksi | Bangunan yang diusulkan | Tidak dirinci per TES | Belum tersedia | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.17 |
| 142 | 119 | SMPN 30 PADANG | G | Belum terbaca pada hasil ekstraksi | Bangunan yang diusulkan | Tidak dirinci per TES | Belum tersedia | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.17 |
| 143 | 120 | SDN 05 DAN 15 PADANG PASIR | G | Belum terbaca pada hasil ekstraksi | Bangunan yang diusulkan | Tidak dirinci per TES | Belum tersedia | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.17 |
| 144 | 121 | SMKN 6 PADANG | G | Belum terbaca pada hasil ekstraksi | Bangunan yang diusulkan | Tidak dirinci per TES | Belum tersedia | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.17 |
| 145 | 122 | FAKULTAS EKONOMI UNAND | G | 41 | Bangunan yang diusulkan | Tidak dirinci per TES | Belum tersedia | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.17 |
| 146 | 123 | SDN 21 DAN 26 | G | Belum terbaca pada hasil ekstraksi | Bangunan yang diusulkan | Tidak dirinci per TES | Belum tersedia | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.17 |
| 147 | 159 | SMAN 10 PADANG | G | Belum terbaca pada hasil ekstraksi | Bangunan yang diusulkan | Tidak dirinci per TES | Belum tersedia | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.17 |
| 148 | 107 | SDN 18 Lubuk Tarok | H | Belum terbaca pada hasil ekstraksi | Bangunan yang diusulkan | Tidak dirinci per TES | Belum tersedia | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.17 |
| 149 | 108 | SDN 09 Kayu Aro Bungus Telkab | H | 11 | Bangunan yang diusulkan | Tidak dirinci per TES | Belum tersedia | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.17 |
| 150 | 109 | SDN 17 KAYU ARO | H | Belum terbaca pada hasil ekstraksi | Bangunan yang diusulkan | Tidak dirinci per TES | Belum tersedia | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.17 |
| 151 | 137 | BUKIT di Teluk Kabung Selatan | H | Belum terbaca pada hasil ekstraksi | Lahan yang direkomendasikan | Tidak dirinci per TES | Belum tersedia | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.17 |
| 152 | 138 | BUKIT di Teluk Kabung Tengah | H | Belum terbaca pada hasil ekstraksi | Lahan yang direkomendasikan | Tidak dirinci per TES | Belum tersedia | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.17 |
| 153 | 139 | BUKIT di Teluk Kabung Tengah | H | 2 | Lahan yang direkomendasikan | Tidak dirinci per TES | Belum tersedia | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.17 |
| 154 | 140 | BUKIT di Teluk Kabung Tengah | H | 3 | Lahan yang direkomendasikan | Tidak dirinci per TES | Belum tersedia | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.17 |
| 155 | 141 | BUKIT di Teluk Kabung Utara | H | 5 | Lahan yang direkomendasikan | Tidak dirinci per TES | Belum tersedia | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.17 |
| 156 | 142 | BUKIT di Teluk Kabung Utara | H | 7 | Lahan yang direkomendasikan | Tidak dirinci per TES | Belum tersedia | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.17 |
| 157 | 143 | BUKIT Kelurahan Bungus Barat | H | 8 | Lahan yang direkomendasikan | Tidak dirinci per TES | Belum tersedia | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.17 |
| 158 | 144 | BUKIT di Kelurahan Bungus Barat | H | Belum terbaca pada hasil ekstraksi | Lahan yang direkomendasikan | Tidak dirinci per TES | Belum tersedia | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.17 |
| 159 | 145 | BUKIT di Kelurahan Bungus Barat | H | Belum terbaca pada hasil ekstraksi | Lahan yang direkomendasikan | Tidak dirinci per TES | Belum tersedia | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.17 |
| 160 | 146 | BUKIT di Kelurahan Bungus Barat | H | Belum terbaca pada hasil ekstraksi | Lahan yang direkomendasikan | Tidak dirinci per TES | Belum tersedia | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.17 |
| 161 | 147 | SDN 15 PADANG | H | 9 | Bangunan yang diusulkan | Tidak dirinci per TES | Belum tersedia | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.17 |
| 162 | 1 | BUKIT LANTAMAL 2 | I | Belum terbaca pada hasil ekstraksi | Bangunan yang diusulkan | Tidak dirinci per TES | Belum tersedia | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.17 |
| 163 | 2 | BUKIT GAUNG | I | Belum terbaca pada hasil ekstraksi | Lahan yang direkomendasikan | Tidak dirinci per TES | Belum tersedia | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.17 |
| 164 | 3 | BUKIT AIR MANIS | I | Belum terbaca pada hasil ekstraksi | Lahan yang direkomendasikan | Tidak dirinci per TES | Belum tersedia | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.17 |
| 165 | 110 | SDN 10 & 17 Mato Air | I | Belum terbaca pada hasil ekstraksi | Bangunan yang diusulkan | Tidak dirinci per TES | Belum tersedia | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.18 |
| 166 | 111 | SMPN 20 Padang | I | 19 | Bangunan yang diusulkan | Tidak dirinci per TES | Belum tersedia | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.18 |
| 167 | 112 | SDN 17 Bukit Baru | I | 20 | Bangunan yang diusulkan | Tidak dirinci per TES | Belum tersedia | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.18 |
| 168 | 124 | BUKIT GADO GADO | I | Belum terbaca pada hasil ekstraksi | Lahan yang direkomendasikan | Tidak dirinci per TES | Belum tersedia | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.18 |
| 169 | 125 | BUKIT GADO GADO | I | 23 | Lahan yang direkomendasikan | Tidak dirinci per TES | Belum tersedia | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.18 |
| 170 | 126 | BUKIT GADO GADO | I | 21 | Lahan yang direkomendasikan | Tidak dirinci per TES | Belum tersedia | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.18 |
| 171 | 127 | BUKIT KUBURAN SITINURBAYA | I | Belum terbaca pada hasil ekstraksi | Lahan yang direkomendasikan | Tidak dirinci per TES | Belum tersedia | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.18 |
| 172 | 128 | BUKIT AIR MANIS | I | Belum terbaca pada hasil ekstraksi | Lahan yang direkomendasikan | Tidak dirinci per TES | Belum tersedia | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.18 |
| 173 | 129 | BUKIT KARAM | I | Belum terbaca pada hasil ekstraksi | Lahan yang direkomendasikan | Tidak dirinci per TES | Belum tersedia | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.17 |
| 174 | 130 | BUKIT KARAM | I | Belum terbaca pada hasil ekstraksi | Lahan yang direkomendasikan | Tidak dirinci per TES | Belum tersedia | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.17 |
| 175 | 131 | BUKIT KARAM, SAR KOTA PADANG | I | 17 | Lahan yang direkomendasikan | Tidak dirinci per TES | Belum tersedia | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.17 |
| 176 | 132 | BUKIT PUTUIH | I | Belum terbaca pada hasil ekstraksi | Lahan yang direkomendasikan | Tidak dirinci per TES | Belum tersedia | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.17 |
| 177 | 133 | KANTOR LANTAMAL | I | Belum terbaca pada hasil ekstraksi | Bangunan yang diusulkan | Tidak dirinci per TES | Belum tersedia | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.17 |
| 178 | 134 | BUKIT PUTUIH | I | 16 | Lahan yang direkomendasikan | Tidak dirinci per TES | Belum tersedia | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.17 |
| 179 | 135 | BUKIT GAUANG | I | Belum terbaca pada hasil ekstraksi | Lahan yang direkomendasikan | Tidak dirinci per TES | Belum tersedia | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.17 |
| 180 | 136 | BUKIT di Kelurahan Gates Nan XX | I | 12 | Lahan yang direkomendasikan | Tidak dirinci per TES | Belum tersedia | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.17 |
| 181 | 148 | BUKIT di Kelurahan Gates Nan XX | I | Belum terbaca pada hasil ekstraksi | Lahan yang direkomendasikan | Tidak dirinci per TES | Belum tersedia | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.17 |
| 182 | 149 | BUKIT di Kelurahan Gates Nan XX | I | Belum terbaca pada hasil ekstraksi | Lahan yang direkomendasikan | Tidak dirinci per TES | Belum tersedia | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.17 |
| 183 | 150 | BUKIT di Kelurahan Gates Nan XX | I | 14 | Lahan yang direkomendasikan | Tidak dirinci per TES | Belum tersedia | Belum diketahui | Siap secara struktur; koordinat, status, kapasitas aktual perlu diverifikasi | PDF p.17 |

Rekap zona yang belum terbaca pada hasil ekstraksi: **
106
 dari 183 entri TES**. Entri tersebut perlu dicocokkan dengan layout tabel PDF oleh instansi; jangan mengisi zona berdasarkan perkiraan. Seluruh 183 koordinat belum tersedia/terverifikasi, alamat terperinci tidak tersedia secara konsisten, dan status operasional serta kapasitas aktual belum diketahui.

## 5. Klasifikasi kesiapan data

Kategori bersifat multi-label: satu lokasi dapat muncul pada beberapa kategori. “Siap secara struktur” berarti metadata dasar dapat disusun sebagai calon record, bukan siap dipublikasikan sebagai marker.

| Kategori | Jumlah | Dasar |
|---|---:|---|
| **SIAP SECARA STRUKTUR** | **195** | Identitas dasar (kode/nama/jenis atau sektor/sumber) bisa disusun dalam daftar staging. Untuk 106 TES, zona masih belum terbaca; TES juga belum memiliki kapasitas rekomendasi individual. |
| **PERLU VERIFIKASI KOORDINAT** | **195** | 183 TES tidak memiliki koordinat dalam ekstraksi; 12 TEA belum memiliki koordinat yang terbukti sebagai titik TEA. |
| **PERLU VERIFIKASI STATUS** | **195** | Status saat ini tidak dibuktikan. Label “Eksisting”/“diusulkan”/“direkomendasikan” adalah klasifikasi dokumen lama, bukan operasi sekarang. |
| **PERLU VERIFIKASI KAPASITAS** | **195** | Kapasitas aktual belum tersedia. Angka TEA merupakan rekomendasi; kapasitas TES tidak dirinci per fasilitas. |
| **DATA BELUM LENGKAP** | **195** | Alamat terperinci, koordinat, status operasional, dan kapasitas aktual belum cukup untuk record peta yang dapat dipercaya. Untuk TES, 106 zona belum terbaca. |

Tak satu pun lokasi saat ini dapat dinyatakan **siap ditampilkan sebagai marker Peta Siaga** berdasarkan data yang diaudit.

## 6. Hasil audit kesesuaian database

Struktur di bawah berasal dari migration `backend/database/migrations/2026_11_01_100006_create_evacuation_points_table.php`; status aktual migration dan isi tabel MySQL tidak diverifikasi melalui koneksi database.

| Kebutuhan data | Kolom/schema saat ini | Penilaian |
|---|---|---|
| Identitas | `id`, `name` | Nama dapat menampung label, tetapi kode sumber/nomor lokasi tidak punya kolom tersendiri. |
| Deskripsi | `description` nullable | Dapat menampung narasi dan metadata sumber secara bebas, tetapi tidak terstruktur/filterable. |
| Alamat | `address` wajib (text, non-null) | Tidak dapat mewakili alamat belum diketahui tanpa placeholder; calon lokasi sering hanya menyebut wilayah luas. |
| Koordinat | `latitude`, `longitude` decimal(10,7), non-null | Tidak dapat menyimpan lokasi yang belum diverifikasi sebagai null. Validasi API juga mewajibkan keduanya saat create. |
| Kapasitas | `capacity` unsigned integer nullable | Satu kolom tidak membedakan rekomendasi dokumen dan kapasitas aktual. |
| Occupancy | `current_occupancy` unsigned integer default 0 | Default 0 dapat tampak seperti data aktual meskipun belum disurvei; kolom tidak nullable. |
| Status aktif | `is_active` boolean default true, index | Default true berisiko mempublikasikan lokasi belum diverifikasi jika record dibuat tanpa nilai eksplisit. |
| Jenis TES/TEA | Tidak ada | Frontend/backend tidak memiliki field terstruktur untuk membedakan tipe lokasi. |
| Sektor, zona, kode sumber | Tidak ada | Dapat disimpan dalam `description` sebagai sementara, tetapi pencarian/filter/rekonsiliasi akan rapuh. |
| Status verifikasi, status operasi, kesiapan | Tidak ada | Perlu dipisahkan dari `is_active`; saat ini `is_active` hanya bendera aktif/inaktif. |
| Kapasitas rekomendasi, sumber dan halaman | Tidak ada kolom khusus | Dapat dicatat di description, tetapi tidak terpisah dari kapasitas aktual atau bisa ditelusuri dengan baik. |
| Batas/luas bidang | Tidak ada | Tidak bisa menyimpan geometri/batas poligon secara terstruktur. |

### Risiko menyimpan TES dan TEA dalam satu tabel

Tabel tunggal dapat menampung titik umum, tetapi tanpa `type`/kode/sumber/field kapasitas rekomendasi, data TES dan TEA sulit dibedakan dan divalidasi. Menggunakan `name`/`description` sebagai tempat metadata bukan pengganti kolom terstruktur. Untuk lokasi calon yang belum punya koordinat/alamat, schema saat ini tidak cukup tanpa placeholder. Placeholder koordinat berisiko menciptakan marker palsu.

### Pengaturan aktif dan kapasitas

`is_active` memiliki default **true** pada migration. Lokasi yang belum dikonfirmasi operasional tidak boleh dimasukkan dengan mengandalkan default itu. `current_occupancy` default **0**, dan frontend menghitung sisa kapasitas dari occupancy; angka nol yang belum diverifikasi bisa menghasilkan kesan kapasitas tersedia. Kapasitas rekomendasi BNPB juga tidak boleh dimasukkan sebagai kapasitas aktual.

## 7. Hasil audit frontend Peta Siaga

| Aspek | Implementasi saat ini | Dampak kesiapan |
|---|---|---|
| Halaman/rute | `DisasterMapPage` di `lib/map/disaster_map_page.dart`, route `/map` pada `lib/main.dart`. | Peta laporan publik dan titik evakuasi tampil pada halaman yang sama. |
| Pengambilan data | `EvacuationPointsRepository.fetchAllPublicPoints()` GET `/evacuation-points?per_page=100`; mengikuti `next_page_url`, maksimum 10 halaman. | Mengambil sampai 1.000 record; bila ada lebih, repository berhenti tanpa memberi tanda data terpotong. |
| Response parser | Membaca `data.evacuation_points.data`; `EvacuationPoint.tryParse` mensyaratkan ID/nama/alamat, boolean `is_active`, dan koordinat numerik valid. | Record tanpa koordinat valid dibuang, bukan dipetakan sebagai item tanpa lokasi. |
| Filter aktif | Backend public index hanya memilih `is_active=true`; repository juga hanya menambahkan point yang `isActive`. | Data belum terverifikasi yang aktif dapat tampil; filter tidak membedakan “aktif secara sistem” dari “siap/terverifikasi di lapangan”. |
| Filter TES/TEA | Tidak ada di model/API/page. | Frontend belum dapat membedakan TES dan TEA. Marker seluruh titik evakuasi memakai ikon yang sama. |
| Marker/detail | `OsmMapView` menempatkan marker dari koordinat dan membuka detail nama/alamat/deskripsi/kontak/kapasitas. | Marker hanya ada jika koordinat lolos parser; detail tidak menampilkan jenis TES/TEA atau status sumber/verifikasi. |
| Kapasitas tidak tersedia | `capacity` nullable; UI menampilkan “Kapasitas belum tersedia” jika kapasitas/occupancy null. | Rekomendasi dan kapasitas aktual tidak dibedakan oleh model/API. |
| Error/loading/empty | State loading, error + coba lagi, empty tersedia pada halaman/daftar titik. | Kesalahan data API ditampilkan, tetapi invalid row diam-diam diabaikan oleh parser. |
| Autentikasi | Endpoint public tidak berada di middleware auth; request Flutter tidak mengirim token. Handler 401 pada halaman tetap membuka `/login`. | Redirect login untuk 401 tampak tidak konsisten dengan route public; dapat membingungkan jika terjadi konfigurasi/server error. |
| URL API | `lib/api_config.dart` default `http://localhost:8000/api`; dapat dioverride dengan dart-define. | Perlu memastikan host/HTTPS/CORS sesuai deployment web; audit ini tidak menguji browser live. |

### API backend terkait

`GET /api/evacuation-points` dan `GET /api/evacuation-points/{id}` adalah route public (tanpa `auth:sanctum`). Index default hanya menyajikan data aktif, mendukung `search`, `is_active` terbatas untuk admin, `latitude`/`longitude`/`radius`, dan `per_page` 1–100; pagination Laravel default 15. Envelope membungkus paginator pada `success: true`, `data.evacuation_points`. Public response memuat `id`, `name`, `description`, `address`, `latitude`, `longitude`, `capacity`, `current_occupancy`, `contact_person`, `is_active`; `contact_phone` hanya dimasukkan untuk admin. Tidak ada field jenis TES/TEA, kode/nomor sumber, sektor/zona, kapasitas rekomendasi, atau verifikasi.

Admin CRUD routes di `/api/admin/evacuation-points` dilindungi `auth:sanctum` dan `role:admin_petugas` (GET/POST/PUT/PATCH status). Validasi create mewajibkan alamat dan koordinat valid, `capacity` nullable; status dapat diubah terpisah.

## 8. Masalah dan risiko integrasi

1. **Marker salah lokasi:** menebak koordinat atau memakai centroid wilayah akan menampilkan titik yang bukan TEA/TES.
2. **Lokasi rekomendasi dianggap aktif:** `is_active` default true dan API public menampilkan record aktif; tanda rekomendasi lama bukan bukti kesiapan.
3. **Kapasitas keliru:** kapasitas rekomendasi bisa tertukar dengan kapasitas aktual; occupancy default nol dapat tampak sebagai ruang tersedia.
4. **TES/TEA tidak bisa dibedakan:** tidak ada jenis lokasi terstruktur pada database/API/model Flutter.
5. **Identitas duplikat:** nomor TES 154 memiliki dua nama; jangan pakai nomor saja sebagai unique ID atau menggabungkan tanpa konfirmasi.
6. **Data tabel ambigu:** 106 zona TES berstatus BELUM TERBACA dalam ekstraksi; alamat dan kapasitas per TES belum cukup.
7. **Status lama:** PDF BNPB adalah dokumen perencanaan, bukan sumber status operasional terkini.
8. **Kelengkapan pagination:** frontend membatasi pemanggilan sampai 10 halaman/1.000 titik tanpa memberi warning jika paginator masih punya halaman berikutnya.
9. **Schema tidak memodelkan provenance:** tidak ada source date, halaman, status verifikasi, maupun geometri area.

## 9. Rekomendasi tahapan berikutnya

1. Kirim dan dapatkan kembali dokumen permintaan verifikasi; tetapkan instansi pemilik data, penanggung jawab, dan tanggal konfirmasi.
2. Verifikasi identitas/kode duplikat serta zona yang belum terbaca dengan BNPB/BPBD; jangan buang atau gabungkan entri sebelum rekonsiliasi.
3. Dapatkan koordinat WGS 84 titik/area resmi, alamat, batas bidang, status penggunaan dan kesiapan melalui dokumen resmi/survei lapangan.
4. Catat kapasitas aktual terpisah dari rekomendasi BNPB dan validasi siapa/ kapan mengukurnya; occupancy aktual harus bersumber dari pembaruan operasional.
5. Sebelum impor, putuskan desain data terstruktur untuk type TES/TEA, source identifier, sector/zone, recommendation versus actual capacity, status verifikasi/operasional, serta provenance.
6. Pastikan lokasi belum diverifikasi tidak dapat tampil di endpoint publik; set `is_active=false` secara eksplisit atau gunakan alur staging terpisah sampai ada persetujuan operasional.
7. Setelah skema dan data disetujui, lakukan uji integrasi parser/API/UI termasuk koordinat null/invalid, kapasitas tidak diketahui, filter TES/TEA, dan pagination penuh.

## 10. Kesimpulan

Data saat ini **cukup untuk daftar kandidat dan proses verifikasi**, tetapi **belum siap untuk integrasi sebagai titik evakuasi operasional pada peta**. Migration menyediakan tabel titik umum, namun tidak cukup merepresentasikan koordinat yang belum diketahui, jenis TES/TEA, provenance, status verifikasi, kapasitas rekomendasi terpisah dari aktual, dan kesiapan. Implementasi Flutter dapat menampilkan titik aktif berkoordinat valid, tetapi belum membedakan TES dan TEA serta menganggap data active/API capacity sebagai dasar tampilan. Struktur migration dibaca; kondisi tabel MySQL aktif dan data aktual belum diverifikasi.


