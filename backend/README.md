# SeatRight Backend API

Zero-dependency Python + SQLite REST API powering the SeatRight Flutter app.

## Run Locally

```bash
python backend/server.py
```

Default endpoint: `http://127.0.0.1:8000` (Android emulator: `http://10.0.2.2:8000`).  
SQLite database is auto-created and seeded at `backend/seatright.db`.

## Demo Accounts

| Role | Email | Password |
|---|---|---|
| Parent | `parent@seatright.app` | `Parent123!` |
| Admin | `admin@seatright.app` | `Admin123!` |

## Key Endpoints

- `GET /api/health`
- `POST /api/auth/register`, `POST /api/auth/login`, `POST /api/auth/logout`, `GET /api/auth/me`, `PUT /api/auth/profile`
- `GET/POST /api/children`, `PUT/DELETE /api/children/:id`
- `GET /api/seats`, `GET/POST /api/recommendations`
- `GET /api/guides`, `POST /api/guides/:id/progress`
- `GET/DELETE /api/ai/messages`, `POST /api/ai/chat`
- `GET /api/notifications`, `POST /api/notifications/:id/read`, `POST /api/notifications/read-all`
- `GET /api/regulations`
- `GET /api/admin/overview`, `GET /api/admin/users`, `POST/DELETE /api/admin/seats`, `POST /api/admin/notifications`, `POST /api/admin/regulations`
