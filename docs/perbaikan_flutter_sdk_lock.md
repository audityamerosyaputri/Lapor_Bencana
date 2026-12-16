# Diagnosis dan Perbaikan Flutter SDK Lock

**Tanggal pemeriksaan:** 5 Desember 2026  
**Project:** Lapor Bencana (Flutter Web)

## Penyebab

Flutter SDK yang dipakai project adalah `C:\flutter`. `Get-Command flutter -All` dan `where.exe flutter` hanya menemukan executable/wrapper di `C:\flutter\bin`; tidak ditemukan instalasi kedua pada PATH atau direktori tingkat atas `C:\` dan `C:\Users\ASUS` yang diperiksa. Versi SDK berhasil dibaca sebagai Flutter 3.47.2 stable, Dart 3.13.2.

File `C:\flutter\bin\cache\lockfile` memang ada (0 byte). ACL Windows pada SDK, cache, dan file memberi `Authenticated Users` hak `Modify`; pemiliknya akun ASUS. Tidak ada masalah ACL NTFS yang perlu diperbaiki.

Penyebab utama perintah tanpa output di sesi Codex adalah batas sandbox: SDK berada di luar workspace yang dapat ditulis, sehingga pembukaan lockfile untuk akses baca/tulis ditolak sebagai `Access denied`. Ini dibuktikan dengan uji buka file tanpa menulis isi, lalu Flutter berhasil berjalan ketika diberi akses SDK yang diperlukan. Jadi ini bukan lockfile basi yang perlu dihapus.

Ada pula ketidakcocokan identitas Git: SDK dimiliki `ASUS`, sementara proses sandbox berjalan sebagai `CodexSandboxOffline`. Git menolak repository SDK dengan `dubious ownership`. Perintah Flutter pengujian dijalankan dengan `safe.directory=C:/flutter` hanya pada environment proses. Konfigurasi Git global dan file SDK tidak diubah.

## Proses yang diperiksa

Pada pemeriksaan awal tidak ada proses Flutter/Dart aktif. Pemeriksaan berikutnya menemukan proses Dart lama yang merupakan daemon IDE, bukan proses build yang tertinggal:

| PID | Proses | Command line | Penilaian |
|---:|---|---|---|
| 1912 | `dart.exe` | `tooling-daemon --machine` | Daemon tooling IDE |
| 20956 | `dart.exe` | `language-server --protocol=lsp --client-id=VS-Code` | Dart language server VS Code |
| 14980 | `dart.exe` | `devtools --machine --allow-embedding` | Dart DevTools IDE |
| 27012 | `dart.exe` | Flutter tool `daemon` | Daemon Flutter IDE |

Keempat proses memiliki parent process IDE dan masih merespons. Ketika perintah Flutter dijalankan dengan akses SDK, test dan build selesai saat proses tersebut tetap aktif. Tidak ada bukti mereka menahan lockfile, sehingga tidak ada proses yang dihentikan.

## Perbaikan

Tidak diperlukan perubahan ACL, penghapusan lockfile, penghapusan cache, atau instalasi ulang SDK. Solusi untuk sesi pemeriksaan ini adalah memberi Flutter akses ke direktori SDK di luar workspace dan menetapkan safe.directory sementara pada proses Flutter. Tidak ada konfigurasi persisten atau file SDK yang diubah.

Untuk menjalankan dari terminal yang tidak memiliki pembatasan sandbox, gunakan Flutter yang sama (`C:\flutter\bin\flutter.bat`). Jika Git tetap menolak ownership pada akun tersebut, tandai SDK sebagai safe directory hanya setelah memastikan path-nya benar; jangan menghapus lockfile.

## Hasil pengujian

Semua perintah dijalankan terpisah dari direktori project dengan environment Git sementara yang disebut di atas.

| Perintah | Hasil |
|---|---|
| `flutter --version` | **Lulus**, exit code 0. Flutter 3.47.2 stable; Dart 3.13.2. |
| `flutter analyze` | **Selesai**, exit code 1 karena 10 warning lint. Tidak ada error analyzer. Warning berupa field/deklarasi tidak terpakai, termasuk tiga field di `home_page.dart`, tiga helper di `disaster_map_page.dart`, dan deklarasi tidak terpakai di `report_detail_page.dart` serta `report_flow_page.dart`. Tidak diperbaiki karena bukan bagian diagnosis lock. Durasi 46,3 detik. |
| `flutter test test/safety_map_logic_test.dart` | **Lulus**, exit code 0; 5 test passed. Mencakup urutan jarak, kapasitas null, okupansi lebih dari kapasitas, koordinat kosong, dan format koordinat tidak valid. |
| `flutter build web --no-pub` | **Lulus**, exit code 0; `Built build\web` dalam 113,7 detik. Flutter mencetak peringatan dry-run Wasm tentang import `dart:html` pada beberapa file dan peringatan flag `record-use` yang tidak lagi diperlukan. Build Web standar tetap berhasil. |

## Kesimpulan

Hambatan yang terlihat seperti SDK hang disebabkan oleh akses sandbox ke lockfile SDK di luar workspace, ditambah pemeriksaan ownership Git pada instalasi Flutter. Tidak terbukti ada proses Dart yang mengunci file. SDK tunggal dapat digunakan, test terpilih lulus, dan build Web berhasil. Analyzer selesai tetapi mengembalikan status nonzero karena warning lint yang perlu ditangani terpisah bila diinginkan.
