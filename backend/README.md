# Lapor Bencana API

Backend Laravel baru untuk project Lapor Bencana.

## Environment

- Laravel: 13.x
- PHP: 8.3+
- Database: MySQL `lapor_bencana`
- API URL: `http://127.0.0.1:8000/api`

## Database

Development configuration uses MySQL on `127.0.0.1:3306` with user `root` and an empty password. The database was created only if it did not already exist. No migrations have been run.

## Run locally

```powershell
php artisan serve --host=127.0.0.1 --port=8000
```

Health endpoint:

```text
GET http://127.0.0.1:8000/api/health
```

## Sanctum

Sanctum `v4.3.3` is installed. API scaffolding was installed without running migrations:

```powershell
php artisan install:api --without-migration-prompt
```

The database migration and seed commands are intentionally deferred until the schema review is complete.

Authentication endpoints and role access are documented in `docs/AUTHENTICATION.md`. The authentication feature tests use SQLite in-memory and do not access the development database.

## Database schema

The schema is defined in `database/migrations/` and documented in `docs/DATABASE_DESIGN.md`. Run `php artisan migrate` only after reviewing the generated SQL. Seeders are idempotent and add roles and disaster categories only.

## Structure

- `app/` — application code
- `bootstrap/` — application bootstrap
- `config/` — configuration, including CORS
- `database/` — migrations and seeders
- `routes/api.php` — API routes
- `public/` — public entry point
- `storage/` — logs and generated files
