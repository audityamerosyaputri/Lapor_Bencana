# Diagnosis Kendala Flutter SDK untuk Pengujian SOS

**Tanggal:** 5 Desember 2026

## Ringkasan diagnosis

Penyebab utama perintah Flutter yang tampak menggantung adalah batas akses sandbox: Flutter SDK berada di `C:\flutter`, di luar workspace yang dapat ditulis. Flutter perlu membuka lock/cache SDK dengan akses tulis. Pemanggilan Flutter tool secara langsung mengembalikan pesan bahwa `C:\flutter\bin\cache\lockfile` tidak dapat dibuka; wrapper `flutter.bat` berulang mencoba mengambil lock dan tidak menampilkan kegagalan itu dengan jelas.

Setelah perintah dijalankan dengan akses SDK yang diizinkan, Flutter CLI dan seluruh pemeriksaan yang diminta berjalan. Jadi kode SOS bukan penyebab hang.

## Kondisi SDK dan akses

- Flutter SDK: `C:\flutter`, Flutter **3.47.2 stable**, revision `d3b14c8769`.
- Dart SDK: **3.13.2**.
- `flutter --version` dan `flutter doctor -v` di sandbox biasa tidak memberi output setelah lebih dari 40 detik. Setelah akses SDK diizinkan, keduanya selesai normal.
- Pemanggilan `flutter_tools.snapshot` secara langsung di sandbox menghasilkan: Flutter tidak dapat membuka `C:\flutter\bin\cache\lockfile` dan meminta izin baca/tulis pada SDK.
- Lock file SDK tersedia, tetapi saat diperiksa bisa dibuka secara eksklusif setelah perintah berhenti. Tidak ada bukti file lock sedang dipegang proses lain.
- Ada empat proses Dart yang telah berjalan sebelum diagnosis dimulai. Pemeriksaan detail command line ditolak Windows (`Access denied`); tidak ada bukti yang menghubungkan proses tersebut ke hang. Proses lama tidak dihentikan.
- Git menolak pembacaan SDK dalam konteks sandbox dengan pesan `dubious ownership` karena pemilik direktori `C:\flutter` berbeda dari akun proses sandbox. Uji `safe.directory` per proses tidak mengatasi kegagalan pembukaan cache SDK. Konfigurasi Git global tidak diubah.

## Telemetry

Analisis Dart langsung sebelumnya mencetak `No issues found`, tetapi keluar dengan kode 1 ketika mencoba memperbarui file sesi telemetry di `C:\Users\ASUS\AppData\Roaming\.dart-tool\dart-flutter-telemetry-session.json`; operasi metadata ditolak oleh sandbox. Itu merupakan masalah terpisah yang memengaruhi exit code analisis Dart langsung.

Sesuai permintaan, telemetry dinonaktifkan menggunakan konfigurasi resmi Flutter:

```text
flutter config --no-analytics
```

Perintah selesai dan menampilkan **Analytics reporting disabled**. Setelah telemetry dinonaktifkan, Flutter masih menggantung saat dijalankan di sandbox, kemudian berhasil saat akses tulis SDK diberikan. Ini mengonfirmasi telemetry bukan penyebab utama hang Flutter CLI.

## Hasil pemeriksaan dan pengujian

| Perintah | Hasil |
|---|---|
| `flutter --version` tanpa akses SDK | Menggantung tanpa output lebih dari 40 detik; dihentikan. |
| `flutter doctor -v` tanpa akses SDK | Menggantung tanpa output lebih dari 40 detik; dihentikan. |
| `flutter --version` dengan akses SDK | **Exit 0** — Flutter 3.47.2, Dart 3.13.2. |
| `flutter doctor -v` dengan akses SDK | **Exit 0**. Flutter, Windows, Android toolchain, Chrome, device, dan network terdeteksi. Visual Studio tidak terpasang; itu hanya diperlukan untuk build aplikasi Windows desktop, bukan Flutter Web. |
| `flutter analyze --no-pub` | **Exit 0** — `No issues found!` (14,1 detik). |
| `flutter test --no-pub test/sos_completion_api_test.dart` | **Exit 0** — 8 test lulus. |
| `flutter build web --no-pub` | **Exit 0** — `Built build\web` (94,3 detik). |

Build menampilkan peringatan dry-run WebAssembly karena beberapa file menggunakan `dart:html`, termasuk halaman pelengkapan SOS. Build Web standar tetap berhasil; opsi build WebAssembly tidak diminta dan tidak diubah.

## Tindakan dan batas perubahan

- Menonaktifkan telemetry memakai `flutter config --no-analytics`.
- Menjalankan Flutter CLI dengan akses yang dibutuhkan ke SDK di luar workspace.
- Tidak mengubah kode fitur, backend, database, migration, `.env`, konfigurasi Git global, atau project mobile.
- Analyze dan test menggunakan `--no-pub`; tidak ada package yang diperbarui.
- Build menulis output yang diminta ke `build/web`.

## Kesimpulan

Masalah utamanya adalah **akses tulis ke Flutter SDK di luar workspace**, bukan lock yang terbukti dipegang proses lain. Telemetry menimbulkan exit code gagal pada pemanggilan Dart langsung, tetapi bukan sebab utama Flutter CLI menggantung. Dengan akses SDK yang tepat, analyze, test SOS, dan build web semuanya lulus.
