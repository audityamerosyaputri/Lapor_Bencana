# Penyempurnaan Panduan Keselamatan Peta Siaga

**Tanggal:** 5 Desember 2026

## Ringkasan

Panduan pada kartu Peta Siaga kini dipetakan ke nama kategori bencana yang sudah digunakan project. Kategori gabungan **Kebakaran** menampilkan panduan kebakaran hutan/lahan dan kebakaran bangunan dalam dua bagian, dengan label sumber terpisah agar rujukannya tidak tercampur. Kategori yang tidak dikenal mendapat fallback **Jenis Lain**.

Kategori yang sudah terdaftar pada `DisasterCategorySeeder`: Banjir, Gempa Bumi, Tanah Longsor, Kebakaran, Tsunami, Angin Puting Beliung, Erupsi Gunung Api, dan Bencana Lainnya. Tidak ada kategori, slug, atau ID yang diubah.

## Pemetaan kategori

| Nama/kata kunci kategori | Panduan yang ditampilkan | Sumber yang ditampilkan |
|---|---|---|
| Erupsi Gunung Api, Letusan Gunung Api, Gunung Api, Gunungapi, Erupsi | Letusan Gunung Api: empat langkah sesuai materi | `Diringkas dari Buku Saku BNPB 2012. Belum diverifikasi BPBD.`; referensi halaman cetak 15 |
| Kebakaran | Dua bagian: Kebakaran Hutan dan Lahan serta Kebakaran Bangunan | Label BNPB dan referensi halaman 36 untuk hutan/lahan; label arahan umum untuk kebakaran bangunan |
| Kebakaran Hutan / Kebakaran Lahan | Langkah khusus kebakaran hutan dan lahan | Label BNPB; referensi halaman cetak 36 |
| Kebakaran Bangunan | Tiga langkah khusus kebakaran bangunan | `Arahan umum, bukan dari BNPB. Belum diverifikasi.` |
| Tanah Longsor | Tiga langkah sesuai materi | Label arahan umum |
| Kekeringan | Tiga langkah sesuai materi | Label arahan umum |
| Banjir, Gempa Bumi, Angin Puting Beliung | Panduan lama dipertahankan | Label arahan umum; panduan ini belum mendapat rujukan BNPB pada pembaruan ini |
| Bencana Lainnya, Tsunami, Jenis Lain, dan kategori tak dikenal | Panduan fallback Jenis Lain | Label arahan umum |

Kategori Banjir, Gempa Bumi, dan Angin Puting Beliung tetap mendapat panduan yang telah ada agar panduan aktif yang tidak termasuk materi baru tidak hilang. Nama “Jenis Lain” merupakan panduan fallback, bukan kategori baru di backend.

## Tampilan

- Judul kartu tetap **Lakukan ini sekarang**.
- Langkah ditampilkan sebagai poin.
- Untuk kategori Kebakaran yang memuat dua kelompok, setiap kelompok memiliki subjudul, label sumber, dan referensi sendiri.
- Referensi cetak ditampilkan setelah label sumber untuk dua panduan yang diringkas dari buku BNPB.
- Perubahan tampilan dibatasi pada render kartu panduan; tidak mengubah peta, GPS, marker, laporan, atau API.

## Rujukan BNPB

PDF resmi **Buku Saku: Tanggap Tangkas Tangguh Menghadapi Bencana, Edisi 2012** diperiksa pada situs BNPB. Bagian “Ketika Terjadi Letusan Gunungapi” tercetak pada halaman 15; bagian mitigasi warga untuk kebakaran lahan dan hutan tercetak pada halaman 36. Redaksi dalam aplikasi diringkas sesuai materi yang diberikan.

- [PDF resmi Buku Saku BNPB Edisi 2012](https://bnpb.go.id/storage/app/media/uploads/migration/pubs/478.pdf)
- [Katalog Perpustakaan BNPB untuk Buku Saku 2012](https://perpustakaan.bnpb.go.id/inlislite/opac/detail-opac?id=565)

Materi tanah longsor, kebakaran bangunan, kekeringan, dan Jenis Lain pada perubahan ini menggunakan arahan umum yang diberikan, bukan klaim kutipan atau rekomendasi khusus BNPB. Seluruh label menyatakan belum diverifikasi BPBD.

## File yang diubah

- `lib/data/safety_guides.dart`: isi panduan, label sumber, bagian sumber untuk kategori gabungan, pemetaan alias, dan fallback.
- `lib/map/disaster_map_page.dart`: render subjudul dan label sumber per bagian panduan.
- `test/safety_guides_test.dart`: test untuk enam kelompok, pemisahan sumber kategori Kebakaran, fallback, dan kategori aplikasi yang sudah ada.

Backend, database, kategori, GPS, marker, dan alur laporan tidak diubah.

## Hasil pemeriksaan

| Perintah | Hasil |
|---|---|
| `flutter test test/safety_guides_test.dart` | Lulus, 7 test |
| `flutter analyze` | Exit code 0; `No issues found!` |
| `flutter test` | Tidak lulus seluruhnya. 21 test lulus dan `test/widget_test.dart` gagal dikompilasi pada target VM karena halaman yang diimport menggunakan `dart:html` (browser-only APIs). Test tersebut tidak terkait perubahan panduan. |

Full test mencakup test kandidat, logika peta, marker, dan panduan; penghambat yang tersisa adalah cakupan widget yang membutuhkan target browser. Tidak ada test yang dihapus atau dilewati.
