# Report Comment API

API ini menyediakan percakapan kronologis antara masyarakat dan admin pada laporan bencana. Tabel yang digunakan adalah `report_comments`; tidak ada komentar bertingkat atau tabel duplikat.

Semua endpoint memerlukan header:

```http
Authorization: Bearer SANCTUM_TOKEN
Accept: application/json
```

## Akses

- Masyarakat hanya dapat membaca dan menulis komentar pada laporan miliknya.
- Admin/petugas dapat membaca dan menulis komentar pada semua laporan.
- `user_id`, `report_id`, dan role selalu ditentukan dari token dan route, bukan dari body request.
- Penulis dapat mengubah atau menghapus komentarnya sendiri.
- Admin dapat mengubah atau menghapus komentar apa pun.
- Penghapusan bersifat permanen karena tabel belum memiliki `deleted_at`.

## Endpoint

| Method | Endpoint | Fungsi |
|---|---|---|
| GET | `/api/reports/{report}/comments` | Daftar komentar, urut lama ke baru, pagination 20 item |
| POST | `/api/reports/{report}/comments` | Membuat komentar |
| PUT | `/api/reports/{report}/comments/{comment}` | Mengubah komentar |
| DELETE | `/api/reports/{report}/comments/{comment}` | Menghapus komentar permanen |

## Request

POST dan PUT menerima JSON:

```json
{ "comment": "Informasi tambahan dari warga." }
```

`comment` wajib berupa string, tidak boleh kosong atau hanya spasi, dan maksimal 5.000 karakter.

## Response

Komentar mengembalikan identitas aman penulis, isi, dan timestamp:

```json
{
  "success": true,
  "data": {
    "comment": {
      "id": 1,
      "report_id": 10,
      "comment": "Informasi tambahan dari warga.",
      "created_at": "2026-11-01T10:00:00.000000Z",
      "updated_at": "2026-11-01T10:00:00.000000Z",
      "user": {
        "id": 2,
        "name": "Nama Warga",
        "role": { "slug": "masyarakat" }
      }
    }
  }
}
```

Password, token, dan field sensitif lain tidak dikembalikan. Daftar komentar memakai eager loading `user.role` dan pagination Laravel.

## Error

- `401`: belum login, token invalid, atau token telah dicabut.
- `403`: user tidak memiliki akses ke laporan/komentar.
- `404`: laporan tidak ditemukan atau komentar tidak cocok dengan laporan pada URL.
- `422`: isi komentar tidak valid.

## Testing

Test menggunakan SQLite in-memory dan tidak menyentuh database development:

```powershell
php artisan test --filter=ReportCommentApiTest
```
