# Authentication API

All protected endpoints use `Authorization: Bearer TOKEN` with Laravel Sanctum.

| Method | Endpoint | Access |
|---|---|---|
| POST | `/api/register` | Public; always creates `masyarakat` |
| POST | `/api/login` | Public; throttled to 5 attempts/minute per email/IP |
| POST | `/api/logout` | Authenticated |
| GET | `/api/user` | Authenticated |
| PUT | `/api/profile` | Authenticated; own profile only |
| PUT | `/api/profile/password` | Authenticated; own password only |
| GET | `/api/admin/ping` | `admin_petugas` only |

Registration requires `name`, `email`, `phone`, `password`, and `password_confirmation`. A submitted `role_id` is ignored. Login returns a Sanctum token and the user with its role. Passwords and tokens are hidden from serialized user data.

Logout revokes only the current token. Password changes require the current password, hash the replacement, and revoke the current token.

Create an admin interactively; no password is stored in source code:

```powershell
php artisan app:create-admin
```

Run authentication tests safely against SQLite in-memory:

```powershell
php artisan test --filter=AuthenticationTest
```
