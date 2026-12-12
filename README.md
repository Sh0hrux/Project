# startup_app

![CI](https://github.com/Sh0hrux/Project/actions/workflows/ci.yml/badge.svg)

Startup loyiha uchun Flutter ilovasi: Feature-first Clean Architecture, BLoC state management, GoRouter deklarativ marshrutlash, Material 3 dizayn tizimi, Dio asosidagi API mijoz va xavfsiz sessiya boshqaruvi.

## Asosiy funksiyalar

- **Xavfsiz token saqlash:** `flutter_secure_storage` (`TokenStorage`) orqali access va refresh tokenlarni shifrlangan holda saqlash.
- **Autentifikatsiya (Login & Logout):** Email va parol validatsiyasi, yuklanish holatlari, `Failure` orqali xatolarni ko'rsatish, logout va splash'da sessiyani tiklash.
- **401 avtomatik boshqaruv:** `AuthInterceptor` orqali 401 xatosida refresh token bilan yangilashga urinish yoki avtomatik logout.
- **Parolni tiklash:** Uch bosqichli oqim (email kiritish, tasdiqlash kodi, yangi parol o'rnatish).
- **Foydalanuvchi profili:** Profil ma'lumotlarini ko'rish va tahrirlash (ismni yangilash).
- **Tashkilot tanlash:** Ko'p tashkilotli muhit uchun tashkilotni tanlash, `SharedPreferences` da saqlash va barcha API so'rovlarga `X-Organization-Id` headerini qo'shish.
- **Xavfsizlik:** Loglarda token va parollarni maskalash (`LoggingInterceptor` va BLoC event `toString`), barcha parol maydonlarida `obscureText`.

## Hisobotlar

- [Hafta 1 hisoboti](docs/weekly/hafta-1.md)
- [Hafta 2 hisoboti](docs/weekly/hafta-2.md)
- [Hafta 3 hisoboti](docs/weekly/hafta-3.md)
- [Hafta 4 hisoboti](docs/weekly/hafta-4.md)
- [Yakuniy texnik hisobot](docs/texnik-hisobot.md)
- [API shartnomasi](docs/api_contract.md)
- [Qurilmada tekshirish ro'yxati](docs/qurilma-tekshiruvi.md)

## Loyiha tuzilmasi

```
lib/
├── app.dart                   # Bosh ilova vidjeti (Mavzu, Router, Global Providerlar)
├── main.dart                  # Kirish nuqtasi (DI va BLoC providerlar)
├── core/
│   ├── bloc/                  # AppBlocObserver
│   ├── error/                 # Failure, Exception, ErrorHandler va Result
│   ├── network/               # DioClient, ApiEndpoints, AuthInterceptor, TokenRefresher, LoggingInterceptor
│   ├── router/                # AppRoutes, AppRouter (redirect & refreshListenable), NotFoundScreen
│   ├── storage/               # TokenStorage (secure) va OrganizationStorage (prefs)
│   ├── theme/                 # AppColors, AppTheme, AppSpacing, AppRadius, AppTypography, ThemeCubit
│   ├── utils/                 # Validators
│   └── widgets/               # Umumiy UI vidjetlar (AppButton, AppTextField, LoadingOverlay, EmptyView, ErrorView)
└── features/
    ├── auth/                  # Autentifikatsiya va parolni tiklash moduli
    │   ├── data/              # Modellar, data sourcelar va repozitoriylar (Mock & Impl)
    │   ├── domain/            # UserEntity va AuthRepository
    │   └── presentation/      # AuthBloc, ForgotPasswordBloc, Splash/Login/Home/Forgot ekranlar
    ├── organization/          # Tashkilot tanlash moduli
    │   ├── data/              # OrganizationModel, MockOrganizationRemoteDataSource, Repo
    │   ├── domain/            # Organization entity va OrganizationRepository
    │   └── presentation/      # OrganizationBloc va OrganizationSelectScreen
    ├── profile/               # Foydalanuvchi profili moduli
    │   ├── data/              # UserProfileModel, MockProfileRemoteDataSource, Repo
    │   ├── domain/            # UserProfile entity va ProfileRepository
    │   └── presentation/      # ProfileBloc va ProfileScreen
    └── tasks/                 # Vazifalar moduli (CRM backend)
        ├── data/              # TaskModel, TaskRemoteDataSource, TaskRepositoryImpl
        ├── domain/            # TaskItem entity va TaskRepository
        └── presentation/      # TasksBloc va TaskCard vidjeti
```

## Ishga tushirish

1. Bog'liqliklarni o'rnatish:
   ```bash
   flutter pub get
   ```

2. Tahlil va testlarni yurgizish:
   ```bash
   flutter analyze
   flutter test
   ```

3. Ilovani ishga tushirish:
   ```bash
   flutter run
   ```

## `USE_MOCK` bayrog'i

Ilova `main.dart` ichidagi `const bool useMock = bool.fromEnvironment('USE_MOCK', defaultValue: false);` bayrog'i orqali standart holatda **to'g'ridan-to'g'ri haqiqiy FastAPI backend** bilan ishlaydi:

- **API rejim (`USE_MOCK=false`, standart holat):** `DioClient`, `AuthInterceptor`, `DioTokenRefresher` va haqiqiy remote data source'lar orqali `ABUBAKR12u/CRM` serveriga ulanadi (debug rejimda Android emulyatorda `http://10.0.2.2:8000/api/v1`, boshqa platformalarda `http://127.0.0.1:8000/api/v1`).
  ```bash
  flutter run
  ```
- **Mock rejim (`USE_MOCK=true`, faqat lokal UI/test uchun):** Backend yoqilmagan vaqtda mock repozitoriylar bilan ishlatish uchun:
  ```bash
  flutter run --dart-define=USE_MOCK=true
  ```

## Release APK imzolash (`uz.aiops.mobile`)

Release APK debug kalit bilan imzolanmaydi. Lokal yig'ish uchun `android/key.properties.example` asosida `android/key.properties` yarating (gitga commit qilinmaydi) yoki CI da `ANDROID_KEYSTORE_PATH`, `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_ALIAS`, `ANDROID_KEY_PASSWORD` muhit o'zgaruvchilarini bering.

## Haqiqiy API bilan ishlatish (`ABUBAKR12u/CRM` FastAPI)

Backend serverga ulanish uchun `USE_MOCK=false` va `API_BASE_URL` bayroqlarini bering:

- **Android Emulyator:**
  ```bash
  flutter run --dart-define=USE_MOCK=false --dart-define=API_BASE_URL=http://10.0.2.2:8000/api/v1
  ```
- **Haqiqiy telefon (USB `adb reverse tcp:8000 tcp:8000`) yoki Windows desktop:**
  ```bash
  flutter run --dart-define=USE_MOCK=false --dart-define=API_BASE_URL=http://127.0.0.1:8000/api/v1
  ```
- **Production (HTTPS):**
  ```bash
  flutter build apk --release --dart-define=USE_MOCK=false --dart-define=API_BASE_URL=https://<api-domen>/api/v1
  ```

Ulangan API endpointlar (`ApiEndpoints`):

| Funksiya | Metod | Endpoint yo'li | Izoh |
| --- | --- | --- | --- |
| Tizimga kirish | `POST` | `/auth/login` | `application/x-www-form-urlencoded`: `username`, `password` |
| Joriy hisob / Profil | `GET` | `/auth/me` | `user`, `organization`, `organizations`, `membership` |
| Token yangilash | `POST` | `/auth/refresh` | `{"refresh_token": "..."}` (rotation) |
| Tizimdan chiqish | `POST` | `/auth/logout` | Sessiyani darhol yopish |
| Profilni yangilash | `PATCH` | `/profile/` | `{"name": "..."}` |
| Tashkilotlar ro'yxati | `GET` | `/organizations/` | Foydalanuvchi tashkilotlari |
| Tashkilot almashtirish | `POST` | `/auth/switch-organization` | `{"organization_id": int}` |
| Vazifalar ro'yxati | `GET` | `/tasks/` | `?status=&page=1&size=50` (`Page[TaskResponse]`) |
| Vazifa holatini o'zgartirish | `PATCH` | `/tasks/{id}/status` | `{"status": "...", "note": "..."}` |
| Parolni tiklash | `POST` | `/auth/forgot-password` | `{"email": "...", "locale": "uz"}` |
| Yangi parol o'rnatish | `POST` | `/auth/reset-password` | `{"token": "...", "password": "...", "confirm": "..."}` |

## Haqiqiy backend integratsiya testi

`@Tags(['backend'])` tegidagi integratsiya testi faqat server manzili va test hisob ma'lumotlari berilganda ishlaydi (aks holda avtomatik `skip` qilinadi):

```bash
flutter test --tags backend \
  --dart-define=API_BASE_URL=https://api.example.com/v1 \
  --dart-define=TEST_EMAIL=user@example.com \
  --dart-define=TEST_PASSWORD=your_password
```

Oddiy birlik va vidjet testlarini backend'siz ishga tushirish:

```bash
flutter test --exclude-tags backend
```

## Release build va imzo (CI/CD)

- Hozirgi `android/app/build.gradle.kts` konfiguratsiyasida release APK vaqtincha Android debug kaliti (`signingConfig = signingConfigs.getByName("debug")`) bilan imzolanadi; loyihaga hech qanday keystore commit qilinmaydi.
- Production release uchun haqiqiy keystore keyinroq GitHub Secrets orqali ulanadi.
- GitHub Actions (`.github/workflows/ci.yml`) `main` branchdagi push va PR larda `flutter analyze`, `flutter test --exclude-tags backend` va `flutter build apk --release` qadamlarini bajaradi.
