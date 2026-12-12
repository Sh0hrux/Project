# Hafta 4 hisoboti

## Qilingan ishlar
- **08.12 (Backend integratsiyasi — `ABUBAKR12u/CRM`)** `ApiEndpoints`, `DioClient` (`patch` metodi) va `ErrorHandler` ni haqiqiy FastAPI (`/api/v1`) shartnomasiga mosladim; FastAPI `{"detail": "<kod>"}` hamda 422 validatsiya xatolari tushunarli o'zbekcha xabarlarga tarjima qilindi.
- **08.12 (Autentifikatsiya va Profil)** `AuthRemoteDataSourceImpl` login so'rovini OAuth2 `application/x-www-form-urlencoded` (`username`, `password`) formatiga o'tkazdim; tokenlar saqlangach `GET /auth/me` orqali foydalanuvchi, tashkilot, rol va bo'lim ma'lumotlari yuklanadigan hamda `PATCH /profile/` orqali ism yangilanadigan qildim; `UserModel` da `int` ID qo'llab-quvvatlovini tuzatdim.
- **08.12 (Tashkilot almashtirish)** `OrganizationRepository` va `OrganizationBloc` ga haqiqiy `POST /auth/switch-organization` (`{"organization_id": int}`) ulashini qo'shdim; tashkilot almashtirilganda `ProfileBloc` va `TasksBloc` to'liq tozalanib, eski tashkilot ma'lumotlari yangisida ko'rinmasligi ta'minlandi.
- **08.12 (Vazifalar moduli)** `lib/features/tasks/` (Clean Architecture: `TaskItem`, `TaskModel`, `TaskRemoteDataSourceImpl`, `TaskRepositoryImpl`, `TasksBloc`, `TaskCard`) yaratib, `GET /tasks/` (`Page[TaskResponse]`) va `PATCH /tasks/{id}/status` ni uladim; `HomeScreen` da vazifalar ro'yxati, holat filtrlari, pull-to-refresh va tarmoq xatolarida qayta urinish UI qo'shdim.
- **08.12 (Android va hujjatlar)** `android/app/src/main/AndroidManifest.xml` ga `INTERNET` ruxsatini, `debug/AndroidManifest.xml` ga lokal HTTP sinov uchun `usesCleartextTraffic="true"` qo'shdim; `docs/api_contract.md`, `README.md` va testlarni (`tasks_bloc_test.dart`, `dio_client_test.dart`, `error_handler_test.dart`, `organization_bloc_test.dart`, `auth_repository_impl_test.dart`, `backend_integration_test.dart`) yangiladim.
- **12.12 (Doimiy API ulash va xavfsizlik tuzatishlari)** `main.dart` da `USE_MOCK` standart qiymatini `false` ga o'tkazib, ilovani doimiy ravishda haqiqiy `ABUBAKR12u/CRM` API'ga uladim; birinchi tashkilot tanlanganda (`null -> id`) va almashtirilganda `epoch` hamda `ProfileBloc`/`TasksBloc` `_generation` izolyatsiyasini, startup'da server bilan tashkilot sinxronlashni qo'shdim.
- **12.12 (403/404, Login/Logout poygasi va Parolni tiklash)** `AuthInterceptor` da `404` va amal `403` xatolarida tanlangan tashkilot o'chib ketmasligini, `blocked` da logout, `noOrganization` da tashkilot tozalanishini sozladim; `AuthBloc` da bir vaqtdagi Login va Logout to'qnashuvini `_operationId` va `_logoutCompleter` bilan himoyaladim; `VerifyCodeScreen` dagi `Mock: 123456` yozuvini olib tashlab, parol tiklashni FastAPI `reset_token` (`10..256`) va `StrongPassword` qoidasiga mosladim.
- **12.12 (Android paket nomi, Release imzo va jonli backend testi)** Android paket nomini `uz.aiops.mobile` ga o'zgartirdim, `build.gradle.kts` dan debug signing'ni olib tashlab haqiqiy `release` keystore sozlamasini (`key.properties` / `ANDROID_KEYSTORE_*`) qo'shdim hamda `http://127.0.0.1:8000/api/v1` jonli FastAPI serverida `flutter test --tags backend` ni muvaffaqiyatli o'tkazdim.

## Muammolar
- `UserModel.fromJson` da `id` maydoni faqat `String?` sifatida cast qilingani uchun FastAPI qaytargan `int` ID'larda xato berish xavfi bor edi.
- `android/app/src/main/AndroidManifest.xml` da `INTERNET` ruxsati yo'q edi (faqat debug manifestda bor edi), bu release APK'da tarmoq so'rovlarini bloklaydi.
- Kompyuterda Docker va MySQL o'rnatilmagani hamda Android telefon/emulyator ulanmagani sababli jonli backend server va qurilma videosi hozircha lokalda bajarilmadi.

## Yechim
- `UserModel.fromJson` da `json['id']?.toString()` ga o'tkazdim va `AuthRepositoryImpl` da login'dan keyin `GET /auth/me` chaqirishni qo'shdim.
- `main/AndroidManifest.xml` ga `INTERNET` ruxsatini, `debug/AndroidManifest.xml` ga esa faqat debug uchun `usesCleartextTraffic="true"` qo'shdim.
- Barcha FastAPI shartnomalari (form login, `/auth/me`, `PATCH /profile/`, `POST /auth/switch-organization`, `GET /tasks/`, xato kodlari va tenant izolyatsiyasi) birlik, BLoC va vidjet testlari bilan tasdiqlandi; jonli backend sinovi uchun `backend_integration_test.dart` tayyorlandi.
