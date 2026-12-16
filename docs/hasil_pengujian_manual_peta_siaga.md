# Hasil Pengujian Manual Peta Siaga di Chrome

**Tanggal:** 5 Desember 2026  
**Browser:** Google Chrome 158.0.8127.88, headless untuk pengambilan bukti  
**Frontend:** `http://127.0.0.1:8080/#/map`  
**Backend:** `http://127.0.0.1:8000/api`

## Ringkasan

Pengujian browser **tidak lulus**: Chrome memuat halaman HTML, tetapi Flutter tidak dapat memuat CanvasKit dari `www.gstatic.com`. Dua exception `Failed to fetch` terjadi saat bootstrap; aplikasi tetap berupa layar putih dan tidak membuat canvas Flutter. Karena itu kontrol Peta Siaga tidak muncul dan pengujian interaksi (lokasi, filter, detail, panduan) tidak dapat dilakukan. Saya tidak menyatakan fitur tersebut lulus berdasarkan pemeriksaan kode.

Port 8080 tidak memiliki listener saat pemeriksaan awal. Untuk menguji hasil build terakhir tanpa mengubah kode atau database, saya menyajikan `build/web` sementara di port 8080. Layanan HTTP kemudian menjawab. Backend pada port 8000 memberi respons untuk endpoint evakuasi dan kandidat.

## Hasil per langkah

| # | Pemeriksaan | Hasil | Catatan |
|---:|---|---|---|
| 1 | Halaman Peta Siaga terbuka tanpa error | **Gagal** | Chrome memuat URL/HTML, tetapi aplikasi Flutter gagal bootstrap akibat CanvasKit gagal di-fetch. Console mencatat `TypeError: Failed to fetch dynamically imported module: https://www.gstatic.com/flutter-canvaskit/a804b261645ef8c13eb3d5c44a5c2fb0340c5539/chromium/canvaskit.js`. |
| 2 | Peta OpenStreetMap tampil | **Gagal / tidak tercapai** | Flutter tidak membuat canvas; layer peta tidak muncul. Permintaan tile OSM tidak dapat dinilai. |
| 3 | Tombol Gunakan Lokasi Saya meminta izin browser | **Tidak dapat diuji** | Tombol tidak muncul karena aplikasi gagal bootstrap. |
| 4 | Posisi tampil setelah izin diberikan | **Tidak dapat diuji** | Tidak ada interaksi lokasi yang dapat dilakukan. |
| 5 | Pesan saat izin ditolak | **Tidak dapat diuji** | Tidak ada interaksi lokasi yang dapat dilakukan. Log Chrome juga menunjukkan akses geolokasi OS ditolak pada lingkungan headless; ini bukan hasil uji pesan aplikasi. |
| 6 | Marker laporan sesuai data API | **Gagal di sisi API / UI tidak tercapai** | GET `GET /api/public-reports?per_page=5` mengembalikan HTTP 500 dengan `Route [login] not defined.` Route `public-reports` berada di middleware `auth:sanctum` dan role `masyarakat`; request tanpa token memicu redirect auth Laravel yang mencoba route `login`. Data marker tidak dapat dicocokkan pada layar. |
| 7 | Filter lima jenis bencana | **Tidak dapat diuji** | Kontrol filter tidak muncul. |
| 8 | State daftar titik operasional kosong | **Data API terverifikasi; tampilan tidak tercapai** | GET `/api/evacuation-points?per_page=1` mengembalikan HTTP 200, `success: true`, `total: 0`, `data: []`. Pesan kosong di UI tidak dapat dilihat pada sesi Chrome ini. |
| 9 | Kandidat tidak muncul sebagai marker aktif | **Lulus pemeriksaan kode; visual tidak dapat diuji** | API kandidat menjawab HTTP 200 dengan `total: 196`. Source memisahkan koleksi marker titik operasional dari sheet kandidat; kandidat tidak diberikan ke layer marker. Karena UI blank, ini bukan verifikasi visual. |
| 10 | Panduan sesuai jenis bencana | **Tidak dapat diuji** | Pemilihan laporan/panel panduan tidak dapat dibuka. |
| 11 | Detail laporan dapat dibuka/ditutup | **Tidak dapat diuji** | Tidak ada marker atau kontrol interaktif yang tampil. |
| 12 | Tidak ada elemen bertumpuk/terpotong/keluar layar | **Gagal** | Yang tertangkap adalah layar putih kosong, sehingga layout aplikasi tidak dapat dinilai. |

## API yang diperiksa (read-only)

- `GET /api/evacuation-points?per_page=1`: HTTP 200, total titik operasional **0**.
- `GET /api/evacuation-point-candidates?per_page=1`: HTTP 200, total kandidat **196**; baris pertama memiliki latitude/longitude null.
- `GET /api/public-reports?per_page=5`: HTTP 500, `Route [login] not defined.` Endpoint ini berada di grup autentikasi. Ini menghambat pembacaan laporan untuk browser tanpa sesi autentikasi dan tidak mengonfirmasi bahwa laporan memang kosong.

Tidak ada request yang menulis database. Tidak ada kandidat yang diaktifkan atau diubah.

## Screenshot

Screenshot Chrome yang menunjukkan halaman putih setelah kegagalan bootstrap: [screenshot_peta_siaga_chrome.png](screenshot_peta_siaga_chrome.png).

## Perbaikan yang disarankan

1. Sediakan CanvasKit secara lokal untuk build Web atau pastikan browser pengguna dapat mengakses URL CanvasKit Google yang dipakai build. Ulangi pengujian visual setelah Flutter dapat membuat canvas.
2. Pastikan endpoint laporan yang dipakai halaman tanpa login memang dimaksudkan publik. Jika harus tetap terproteksi, middleware autentikasi API sebaiknya merespons JSON 401, bukan mencoba route web `login` yang tidak tersedia. Setelah itu uji dengan sesi/token sesuai rancangan akses.
3. Setelah bootstrap dan API dapat diakses, ulangi seluruh interaksi: izin lokasi (grant/deny), filter, detail laporan, panduan, dan daftar operasional kosong. Verifikasi visual marker kandidat secara langsung.

## Batas hasil

Uji Chrome dilakukan terhadap hasil `build/web` yang disajikan lokal karena port 8080 tidak sedang menjalankan website pada awal sesi. Chrome berhasil memuat dokumen HTML dan menghasilkan screenshot, tetapi runtime Flutter tidak berhasil berjalan. Laporan ini memisahkan hasil yang dibuktikan langsung oleh browser/API dari yang belum dapat diuji. Tidak ada perubahan kode, database, status kandidat, atau `.env` dalam tahap ini.
