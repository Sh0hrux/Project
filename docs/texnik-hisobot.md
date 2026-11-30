# Yakuniy texnik hisobot (`startup_app`)

## 1. Bajarilgan ishlar holati (8 band bo'yicha)

| Band | Nima qilindi | Asosiy fayl / Commit | Testlar | Holat |
| --- | --- | --- | --- | --- |
| 1. Autentifikatsiya | Placeholder tokenlar olib tashlandi; `TokenPair`, `JwtValidator`, `InvalidTokenFailure`, refresh rotation va `MockJwtHelper` (faqat mock/test) qo'shildi | `lib/core/utils/jwt_validator.dart`, `token_pair.dart`, `auth_repository_impl.dart`, `token_refresher.dart` (`4aed8cd`) | `auth_repository_impl_test.dart`, `auth_interceptor_test.dart`, `token_storage_test.dart` | **Bajarildi** |
| 2. Backend integratsiyasi | Release'da `USE_MOCK=true` va yaroqsiz `API_BASE_URL` bloklandi; DNS/HTML/Format xatolari `Failure` ga aylantirildi; `docs/api_contract.md` yozildi | `lib/core/config/app_config.dart`, `dio_client.dart`, `error_handler.dart`, `docs/api_contract.md` (`3e393ca`, `3562e2f`, `d727b04`) | `app_config_test.dart`, `dio_client_test.dart`, `error_handler_test.dart`, `backend_integration_test.dart` | **Qisman (Backend kutilmoqda)** |
| 3. Multi-tenant xavfsizligi | Tashkilotsiz biznes sahifalar bloklandi; faqat backend ro'yxatidagi tashkilotga ruxsat berildi; `epoch` + `CancelToken` izolyatsiyasi va `403/404` da tozalash qo'shildi | `lib/core/network/session_manager.dart`, `organization_bloc.dart`, `organization_select_screen.dart`, `app_router.dart` (`c6e8ec1`, `4d8b848`, `d2eb522`) | `organization_bloc_test.dart`, `organization_select_screen_test.dart`, `app_router_test.dart`, `auth_interceptor_test.dart` | **Bajarildi** (server tekshiruvi backend zimmasida) |
| 4. Sessiya va navigatsiya | Bir martalik `SessionCheckRequestedEvent`, idempotent logout (barcha BLoC va storagelarni tozalash), passiv `SplashScreen`, logout/refresh to'qnashuv himoyasi | `lib/features/auth/presentation/bloc/auth_bloc.dart`, `app.dart`, `splash_screen.dart`, `main.dart` (`87c3fb9`) | `auth_bloc_test.dart`, `auth_interceptor_test.dart`, `widget_test.dart` | **Bajarildi** |
| 5. Maxfiy ma'lumotlar himoyasi | `SensitiveDataMasker` (`***`), release'da `LoggingInterceptor` va `AppBlocObserver` o'chirildi, `toString()` lar maskalandi, parol tiklashda kod/email tozalanib bloc `close` qilindi | `lib/core/utils/sensitive_data_masker.dart`, `logging_interceptor.dart`, `app_bloc_observer.dart`, `forgot_password_bloc.dart` (`5683b23`, `8ba5bd9`, `b943b02`) | `sensitive_data_masker_test.dart`, `forgot_password_bloc_test.dart` | **Bajarildi** |
| 6. UI/UX (Brendga o'tish) | ALJABR kompaniyasining tasdiqlangan brend ranglari (HEX) va logotip fayli berilmagani uchun brend `ColorScheme`, kontrast va stil yangilash boshlanmadi | `lib/core/theme/` (avvalgi bazaviy Material 3 mavzu) | `theme_cubit_test.dart`, `core_widgets_test.dart` | **Bajarilmadi (Brend ranglari kutilmoqda)** |
| 7. Testlar | 90 ta birlik/vidjet/integratsion mock test va `@Tags(['backend'])` tegidagi haqiqiy backend oqimi testi qo'shildi; `docs/qurilma-tekshiruvi.md` tayyorlandi | `test/...`, `dart_test.yaml`, `test/integration/backend_integration_test.dart`, `docs/qurilma-tekshiruvi.md` (`b58c467`, `f546288`, `b29823a`, `797e783`) | 90 ta mock test o'tdi; backend testi env yo'qligi sababli skip | **Qisman (Backend va qurilma kutilmoqda)** |
| 8. CI/CD | `.github/workflows/ci.yml` (`push`/`PR` on `main`: Java 17, Flutter `3.50.1`, `analyze`, `test --exclude-tags backend`, `build apk --release`) va README yangilandi | `.github/workflows/ci.yml`, `README.md` (`f2c5bbb`) | Lokal `flutter analyze`, `flutter test`, `flutter build apk --release` | **Bajarildi** (GitHub Actions natijasi push'dan keyin ko'riladi) |

---

## 2. Backend dasturchisi bilan kelishilishi kerak bo'lgan ochiq savollar (`docs/api_contract.md` -> `TASDIQLANMAGAN`)

1. Haqiqiy `API_BASE_URL` (staging va production) manzili nima?
2. Barcha endpoint yo'llari (`/auth/login`, `/auth/logout`, `/auth/refresh`, `/auth/profile`, `/auth/forgot-password`, `/auth/verify-code`, `/auth/reset-password`, `/organizations`) va HTTP metodlar (`PUT` vs `PATCH`) shundaymi?
3. Login va refresh javob JSON tuzilmasi (`access_token`, `refresh_token`, `user` maydon nomlari va wrapper) qanday?
4. Refresh token rotation bormi (har safar yangi `refresh_token` qaytadimi)?
5. Logout so'rovi body'da `refresh_token` talab qiladimi?
6. `verify-code` dan `reset_token` qaytadimi yoki `code` bilan `reset-password` ga yuboriladimi?
7. Foydalanuvchi va tashkilot ID'lari backendda `int` mi yoki `UUID string` mi?
8. Tashkilot tanlash faqat `X-Organization-Id` headeri bilan ishlaydimi yoki alohida endpoint bormi?
9. Har so'rovda backend `X-Organization-Id` ni JWT foydalanuvchi a'zoligiga qarshi tekshirib `403/404` qaytaradimi?
10. Xato javoblari formati (`{"message": "..."}`) va status kodlari qanday?

---

## 3. Ma'lum cheklovlar

- **Release imzo:** `android/app/build.gradle.kts` da hozircha Android debug kaliti (`signingConfig = signingConfigs.getByName("debug")`) ishlatiladi; production keystore keyinroq GitHub Secrets orqali ulanadi.
- **Haqiqiy backend sinovi:** Real server va test hisob ma'lumotlari (`API_BASE_URL`, `TEST_EMAIL`, `TEST_PASSWORD`) berilmagani uchun `backend_integration_test.dart` skip qilinadi.
- **Brend UI/UX:** ALJABR brend ranglari va logotipi taqdim etilmagani uchun brendga o'tish bajarilmadi.
- **Qurilma tekshiruvi:** Agentda ulangan Android telefon/emulyator yo'qligi sababli qo'lda tekshirish bajarilmadi (`docs/qurilma-tekshiruvi.md` da tayyor checklist qoldirildi).
