# Qurilmada tekshirish ro'yxati (`startup_app`)

Ushbu ro'yxat ilovani haqiqiy Android qurilma yoki emulyatorda qo'lda sinash uchun tuzilgan. Har bir bandni tekshirib, **Natija** ustunini to'ldiring.

## 1. Mock rejim (`flutter run --dart-define=USE_MOCK=true`)

| # | Tekshiruv | Amallar | Kutilgan natija | Natija |
| --- | --- | --- | --- | --- |
| 1 | Login | To'g'ri email va kamida 6 belgili parol kiritib **Kirish** ni bosing (`error@test.com` bilan xatoni ham sinang) | Muvaffaqiyatli kirgach tashkilot tanlash ekraniga o'tadi; `error@test.com` da server xatosi ko'rinadi | |
| 2 | Parolni tiklash | Login'dan **Parolni unutdim?** -> email -> kod (`123456`) -> yangi parol; shuningdek orqaga qaytib bekor qiling | Oqim login'ga qaytaradi; noto'g'ri kodda xato chiqadi; orqaga qaytganda avvalgi email/kod saqlanib qolmaydi | |
| 3 | Tashkilot tanlash | Tashkilotlar ro'yxatidan birini tanlang | Tanlov saqlangach **Bosh sahifa** ga o'tadi va tanlangan tashkilot nomi ko'rinadi | |
| 4 | Profil | Home'dan profil ikonkasini bosing -> tahrirlash tugmasini bosib ismni yangilang | Profil ma'lumotlari yuklanadi, yangi ism va avatar harfi saqlangach yangilanadi | |
| 5 | Tashkilot almashtirish | Home'dan **Tashkilotni almashtirish** tugmasini bosib boshqa tashkilotni tanlang, so'ng Profilga kiring | Oldingi tashkilot profil keshi tozalanib, yangi tashkilot uchun profil qayta yuklanadi | |
| 6 | Logout | **Chiqish** tugmasini bosing, so'ng tizim orqaga tugmasini bosing | Login ekraniga qaytadi; orqaga tugmasi bilan Home/Profilga qaytib kirib bo'lmaydi | |

## 2. Xavfsizlik, xatolar va tashqi ko'rinish

| # | Tekshiruv | Amallar | Kutilgan natija | Natija |
| --- | --- | --- | --- | --- |
| 7 | Token muddati o'tganda | Eskirgan access token va yaroqsiz refresh token bilan himoyalangan so'rov yuboring (API rejimda) | Refresh muvaffaqiyatsiz bo'lsa token va tashkilot tozalanib avtomatik Login ekraniga chiqariladi | |
| 8 | Noto'g'ri API manzili | `flutter run --dart-define=USE_MOCK=false --dart-define=API_BASE_URL=not-a-url` (yoki bo'sh) bilan ishga tushiring | So'rov yuborilmasdan **Konfiguratsiya xatosi** ekrani chiqadi | |
| 9 | Light / Dark rejim | Home ekranidagi mavzu almashtirish tugmasini bosing | Ilova Light va Dark rejimlar o'rtasida silliq almashadi, matnlar o'qilishi saqlanadi | |
| 10 | Release APK o'rnatish | `flutter build apk --release` dan chiqqan `app-release.apk` ni qurilmaga o'rnating | Ilova o'rnatiladi va ochiladi (eslatma: release rejimda mock o'chiq, `USE_MOCK=true` berilsa Konfiguratsiya xatosi chiqadi) | |
