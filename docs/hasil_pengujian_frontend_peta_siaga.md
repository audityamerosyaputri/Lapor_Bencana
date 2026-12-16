# Hasil Pengujian Frontend Peta Siaga

**Tanggal pemeriksaan:** 5 Desember 2026  
**Cakupan:** pemeriksaan statis alur Flutter, test yang ada, dan upaya menjalankan Flutter test/analyzer/build web.  
**Perubahan kode/database:** tidak ada. Dokumen ini satu-satunya file yang dibuat.

## Ringkasan

- Pengujian Flutter belum dapat berjalan sampai tahap kompilasi/test karena Flutter tool tidak dapat memperoleh/membuka `C:\flutter\bin\cache\lockfile`. Perintah Flutter berhenti tanpa output dan dihentikan setelah batas tunggu 15 detik.
- `dart.exe --version` langsung berhasil: Dart SDK 3.13.2 stable. `flutter --version` tidak mengeluarkan output.
- Saat pemeriksaan, empat proses `dart.exe` telah berjalan sejak 4 Desember 2026. Akses untuk membaca command line proses ditolak oleh Windows (`Get-CimInstance Win32_Process`: Access denied; `tasklist /V`: Access denied), sehingga pemilik lock dan perintah asal tidak dapat dipastikan. Indikasinya adalah lock/cache SDK atau proses Flutter lama yang tertahan; penyebab tepatnya belum dapat dibuktikan dari sesi ini.
- Secara pembacaan kode, keadaan daftar titik operasional kosong sudah memiliki pesan yang jelas. Kandidat TES/TEA berada di panel terpisah dan tidak dikirim sebagai marker peta.
- Tidak ada widget/integration test untuk halaman Peta Siaga, state API kosong/error, filter, geolokasi browser, atau pembuatan marker kandidat. Karena runtime Flutter tidak tersedia, perilaku UI tersebut belum terverifikasi lewat browser.

## Perintah dan hasil

| Perintah | Hasil |
|---|---|
| `flutter --version` | Tidak menghasilkan output selama 20 detik; dihentikan dengan Ctrl+C. |
| `dart --version` | Wrapper tidak menghasilkan output selama 20 detik; dihentikan dengan Ctrl+C. |
| `C:\flutter\bin\cache\dart-sdk\bin\dart.exe --version` | Berhasil: Dart SDK 3.13.2 stable, Windows x64. |
| `C:\flutter\bin\cache\dart-sdk\bin\dart.exe C:\flutter\bin\cache\flutter_tools.snapshot --version` | Gagal: `Flutter failed to open a file at "C:\flutter\bin\cache\lockfile". The flutter tool cannot access the file or directory.` Tool menyarankan memastikan SDK dapat dibaca/ditulis. |
| `flutter test test/safety_map_logic_test.dart` | Tidak menghasilkan output selama 15 detik; dihentikan dengan Ctrl+C. Test tidak mulai. |
| `flutter test` | Tidak menghasilkan output selama 15 detik; dihentikan dengan Ctrl+C. Test suite tidak mulai. |
| `flutter analyze` | Tidak menghasilkan output selama 15 detik; dihentikan dengan Ctrl+C. Analisis Flutter tidak selesai. |
| `flutter build web --debug` | Tidak menghasilkan output selama 15 detik; dihentikan dengan Ctrl+C. Build web tidak mulai/selesai. |
| `C:\flutter\bin\cache\dart-sdk\bin\dart.exe analyze` | Menampilkan `Analyzing lapor_bencana...` lalu tidak menyelesaikan analisis dalam 25 detik; dihentikan dengan Ctrl+C. Ini bukan hasil analyzer bersih. |

Perintah dihentikan hanya pada proses yang dimulai selama pemeriksaan ini. Tidak ada proses lama yang dihentikan. Tidak ada package, konfigurasi, atau file kode yang diubah.

## Pemeriksaan test yang sudah ada

`test/safety_map_logic_test.dart` berisi 5 unit test:

1. Urutan titik operasional berdasarkan jarak.
2. Kapasitas kosong menghasilkan sisa kapasitas/status penuh yang tidak diketahui.
3. Hunian di atas kapasitas menghasilkan sisa nol dan status penuh.
4. Titik tanpa koordinat ditolak parser.
5. Koordinat string tidak valid ditolak parser.

Test tersebut belum dijalankan karena Flutter tool tertahan pada lock SDK. Cakupan yang belum ada di file ini: batas maksimal 5 dan filtering titik nonaktif, pemetaan alias panduan keselamatan, serta widget/API state halaman. File `test/evacuation_point_candidate_test.dart` menguji parsing kandidat dan repository, tetapi juga tidak dapat dijalankan.

## Temuan dari pemeriksaan kode

### Titik operasional kosong dan pemisahan kandidat

- `lib/map/disaster_map_page.dart` memuat titik operasional melalui `EvacuationPointsRepository.fetchAllPublicPoints()` dan meneruskan hanya `_evacuationPoints` ke parameter `evacuationMarkers` pada `OsmMapView`.
- Jika pemuatan sukses dengan daftar kosong, panel **Titik Evakuasi** menampilkan teks **"Belum ada titik evakuasi yang tersedia"** dan tombol peta menunjukkan jumlah `0`.
- Kandidat dibuka lewat `EvacuationPointCandidatesSheet` dan repository terpisah. Panel kandidat menyatakan kandidat belum tentu lokasi aktif dan secara eksplisit menyatakan **"Kandidat tidak ditampilkan sebagai marker peta."** Tidak ditemukan alur yang menggabungkan kandidat ke daftar marker operasional.
- Repository operasional memvalidasi bentuk envelope paginasi, membuang baris dengan tipe/koordinat tidak valid, dan hanya menambahkan `is_active == true`. Kegagalan API ditampilkan sebagai pesan dan tombol **Coba lagi**. Respons 401 pada endpoint operasional memicu navigasi login; bila endpoint memang publik, respons 401 perlu ditinjau bersama konfigurasi API.

### Filter, lokasi, jarak, dan panduan

- Filter chip mencakup Semua, Banjir, Gempa Bumi, Kebakaran, Tanah Longsor, dan Angin Puting Beliung. Filter/search diterapkan pada laporan, bukan daftar titik evakuasi.
- Tombol lokasi menggunakan layanan geolokasi browser, memvalidasi rentang koordinat, memindahkan peta ke lokasi pengguna, dan memiliki pesan untuk izin ditolak, browser tanpa dukungan, serta lokasi/koneksi tidak tersedia. Belum diuji di browser.
- Logika Haversine dan pengurutan jarak sudah ada. Daftar titik tanpa lokasi pengguna menampilkan urutan nama dan tidak menampilkan jarak; dengan lokasi, repository logic mengurutkan jarak dan membatasi hasil.
- Pemetaan panduan mengenali variasi `gempa`, `angin kencang`, dan awalan `kebakaran hutan`. Untuk jenis yang tidak dikenal, halaman menampilkan **"Panduan belum tersedia"**.
- Isi panduan saat ini berlabel **"Ringkasan awal, belum diverifikasi BPBD"** dan sumbernya **"Belum dicantumkan"**. Kode juga memiliki TODO untuk mencocokkan panduan dengan pedoman BNPB/BPBD sebelum rilis. Ini merupakan pekerjaan validasi konten, bukan bukti bahwa UI gagal.

## Bagian yang belum dapat dipastikan

- Flutter test suite dan analyzer belum berjalan sampai selesai, sehingga tidak ada klaim bahwa build/test lulus atau kode bebas error.
- Tidak ada pengujian browser pada Flutter Web untuk layout responsif, peta/tile OpenStreetMap, izin geolokasi HTTPS/localhost, navigasi Google Maps, maupun state kosong/error API.
- API kosong, error API, dan filter hanya diverifikasi dari jalur kode. Hasil runtime aktual tidak diuji pada sesi ini.
- API operasional saat ini mengembalikan 0 data menurut konteks tugas. Kandidat berjumlah 196 dan belum terverifikasi; angka kandidat tidak membuat marker aktif.

## Bagian yang perlu diperbaiki atau ditindaklanjuti

1. Pulihkan akses Flutter SDK: periksa proses Dart/Flutter yang tertahan dan kepemilikan lock `C:\flutter\bin\cache\lockfile`. Setelah proses yang memegang lock diketahui dan selesai secara aman, jalankan ulang `flutter --version`, target test, seluruh `flutter test`, `flutter analyze`, dan `flutter build web --debug` secara terpisah. Jangan menghapus lockfile saat proses pemiliknya belum diketahui.
2. Tambahkan widget test halaman Peta Siaga untuk respons daftar operasional kosong, error/retry, filter laporan, dan memastikan daftar kandidat tidak menghasilkan marker operasional.
3. Tambahkan test untuk limit lima titik, filtering `isActive`, alias panduan bencana, serta interaksi lokasi/rute yang dapat diuji dengan dependency mock.
4. Lengkapi sumber resmi dan validasi BPBD untuk setiap panduan keselamatan sebelum rilis.
5. Verifikasi bahwa endpoint publik memang semestinya tidak mengembalikan 401, karena halaman saat ini mengarahkan pengguna ke login jika status itu diterima.

**Kesimpulan:** dari pemeriksaan kode, pesan untuk 0 titik operasional sudah jelas dan kandidat tidak diperlakukan sebagai titik aktif. Namun hasil runtime Flutter Web belum dapat dinyatakan lulus. Penghalang utama adalah Flutter SDK gagal membuka lockfile, sementara perintah Flutter tidak memberikan output dan beberapa proses Dart lama masih tercatat berjalan.
