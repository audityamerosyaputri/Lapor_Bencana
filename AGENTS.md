# Pedoman Engineering Lapor Bencana

Pedoman ini berlaku untuk Flutter website utama di root, dashboard Flutter admin di `frontend/`, dan Laravel API di `backend/`. Baca struktur dan kontrak yang sudah ada sebelum mengubah file.

## Prinsip perubahan

- Setiap perubahan harus menyelesaikan kebutuhan nyata dan memiliki alasan teknis yang dapat dijelaskan.
- Jangan membuat kode hanya agar pekerjaan terlihat selesai, UI generik berulang, abstraksi yang tidak dibutuhkan, placeholder untuk fitur yang seharusnya berfungsi, atau data contoh yang tampak seperti data nyata.
- Data simulasi harus tetap diberi label simulasi. Jangan mengarang identitas, koordinat, kapasitas, kontak, atau status operasional.
- Jangan menyatakan perubahan berhasil tanpa hasil verifikasi yang benar-benar dijalankan.
- Pahami pemanggil, route, model, API, dan test terkait sebelum mengubah implementasi. Pilih perubahan terkecil yang memenuhi kebutuhan.
- Pisahkan tampilan, business logic, akses API, dan penyimpanan sesuai struktur yang sudah ada. Buat komponen bersama hanya bila ada pemakaian bersama yang nyata.
- Pertahankan kontrak API dan fitur lama. Perubahan kontrak harus memiliki alasan teknis dan persetujuan yang sesuai.

## Clean code dan struktur

- Gunakan nama file, tipe, variabel, dan fungsi yang menyatakan maksudnya.
- Hindari duplikasi dan fungsi/widget/controller yang menanggung terlalu banyak tanggung jawab.
- Ikuti formatter dan konvensi pada package yang sedang dikerjakan.
- Hindari refactor besar sebagai bagian dari perbaikan kecil. Dokumentasikan perubahan lintas modul yang memang diperlukan.

## Performa

### Flutter

- Hindari rebuild luas yang tidak diperlukan; pisahkan state lokal bila itu membuat perubahan lebih kecil dan jelas.
- Batasi dan tangani request jaringan, pagination, serta error sesuai perilaku API.
- Hindari memuat atau mendekode gambar besar berulang kali; gunakan ukuran/preview yang sesuai.
- Jangan menjalankan pekerjaan berat di UI thread.

### Laravel

- Gunakan eager loading ketika relasi ditampilkan bersama data daftar untuk mencegah N+1.
- Gunakan pagination dan batas input untuk endpoint koleksi.
- Hindari query, notifikasi, atau pemrosesan berulang yang tidak perlu.

## Security dan data

- Validasi input di backend; validasi frontend hanya untuk pengalaman pengguna.
- Terapkan autentikasi, role, dan kepemilikan data pada setiap endpoint yang memerlukannya.
- Jangan mengekspos token, kredensial, atau informasi sensitif di log, respons, maupun source code.
- Validasi tipe dan ukuran upload di backend. Jangan percaya nama file atau MIME dari browser saja.
- Jangan mengubah keamanan autentikasi, CORS, storage, atau konfigurasi environment tanpa alasan teknis.
- Perlakukan database aktif dan file pengguna sebagai data penting. Gunakan operasi terbatas, transaksi, dan pemeriksaan relasi yang sesuai.
- Jangan membuka atau mengubah `.env` kecuali pengguna secara eksplisit meminta dan mengizinkan tugas tersebut.
- Dilarang menjalankan `migrate:fresh`, `migrate:refresh`, `db:wipe`, atau menghapus data pengguna/laporan tanpa persetujuan eksplisit yang spesifik.
- Jangan menghapus migration lama atau mengubah project mobile milik pihak lain.

## QA dan testing

Jalankan perintah dari package yang benar. Flutter root dan Flutter admin adalah package terpisah; Laravel dijalankan dari `backend/`.

### Flutter

Untuk perubahan Flutter, format file yang diubah dan jalankan pemeriksaan yang relevan:

```text
dart format <file-yang-diubah>
flutter analyze --no-pub
flutter test --no-pub <test-yang-relevan>
flutter build web --no-pub
```

Jalankan perintah sesuai package terdampak (`.` atau `frontend/`). Jika perintah macet atau keluar gagal, catat perintah, durasi, output, dan exit code; jangan menyebutnya lulus.

### Laravel

- Jalankan PHPUnit/Pest yang relevan dari `backend/` setelah memastikan test memakai database test yang terisolasi.
- Periksa validasi, status HTTP, autentikasi, role, kepemilikan, transaksi, dan regresi API terkait.
- Jangan menjalankan test atau artisan command yang menulis ke database aktif tanpa otorisasi yang jelas.

## Laporan dan dokumentasi

- Dokumentasikan perubahan yang memengaruhi API, skema, alur pengguna, atau prosedur operasional.
- Bedakan fakta yang diperiksa, inferensi, dan hal yang belum diuji.
- Catat perintah dan hasil aktual. Jangan menyimpulkan keberhasilan dari output parsial.
