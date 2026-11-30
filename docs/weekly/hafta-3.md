# Hafta 3 hisoboti

## Qilingan ishlar
- **30.11** `auth_repository_impl.dart` dan placeholder tokenlarni (`access_token_placeholder`, `refresh_token_placeholder`) olib tashladim; mock/testlar uchun `MockJwtHelper` hamda haqiqiy rejim uchun `TokenPair`, `JwtValidator` va `InvalidTokenFailure` yaratdim.
- **30.11** `AuthRepositoryImpl` login'da JWT formati va `exp` ni tekshirib, yaroqsiz tokenda saqlamasdan `InvalidTokenFailure` qaytaradigan, splash'da esa muddati o'tgan token va refresh yo'qligida sessiyani tozalaydigan qildim; `TokenRefresher` va `AuthInterceptor` ga refresh rotation qo'llab-quvvatlovini qo'shdim.
- **30.11** `main.dart` da `USE_MOCK` standart qiymatini `!kReleaseMode` ga o'tkazdim; `AppConfigValidator` va `ConfigurationErrorApp` orqali release'da `USE_MOCK=true` hamda yaroqsiz `API_BASE_URL` ni blokladim, `ErrorHandler`/`DioClient` da DNS va noto'g'ri format javoblarni `Failure` ga aylantirdim.
- **30.11** `docs/api_contract.md` hujjatini yaratib, barcha taxminiy endpointlar va `TASDIQLANMAGAN` savollar ro'yxatini (jumladan multi-tenant backend majburiyatlarini) yozdim.
- **30.11** `SessionManager` (`epoch` va `CancelToken`) qo'shdim; `AuthInterceptor` va `DioClient` da so'rov tashkilot ID sini `options.extra` da saqlash, tashkilot almashtirilganda ketayotgan so'rovlarni bekor qilish va eski javoblarni tashlab yuborishni joriy qildim.
- **30.11** `AuthInterceptor` da logout/refresh bir vaqtda kelganda `epoch` o'zgarsa token saqlamaslik va qayta urinmaslik, `login`/`logout`/`refresh` 401 tsiklini istisno qilish hamda `403/404` da tashkilot tanlovini tozalashni qo'shdim.
- **30.11** `OrganizationBloc` da ruxsat etilmagan tashkilotni tanlashni blokladim, ro'yxatda yo'q saqlangan ID ni tozaladim; `OrganizationSelectScreen` da storage saqlash tugamaguncha Home'ga o'tmaslikni, `AppRouter` da esa tashkilotsiz biznes sahifalarni bloklashni qo'shdim.
- **30.11** `AuthBloc` da bir martalik `SessionCheckRequestedEvent` va idempotent `LogoutRequestedEvent` (barcha BLoC holatlari va storagelarni tozalash bilan) qo'shdim, `SplashScreen` dagi takroriy tekshiruv va navigatsiyani olib tashladim.
- **30.11** `app_config_test.dart`, `auth_repository_impl_test.dart`, `organization_select_screen_test.dart` hamda `auth_interceptor_test.dart`, `dio_client_test.dart`, `organization_bloc_test.dart`, `app_router_test.dart`, `auth_bloc_test.dart` ga yangi testlar qo'shdim.

## Muammolar
- `auth_repository_impl_test.dart` dagi `blocTest` asinxron `Dio` javobi kelmasdan oldin tugab qolib, `AuthStatus.failure` holatini kutmasdan yiqildi.
- `AuthInterceptor._clearSessionAndNotify()` 401 `onError` ichida `advanceEpoch()` chaqirib joriy so'rovning o'z `CancelToken` ini bekor qilgani sababli `UnauthorizedException` o'rniga `ServerException` (`DioExceptionType.cancel`) chiqdi.
- `organization_select_screen_test.dart` testida `pumpAndSettle()` va `await orgBloc.close()` asinxron event tugashini kutib osilib qoldi.

## Yechim
- `blocTest` ga `wait: const Duration(milliseconds: 50)` qo'shib, asinxron natija chiqishini kutadigan qildim.
- `SessionManager` da `CancelToken` ni bekor qilmasdan faqat `epoch` oshiradigan `bumpEpoch()` metodini qo'shdim va `_clearSessionAndNotify()` hamda `403/404` handlerida shundan foydalandim.
- Widget testida `tester.runAsync(() => Future<void>.delayed(Duration.zero))` va `tearDown` ichida `orgBloc.close()` ishlatib muammoni hal qildim.
