
### تقویم و انتخاب مکان

- انتخاب و نمایش تاریخ تولد شمسی است؛ در ارتباط با API تاریخ میلادی ISO ارسال می‌شود تا قرارداد بک‌اند حفظ شود.
- فرم مکان، طول و عرض را پس از تأیید نقطه روی نقشه پر می‌کند. بازگشت بدون تأیید، مختصات قبلی را تغییر نمی‌دهد.
- تنظیمات نقشه در `lib/features/locations/providers/map_source_provider.dart` مستقل از فرم مکان است. پیش‌فرض OpenStreetMap است.
- سرویس کاشی XYZ را با `--dart-define=MAP_TILE_URL=...`، `--dart-define=MAP_ATTRIBUTION=...` و `--dart-define=MAP_ATTRIBUTION_URL=...` عوض کنید؛ برای سرویس با روش احراز هویت متفاوت، provider نقشه را توسعه دهید.
- نصب APK ساخته‌شده با USB: `./scripts/install-run-android.ps1 -Connection Usb`
- نصب با وای‌فای پس از جفت‌سازی: `./scripts/install-run-android.ps1 -Connection Wifi -WirelessAddress IP:PORT`
Map search: Photon demo (OpenStreetMap), occasional manual queries only, cached per session.
Configure MAP_SEARCH_URL to switch to a compatible hosted/self-hosted Photon endpoint.
Map city centering uses the selected city/province; the user must tap the exact point before confirming.
The public Photon demo has no uptime guarantee and should be replaced for larger usage:
https://github.com/komoot/photon#demo-server

### گفتگو و فایل‌ها

- در نسخهٔ وب، پراکسی همان دامنه باید هم مسیر `/api` و هم مسیر `/hubs/chat` را به بک‌اند هدایت کند. برای مسیر هاب که از SignalR Long Polling استفاده می‌کند، زمان انتظار پاسخ پراکسی را حداقل ۱۰۰ ثانیه بگذارید.
- تصاویر پروفایل، تصاویر مکان و مدارک از API خوانده می‌شوند. تنظیم سرویس ذخیره‌سازی در بک‌اند انجام می‌شود.
- مدارک مکان در قالب JPEG، PNG یا PDF تا ۵ مگابایت پذیرفته می‌شوند.
