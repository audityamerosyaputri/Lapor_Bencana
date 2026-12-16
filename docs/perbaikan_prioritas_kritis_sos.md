# Perbaikan Prioritas Kritis untuk SOS

## Ringkasan temuan

Sebelum perbaikan, alur SOS Flutter mengirim laporan melalui `POST /api/reports`, sama seperti laporan biasa. Endpoint `ReportController::store` tidak mengambil prioritas dari payload (ini sudah mencegah klien mengatur prioritas), lalu kolom `reports.priority` memakai default database `sedang`. Karena backend tidak memiliki penanda SOS tersendiri, laporan SOS awal tersimpan sebagai Sedang. Endpoint pelengkapan mengenali SOS dari judul dan deskripsi tetap, dan sengaja tidak memperbarui prioritas.

Halaman Manajemen Laporan dan detail admin sudah membaca nilai `priority` dari API dan menampilkan label/filter berdasarkan nilai tersebut. Jadi sumber masalahnya adalah saat pembuatan/penyimpanan, bukan badge admin.

## Perubahan

- Menambahkan `POST /api/reports/sos`, tetap dalam middleware `auth:sanctum` dan role `masyarakat`. Route khusus membedakan sumber SOS tanpa memakai kategori atau flag yang dikirim klien.
- Backend menetapkan `is_sos=true` dan `priority=kritis` ketika membuat laporan melalui route tersebut. Field `priority` dan `is_sos` dari klien tidak dipakai untuk keputusan ini.
- Route laporan biasa tetap menetapkan prioritas `sedang` seperti default yang berlaku. Kategori Bencana Lainnya saja tidak menjadikan laporan SOS. Signature teks SOS juga ditolak pada route biasa agar laporan biasa tidak dapat menyamar sebagai penanda legacy SOS.
- Menambahkan migration aditif untuk `reports.is_sos` dengan default `false`. Migration hanya menambah kolom; tidak mengubah prioritas maupun mengisi ulang data laporan lama. Laporan SOS lama tetap dikenali endpoint pelengkapan melalui signature teks lama.
- Mengubah Flutter SOS agar mengirim ke `/reports/sos`. Helper laporan biasa tetap mengirim ke `/reports`.
- Menambahkan `priority` ke payload report standar API; API pembuatan, detail pemilik, serta API admin kini menyampaikan nilai yang sama dari database. Admin list/detail yang sudah memakai field itu menampilkan Kritis dan filter prioritas tetap menggunakan nilai API.
- Pelengkapan SOS tetap tidak menerima/menerapkan perubahan prioritas; test mengirim payload berisi prioritas rendah dan memastikan laporan tetap Kritis.

## File yang diubah

- `backend/routes/api.php`
- `backend/app/Http/Controllers/ReportController.php`
- `backend/app/Models/Report.php`
- `backend/database/migrations/2026_12_05_110000_add_is_sos_to_reports_table.php` (migration baru)
- `backend/tests/Feature/AdminReportPriorityApiTest.php`
- `backend/tests/Feature/SosReportCompletionApiTest.php`
- `lib/services/report_submission_api.dart`
- `lib/sos/sos_page.dart`
- `test/sos_flow_controller_test.dart`

## Pengujian

Test backend menggunakan SQLite in-memory sesuai konfigurasi PHPUnit; tidak menyentuh database aktif. Migration tidak dijalankan pada database aplikasi.

| Perintah | Hasil |
|---|---|
| `php artisan test --filter=AdminReportPriorityApiTest` | Lulus, 9 test, 38 assertion. Meliputi prioritas SOS, manipulasi payload, nilai API admin, default laporan biasa, dan kategori Bencana Lainnya. |
| `php artisan test --filter=SosReportCompletionApiTest` | Lulus, 7 test, 51 assertion. Prioritas Kritis tetap sama sebelum/sesudah pelengkapan; status juga tidak berubah. |
| `php artisan test --filter=ReportApiTest` | Lulus, 13 test, 60 assertion. Regresi endpoint laporan biasa. |
| `dart format lib/services/report_submission_api.dart lib/sos/sos_page.dart test/sos_flow_controller_test.dart` | Exit code 0; 3 file diperiksa, tidak ada perubahan format. |
| `dart analyze lib/services/report_submission_api.dart lib/sos/sos_page.dart test/sos_flow_controller_test.dart` | Lulus, `No issues found!`, exit code 0. |
| `flutter test test/sos_flow_controller_test.dart` | Tidak selesai: proses tidak mengeluarkan output selama sekitar 25 detik dan dihentikan. Proses Dart PID 2676 yang mulai bersamaan masih terlihat; penghentian proses mendapat `Access is denied`. Test Flutter **belum terverifikasi**. |

## Migration

Migration diperlukan untuk penanda permanen yang membedakan laporan SOS dari laporan biasa tanpa bergantung pada kategori atau teks. Migration baru menambahkan `is_sos BOOLEAN NOT NULL DEFAULT false`; tidak dijalankan pada database aktif. Jalankan setelah ditinjau dengan `php artisan migrate` dari folder `backend`.

Data laporan yang sudah ada tidak diubah dan tidak otomatis dinaikkan prioritasnya. Penanda bernilai false untuk data lama; endpoint pelengkapan masih menerima signature SOS lama yang telah digunakan aplikasi.

## Kesimpulan

Prioritas SOS baru sekarang ditentukan backend saat insert dan dikirimkan ke API/admin dari data tersimpan. Laporan biasa tetap Sedang, termasuk kategori Bencana Lainnya. Seluruh test backend terarah lulus. Test Flutter untuk submit SOS belum dapat dinyatakan lulus karena runner tertahan oleh kondisi proses/SDK dan gagal dihentikan karena akses ditolak.


