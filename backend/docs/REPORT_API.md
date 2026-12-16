# Report API

Semua endpoint terlindungi menggunakan Bearer token Sanctum, kecuali daftar kategori.

## Endpoints

| Method | Endpoint | Akses |
|---|---|---|
| GET | `/api/disaster-categories` | Publik; hanya kategori aktif |
| POST | `/api/reports` | `masyarakat` |
| GET | `/api/reports` | `masyarakat`; laporan sendiri, pagination 15 item |
| GET | `/api/reports/{report}` | `masyarakat`; laporan sendiri |
| GET | `/api/admin/reports` | `admin_petugas`; semua laporan, pagination 15 item |
| GET | `/api/admin/reports/{report}` | `admin_petugas` |

## Create report

Kirim sebagai `multipart/form-data` ke `/api/reports`:

```text
category_id       required integer, kategori aktif
title             required string, maximum 255
description       required string, maximum 10000
location_address  required string, maximum 1000
latitude          required number, -90 sampai 90
longitude         required number, -180 sampai 180
incident_date     optional date
photos[]          optional image jpg/jpeg/png/webp, maksimal 10 file, 5 MB per file
```

Pemilik laporan selalu diambil dari token login. `user_id` dari request diabaikan.
Pembuatan laporan, foto, dan status awal dilakukan dalam satu transaksi. Foto disimpan pada disk `public` di folder `report-photos`.

## Response

Response sukses memakai bentuk:

```json
{
  "success": true,
  "message": "Laporan berhasil dibuat.",
  "data": { "report": { "id": 1, "report_number": "LBR-..." } }
}
```

Detail laporan memuat kategori, lokasi, foto, `latest_status`, dan `status_history` untuk endpoint detail. Endpoint admin juga memuat owner tanpa password, token, atau data sensitif autentikasi.

Status umum: `201` create, `200` read, `401` unauthenticated, `403` role ditolak, `404` data/ownership tidak ditemukan, `422` validasi, dan `500` kegagalan penyimpanan.

## Testing

Test tidak menggunakan database development; PHPUnit dikonfigurasi menggunakan SQLite in-memory.

```powershell
php artisan test --filter=ReportApiTest
php artisan test --filter=AuthenticationTest
```

Upload diuji memakai `Storage::fake('public')`.
