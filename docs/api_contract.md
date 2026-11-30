# API Shartnomasi (`startup_app`)

> **Eslatma:** Ushbu hujjat hozirgi mijoz (Flutter) kodida taxmin qilingan shartnomani aks ettiradi. Backend jamoasi bilan hali tasdiqlanmagan barcha qismlar **`TASDIQLANMAGAN`** deb belgilangan.

## Umumiy qoidalar

- **Asosiy manzil (`API_BASE_URL`):** `--dart-define=API_BASE_URL=...` orqali beriladi (standart: `https://api.example.com/v1`) — **TASDIQLANMAGAN** (haqiqiy production/staging URL aniqlanishi kerak).
- **Umumiy headerlar:**
  - `Content-Type: application/json`
  - `Accept: application/json`
  - `Authorization: Bearer <access_token>` (himoyalangan so'rovlarda)
  - `X-Organization-Id: <organization_id>` (tashkilot tanlangandan keyingi so'rovlarda) — **TASDIQLANMAGAN**
- **ID turi (foydalanuvchi va tashkilot):** Mijoz modellarida (`UserModel`, `UserProfileModel`, `OrganizationModel`) ID'lar hozircha `String` sifatida ushlangan (`json['id']?.toString()`). Backendda ID turi `int` yoki `UUID string` ekanligi — **TASDIQLANMAGAN**.
- **JWT tekshiruvi:** Mijoz ilovasi JWT imzosini (signature) tekshirmaydi — bu backend vazifasi. Mijoz faqat token bo'sh emasligini, 3 qismli JWT tuzilishini va payload ichidagi `exp` vaqti kelajakda ekanini tekshiradi.
- **Xato javobi formati:** `{ "message": "..." }` deb taxmin qilingan — **TASDIQLANMAGAN**.

---

## Endpointlar

### 1. Login
- **Holat:** **TASDIQLANMAGAN**
- **HTTP metod:** `POST`
- **Yo'l:** `/auth/login`
- **So'rov maydonlari:**
  ```json
  {
    "email": "string",
    "password": "string"
  }
  ```
- **Javob maydonlari (200):**
  Hozirgi kod `{ "access_token", "refresh_token", "user": { "id", "email", "name" } }` (yoki `accessToken`/`refreshToken`, yoki `{ "data": { ... } }` o'ramida) shaklini kutadi — **TASDIQLANMAGAN**.
  - `access_token`: 3 qismli JWT (`exp` bilan)
  - `refresh_token`: string
  - `user.id`: `String` (yoki `int` — **TASDIQLANMAGAN**)
- **Xato kodlari:** `400`, `401`, `422`, `500` — **TASDIQLANMAGAN**

### 2. Logout
- **Holat:** **TASDIQLANMAGAN**
- **HTTP metod:** `POST`
- **Yo'l:** `/auth/logout`
- **So'rov maydonlari:** Bo'sh (yoki `refresh_token` yuborish kerakmi?) — **TASDIQLANMAGAN**
- **Javob maydonlari:** `200` / `204` — **TASDIQLANMAGAN**
- **Xato kodlari:** `401`, `500` — **TASDIQLANMAGAN**

### 3. Refresh token
- **Holat:** **TASDIQLANMAGAN**
- **HTTP metod:** `POST`
- **Yo'l:** `/auth/refresh` — **TASDIQLANMAGAN**
- **So'rov maydonlari:**
  ```json
  {
    "refresh_token": "string"
  }
  ```
  (Maydon nomi `refresh_token` yoki `refreshToken` — **TASDIQLANMAGAN**)
- **Javob maydonlari (200):**
  ```json
  {
    "access_token": "jwt_string",
    "refresh_token": "optional_new_refresh_token"
  }
  ```
  - **Refresh token rotation:** Har safar yangi `refresh_token` qaytariladimi yoki eskisi amal qiladimi — **TASDIQLANMAGAN**.
  - Mijoz kodi ikkala holatni qo'llab-quvvatlaydi: javobda yangi `refresh_token` kelsa yangisini saqlaydi, kelmasa eskisini qoldiradi.
- **Xato kodlari:** `401`, `403`, `500` — **TASDIQLANMAGAN**

### 4. Profil olish
- **Holat:** **TASDIQLANMAGAN**
- **HTTP metod:** `GET`
- **Yo'l:** `/auth/profile` (yoki `/profile`?) — **TASDIQLANMAGAN**
- **So'rov maydonlari:** Yo'q (`Authorization` va `X-Organization-Id` headerlari bilan)
- **Javob maydonlari (200):**
  ```json
  {
    "id": "string",
    "name": "string",
    "email": "string",
    "avatar_url": "string | null"
  }
  ```
- **Xato kodlari:** `401`, `404`, `500` — **TASDIQLANMAGAN**

### 5. Profil tahrirlash
- **Holat:** **TASDIQLANMAGAN**
- **HTTP metod:** `PUT` (`PATCH` bo'lishi mumkin — **TASDIQLANMAGAN**)
- **Yo'l:** `/auth/profile` — **TASDIQLANMAGAN**
- **So'rov maydonlari:**
  ```json
  {
    "name": "string"
  }
  ```
- **Javob maydonlari (200):** Yangilangan `UserProfileModel` JSON — **TASDIQLANMAGAN**
- **Xato kodlari:** `400`, `401`, `422`, `500` — **TASDIQLANMAGAN**

### 6. Parolni tiklash — kod yuborish
- **Holat:** **TASDIQLANMAGAN**
- **HTTP metod:** `POST`
- **Yo'l:** `/auth/forgot-password` — **TASDIQLANMAGAN**
- **So'rov maydonlari:** `{ "email": "string" }` — **TASDIQLANMAGAN**
- **Javob maydonlari (200):** Tasdiqlovchi javob — **TASDIQLANMAGAN**
- **Xato kodlari:** `400`, `404`, `429`, `500` — **TASDIQLANMAGAN**

### 7. Parolni tiklash — kodni tekshirish
- **Holat:** **TASDIQLANMAGAN**
- **HTTP metod:** `POST`
- **Yo'l:** `/auth/verify-code` — **TASDIQLANMAGAN**
- **So'rov maydonlari:** `{ "email": "string", "code": "string" }` — **TASDIQLANMAGAN**
- **Javob maydonlari (200):** Kod to'g'riligini tasdiqlovchi javob (yoki reset token qaytaradimi?) — **TASDIQLANMAGAN**
- **Xato kodlari:** `400`, `401`, `422`, `500` — **TASDIQLANMAGAN**

### 8. Parolni tiklash — yangi parol o'rnatish
- **Holat:** **TASDIQLANMAGAN**
- **HTTP metod:** `POST` — **TASDIQLANMAGAN**
- **Yo'l:** `/auth/reset-password` — **TASDIQLANMAGAN**
- **So'rov maydonlari:**
  ```json
  {
    "email": "string",
    "code": "string",
    "new_password": "string"
  }
  ```
- **Javob maydonlari (200):** Yangilanganlik tasdig'i — **TASDIQLANMAGAN**
- **Xato kodlari:** `400`, `422`, `500` — **TASDIQLANMAGAN**

### 9. Tashkilotlar ro'yxati
- **Holat:** **TASDIQLANMAGAN**
- **HTTP metod:** `GET`
- **Yo'l:** `/organizations` — **TASDIQLANMAGAN**
- **So'rov maydonlari:** Yo'q (`Authorization` headeri bilan)
- **Javob maydonlari (200):**
  `[ { "id": "string", "name": "string" } ]` yoki `{ "data": [ ... ] }` — **TASDIQLANMAGAN**
- **Xato kodlari:** `401`, `500` — **TASDIQLANMAGAN**

### 10. Tashkilot tanlash
- **Holat:** **TASDIQLANMAGAN**
- **Hozirgi mexanizm:** Alohida HTTP endpoint chaqirilmaydi; tanlangan tashkilot ID'si `SharedPreferencesOrganizationStorage` da saqlanadi va keyingi so'rovlarga `X-Organization-Id` headeri orqali yuboriladi.
- **Aniqlanishi kerak:** Backend `X-Organization-Id` headerini kutadimi (yoki `POST /organizations/{id}/select` kabi alohida endpoint kerakmi?) — **TASDIQLANMAGAN**.

---

## Backend majburiyatlari (Multi-tenant xavfsizligi — TASDIQLANMAGAN)

Mijoz (Flutter) ilovasi foydalanuvchining tashkilotga a'zoligi va kirish huquqini mustaqil tekshira olmaydi. Quyidagi tekshiruvlar **majburiy ravishda backend tomonidan** bajarilishi shart:

1. **A'zolikni tekshirish:** `GET /organizations` faqat joriy autentifikatsiyalangan foydalanuvchi a'zo bo'lgan va kirish huquqiga ega tashkilotlar ro'yxatini qaytarishi kerak.
2. **Har bir so'rovda `X-Organization-Id` tekshiruvi:** Biznes endpointlariga (profil, ma'lumotlar va h.k.) kelgan har bir so'rovda backend JWT'dagi foydalanuvchi ID si bilan `X-Organization-Id` headeridagi tashkilot ID sini solishtirib, foydalanuvchining shu tashkilotga a'zoligi va huquqini tekshirishi shart.
3. **Ruxsat rad etilganda (`403` / `404`):** Agar foydalanuvchi tashkilot a'zoligidan chiqarilgan bo'lsa yoki tashkilot topilmasa, backend `403 Forbidden` yoki `404 Not Found` qaytarishi kerak — mijoz ilovasi bu holda saqlangan tashkilot tanlovini tozalaydi va foydalanuvchini tanlash ekraniga qaytaradi.
4. **Ma'lumot izolyatsiyasi:** Barcha DB so'rovlari `organization_id` bo'yicha filtrlanishi shart; boshqa tashkilot resurslariga ID orqali to'g'ridan-to'g'ri murojaat (IDOR) bloklanishi lozim.

---

## Backend dasturchisidan aniqlanishi kerak bo'lgan savollar (`TASDIQLANMAGAN` ro'yxati)

1. Haqiqiy `API_BASE_URL` (staging va production) nima?
2. Barcha endpoint yo'llari (`/auth/login`, `/auth/logout`, `/auth/refresh`, `/auth/profile`, `/auth/forgot-password`, `/auth/verify-code`, `/auth/reset-password`, `/organizations`) va HTTP metodlar (`PUT` vs `PATCH`) shundaymi?
3. Login va refresh javob tuzilmasi (`access_token`, `refresh_token`, `user` wrapper/nomlari) qanday?
4. Refresh token rotation bormi (har refresh'da yangi `refresh_token` qaytadimi)?
5. Logout endpointi body'da `refresh_token` talab qiladimi?
6. Parolni tiklashda `verify-code` javobida alohida `reset_token` qaytadimi yoki `code` bilan `reset-password` ga yuboriladimi?
7. Foydalanuvchi va tashkilot ID'lari backendda `int` mi yoki `UUID string` mi?
8. Tashkilot tanlash faqat `X-Organization-Id` headeri orqali ishlaydimi yoki alohida endpoint bormi?
9. Xato javoblari formati (`{ "message": "..." }` yoki boshqa kalitlar) va aniq status kodlar qanday?
