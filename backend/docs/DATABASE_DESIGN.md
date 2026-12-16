# Database Design

## Tables

| Table | Purpose |
|---|---|
| roles | Masyarakat and Admin/Petugas roles |
| users | User accounts and profile fields |
| disaster_categories | Disaster category master data |
| reports | Disaster reports, coordinates, status, and verification |
| report_photos | Evidence photos belonging to reports |
| report_statuses | Report status history |
| evacuation_points | Active evacuation locations and capacity |
| aid_needs | Aid requirements for reports |
| report_comments | User and officer comments on reports |

## Relationships

```mermaid
erDiagram
    ROLES ||--o{ USERS : has
    USERS ||--o{ REPORTS : submits
    USERS ||--o{ REPORTS : verifies
    DISASTER_CATEGORIES ||--o{ REPORTS : classifies
    REPORTS ||--o{ REPORT_PHOTOS : contains
    REPORTS ||--o{ REPORT_STATUSES : tracks
    REPORTS ||--o{ AID_NEEDS : requires
    REPORTS ||--o{ REPORT_COMMENTS : receives
    USERS ||--o{ REPORT_STATUSES : changes
    USERS ||--o{ REPORT_COMMENTS : writes
```

Reports require an existing user and category and use restrictive deletion for those master references. Photos, statuses, and aid needs cascade with their report. Optional verifier and status actor references use `nullOnDelete`. Comments require an existing user and use restrictive deletion.

Report statuses are `menunggu`, `diverifikasi`, `diproses`, `selesai`, and `ditolak`. Seeded roles are `masyarakat` and `admin_petugas`.
