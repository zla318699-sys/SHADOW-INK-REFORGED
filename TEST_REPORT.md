# تقرير الاختبارات والتحقق — SHADOW INK: REFORGED

> **ملخص النتائج المعتمدة (`Godot 4.8.stable.official.6b1d9928d`):**
> - **الاستيراد (`after_import.log` و`final_import.log`):** **`EXIT=0`، `0` أخطاء و`0` تحذيرات.**
> - **الاختبارات الآلية (`evidence/after_tests.log`):** **`82/82 PASS, 0 FAIL`** (`40/40` + `31/31` + `11/11`).
> - **بروتوكول منع التلفيق:** يُرفض نهائيًا الادعاء التاريخي غير الموثق بوجود *"142 اختبارًا"*؛ هذه الأرقام الـ**82** هي وحدها المرفقة بسجلات تشغيل خام قابلة لإعادة الإنتاج.

---

## 1. سجل الاستيراد (`Import Verification`)

| الملف | النتيجة | الأخطاء / التحذيرات | الملاحظات |
| --- | --- | --- | --- |
| `evidence/before_baseline/baseline_import.log` | `EXIT=0` | `0` أخطاء / `0` تحذيرات | `115` سطرًا؛ استيراد `Shadow_Ink_Warrior_Phase0.glb` (23 عظمة) و`NotoSansArabic.ttf`. |
| `evidence/after_import.log` | `EXIT=0` | `0` أخطاء / `0` تحذيرات | `26` سطرًا؛ استيراد جميع السكربتات والشيدرات الـ7 والأطالس الـ4 الجديدة. |
| `evidence/final_import.log` | `EXIT=0` | `0` أخطاء / `0` تحذيرات | `61` سطرًا؛ التحقق الختامي بعد توليد `.import`/`.uid` للصور الـ9 ومشهد تسجيل الفيديو. |

---

## 2. نتائج الاختبارات الآلية الثلاثة (`evidence/after_tests.log`)

| # | حزمة الاختبار | `BEFORE` | **`AFTER`** | رمز الخروج | الحالة |
| --- | --- | --- | --- | --- | --- |
| **1** | `tests/nine_realms_and_save_test.gd` | `40/40 PASS` | **`40/40 PASS, 0 FAIL`** | `EXIT_1=0` | `VERIFIED` |
| **2** | `tests/vertical_slice_and_systems_test.gd` | `31/31 PASS` | **`31/31 PASS, 0 FAIL`** | `EXIT_2=0` | `VERIFIED` |
| **3** | `tests/reforged_teravin_quality_test.gd` *(جديد)* | — | **`11/11 PASS, 0 FAIL`** | `EXIT_3=0` | `VERIFIED` |
| — | **الإجمالي** | **`71/71 PASS`** | **`82/82 PASS, 0 FAIL`** | **`0`** | **`VERIFIED`** |

> **توضيح سطر `ERROR: Parse JSON failed. Error at line 0: Expected key` (السطر 43 من `after_tests.log`):**
> هذا السطر **متوقّع ومقصود** داخل `nine_realms_and_save_test.gd` أثناء اختبار استعادة ملف حفظ رئيسي تالف عمدًا من النسخة الاحتياطية `.bak`، وقد تبعه فورًا:
> - `[PASS] Corrupted primary save JSON automatically recovers from .bak`
> - `[PASS] SHA-256 tampered primary save automatically recovers from .bak`

### تفاصيل الاختبارات الـ11 الجديدة في `reforged_teravin_quality_test.gd` (`VERIFIED`)
1. دعم `QualityManager` لمستويات `Low`, `Balanced`, `Medium` (alias), و`High`.
2. حفظ البطل لهيكل الـ**23 عظمة** ودعم `>= 21` حالة أنيميشن.
3. تبديل `WarriorAnimator` بنظافة عبر جميع الحالات الـ21+ شاملًا `menu_heroic` و`finisher`.
4. تشغيل وضع **`Shadow Fusion`** في `WarriorController`.
5. إخفاء أو إزالة مجسم سمكة القرش القديم **`Shadow_taper`**.
6. انتقال الظل الحي عبر جميع **الحالات النشطة الـ8** + حالة `suppressed`.
7. دعم `TouchInkCaster` لـ**الاستخدامات الـ7** وإعادة تدوير عقد `StaticBody3D` المجمّعة (`Object Pooling`).
8. تعريف `EnemyArchetypes` لـ**العائلات الست الكانونية** مع حفظ المعرّفات القديمة.
9. احتواء **تيراڤين** على **المناطق الـ7 المعيارية** (البوابة، الشلال، `ink_conduit`، مسلة الصدى، الجدارية، الساحة الدائرية ذات الـ6 أعمدة `CoverPillar`).
10. انتقال **أرفان `2.75m`** عبر **3 مراحل قتالية** وتنفيذ الشفاء عند الهزيمة.
11. احتفاظ `MobileTouchHud` بجميع **`BUTTON_IDS` الـ9** في واجهته العامة.

---

## 3. الاختبارات غير المنفّذة بعد (التزامًا ببروتوكول منع التلفيق)

| فئة الاختبار | الحالة | السبب / المطلوب |
| --- | --- | --- |
| **أداء Windows الفعلي (`AMD Radeon 512 MB UMA`, `~7GB RAM`)** | `PENDING_USER_APPROVAL` | القياسات الحالية تمت على `Mesa llvmpipe` السحابي فقط؛ بانتظار تشغيل المستخدم لـ`Play-ShadowInk-Compatibility.cmd`. |
| **اختبار اللعب البشري (`Section 32` — متعة اللعب/الإيقاع/الصوت)** | `PENDING_USER_APPROVAL` | يحتاج تجربة بشرية فعلية على جهاز المستخدم. |
| **اختبار جهاز Android حقيقي (`Touch`, الحرارة، `FPS`, `APK`)** | `NOT_STARTED` | بانتظار بوابة الخطوة 14 وتجهيز Android SDK في الخطوة 19. |
| **اختبارات انحدار العوالم 2–8 الكاملة** | `NOT_STARTED` | العوالم 2–8 مؤجلة عمدًا حتى اعتماد شريحة تيراڤين. |

---

## 4. فحوص الأمان والملفات (`VERIFIED` في Phase 4)

- **`export_presets.cfg`:** جميع حقول `keystore/*` الستة (`debug`, `debug_user`, `debug_password`, `release`, `release_user`, `release_password`) فارغة `""` (`EMPTY_OK`).
- **الملفات المحظورة (`.keystore`, `.jks`, `.pem`, `.key`, `.apk`, `.aab`, `.exe`, `.avi`, `.tmp`, `.pck`, `export_credentials.cfg`):** **`0`** ملفات في المستودع.
- **الفيديو والصور:** `9/9` صور `1280×720` RGBA PNG حقيقية + `evidence/teravin_reforged_gameplay.mp4` (`7.5s, 225 frames, h264 yuv420p, 4,050,718 B`).
- **إصلاح `Heavy Cleave` الذي كُشف أثناء Phase 3:** عولج اختطاف الهجوم القوي إلى `finisher` باشتراط صحة حرجة `<= 35%` عند `not force_check`؛ فارتفعت نتيجة `vertical_slice_and_systems_test.gd` من `30/31` إلى **`31/31 PASS`**.
