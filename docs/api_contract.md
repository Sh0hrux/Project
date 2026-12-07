# API Shartnomasi (`startup_app` <-> `ABUBAKR12u/CRM` FastAPI)

**Holat:** `TASDIQLANGAN` (manba: `https://github.com/ABUBAKR12u/CRM/blob/main/docs/API.md` va `backend/app/routers/*.py`).

## 1. Umumiy sozlamalar

- **Asosiy prefiks:** `/api/v1`
- **API manzili (`API_BASE_URL`):**
  - Android emulyator (lokal FastAPI): `http://10.0.2.2:8000/api/v1` (debug standart)
  - USB telefon (`adb reverse tcp:8000 tcp:8000`) yoki Windows desktop: `http://127.0.0.1:8000/api/v1`
  - Production (release): `--dart-define=API_BASE_URL=https://<api-domen>/api/v1` (`https` majburiy)
- **Autentifikatsiya:** `Authorization: Bearer <access_token>`
- **ID turlari:** Backendda `int` (`1`, `2`, ...); ilova ichida `String` sifatida saqlanadi va `switch-organization` da `int` ko'rinishida yuboriladi.
- **Tenant konteksti:** Joriy korxona backend sessiyasida (`user_sessions.organization_id`) saqlanadi va `POST /auth/switch-organization` orqali almashtiriladi.
- **Xato formati:** `{"detail": "<kod>"}` (masalan `invalidCredentials`, `unauthorized`, `invalidToken`, `tokenReused`, `blocked`, `forbidden`, `noOrganization`, `notFound`, `rate_limited`) yoki 422 validatsiya ro'yxati.

## 2. Ulangan endpointlar

| Modul | Metod va yo'l | Content-Type / Tana | Javob |
| --- | --- | --- | --- |
| Login | `POST /auth/login` | `application/x-www-form-urlencoded`: `username`, `password` | `TokenResponse` (`access_token`, `refresh_token`, `token_type`, `expires_in`) |
| Joriy hisob / Profil | `GET /auth/me` | Bearer | `MeResponse` (`user`, `organization`, `organizations`, `membership`) |
| Refresh token | `POST /auth/refresh` | JSON: `{"refresh_token": "..."}` | `TokenResponse` (rotation — yangi juftlik) |
| Logout | `POST /auth/logout` | Bearer | `{"msg": "Logged out"}` |
| Profilni tahrirlash | `PATCH /profile/` | JSON: `{"name": "..."}` | `UserShort` (`id`, `name`, `email`) |
| Tashkilotlar ro'yxati | `GET /organizations/` | Bearer | `[{"id": 1, "name": "...", "slug": "...", "role": "..."}]` |
| Tashkilot almashtirish | `POST /auth/switch-organization` | JSON: `{"organization_id": 1}` | `MeResponse` |
| Vazifalar ro'yxati | `GET /tasks/?status=&page=1&size=50` | Bearer | `Page[TaskResponse]` (`items`, `total`, `page`, `size`, `pages`) |
| Vazifa holati | `PATCH /tasks/{id}/status` | JSON: `{"status": "...", "note": "..."}` | `TaskResponse` |
| Parolni tiklash | `POST /auth/forgot-password` | JSON: `{"email": "...", "locale": "uz"}` | `{"msg": "...", "reset_token": "..."}` (dev) |
| Parolni o'zgartirish | `POST /auth/reset-password` | JSON: `{"token": "...", "password": "...", "confirm": "..."}` | `{"msg": "..."}` |

## 3. Sinov hisoblari (`backend/app/utils/seed.py`)

| Korxona | Email | Parol | Rol |
| --- | --- | --- | --- |
| AI Ops | `admin@aiops.uz` | `Admin#2026` | admin |
| AI Ops | `manager@aiops.uz` | `Manager#2026` | manager |
| AI Ops | `employee@aiops.uz` | `Employee#2026` | employee |
| Beta Savdo | `admin@beta.uz` | `Admin#2026` | admin |
