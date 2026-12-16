# Perbaikan Fitur “Gunakan Lokasi Saya” — Peta Siaga

**Tanggal:** 5 Desember 2026

## Penyebab

Handler tombol di `DisasterMapPage` sudah memanggil Geolocation API, memvalidasi koordinat, menyimpan koordinat ke state, dan memindahkan kamera melalui `OsmMapController.moveTo`. Pemanggilan `navigator.geolocation.getCurrentPosition()` juga meminta izin browser melalui alur izin standar Geolocation API.

Masalahnya, koordinat pengguna tidak diteruskan ke `OsmMapView`. View hanya menerima marker lokasi fokus laporan (`selectedLocation`) dan marker laporan/titik evakuasi. Karena itu kamera dapat berpusat ke pengguna, tetapi marker posisi pengguna tidak pernah dibuat.

## Perbaikan

- `DisasterMapPage` kini meneruskan `_userLocation` ke parameter `userLocation` pada `OsmMapView`. Saat koordinat valid diterima, pemindahan kamera tetap berlangsung ke zoom 13. State yang diperbarui juga membuat daftar jarak titik evakuasi dihitung ulang.
- `OsmMapView` kini menggambar marker biru “Lokasi Anda” secara terpisah dari marker fokus lokasi laporan dan marker evakuasi. Marker berada di atas layer laporan dan titik evakuasi, serta dilengkapi tooltip dan label aksesibilitas.
- Penanganan Geolocation API sekarang membedakan izin ditolak, posisi tidak tersedia, dan timeout. Masing-masing menampilkan pesan yang sesuai; pesan umum tetap menjelaskan kebutuhan HTTPS atau localhost bila browser menolak akses lokasi.
- Indikator loading tombol yang sudah ada dipertahankan selama permintaan lokasi berlangsung.

## File yang diubah

- [disaster_map_page.dart](../lib/map/disaster_map_page.dart)
- [osm_map_view.dart](../lib/map/osm_map_view.dart)
- [map_location_services.dart](../lib/map/map_location_services.dart)
- [osm_map_view_test.dart](../test/osm_map_view_test.dart)

Tidak ada perubahan backend, database, data kandidat/laporan, alur autentikasi, atau fitur peta lainnya.

## Hasil pengujian

| Perintah | Hasil |
|---|---|
| `flutter analyze` | Exit code 0 — tidak ada issue |
| `flutter test test/osm_map_view_test.dart test/safety_map_logic_test.dart` | Exit code 0 — 6 test lulus, termasuk pemeriksaan marker posisi pengguna dan 5 test logika jarak/kapasitas |
| `flutter build web --no-pub` | Exit code 0 — build web berhasil |

Build mengeluarkan peringatan dry-run Wasm karena beberapa bagian aplikasi memakai `dart:html`. Target JavaScript tetap berhasil dibangun. Bundle berisi aset CanvasKit lokal; bootstrap tetap mengarahkan renderer ke `canvaskit/`.

Test widget membuktikan marker dibuat ketika koordinat diteruskan ke view. Izin browser, koordinat perangkat nyata, timeout perangkat, serta perpindahan kamera aktual masih perlu diuji langsung di Chrome dengan izin lokasi yang diberikan. Hasil ini tidak mengklaim pengujian perangkat nyata tersebut sudah dilakukan.

## Status

Perbaikan dan pemeriksaan otomatis selesai. Peta siap diuji langsung di Chrome; pastikan izin lokasi situs diizinkan ketika tombol ditekan. Jika izin pernah ditolak, ubah izin situs di pengaturan browser lalu coba kembali.
