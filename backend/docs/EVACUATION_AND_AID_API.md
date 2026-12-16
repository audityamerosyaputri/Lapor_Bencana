# Evacuation Point and Aid Need API

Semua endpoint admin dan endpoint laporan menggunakan:

```http
Authorization: Bearer SANCTUM_TOKEN
Accept: application/json
```

## Titik evakuasi

| Method | Endpoint | Akses |
|---|---|---|
| GET | `/api/evacuation-points` | Publik; hanya aktif secara default |
| GET | `/api/evacuation-points/{evacuationPoint}` | Publik; hanya aktif |
| GET | `/api/admin/evacuation-points` | `admin_petugas`; aktif dan nonaktif |
| GET | `/api/admin/evacuation-points/{evacuationPoint}` | `admin_petugas` |
| POST | `/api/admin/evacuation-points` | `admin_petugas` |
| PUT | `/api/admin/evacuation-points/{evacuationPoint}` | `admin_petugas` |
| PATCH | `/api/admin/evacuation-points/{evacuationPoint}/status` | `admin_petugas` |

Daftar mendukung `search`, `is_active`, `latitude`, `longitude`, `radius` dalam kilometer, dan `per_page`. Radius memerlukan latitude dan longitude; koordinat divalidasi pada rentang bumi. Response memakai pagination dan koordinat decimal yang siap dipakai OpenStreetMap.

Request create/update menerima `name`, `description`, `address`, `latitude`, `longitude`, `capacity`, `current_occupancy`, `contact_person`, `contact_phone`, dan `is_active`. Kapasitas serta occupancy tidak boleh negatif; occupancy tidak boleh melebihi kapasitas. Deaktivasi mengubah `is_active` menjadi `false`, bukan menghapus data.

## Kebutuhan bantuan

Kebutuhan bantuan tetap terhubung ke laporan melalui `report_id`; tidak terhubung ke titik evakuasi pada tahap ini.

| Method | Endpoint | Akses |
|---|---|---|
| GET | `/api/reports/{report}/aid-needs` | Pemilik laporan atau admin |
| GET | `/api/admin/reports/{report}/aid-needs` | `admin_petugas` |
| POST | `/api/admin/reports/{report}/aid-needs` | `admin_petugas` |
| PUT | `/api/admin/reports/{report}/aid-needs/{aidNeed}` | `admin_petugas` |
| PATCH | `/api/admin/reports/{report}/aid-needs/{aidNeed}/status` | `admin_petugas` |
| DELETE | `/api/admin/reports/{report}/aid-needs/{aidNeed}` | `admin_petugas` |

Create/update menerima:

```json
{
  "item_name": "Air mineral",
  "description": "Untuk pengungsi",
  "quantity": 10,
  "unit": "dus"
}
```

`report_id` diambil dari route dan tidak dipercaya dari body. Status awal `dibutuhkan`. Status yang tersedia:

- `dibutuhkan` → `diproses` atau `dibatalkan`
- `diproses` → `terpenuhi` atau `dibatalkan`
- `terpenuhi` dan `dibatalkan` adalah status akhir

Status hanya dapat diubah melalui endpoint status. `item_name` wajib maksimal 255 karakter, `quantity` harus integer tidak negatif, dan `unit` maksimal 255 karakter.

## Testing

Test memakai SQLite in-memory dan tidak menyentuh database development:

```powershell
php artisan test --filter=EvacuationAndAidApiTest
```
