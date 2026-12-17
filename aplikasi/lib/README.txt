LAPOR BENCANA - PEMBAGIAN FILE LIB

Paket ini disusun dari file main(2).dart yang kamu lampirkan.

CARA MEMASANG:
1. Backup folder lib lama terlebih dahulu, misalnya menjadi lib_backup.
2. Ekstrak folder lib dari ZIP ini.
3. Salin seluruh isi folder lib hasil ekstrak ke folder proyek Flutter kamu, sehingga main.dart berada di D:\FlutterProjects\lapor_bencana_app\lib\main.dart.
4. Jangan menghapus folder assets/images yang sudah ada.
5. Pastikan pubspec.yaml tetap mendaftarkan assets/images/.
6. Jalankan: dart format lib
7. Jalankan: flutter analyze
8. Jalankan: flutter run -d 260e1921

CATATAN:
- File dibagi menggunakan Dart part agar class/helper privat dari kode lama tetap dapat dipakai lintas file.
- Splash, onboarding, autentikasi, beranda, peta, kebutuhan, form laporan, detail, dan riwayat dipertahankan dari sumber.
- Halaman Bantuan dan Profil diganti mengikuti screenshot yang dikirim.
- Integrasi GPS, panggilan telepon, login, dan backend belum diaktifkan; beberapa tombol menampilkan dialog demo.
- Angka/nama profil merupakan data tampilan contoh dari sumber. Jangan anggap status verifikasi sebagai verifikasi server.
- Source yang dikirim mengandung beberapa penutup kurung berlebih pada RegisterPage/ReportSuccessPage/ReportDetailPage; bagian-bagian tersebut telah disesuaikan saat pemisahan, tetapi paket belum dapat diuji dengan Flutter SDK pada lingkungan penyusunan ini.
