# Perbaikan Bootstrap Flutter Web dan API Laporan Publik

**Tanggal pemeriksaan:** 5 Desember 2026

## Ringkasan

- Bootstrap Flutter Web diperbaiki agar CanvasKit dimuat dari bundel lokal. Build web berhasil dengan opsi Flutter yang menyertakan aset web lokal.
- Endpoint `GET /api/public-reports` sekarang memang publik dan mengembalikan JSON. Feed hanya mengeluarkan data laporan yang diserialisasi untuk publik; data pemilik tidak dikirim.
- Endpoint lain di grup autentikasi tetap dilindungi. Pengujian endpoint `/api/reports` tanpa sesi menerima JSON HTTP 401.
- Chrome berhasil merender Flutter. Pengujian halaman Peta Siaga dan tile OpenStreetMap belum dapat diselesaikan karena akses anonim ke route `/map` dialihkan ke login oleh guard aplikasi.

## Penyebab

### Flutter Web

Build sebelumnya menunjuk CanvasKit ke `https://www.gstatic.com/flutter-canvaskit/<engineRevision>/...`. Di Chrome, pemuatan dinamis `canvaskit.js` dari URL tersebut gagal (`Failed to fetch`), sehingga runtime Flutter tetap layar putih. Pemeriksaan ini memastikan kegagalan CDN yang terlihat; penyebab jaringan di balik gagalnya akses ke `www.gstatic.com` tidak dapat dipastikan dari proyek.

Flutter 3.47.2 menyediakan opsi build `--no-web-resources-cdn` untuk menyertakan resource web secara lokal. SDK juga mendukung `canvasKitBaseUrl` pada konfigurasi loader.

### API laporan publik

Route `/api/public-reports` sebelumnya diletakkan di dalam grup `auth:sanctum` dan `role:masyarakat`. Request anonim diarahkan ke autentikasi web; proyek API tidak memiliki route bernama `login`, sehingga Laravel menghasilkan HTTP 500 `Route [login] not defined`.

Controller `publicIndex` sudah memiliki serializer publik tersendiri: mengirim ID, jumlah korban, alamat dan koordinat laporan, waktu, status, kategori, foto, serta kebutuhan yang masih dibutuhkan/diproses. Serializer tidak mengirim nama, email, maupun identitas pemilik. Query membatasi status yang ditampilkan dan tidak menyertakan laporan ditolak.

## Perubahan

- [web/flutter_bootstrap.js](../web/flutter_bootstrap.js): menetapkan `canvasKitBaseUrl: 'canvaskit/'` agar loader mencari renderer pada origin aplikasi.
- [backend/routes/api.php](../backend/routes/api.php): memindahkan hanya `GET /public-reports` keluar dari grup autentikasi. Route login, pengiriman laporan, riwayat, admin, dan route terlindungi lainnya tidak diubah.
- [backend/tests/Feature/ReportApiTest.php](../backend/tests/Feature/ReportApiTest.php): memperbarui test feed publik untuk akses anonim, memastikan data sensitif tidak ikut terkirim, serta memastikan `/api/reports` tetap menghasilkan 401 untuk tamu.
- [docs/screenshot_peta_siaga_chrome_18.png](screenshot_peta_siaga_chrome_18.png): bukti tampilan Flutter yang berhasil dirender di Chrome.

Tidak ada perubahan database, data kandidat, status verifikasi, `.env`, kode halaman Peta Siaga, atau alur login/pengiriman laporan.

## Pengujian

### API

`php artisan test --filter=ReportApiTest` selesai dengan exit code 0: **13 test lulus, 60 assertions**. Setelah nama test publik diperjelas, `php artisan test --filter=public_reports` juga selesai dengan exit code 0: **2 test lulus, 18 assertions**.

GET langsung ke backend lokal `127.0.0.1:8000` memberi hasil:

| Endpoint | HTTP | Hasil |
|---|---:|---|
| `/api/public-reports` | 200 | JSON `success: true`, total 6 laporan pada data lokal |
| `/api/reports` tanpa autentikasi | 401 | JSON `Unauthenticated.` |
| `/api/evacuation-points` | 200 | JSON sukses, daftar operasional kosong (total 0) |
| `/api/evacuation-point-candidates` | 200 | JSON sukses, tetap 196 kandidat |

### Flutter

| Perintah | Exit code | Hasil |
|---|---:|---|
| `flutter analyze` | 0 | `No issues found!` |
| `flutter test test/safety_map_logic_test.dart` | 0 | 5 test lulus |
| `flutter build web --no-pub --no-web-resources-cdn` | 0 | `Built build/web`; `buildConfig` berisi `useLocalCanvasKit: true`, dan 12 berkas renderer tersedia di `build/web/canvaskit/` |

Build mengeluarkan catatan Wasm dry-run bahwa beberapa file memakai `dart:html` yang tidak kompatibel dengan Wasm. Build JavaScript tetap berhasil; catatan tersebut bukan kegagalan build.

### Chrome

Hasil build lokal disajikan di `http://127.0.0.1:8080`. Chrome 158 memuat Flutter dan merender UI pada canvas; screenshot tersimpan di dokumen. Ini memperbaiki layar putih saat bootstrap.

Navigasi ke `/#/map` sebagai pengguna anonim dialihkan ke `/#/login` oleh pemeriksaan akses di `lib/main.dart`. Karena tidak menggunakan sesi pengguna atau mengubah autentikasi, halaman peta tidak terbuka dalam sesi Chrome ini. Maka tile OpenStreetMap belum dapat diverifikasi secara visual atau lewat request jaringan browser. Kode sumber tile OSM tetap menggunakan `https://tile.openstreetmap.org/...` di `lib/map/osm_map_view.dart` dan tidak diubah.

## Kesimpulan dan tindak lanjut

Pemuatan Flutter Web kini tidak membutuhkan CanvasKit dari `www.gstatic.com` selama hasil build dibuat dengan `--no-web-resources-cdn`; konfigurasi bootstrap menetapkan direktori renderer lokal. API laporan publik berhasil diakses tanpa login dan route pribadi tetap memerlukan autentikasi.

Untuk menyelesaikan uji end-to-end Peta Siaga, buka route tersebut dalam sesi Chrome yang sudah login sebagai masyarakat, lalu periksa tile OpenStreetMap dan data marker. Pemeriksaan saat ini membuktikan bootstrap dan tampilan Flutter, tetapi belum membuktikan pemuatan tile OSM pada halaman peta.
