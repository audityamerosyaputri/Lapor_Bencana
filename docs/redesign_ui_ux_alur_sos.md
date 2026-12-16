# Redesign UI/UX Alur SOS

**Tanggal:** 5 Desember 2026

## Ringkasan

Redesign presentasi alur SOS dilakukan pada tombol Beranda, layar countdown dan konfirmasi pengiriman, serta formulir pelengkapan SOS. Controller alur, endpoint, field request, autentikasi, navigasi, dan pemrosesan data tidak diubah.

## Perubahan tampilan

- Tombol SOS Beranda memakai warna merah darurat, ikon SOS, label yang diminta, dan keterangan singkat bahwa laporan mengirim lokasi. Tombol laporan biasa dan komponen Beranda lainnya tidak diubah.
- Layar SOS memakai latar netral, kartu putih, hierarki judul yang lebih jelas, dan countdown angka besar dengan transisi `AnimatedSwitcher` tanpa package tambahan.
- Status GPS, pengiriman, kegagalan, serta tombol pembatalan dibuat lebih mudah dikenali. Teks mojibake pada indikator tunggu diganti dengan teks yang benar.
- Konfirmasi menampilkan nomor laporan, label prioritas KRITIS, dan koordinat yang diterima browser. Tampilan sukses tetap hanya muncul ketika controller menerima ID dan nomor laporan dari respons backend.
- Form pelengkapan menampilkan penanda bagian, heading berikon untuk jenis bencana, kondisi, bantuan, keterangan, dan foto. Kategori tetap kosong sampai pengguna memilih sendiri dari kategori aktif API.
- Foto yang dipilih mendapat preview thumbnail dan tetap dapat dihapus sebelum disimpan. Pembatasan format, ukuran, dan jumlah foto tidak diubah.
- Tombol kirim memiliki label dan bentuk yang lebih jelas, sementara tombol melewati formulir tetap tersedia.

## Alur dan kontrak yang dipertahankan

- Countdown 5 detik, pembatalan sebelum request dimulai, pengambilan GPS, serta validasi koordinat tetap di `SosFlowController`.
- Pengiriman awal tetap memakai `POST /api/reports/sos` melalui `submitSosReportFields`.
- Pelengkapan tetap memakai ID laporan yang sama pada `POST /api/reports/{report}/sos-details`; tidak ada pembuatan laporan baru.
- Kategori tetap dimuat dari `/disaster-categories`; tidak ada ID kategori yang ditambahkan atau dipilih otomatis.
- Penanganan 401/403/404/422, kegagalan jaringan, pencegahan submit berulang, dan opsi kembali ke Beranda tetap ada.
- Backend, database, endpoint, migrasi, serta project mobile tidak diubah.

## File yang diubah

- `lib/home_page.dart`
- `lib/sos/sos_page.dart`
- `lib/sos/sos_completion_page.dart`
- `docs/redesign_ui_ux_alur_sos.md`

## Pengujian

Perintah dijalankan satu per satu dari root project. Tiap perintah Flutter tidak mengeluarkan output selama sekitar 30 detik. Sesi perintah yang macet dihentikan dengan Ctrl+C; exit code yang terlihat setelah dihentikan adalah 1. Ini bukan hasil lulus.

| Perintah | Hasil |
|---|---|
| `dart format lib/home_page.dart lib/sos/sos_page.dart lib/sos/sos_completion_page.dart` | Menggantung tanpa output; dihentikan setelah kira-kira 60 detik, exit code 1. |
| `flutter analyze --no-pub` | Menggantung tanpa output selama 30 detik; dihentikan, exit code 1. |
| `flutter test --no-pub test/sos_flow_controller_test.dart test/sos_completion_api_test.dart` | Menggantung tanpa output selama 30 detik; dihentikan, exit code 1. Test tidak dapat dinyatakan lulus. |
| `flutter build web --no-pub` | Menggantung tanpa output selama 30 detik; dihentikan, exit code 1. Build belum terverifikasi. |

Pemeriksaan proses menemukan beberapa proses `dart.exe` dari `C:\flutter\bin\cache\dart-sdk\bin\dart.exe`. Pengambilan command line proses melalui CIM ditolak dengan `Access denied`, sehingga asal masing-masing proses tidak dapat dipastikan. Tidak ada proses yang tidak teridentifikasi dihentikan.

## Status akhir dan batasan

Perubahan UI telah ditulis, tetapi format otomatis, analyze, test, dan build web belum dapat diverifikasi karena Flutter/Dart kembali menggantung tanpa output. Navigasi dan alur payload dipertahankan berdasarkan pemeriksaan kode; pengujian runtime/browser belum dilakukan. Sebelum rilis, jalankan ulang perintah Flutter setelah kendala SDK/proses Dart diselesaikan.
