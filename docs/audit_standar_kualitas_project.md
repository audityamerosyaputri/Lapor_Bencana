# Audit Standar Kualitas Project Lapor Bencana

**Tanggal:** 5 Desember 2026  
**Cakupan:** inventaris source Flutter root dan `frontend/`, source Laravel `backend/`, migrations, test, konfigurasi, dan dokumentasi yang tersedia. Pemeriksaan bersifat read-only; tidak ada refactor, perubahan database, atau perubahan konfigurasi.

## 1. Ringkasan struktur

Project berisi tiga unit utama:

| Area | Struktur/fungsi yang tampak di source |
|---|---|
| Flutter masyarakat | Package root (`lib/`, `test/`, `pubspec.yaml`), termasuk laporan, SOS, peta, autentikasi, repository, model, dan API client. Inventaris: 46 file di `lib/`, 7 file test. |
| Flutter admin | Package Flutter terpisah di `frontend/`, termasuk `pages/`, `services/`, `models/`, routing dan theme admin. Package memiliki `pubspec.yaml`, test, dan build artifacts sendiri. README masih template Flutter baru. |
| Laravel API | `backend/app/` (38 file), routes, 28 migration, 15 file test, konfigurasi Laravel, serta dokumentasi di `backend/docs/`. |
| Dokumentasi | 32 file di `docs/` root, termasuk laporan audit/fitur dan workbook. `README.md` root masih berisi teks starter Flutter. |

Pemisahan root dan `frontend/` sejalan dengan website masyarakat dan admin terpisah, tetapi belum dijelaskan dalam README utama. Jalankan perintah dari package yang benar agar hasil format/analyze/test tidak mencakup package yang keliru.

## 2. Kondisi kualitas Flutter

- Pembagian folder untuk `services`, `repositories`, `models`, `widgets`, `map`, `data`, dan `sos` sudah terlihat. Alur SOS penting juga memiliki controller dan test unit/API yang terpisah dari halaman.
- Beberapa halaman masih memusatkan banyak UI dan state dalam file besar: `lib/report_flow_page.dart` 2.798 baris; `lib/map/disaster_map_page.dart` 1.295; `lib/home_page.dart` 1.197; `lib/report_detail_page.dart` 1.082; `frontend/lib/pages/admin_reports_page.dart` juga perlu ditinjau saat pemecahan modul. Ukuran file sendiri bukan bukti defect, tetapi membuat review, pengujian terisolasi, dan perubahan aman lebih sulit.
- Root dan admin mempunyai API client dan konfigurasi base URL masing-masing. Ini dapat dibenarkan karena package terpisah, tetapi dokumentasi perlu menjelaskan cara build/deploy kedua aplikasi dan konsistensi timeout/error handling.
- `lib/auth_state.dart` menyimpan bearer token melalui `SharedPreferences`. Pada Flutter Web, penyimpanan browser dapat diakses JavaScript dalam origin yang sama; ini memperbesar dampak XSS. Ini adalah risiko arsitektural umum yang perlu ditimbang, bukan bukti bahwa XSS ditemukan.
- Ada penanganan `catch` luas yang menerjemahkan kegagalan jaringan/parse menjadi pesan umum di `lib/services/api_client.dart`. Ini menghindari detail internal muncul ke pengguna, tetapi informasi diagnostik yang aman perlu tersedia saat debug agar akar masalah tidak hilang.
- Contoh map `ReportMapDataSource` diberi `isSimulation = true`, dan hasil detail/riwayat menampilkan label simulasi. Penandaan eksplisit merupakan kontrol yang baik; penggunaan setiap sumber simulasi tetap perlu dipastikan sebelum rilis.

## 3. Kondisi kualitas Laravel

- Route laporan membedakan masyarakat dan admin melalui `auth:sanctum` serta `role:*` pada `backend/routes/api.php`. Controller membatasi daftar dan detail masyarakat ke pemilik, dan endpoint SOS khusus menetapkan penanda/prioritas dari server.
- Validasi request, transaksi, foreign key cascade, pagination daftar report (15) dan kandidat/titik evakuasi (default 15; batas `per_page` 100) tersedia di route/controller terkait.
- `ReportController` berukuran 585 baris dan menangani create, SOS, pelengkapan, serialisasi publik/admin, status, prioritas serta foto. Ini kandidat refactor bertahap menjadi action/resource/service yang lebih terarah, setelah cakupan regression test mencukupi.
- `AdminNotificationService::sendToAdmins()` memuat semua akun admin ke koleksi sebelum mengirim notifikasi. Jumlah admin mungkin kecil; bila bertambah, pertimbangkan mekanisme chunk/queue setelah kebutuhan operasional diketahui.
- Photo endpoint publik `GET /api/report-photos/{filename}` melayani file pada disk public. Feed publik juga menyertakan URL foto, koordinat laporan, serta lokasi. Ini perilaku faktual pada `ReportController`; perlu kebijakan privasi/consent yang eksplisit untuk foto dan tingkat presisi lokasi.
- Endpoint kandidat TES/TEA publik mengembalikan latitude/longitude, kapasitas, status verifikasi, dokumen sumber, halaman, dan notes (`EvacuationPointCandidateController::candidateData`). Frontend saat ini memisahkan kandidat dari titik operasional, tetapi kontrak publik ini tetap berisiko membuat data belum terverifikasi dianggap operasional oleh konsumen API lain. Tentukan apakah seluruh metadata memang layak publik.
- `backend/config/cors.php` hanya mencantumkan origin localhost (8080, 8081, 127.0.0.1:8080). Ini sesuai pengembangan lokal; deployment hosted perlu konfigurasi origin yang tepat sebelum rilis.

## 4. Clean code dan konsistensi

- Struktur domain utama cukup konsisten, tetapi README root masih teks Flutter starter dan `frontend/README.md` juga template. Keduanya belum menjelaskan dua aplikasi Flutter, API, cara menjalankan, test, atau build yang benar.
- `backend/README.md` menyatakan “No migrations have been run” pada bagian database, sementara codebase sekarang memiliki migration lanjutan dan laporan proyek mencatat database aplikasi berisi data. Dokumentasi ini perlu diperbarui agar tidak memicu asumsi keliru pada operator.
- Endpoint dan serialisasi masih banyak berada dalam satu `ReportController`; sebaiknya pecah hanya saat perubahan terkait memungkinkan test behavior tetap menjaga API yang sama.
- Tidak ada dasar source-only untuk menyatakan adanya kode AI-slop secara pasti. Risiko yang teramati lebih konkret adalah ukuran file, dokumentasi starter/stale, dan beberapa pola error yang menyembunyikan konteks debug.

## 5. Performa

- Pagination dan eager loading tersedia pada endpoint laporan dan kandidat. `ReportController` memakai `with/load` untuk relasi yang diserialisasi, sehingga tidak tampak pola N+1 pada endpoint utama yang diperiksa.
- Satu service notifikasi memuat seluruh admin sebagai koleksi sebelum pengiriman; ukur dampaknya jika jumlah admin tumbuh.
- Flutter memuat peta OSM berbasis tile dan sejumlah daftar berpaginated. Pengujian jaringan/tile dan profiling memori tidak dilakukan dalam audit source-only ini; jangan menganggap performa lapangan sudah tervalidasi.
- File UI besar meningkatkan risiko rebuild state yang luas. Profiling runtime diperlukan sebelum menyatakan ada masalah performa aktual.

## 6. Security

- **Kontrol yang ditemukan:** role middleware, Sanctum, pemeriksaan ownership report, validasi backend, validasi upload gambar/ukuran, batas pagination, dan audit log tersedia pada area terkait.
- **Risiko sedang — data publik:** foto laporan dan koordinat/lokasi dilayani publik; endpoint kandidat juga mengirim koordinat, notes, dan status kandidat tanpa autentikasi. Review klasifikasi dan consent data sebelum pemakaian produksi.
- **Risiko sedang — token web:** `AuthState` menyimpan token dengan SharedPreferences. Periksa model ancaman XSS/CSP dan sesi browser sebelum deployment sensitif; audit ini tidak menemukan eksploitasi XSS.
- **Risiko deployment — origin:** CORS dan default API URL diarahkan ke localhost. Pastikan build production mengisi `API_BASE_URL` HTTPS dan server mengizinkan hanya origin deployment yang diperlukan. Default lokal tidak membuktikan konfigurasi production salah, tetapi build tanpa override tidak cocok untuk deployment publik.
- Tidak ada pemeriksaan penetration test, dependency vulnerability scan, atau pengujian langsung seluruh endpoint yang dilakukan pada tahap ini.

## 7. QA dan Testing

- Flutter root memiliki 7 file test; cakupan yang terlihat mencakup SOS flow/API, panduan keselamatan, logika peta, OSM view, dan kandidat. `test/widget_test.dart` juga memeriksa halaman landing, kebutuhan, dan riwayat.
- Package admin memiliki test login dasar di `frontend/test/widget_test.dart`.
- Laravel memiliki 15 file test feature/unit; mencakup laporan, status/komentar, prioritas admin, autentikasi, kandidat, notifikasi, audit log, kebutuhan/titik evakuasi, dan SOS completion.
- `backend/phpunit.xml` mengatur `DB_CONNECTION=sqlite` dan `DB_DATABASE=:memory:` untuk test; ini memisahkan suite tersebut dari database aplikasi bila konfigurasi PHPUnit tetap dipakai.
- Test suite tidak dijalankan pada audit ini. Laporan sebelumnya (`docs/diagnosis_flutter_sdk_sos.md`, `docs/redesign_ui_ux_alur_sos.md`) mencatat Flutter/Dart command menggantung tanpa output. Kondisi itu perlu diselesaikan dan seluruh hasil harus diulang sebelum release. Status test historis tidak dianggap sebagai hasil test saat ini.
- Belum terlihat test end-to-end yang menyatukan browser, Laravel aktif, permission geolocation, upload file, dan navigasi admin. Ini rekomendasi cakupan lanjutan, bukan klaim bahwa endpoint unit/feature tidak diuji.

## 8. Daftar temuan berdasarkan prioritas

### Critical

Tidak ada masalah kritis yang dapat dipastikan dari pemeriksaan source-only ini.

### High

| Temuan | Bukti | Dampak/aksi |
|---|---|---|
| Konfigurasi lokal tidak cukup untuk deployment produksi | `lib/api_config.dart`, `frontend/lib/core/config/admin_api_config.dart`, `backend/config/cors.php` memakai localhost/HTTP dan origin localhost | Build yang tidak diberi URL production akan mencoba API localhost dari browser pengguna. Verifikasi pipeline deployment menggunakan HTTPS dan CORS origin eksplisit sebelum merilis. |
| Data publik dapat mencakup foto dan koordinat laporan serta metadata kandidat belum terverifikasi | `ReportController::publicReportData()`, route `report-photos`, `EvacuationPointCandidateController::candidateData()` | Pastikan klasifikasi privasi, persetujuan publikasi, dan kebijakan kandidat sebelum endpoint publik digunakan lebih luas. Saat ini ini risiko desain publikasi, bukan bukti kebocoran data terlarang. |

### Medium

| Temuan | Bukti | Rekomendasi |
|---|---|---|
| File UI dan controller sangat besar | Ukuran file tercantum pada bagian kualitas Flutter/Laravel | Refactor bertahap per tanggung jawab dengan test perilaku; hindari rewrite besar. |
| Token sesi disimpan lewat SharedPreferences pada Flutter Web | `lib/auth_state.dart` membaca/menulis `auth_token` | Evaluasi threat model XSS, CSP, masa berlaku dan pencabutan token sebelum deployment. Jangan mengganti mekanisme sesi tanpa rancangan kompatibilitas. |
| Flutter SDK validation saat ini tidak stabil | Laporan diagnosis/redesign sebelumnya mencatat `analyze`, `test`, dan `build` macet | Pulihkan SDK/toolchain lalu jalankan seluruh suite untuk root dan `frontend/`; simpan exit code dan output. |
| Dokumentasi tidak menggambarkan setup project saat ini | README root/frontend masih starter; `backend/README.md` menyatakan migrations belum dijalankan | Buat panduan run, test, build/deploy untuk tiga package dan perbarui asumsi skema dengan hati-hati. |
| Endpoint kandidat publik mengirim metadata lengkap | `EvacuationPointCandidateController::candidateData()` | Putuskan kebutuhan publik per field; bila API harus tetap publik, beri label/status yang kuat dan jangan membiarkan consumer menganggapnya operasional. |

### Low

| Temuan | Bukti | Rekomendasi |
|---|---|---|
| Default metadata web masih berlabel template | `web/index.html`, manifest root dan README menggunakan nama/deskripsi starter | Perbarui judul, deskripsi, dan branding sebagai pekerjaan polish terpisah. |
| Dua API client mempunyai kebijakan timeout/error yang berbeda | Root `ApiClient` (15 detik) dan `frontend` `AdminApiClient` (20 detik) | Dokumentasikan perbedaan yang disengaja atau konsolidasikan kontrak hanya bila package tetap dapat dipisah dengan aman. |

## 9. Rekomendasi bertahap

1. **Sebelum rilis:** pastikan API URL HTTPS dan CORS production benar; putuskan foto/koordinat/data kandidat mana yang boleh publik.
2. **Pulihkan QA:** selesaikan kondisi Flutter SDK, jalankan `dart format`, `flutter analyze --no-pub`, test relevan, dan build web dari root serta `frontend/`; jalankan suite Laravel dari `backend/` memakai konfigurasi test.
3. **Dokumentasi:** ganti README starter dengan arsitektur singkat, cara menjalankan setiap package, konfigurasi API deployment, dan perintah test.
4. **Refactor incremental:** mulai dari file paling besar yang sering berubah; pisahkan widget/sections dan orchestration tanpa mengubah API atau desain.
5. **Hardening lanjutan:** review penyimpanan token web, CSP/XSS, akses file report, pagination/public field allowlist, dan logging error secara terstruktur.
6. **Observabilitas/performa:** ukur waktu API, request tile, ukuran/decoder foto, dan jumlah admin sebelum optimasi yang lebih luas.

## 10. Metode dan batasan audit

Struktur repository, manifest, test, routes, controller/model, migration/config, dokumentasi, dan area Flutter utama diperiksa secara statis. Tidak ada kode, konfigurasi, database, migration, atau `.env` yang diubah. Tidak ada package ditambahkan. Audit ini bukan code review baris demi baris untuk setiap file, penetration test, profiling runtime, atau pengujian integrasi live; temuan yang bergantung pada perilaku runtime ditandai sebagai risiko/rekomendasi.
