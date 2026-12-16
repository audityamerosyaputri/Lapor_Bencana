# Perbaikan Warning Flutter

**Tanggal:** 5 Desember 2026  
**Versi:** Flutter 3.47.2, Dart 3.13.2

## Warning awal

`flutter analyze` sebelum perubahan selesai dengan exit code 1 dan melaporkan sepuluh warning berikut:

| # | Lokasi saat analyzer dijalankan | Warning |
|---:|---|---|
| 1 | `lib/home_page.dart:31:27` | The value of the field `_publicReports` isn't used (`unused_field`). |
| 2 | `lib/home_page.dart:35:8` | The value of the field `_publicReportsLoading` isn't used (`unused_field`). |
| 3 | `lib/home_page.dart:37:11` | The value of the field `_publicReportsError` isn't used (`unused_field`). |
| 4 | `lib/home_page.dart:134:21` | The declaration `_mapReportFromDraft` isn't referenced (`unused_element`). |
| 5 | `lib/home_page.dart:1213:7` | The declaration `_SimulationPill` isn't referenced (`unused_element`). |
| 6 | `lib/map/disaster_map_page.dart:1186:8` | The declaration `_isActiveNeed` isn't referenced (`unused_element`). |
| 7 | `lib/map/disaster_map_page.dart:1191:10` | The declaration `_needIcon` isn't referenced (`unused_element`). |
| 8 | `lib/map/disaster_map_page.dart:1193:10` | The declaration `_needQuantity` isn't referenced (`unused_element`). |
| 9 | `lib/report_detail_page.dart:1077:10` | The declaration `_metric` isn't referenced (`unused_element`). |
| 10 | `lib/report_flow_page.dart:312:8` | The declaration `_isCoordinateOnlyLocation` isn't referenced (`unused_element`). |

Baris di atas adalah posisi pada hasil analyzer sebelum perbaikan; baris setelahnya bergeser karena deklarasi dihapus.

## Perbaikan

- **`lib/home_page.dart`:** menghapus tiga field state publik yang tidak pernah dibaca. Panggilan `fetchPublicReports()` saat halaman dibuka tetap dipertahankan agar perilaku request yang telah ada tidak berubah; hasilnya memang tidak memiliki consumer pada halaman ini. Menghapus `_mapReportFromDraft` beserta pemetaan gambar/status yang hanya dipakai olehnya, dan widget `_SimulationPill` yang tidak pernah digunakan.
- **`lib/map/disaster_map_page.dart`:** menghapus helper kebutuhan bantuan `_isActiveNeed`, `_needIcon`, dan `_needQuantity` yang tidak pernah dipanggil pada halaman peta bencana. Helper sejenis yang memang digunakan pada halaman lain tidak diubah.
- **`lib/report_detail_page.dart`:** menghapus helper widget `_metric` yang tidak direferensikan.
- **`lib/report_flow_page.dart`:** menghapus helper `_isCoordinateOnlyLocation` pada state halaman yang tidak menggunakannya. Helper lain dengan nama serupa pada state unggah laporan tetap ada dan tetap digunakan untuk validasi input.

Perubahan hanya menghapus deklarasi privat yang terbukti tidak direferensikan. Tidak ada perubahan backend, database, `.env`, halaman admin, UI yang digunakan, atau aturan bisnis.

## Hasil pengujian akhir

Perintah dijalankan terpisah. Exit code dicatat dari proses Flutter sebenarnya.

| Perintah | Exit code | Hasil |
|---|---:|---|
| `flutter analyze` | 0 | `No issues found!` |
| `flutter test test/safety_map_logic_test.dart` | 0 | 5 test lulus. |
| `flutter build web --no-pub` | 0 | Build selesai: `Built build\web`. |

Build menampilkan informasi dry-run Wasm terkait import `dart:html` pada modul Web serta flag `record-use` yang sudah menjadi default. Peringatan tersebut bukan kegagalan build; output Web berhasil dibuat.

## Catatan eksekusi

Flutter SDK berada di `C:\flutter`, di luar batas workspace sandbox. Perintah dijalankan dengan akses SDK yang diperlukan serta `safe.directory=C:/flutter` hanya dalam environment proses karena ownership SDK berbeda pada akun sandbox. Tidak ada konfigurasi Git global atau file SDK yang diubah.
