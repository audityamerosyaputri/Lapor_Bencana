# Hasil Optimalisasi Peta Siaga

**Tanggal:** 5 Desember 2026  
**Cakupan:** tinjauan sumber publik, pemeriksaan kode Flutter/API yang ada, dan perubahan terbatas pada pesan state kosong. Tidak ada perubahan database, backend, status kandidat, atau endpoint.

## Ringkasan

- Daftar titik evakuasi operasional masih kosong menurut pemeriksaan sebelumnya. Dengan demikian belum ada tujuan operasional untuk perhitungan jarak, detail titik, kapasitas, ketersediaan, atau rute yang dapat diperiksa dengan data nyata.
- Sebanyak 196 kandidat tetap dipisahkan: 184 TES dan 12 TEA. Hasil verifikasi terdokumentasi tetap 0 terverifikasi, 13 ditemukan perlu verifikasi, 68 nama ambigu, 115 tidak ditemukan, dan 0 data tidak cocok.
- Laporan verifikasi mencatat koordinat fasilitas sekolah pada sepuluh kandidat. Itu adalah koordinat sekolah menurut sumber pendidikan, bukan bukti koordinat titik evakuasi. Tidak ada yang ditambahkan sebagai marker atau dipromosikan ke data operasional.
- Pesan ketika daftar operasional kosong diperjelas agar pengguna tahu bahwa data operasional belum tersedia dan kandidat/lokasi referensi belum dapat dipakai sebagai tujuan evakuasi.

## Data publik yang ditinjau

1. [Padang Sigap — Pemerintah Kota Padang](https://padang.go.id/padangsigap) menjelaskan latihan evakuasi tsunami dan mengarahkan warga mengikuti peta evakuasi lokal, titik aman, arahan petugas, dan rambu. Halaman ini mendukung pentingnya mengikuti penunjuk resmi setempat, tetapi tidak menyediakan daftar koordinat terstruktur untuk seluruh kandidat.
2. [Kesiapan simulasi gempa dan tsunami — Pemerintah Kota Padang, 3 November 2025](https://padang.go.id/berita/kesiapan-simulasi-gempa-tsunami-mendekati-rampung) menyebut TES yang telah ditetapkan dan peta informasi pada situs pemerintah. Artikel ini bukan inventaris koordinat dan tidak menetapkan status operasional masing-masing dari 196 baris.
3. [Surat Edaran Wali Kota tentang simulasi evakuasi, JDIH Kota Padang](https://jdih.padang.go.id/uploads/peraturan/1761890676_f68863cca1eae0e2d9fa.pdf#page=2) memberi arahan evakuasi dan komunikasi lokal. Dokumen tersebut tidak cukup untuk mengikat koordinat fasilitas sekolah atau lahan ke titik evakuasi aktif.
4. [WebGIS rencana evakuasi InaRISK Kota Padang](https://inarisk.bnpb.go.id/renevak_kotapadang/) dan [peta/tabel identifikasi InaRISK](https://inarisk.bnpb.go.id/renevak_kotapadang/download/LAMP%202%20-%20PETA%20JALUR%20EVAKUASI%20%26%20TABEL%20IDENTIFIKASI%20KOTA%20PADANG.pdf#page=9) memberi konteks perencanaan historis. WebGIS menyatakan informasi menggambarkan lokasi relatif dari survei/perencanaan dan bukan untuk keperluan hukum atau rekayasa sipil. Dokumen rencana tidak membuktikan fasilitas masih ditetapkan atau siap dipakai hari ini.
5. Untuk sekolah, [data Kemendikdasmen](https://referensi.data.kemendikdasmen.go.id/pendidikan/npsn/10304597) menyediakan identitas dan koordinat SD Negeri 20 Dadok Tunggul Hitam, salah satu contoh pada laporan pencarian. Laporan verifikasi yang ada mencatat sepuluh koordinat sekolah secara keseluruhan. Kecocokan nama/alamat sekolah tetap tidak membuktikan bahwa titik itu adalah titik evakuasi yang ditetapkan.

Pada peninjauan ini tidak ditemukan sumber publik tambahan yang secara meyakinkan mengikat kandidat-kandidat tersebut ke koordinat titik evakuasi yang aktif, kapasitas siap pakai, kontak penanggung jawab, dan status penggunaan terkini. Hasil pencarian fasilitas umum atau sekolah tidak diperlakukan sebagai bukti tersebut.

## Hasil pemeriksaan implementasi

- Peta menerima marker laporan dan titik operasional dari koleksi yang berbeda. `OsmMapView` diberi `_evacuationPoints`; panel kandidat memiliki repository dan sheet terpisah, dengan pemberitahuan kandidat tidak ditampilkan sebagai marker. Pemisahan ini dipertahankan.
- Filter lima jenis bencana diterapkan pada laporan peta. Lokasi pengguna menggunakan layanan geolokasi dan memiliki penanganan izin/kegagalan. Daftar titik terdekat memakai jarak Haversine jika koordinat pengguna tersedia; jarak ini garis lurus, bukan jarak tempuh jalan.
- Daftar/detail/rute Google Maps serta kapasitas dan sisa kapasitas bergantung pada data titik operasional yang diterima API. Karena daftar kosong, perilaku untuk satu titik nyata, nomor kontak, kapasitas aktual, dan pembukaan Google Maps belum dapat divalidasi end-to-end. Jangan menafsirkan ketiadaan baris sebagai kapasitas nol atau titik tidak tersedia.
- Panduan dipilih berdasarkan jenis laporan yang sedang dilihat. Kode panduan masih menandai sumber sebagai belum dicantumkan dan ringkasan belum diverifikasi BPBD; karenanya panduan tetap informasi awal, bukan pengganti arahan resmi.
- Jika API titik gagal, UI memiliki state kesalahan dan aksi coba lagi; state API kosong adalah state berbeda dan ditampilkan sebagai daftar kosong, bukan error jaringan.

## Perubahan kode dan tampilan

Di [disaster_map_page.dart](../lib/map/disaster_map_page.dart), teks state kosong yang sebelumnya berbunyi “Belum ada titik evakuasi yang tersedia” diganti menjadi:

> Data titik evakuasi operasional belum tersedia. Kandidat TES/TEA dan lokasi referensi belum terverifikasi sebagai tujuan evakuasi.

Perubahan ini hanya mengklarifikasi status. Tidak ada marker referensi baru, data kandidat tidak diubah, dan tampilan peta laporan/filter tetap menggunakan alur yang ada.

## Pengujian

Setiap perintah dijalankan terpisah dari direktori proyek:

| Perintah | Hasil |
|---|---|
| `flutter analyze` | Tidak menghasilkan output selama sekitar 15 detik; dihentikan. Exit code 1. Tidak dapat dinyatakan lulus. |
| `flutter test test/safety_map_logic_test.dart` | Tidak menghasilkan output selama sekitar 15 detik; dihentikan. Exit code 1. Test tidak mencapai hasil. |
| `flutter build web --no-pub` | Tidak menghasilkan output selama sekitar 15 detik; dihentikan. Exit code 1. Build tidak dapat dinyatakan berhasil. |

Kondisi ini konsisten dengan pemeriksaan sebelumnya: Flutter tool tertahan pada akses `C:\flutter\bin\cache\lockfile` dan melaporkan tidak dapat membuka lockfile SDK. Tidak ada output analyzer, test, atau compiler yang mengindikasikan masalah kode tertentu. Karena itu hasil ketiga perintah dikategorikan **tidak dapat dijalankan sampai selesai**, bukan lulus maupun gagal karena diagnostik kode. Tidak ada file hasil build yang dipakai sebagai bukti keberhasilan.

## Kondisi akhir dan tindak lanjut

Peta Siaga tetap dapat menyajikan laporan, filter, dan informasi lokasi pengguna. Sumber titik evakuasi operasional masih kosong sehingga belum dapat menawarkan tujuan evakuasi terdekat yang nyata. Kandidat tetap bisa ditinjau pada panel terpisah, tetapi bukan tujuan aktif. Koordinat sekolah yang terdokumentasi tidak ditampilkan pada peta karena hal itu dapat memberi kesan keliru bahwa sekolah tersebut merupakan titik evakuasi.

Langkah teknis berikutnya adalah menyelesaikan akses Flutter SDK/lockfile lalu mengulang analyzer, test terkait, dan build web. Untuk pemanfaatan lokasi publik, masukkan hanya lokasi yang identitas, koordinat titiknya, dan status penetapannya didukung sumber yang cukup; kapasitas/kontak juga harus berasal dari data terverifikasi. Panduan keselamatan perlu diberi rujukan resmi sebelum dianggap sebagai panduan tervalidasi.
