# راهنمای سادهٔ تغییرات موبایل

برنامه با همان تم سراسری و فونت وزیرمتن کار می‌کند. قیمت، موجودی، مدارک و وضعیت‌ها از بک‌اند خوانده می‌شوند؛ در موبایل موجودی یا تأیید هویت ساختگی نداریم.

## هر بخش کجاست؟

| بخش | فایل داخل lib |
| --- | --- |
| رنگ، فونت و ظاهر مشترک | app/theme/app_theme.dart |
| مسیر صفحه‌ها و محدودیت نقش | app/router/app_router.dart |
| صفحه اصلی و منوی صاحب مکان | features/home/presentation/pages/home_page.dart |
| صفحه اصلی کاربری که فقط مکان می‌خواهد | features/services/venue_only_home.dart |
| انتخاب آشنایی یا فقط مکان | features/services/service_preferences_page.dart |
| کیف پول و تاریخچه | features/services/wallet_page.dart |
| خرید اشتراک و بوست | features/services/shop_page.dart |
| تأیید خرید و تبدیل مبلغ/زمان | features/services/service_support.dart |
| مدارک خصوصی و ظرفیت مکان | features/services/venue_services_page.dart |
| ساخت درخواست رزرو | features/services/booking_page.dart |
| فهرست درخواست‌ها و تصمیم صاحب مکان | features/services/reservations_page.dart |
| الگو و ویرایش آفر | features/venues/presentation/pages/owner_offer.dart |
| تبلیغات مکان | features/venues/presentation/pages/owner_advertising.dart |
| چیدمان کارت کشف | features/profile/presentation/widgets/discovery_list.dart |
| عکس، نام، سن و نشان هم‌سلیقگی | features/profile/presentation/widgets/discovery_photo_header.dart |

## جریان‌های اصلی

- صاحب مکان: مشخصات مسئول ← مشخصات مکان ← ارسال کارت ملی و جواز یا قرارداد ← تأیید مدیریت ← نمایش عمومی و خرید تبلیغ. مدیریت مدارک را در پنل /venue-reviews بررسی می‌کند.
- کاربر آشنایی: فعال‌کردن مسیر آشنایی ← تکمیل پروفایل ← پلن رایگان در بک‌اند ← نمایش پیشنهادهای کشف.
- کاربر فقط مکان: بدون پروفایل آشنایی، مکان‌ها و درخواست‌های خودش را می‌بیند و وارد کشف افراد نمی‌شود.
- رزرو: درخواست اولیه به معنی رزرو قطعی نیست؛ صاحب مکان باید تأیید کند. ظرفیت و ساعت کاری را بک‌اند بررسی می‌کند.
- خرید: ابتدا مبلغ نهایی از بک‌اند گرفته می‌شود، سپس کاربر تأیید می‌کند. در قطع ارتباط، همان سفارش دوباره بررسی می‌شود تا خرید تکراری ساخته نشود.

## پول و زمان

مبلغ در بک‌اند ریال و در صفحه تومان است. اعتبار نقدی و هدیه جدا هستند. هدیه قابل برداشت نیست. شارژ آنلاین و برداشت هنوز فعال نیستند. زمان رزرو با ساعت تهران و نمایش ۲۴ساعته است.

## اجرای بررسی‌ها

```powershell
flutter analyze --no-fatal-infos
flutter test
powershell -ExecutionPolicy Bypass -File scripts/build-development-android.ps1
powershell -ExecutionPolicy Bypass -File scripts/install-run-android.ps1 -Connection Usb
```

عکس کارت کشف از عکس همان حساب در سامانه دریافت می‌شود. در صورت نبود عکس، وضعیت خالی نمایش داده می‌شود؛ عکس نمونه به حساب واقعی نسبت داده نمی‌شود.
