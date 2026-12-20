# صرفيات الحجي — Al Hajji Expenses

**Package:** `com.alhajji.expenses` · **Platform:** Android (Flutter) · **Works fully offline**

<p align="center">
<img src="../docs/hajji/screenshots/1_lock.png" width="200">
<img src="../docs/hajji/screenshots/2_dashboard.png" width="200">
<img src="../docs/hajji/screenshots/4_expense_entry.png" width="200">
<img src="../docs/hajji/screenshots/9_wages.png" width="200">
</p>

---

## العربية

تطبيق لتسجيل ومتابعة صرفيات **مطعم الحجي** يومياً: تسجيل سريع بضغطة واحدة، مبيعات اليوم والرصيد التقديري، تقارير ومخططات، طباعة وصولات حرارية، ومشاركة عبر واتساب. يعمل بالكامل **دون إنترنت** وتبقى البيانات على الهاتف.

### الميزات
- **لوحة رئيسية**: مصروفات اليوم، عدد العمليات، مبيعات اليوم، الرصيد المتبقي التقديري، أزرار تسجيل سريع، آخر العمليات، اختصارات التقرير والطباعة وواتساب. تتحدث فوراً بعد أي تسجيل أو تعديل أو إلغاء.
- **الفئات الست الافتراضية**: يوميات العمال، صمون حجري، صمون كهربائي، غاز، لحم، دجاج — مع إضافة فئات وإعادة تسميتها وتغيير أيقوناتها وتعطيلها واستعادتها (لا تُحذف الفئات ذات السجل).
- **تسجيل الصرفية**: المبلغ + ملاحظات اختيارية. التاريخ والوقت والمستخدم ورقم العملية تُسجل تلقائياً. منع التكرار حتى لو ضُغط الزر مرتين.
- **إضافة صرف جديد**: اسم حر + مبلغ + فئة وملاحظات اختيارية.
- **يوميات العمال** (من الإصدار 1.1): يضيف المدير العمال ويومية كل واحد مرة واحدة من «الإعدادات ← العمال ويومياتهم». في شاشة «يوميات العمال» يظهر زر **تسليم** لكل عامل يسجل يوميته بضغطة، ويتحول إلى «تم التسليم» حتى يضغط المدير **تصفير الوردية الحالية** فتبدأ وردية جديدة ويعود الزر لكل العمال. لا يمكن تسليم نفس العامل مرتين في نفس الوردية، والتصفير لا يحذف أي عملية.
- **السجل**: بحث بالاسم، تصفية بالفئة والتاريخ والمبلغ، التفاصيل الكاملة، تعديل وإلغاء للمدير فقط (أو بموافقة المدير برمزه على نفس الجهاز)، مع حفظ القيم الأصلية في سجل التغييرات. لا يوجد حذف نهائي.
- **التقارير**: اليوم، أمس، الأسبوع، الشهر، فترة مخصصة، وحسب الفئة: الإجمالي، العدد، المتوسط، الأعلى، الأقل، التوزيع على الفئات، ومخطط يومي للمبيعات والمصروفات. تصدير PDF و CSV وطباعة.
- **يوم العمل بعد منتصف الليل** (1.2): «الإعدادات ← بداية يوم العمل» (افتراضياً 6 صباحاً). ما يُسجَّل بعد 12 ليلاً يُحسب على ليلة العمل نفسها، والوصل يبقى بتاريخه ووقته الحقيقيين. عند الترقية يُعاد احتساب الصرفيات السابقة تلقائياً (عدا الأيام المقفلة). وزر «نقل المبيعات إلى يوم آخر» لتصحيح مبيعات سُجلت بتاريخ خاطئ.
- **المبيعات والرصيد**: إدخال مبيعات اليوم، الرصيد التقديري = المبيعات − المصروفات، نسبة المصروفات، مقارنة بالأيام السابقة، مراجعة وإقفال اليوم (أي تعديل بعد الإقفال يحتاج المدير وسبباً ويُسجل).
- **الأمان**: دخول برمز PIN (مُشفر وغير مخزن كنص)، دور مدير ودور موظف، قفل تلقائي، قفل مؤقت بعد 5 محاولات خاطئة، سجل تدقيق لا يمكن حذفه.
- **النسخ الاحتياطي**: نسخة كاملة بملف واحد مع فحص سلامة (SHA-256)، مشاركتها، الاستعادة مع نسخة أمان تلقائية قبلها، ولا يُكتب فوق أي نسخة موجودة.

### التثبيت على الهاتف
1. نزّل ملف APK (انظر «بناء APK» أدناه).
2. افتح الملف على الهاتف، واسمح بـ «التثبيت من هذا المصدر» عند الطلب.
3. افتح «صرفيات الحجي»، اكتب اسم المطعم واسم المدير واختر رمز PIN.
4. من الإعدادات: أضف الموظفين، حدد رقم واتساب، واختر الطابعة.

الأدلة التفصيلية: [واتساب](../docs/hajji/WHATSAPP.md) · [الطابعات](../docs/hajji/PRINTING.md) · [النسخ الاحتياطي](../docs/hajji/BACKUP.md) · [قاعدة البيانات](../docs/hajji/DATABASE.md) · [الاختبارات](../docs/hajji/TESTING.md)

---

## English

A production Android app for recording and tracking the daily expenses of **Al Hajji Restaurant**. Offline-first: all registration, history, reports, printing and backups work without internet.

### Architecture
- **Flutter / Dart, Material 3**, Arabic-only RTL UI, Tajawal font, navy & gold design.
- **Clean Architecture**: `core/` (formatting, Baghdad time, PIN hashing) · `domain/` (entities, repository contracts, services: expenses, sales & day locking, reports, auth, settings, backup, messages) · `data/` (SQLite schema, migrations, repository implementations) · `platform/` (PDF, printers, WhatsApp, files) · `presentation/` (Riverpod state, screens, widgets).
- **SQLite** (`sqflite`) with versioned migrations, foreign keys, CHECK constraints, indexes and triggers that forbid deleting expenses or touching the audit log.
- **Riverpod** for state; a data-version counter makes every screen refresh immediately after any write.
- **SharedPreferences** for non-sensitive preferences (printer); **flutter_secure_storage** for the optional WhatsApp backend device key.
- **PDF** (`pdf`, `printing`) with embedded Arabic fonts; **ESC/POS** raster printing for Bluetooth/LAN thermal printers; Android print framework for A4/Wi-Fi/USB printers.

### Build
```bash
cd hajji_expenses
flutter pub get
flutter analyze
flutter test
flutter build apk --release
# → build/app/outputs/flutter-apk/app-release.apk
```
CI: `.github/workflows/android-build.yml` analyzes, tests, builds the release APK (and a debug APK on request), uploads it as the `al-hajji-expenses-apk` artifact, and publishes a GitHub Release only when you run it manually with **create_release = true** or push a `hajji-v*` tag.

### Release signing
No keys are stored in the repository. To produce a production-signed APK add these GitHub Actions secrets:
`HAJJI_KEYSTORE_BASE64`, `HAJJI_KEYSTORE_PASSWORD`, `HAJJI_KEY_ALIAS`, `HAJJI_KEY_PASSWORD`.

```bash
keytool -genkey -v -keystore upload-keystore.jks -keyalg RSA -keysize 2048 -validity 10000 -alias upload
base64 -w0 upload-keystore.jks   # → HAJJI_KEYSTORE_BASE64
```
Without them the release APK is signed with the **debug key** and its file name ends in `-test-debugsigned`: installable and fully functional, but not for Google Play, and a later production-signed version cannot be installed over it without uninstalling (back up first). Keep the keystore safe: losing it means you cannot update the installed app.

### What needs external setup
| Feature | Status |
|---|---|
| Manual WhatsApp sharing (intents) | Works now |
| Automatic WhatsApp (Cloud API) | Client implemented; needs your own HTTPS server + Meta WhatsApp Business account. Not active until configured. See `docs/hajji/WHATSAPP.md` |
| Bluetooth / LAN ESC/POS printers | Implemented; **not yet verified on a physical printer** |
| Android print service (A4, Wi-Fi, USB) | Implemented via the system print dialog |
| Direct raw USB thermal printing | Not implemented (needs a USB host plugin and test hardware); USB printers work through Android's print service when the printer vendor provides a print plugin |
