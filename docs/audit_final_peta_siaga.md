# Audit Final Peta Siaga

**Tanggal pemeriksaan:** 5 Desember 2026  
**Cakupan:** implementasi Flutter, endpoint API, tes yang tersedia, dan GET ke API lokal. Pemeriksaan ini tidak mengubah kode atau database.

## Ringkasan

- Peta dasar OpenStreetMap, laporan publik, filter bencana, akses lokasi perangkat, daftar kandidat TES/TEA, detail kandidat, serta pemisahan kandidat dan titik operasional sudah diimplementasikan.
- Titik operasional dan kandidat memakai model, repository, endpoint, dan jalur tampilan yang berbeda. Marker evakuasi hanya menerima titik aktif dengan koordinat valid; kandidat tidak diberikan ke layer marker.
- GET API lokal mengembalikan **0 titik evakuasi operasional aktif** dan **196 kandidat** (184 TES, 12 TEA). Paginasi seluruh kandidat menunjukkan **0 dengan koordinat lengkap, 196 tanpa pasangan koordinat lengkap, dan 196 berstatus koordinat belum diverifikasi**.
- Pengurutan jarak, sisa kapasitas, dan status penuh memiliki penanganan nilai kapasitas/okupansi yang tidak tersedia. Jarak adalah jarak garis lurus Haversine, bukan jarak tempuh jalan.
- Ada kekurangan yang menghambat penggunaan operasional: belum ada titik aktif untuk dicari; telepon kontak titik tidak dikirim pada API publik dan tidak dimodelkan/ditampilkan Flutter; panduan keselamatan masih diberi label belum diverifikasi dan belum memiliki sumber rujukan.

## Hasil pemeriksaan API dan data

### Titik operasional

GET `http://127.0.0.1:8000/api/evacuation-points?per_page=1` berhasil, mengembalikan `success: true`, paginator `total: 0`, dan daftar kosong. Endpoint publik secara default hanya mengambil `is_active = true`. Karena tidak ada data, tombol menampilkan `Titik Evakuasi (0)` dan panel menampilkan pesan belum ada titik tersedia. Jarak, kapasitas, ketersediaan, detail, dan rute untuk titik operasional belum dapat diuji dengan baris nyata.

Response titik operasional menyediakan nama, alamat, koordinat, kapasitas, okupansi, kontak person, dan status aktif. `contact_phone` hanya disertakan pada respons admin/create/update tertentu; respons daftar publik dan detail publik tidak menyertakannya. Model Flutter tidak memiliki field nomor telepon dan detail peta hanya menampilkan nama kontak. Akibatnya pengguna publik tidak dapat melihat atau menelepon nomor kontak titik dari Peta Siaga.

### Kandidat TES/TEA

GET `http://127.0.0.1:8000/api/evacuation-point-candidates?per_page=1` berhasil dan menunjukkan paginator total 196. Semua halaman diambil secara GET dengan `per_page=100`; hasil hitung:

| Jenis / koordinat | Jumlah |
|---|---:|
| TES | 184 |
| TEA | 12 |
| Total kandidat | 196 |
| Koordinat latitude dan longitude sama-sama tersedia | 0 |
| Koordinat tidak lengkap/kosong | 196 |
| Status koordinat `belum_diverifikasi` | 196 |

Respons kandidat berisi status koordinat, status operasional, kapasitas rekomendasi/aktual, dan koordinat nullable. Endpoint ini hanya memasok panel daftar/detail kandidat. Panel menyatakan kandidat belum tentu aktif dan tidak ditampilkan sebagai marker; kode peta juga membangun marker evakuasi dari koleksi `EvacuationPoint`, bukan `EvacuationPointCandidate`. Tidak ada kandidat yang diperlakukan sebagai titik operasional.

## Fitur yang sudah berfungsi menurut kode

- **Peta dan laporan:** halaman menggunakan layer OpenStreetMap. Laporan publik dimuat melalui repository laporan, dapat difilter berdasarkan jenis bencana, dan ditampilkan sebagai marker laporan. Tombol lokasi menggunakan Geolocation browser dengan penanganan izin ditolak dan keterbatasan HTTPS/localhost.
- **Titik terdekat:** fungsi Haversine mengurutkan titik operasional aktif dan mengambil maksimal lima. Sebelum lokasi pengguna tersedia, daftar justru menampilkan maksimal lima titik berdasarkan nama dan tidak menampilkan jarak; UI meminta pengguna menggunakan lokasi agar bisa diurutkan berdasarkan jarak.
- **Kapasitas/ketersediaan:** sisa kapasitas dihitung sebagai `max(0, kapasitas - okupansi)`. Status penuh muncul ketika okupansi mencapai/melebihi kapasitas. Jika salah satu nilai tidak ada, aplikasi menampilkan kapasitas/status belum tersedia dan tidak menganggap lokasi penuh atau kosong. API validasi juga menolak input okupansi lebih besar daripada kapasitas bila keduanya diketahui.
- **Marker operasional:** layer marker mengecek `isActive` dan validitas koordinat. Repository juga membuang titik tidak aktif dan titik dengan struktur/koordinat tidak valid.
- **Kandidat terpisah:** kandidat memiliki repository, model, sheet, dan detail sendiri. Informasi status verifikasi ditampilkan; kapasitas rekomendasi diberi label rekomendasi dokumen dan dibedakan dari kapasitas aktual.
- **Panduan:** panduan dikaitkan dengan laporan yang sedang dipilih, bukan hanya filter peta, dan fungsi pencocokan mengenali beberapa variasi seperti `Gempa`, `Angin Kencang`, dan jenis kebakaran hutan.

## Masalah dan batasan yang ditemukan

1. **Belum bisa memberi rute evakuasi terdekat:** tabel aktif kosong dan kandidat belum memiliki koordinat. Implementasi jarak ada, tetapi saat ini tidak ada titik operasional untuk dihitung jaraknya atau dijadikan tujuan.
2. **Jarak yang ditampilkan adalah jarak lurus:** hasil Haversine tidak memperhitungkan jaringan jalan, akses, kondisi bencana, atau waktu tempuh. Label dan interpretasi perlu tetap jelas sebagai jarak perkiraan garis lurus.
3. **Kontak telepon belum tersedia pada pengalaman publik:** `contact_phone` tidak dikirim oleh endpoint publik; model dan kartu Flutter hanya membawa/menampilkan contact person. Karena tidak ada nomor yang diterima, tombol telepon tidak dapat dibuat dengan data saat ini.
4. **Panduan keselamatan belum siap dianggap rujukan resmi:** setiap panduan menyatakan “Ringkasan awal, belum diverifikasi BPBD” dan sumber “Belum dicantumkan”; kode juga memiliki TODO untuk mencocokkan dengan pedoman BNPB/BPBD. Selain itu, judul panduan kebakaran menyebut hutan/lahan meskipun pemetaan mencakup hazard umum `Kebakaran`; jenis yang lebih spesifik seperti kebakaran bangunan belum mendapat panduan tersendiri.
5. **Membuka Google Maps belum teruji end-to-end:** URL arah dibentuk dari latitude/longitude tujuan, tanpa origin eksplisit, sehingga Google Maps/browser menentukan titik awalnya. Implementasi web membuka tab baru dan langsung melaporkan pemanggilan berhasil tanpa dapat memastikan tab benar-benar terbuka; platform stub non-web mengembalikan gagal. Verifikasi lintas browser/perangkat masih diperlukan.
6. **Detail operasional belum punya data nyata untuk ditinjau:** label status penuh/tersedia, kapasitas, alamat, dan detail titik baru dapat dinilai memakai unit test/logika karena endpoint lokal tidak memiliki titik aktif.

## Pemeriksaan dan tes

- GET API lokal untuk daftar titik operasional dan seluruh halaman kandidat: berhasil; hasil jumlah tercantum di atas. Permintaan hanya membaca data.
- Kode tes Flutter yang relevan tersedia pada `test/safety_map_logic_test.dart` dan `test/evacuation_point_candidate_test.dart`.
- Percobaan menjalankan `flutter test` dan `flutter analyze` tidak menghasilkan output setelah lebih dari satu menit. Saya menghentikan kedua proses pemeriksaan yang tertahan; hasil Flutter **belum dapat dipastikan** pada lingkungan ini.
- Tes backend `EvacuationAndAidApiTest` mencakup daftar titik publik, filter radius, status aktif, detail aktif/nonaktif, paginasi, penyembunyian nomor telepon publik, dan pengelolaan admin. `EvacuationPointCandidateApiTest` mencakup paginasi, field nullable, filter kandidat, dan detail. Keduanya lulus: **12 tes, 85 assertion**.
- Tidak ada migration, seeder, atau perintah penulisan database yang dijalankan.

## Daftar perbaikan yang benar-benar diperlukan

Tidak ada perubahan kode yang dilakukan dalam audit ini. Sebelum fitur dapat menyediakan titik evakuasi terdekat yang benar-benar dapat digunakan, diperlukan data operasional yang telah melalui verifikasi koordinat, konfirmasi lokasi dan status operasional, serta kapasitas aktual sesuai proses yang sudah tersedia. Audit ini tidak merekomendasikan promosi atau aktivasi kandidat tanpa konfirmasi tersebut.

Perbaikan produk berikutnya yang perlu diputuskan adalah kebijakan publikasi nomor telepon kontak, validasi dan pencantuman sumber resmi untuk panduan keselamatan, dan penjelasan bahwa jarak saat ini adalah jarak garis lurus.

## Rekomendasi tahap selanjutnya

1. Kumpulkan koordinat fasilitas dari sumber yang dapat dipertanggungjawabkan, cocokkan identitas setiap fasilitas dengan kode dan nama yang tepat, lalu lakukan verifikasi manusia sebelum status koordinat diubah.
2. Konfirmasikan status operasional dan kapasitas aktual secara terpisah. Masukkan hanya lokasi yang telah memenuhi prasyarat ke tabel operasional melalui alur yang ditetapkan.
3. Setelah ada titik aktif, uji API dan Flutter dengan data uji yang tidak mengubah data produksi: urutan lima terdekat, kapasitas null/tersedia/penuh, marker aktif/nonaktif, dan tujuan Google Maps.
4. Minta BPBD/BNPB meninjau panduan keselamatan, cantumkan sumber dan tanggal peninjauan, dan tetapkan cakupan hazard yang didukung.
5. Tentukan apakah nomor kontak titik boleh ditampilkan ke publik. Jika ya, dokumentasikan aksesnya dan uji alur telepon sebelum menambahkan tombol.

**Kesimpulan:** alur pemisahan kandidat dan titik operasional telah diterapkan dengan aman, dan logika dasar jarak/kapasitas tersedia. Namun fitur titik evakuasi terdekat belum dapat dipakai secara operasional karena saat ini tidak ada titik evakuasi aktif dan seluruh kandidat masih tanpa koordinat terverifikasi. Panduan dan kontak juga masih memerlukan pekerjaan sebelum dapat dianggap lengkap.
