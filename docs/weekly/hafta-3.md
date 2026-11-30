# Hafta 3 hisoboti

## Qilingan ishlar
- **30.11 (Autentifikatsiya)** `auth_repository_impl.dart` dan placeholder tokenlarni (`access_token_placeholder`, `refresh_token_placeholder`) olib tashladim; mock/testlar uchun `MockJwtHelper` hamda haqiqiy rejim uchun `TokenPair`, `JwtValidator` va `InvalidTokenFailure` yaratdim.
- **30.11 (Autentifikatsiya)** `AuthRepositoryImpl` login'da JWT formati va `exp` ni tekshirib, yaroqsiz tokenda saqlamasdan `InvalidTokenFailure` qaytaradigan, splash'da esa muddati o'tgan token va refresh yo'qligida sessiyani tozalaydigan qildim; `TokenRefresher` va `AuthInterceptor` ga refresh rotation qo'llab-quvvatlovini qo'shdim.
- **30.11 (Backend integratsiyasi)** `main.dart` da `USE_MOCK` standart qiymatini `!kReleaseMode` ga o'tkazdim; `AppConfigValidator` va `ConfigurationErrorApp` orqali release'da `USE_MOCK=true` hamda yaroqsiz `API_BASE_URL` ni blokladim, `ErrorHandler`/`DioClient` da DNS va noto'g'ri format javoblarni `Failure` ga aylantirdim, `docs/api_contract.md` hujjatini yozdim.
- **30.11 (Multi-tenant xavfsizligi)** `SessionManager` (`epoch` va `CancelToken`) qo'shdim; `AuthInterceptor` va `DioClient` da so'rov tashkilot ID sini `options.extra` da saqlash, tashkilot almashtirilganda ketayotgan so'rovlarni bekor qilish, eski javoblarni tashlab yuborish va `403/404` da tanlovni tozalashni joriy qildim.
- **30.11 (Multi-tenant xavfsizligi)** `OrganizationBloc` da ruxsat etilmagan tashkilotni tanlashni blokladim, ro'yxatda yo'q saqlangan ID ni tozaladim; `OrganizationSelectScreen` da storage saqlash tugamaguncha Home'ga o'tmaslikni, `AppRouter` da esa tashkilotsiz biznes sahifalarni bloklashni qo'shdim.
- **30.11 (Sessiya va navigatsiya)** `AuthBloc` da bir martalik `SessionCheckRequestedEvent` va idempotent `LogoutRequestedEvent` (barcha BLoC holatlari va storagelarni tozalash bilan) qo'shdim, `SplashScreen`, `LoginScreen` va `HomeScreen` dagi takroriy navigatsiya/tekshiruvlarni olib tashladim; logout/refresh to'qnashuvida token saqlanmasligini ta'minladim.
- **30.11 (Maxfiy ma'lumotlar)** `SensitiveDataMasker` (`***`) yaratib, `LoggingInterceptor`, `AppBlocObserver` hamda Event/State/Entity `toString()` chiqishlarini maskaladim; release rejimda loglashni (`buildDioInterceptors`, `buildAppBlocObserver`) o'chirdim; parolni tiklash oqimida yakun/xato/bekor qilishda kod va emailni tozalab, `ShellRoute` orqali `ForgotPasswordBloc` ni yopiladigan (`close`) qildim.
- **30.11 (Testlar va CI/CD)** Yangi birlik/vidjet/integratsion testlarni (`app_config_test.dart`, `auth_repository_impl_test.dart`, `organization_select_screen_test.dart`, `sensitive_data_masker_test.dart`, `backend_integration_test.dart` va b.) yozdim; `.github/workflows/ci.yml`, `docs/qurilma-tekshiruvi.md`, `docs/texnik-hisobot.md` yaratdim va `README.md` ni yangiladim.
- **30.11 (Bajarilmagan / Kutilayotgan qismlar)** ALJABR brend ranglari va logotipi berilmagani uchun UI/UX brendga o'tish (B bo'limi) bajarilmadi; ulangan qurilma va real backend serveri bo'lmagani uchun qurilma sinovi hamda haqiqiy backend testi o'tkazilmadi.

## Muammolar
- `auth_repository_impl_test.dart` dagi `blocTest` asinxron `Dio` javobi kelmasdan oldin tugab qolib, `AuthStatus.failure` holatini kutmasdan yiqildi.
- `AuthInterceptor._clearSessionAndNotify()` 401 `onError` ichida `advanceEpoch()` chaqirib joriy so'rovning o'z `CancelToken` ini bekor qilgani sababli `UnauthorizedException` o'rniga `ServerException` (`DioExceptionType.cancel`) chiqdi.
- `organization_select_screen_test.dart` va `forgot_password_bloc_test.dart` widget testlarida `pumpAndSettle()` hamda `await bloc.close()` asinxron event tugashini kutib osilib qoldi.

## Yechim
- `blocTest` ga `wait: const Duration(milliseconds: 50)` qo'shib, asinxron natija chiqishini kutadigan qildim.
- `SessionManager` da `CancelToken` ni bekor qilmasdan faqat `epoch` oshiradigan `bumpEpoch()` metodini qo'shdim va `_clearSessionAndNotify()` hamda `403/404` handlerida shundan foydalandim.
- Widget testlarida `tester.runAsync(() => Future<void>.delayed(Duration.zero))` va `tearDown` / `addTearDown` ichida `close()` chaqirib muammoni hal qildim.
