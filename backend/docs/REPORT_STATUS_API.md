# Report Status API

## Status dan transisi

Status terpusat pada `App\Enums\ReportStatus`:

- `menunggu` → `diverifikasi` atau `ditolak`
- `diverifikasi` → `diproses` atau `ditolak`
- `diproses` → `selesai`
- `selesai` dan `ditolak` adalah status akhir

Transisi lain mengembalikan `422`. Status yang sama juga ditolak dan tidak membuat riwayat duplikat.

## Endpoint

| Method | Endpoint | Akses |
|---|---|---|
| PUT | `/api/admin/reports/{report}/status` | `admin_petugas` |
| GET | `/api/reports/{report}/statuses` | Pemilik laporan (`masyarakat`) |
| GET | `/api/admin/reports/{report}/statuses` | `admin_petugas` |

Semua endpoint memerlukan `Authorization: Bearer TOKEN`.

## Update status

Request JSON:

```json
{
  "status": "diverifikasi",
  "note": "Data laporan telah diperiksa."
}
```

`status` wajib memakai nilai yang terdaftar. `note` opsional dengan maksimum 2000 karakter, tetapi wajib untuk status `ditolak` sebagai alasan penolakan.

Response sukses:

```json
{
  "success": true,
  "message": "Status laporan berhasil diperbarui.",
  "data": {
    "report_id": 1,
    "previous_status": "menunggu",
    "status": "diverifikasi",
    "changed_at": "2026-11-01T10:00:00.000000Z",
    "changed_by": { "id": 2, "name": "Petugas" }
  }
}
```

Perubahan dilakukan dalam transaksi dengan row lock. `reports.status` diperbarui bersamaan dengan satu record `report_statuses`. `changed_by` selalu berasal dari token admin. Verifikasi pertama mengisi `verified_by` dan `verified_at` dan tidak menimpa nilainya.

Riwayat status diurutkan dari yang paling lama ke paling baru dan memuat status, note, timestamps, serta nama petugas jika tersedia. Response tidak memuat password atau token.

Error umum: `401` belum login/token invalid, `403` role tidak sesuai, `404` laporan tidak ditemukan atau bukan milik masyarakat, dan `422` validasi/transisi tidak valid.

## Testing

Test memakai SQLite in-memory dan tidak menyentuh database development:

```powershell
php artisan test --filter=ReportStatusApiTest
```
