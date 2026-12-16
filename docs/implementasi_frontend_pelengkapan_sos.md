# Implementasi Frontend Pelengkapan Informasi SOS

**Tanggal:** 5 Desember 2026

## Ringkasan

Halaman khusus Pelengkapan Informasi SOS sudah terhubung dari konfirmasi SOS terkirim yang ada. Halaman memakai ID report dari hasil pengiriman SOS, mengambil kategori aktif dari API, dan mengirim pelengkapan dengan `POST /api/reports/{report}/sos-details`. Alur laporan biasa dan backend tidak diubah.

## Perilaku yang diterapkan

- Konfirmasi SOS tetap menampilkan nomor laporan dan menawarkan tombol **Lengkapi Informasi**. Tombol membuka route khusus dengan ID report yang sama. Pengguna dapat memilih **Kembali ke Beranda** tanpa menghapus laporan awal atau melanjutkan ke halaman pelengkapan.
- Form meminta kategori eksplisit; kategori tidak diisi otomatis agar SOS tidak tanpa sengaja dikirim sebagai Banjir. Label pilihan dipetakan hanya ke kategori aktif yang diterima dari `/disaster-categories`, dan ID aktual dari API yang dikirim. Bila kategori yang sesuai tidak aktif/tersedia, opsi tersebut tidak ditampilkan.
- Kondisi yang dialami, ada/tidaknya korban, jumlah korban bila ada, kebutuhan bantuan, keterangan opsional, serta foto opsional tersedia pada form.
- Request menyertakan token login dan field backend yang disepakati: `category_id`, `victim_condition`, `has_victims`, `victim_count`, `needs[n]`, `additional_notes`, dan `photos[]` multipart. Tidak ada request create report dari halaman pelengkapan.
- Client memeriksa ID report pada respons sukses sebelum menampilkan konfirmasi. Tombol simpan dinonaktifkan selama request berlangsung. Respons 401, 403, 404, dan 422 menampilkan pesan yang sesuai; kegagalan server/jaringan tidak ditampilkan sebagai sukses.
- Foto pilihan dibatasi ke JPG/PNG/WEBP, maksimum 5 MB per file dan 10 pilihan. Backend menambahkan foto ke relasi yang ada dan menerapkan batas maksimal total 10 foto; halaman dibuka dari alur SOS yang baru membuat report tanpa foto.
- Konfirmasi penyimpanan menyediakan tindakan kembali ke Beranda atau membuka Riwayat.

## File yang dibuat atau diubah

- `lib/sos/sos_completion_page.dart` — formulir pelengkapan khusus dan status pemuatan/penyimpanan/hasil.
- `lib/services/sos_completion_api.dart` — pemetaan opsi kategori API, pembentukan field multipart, pengiriman endpoint dan pemetaan error.
- `test/sos_completion_api_test.dart` — test payload, kategori, route/API, validasi respons, serta error server/jaringan.

Route, tombol konfirmasi SOS, dan halaman SOS dasar telah tersedia di project dan tidak perlu diubah untuk menghubungkan halaman ini. Tidak ada backend, database, migration, `.env`, atau project mobile yang diubah.

## Pengujian

### Flutter SDK

Flutter ditemukan di `C:\flutter\bin\flutter.bat`; Dart SDK melaporkan versi 3.13.2. Empat proses Dart telah berjalan sebelum pemeriksaan ini. Pemeriksaan command line proses melalui Windows CIM ditolak dengan `Access denied`; proses lama tidak dihentikan. Satu proses Dart yang muncul saat menjalankan analyze dan tetap hidup setelah perintah dibatalkan (PID 15032) dihentikan karena merupakan proses yang dimulai oleh pemeriksaan ini.

| Perintah | Hasil |
|---|---|
| `flutter analyze` | Menggantung tanpa output lebih dari 45 detik; dihentikan. Tidak ada hasil analyze Flutter yang dapat diklaim. |
| `flutter test --no-pub test/sos_completion_api_test.dart` | Menggantung tanpa output lebih dari 40 detik; dihentikan. Test khusus belum berhasil dijalankan melalui Flutter. |
| `flutter test` | Tidak dijalankan penuh karena test runner khusus sudah tertahan pada kondisi SDK yang sama. |
| `flutter build web --no-pub` | Menggantung tanpa output lebih dari 40 detik; dihentikan. Build belum terverifikasi. |
| Dart `analyze` langsung pada tiga file terkait | Mencetak **No issues found**, tetapi proses keluar dengan kode 1 karena SDK gagal memperbarui `C:\Users\ASUS\AppData\Roaming\.dart-tool\dart-flutter-telemetry-session.json` (Windows `Access is denied`). Ini bukan hasil `flutter analyze` yang sukses. |
| `dart format` pada tiga file terkait | File terformat. Pemanggilan juga mencetak error telemetry yang sama setelah format selesai. |

Test khusus ditambahkan untuk memeriksa pemetaan enam label kategori ke kategori aktif server dan ID dinamis, payload sesuai field backend, penggunaan endpoint report yang sama, foto multipart, respons yang harus mengonfirmasi ID sama, serta error 401/403/404/422, server, dan jaringan. Test tersebut belum dapat dieksekusi karena Flutter test runner menggantung.

## Batas verifikasi

Tidak dilakukan pengujian browser/API live, sehingga alur kirim SOS nyata, navigasi visual, dan upload foto di Chrome belum dapat dinyatakan berhasil secara manual. Kode frontend memastikan respons sukses hanya diterima bila server mengembalikan ID report yang sama; backend sebelumnya sudah menguji bahwa endpoint pelengkapan memperbarui report itu tanpa membuat report baru serta menambahkan foto sambil mempertahankan foto lama.

Langkah verifikasi berikutnya adalah mengatasi kondisi Flutter SDK/akses telemetry di mesin pengembangan, lalu menjalankan ulang analyze, test khusus, seluruh test, dan build web. Setelah itu lakukan uji alur di Chrome dengan akun pengguna dan API lokal.
