Aset ilustrasi Lapor Bencana

Isi:
- icon_gempa.png
- icon_banjir.png
- icon_gunung_api.png
- icon_tanah_longsor.png
- icon_puting_beliung.png
- icon_kebakaran_hutan.png
- icon_cuaca_ekstrem.png
- icon_lainnya.png

Salin folder images ke:
assets/images/

Contoh pemanggilan Flutter:
Image.asset(
  'assets/images/icon_gempa.png',
  fit: BoxFit.contain,
)

Pastikan aset didaftarkan di pubspec.yaml, misalnya:
flutter:
  assets:
    - assets/images/
