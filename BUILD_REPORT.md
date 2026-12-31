# تقرير البناء والإخراج — SHADOW INK: REFORGED

> **الحالة الحالية:** شريحة **تيراڤين** تعمل وتجتاز الاستيراد والاختبارات الآلية (`82/82 PASS`) على **`Godot 4.8.stable.official.6b1d9928d`** بإعداد **`gl_compatibility`** الافتراضي، **ولم يُنفَّذ أي تصدير ثنائي (`Windows .exe` أو `Android .apk/.aab`) في Wave 3** التزامًا ببوابة الموافقة المستقلة للخطوة 14 وتجهيز Android SDK في الخطوة 19.

---

## 1. إعدادات المحرك والمشغّلات (`VERIFIED` في الملفات)

| المكوّن | القيمة / الحالة الفعلية | الملاحظة |
| --- | --- | --- |
| **إصدار المحرك المستهدف** | `Godot 4.8.stable.official.6b1d9928d` | `VERIFIED` على Linux السحابي؛ التشغيل على Windows بانتظار المستخدم (`PENDING_USER_APPROVAL`). |
| **`project.godot` — `config/features`** | `PackedStringArray("4.8", "GL Compatibility")` | `VERIFIED` |
| **`renderer/rendering_method`** | **`"gl_compatibility"`** | `VERIFIED` — يوفّر `~2.9×–3.5×` VRAM مقارنة بـVulkan لكرت `512 MB UMA`. |
| **`renderer/rendering_method.mobile`** | **`"gl_compatibility"`** | `VERIFIED` |
| **الدقة الافتراضية / لون الخلفية** | `1280×720` / Warm Parchment `(0.937, 0.902, 0.835)` | `VERIFIED` |
| **`soft_shadow_filter_quality`** | `0` (أخف جودة تصفية ظلال) | `VERIFIED` |
| **`Play-ShadowInk-Compatibility.cmd`** | يُشغّل `--rendering-method gl_compatibility` ويسجل الأخطاء في `evidence\launch-error.log` | `VERIFIED` *(نصيًا)* — التشغيل على Windows `PENDING_USER_APPROVAL`. |
| **`Play-ShadowInk-Mobile.cmd`** | يُشغّل `--rendering-method mobile` للاختبار المقارن فقط على Windows | `VERIFIED` *(نصيًا)* — التشغيل على Windows `PENDING_USER_APPROVAL`. |

> **ملاحظة مسار Windows في المشغّلين:** يشير كلا الملفين `.cmd` إلى `D:\SHADOW-INK\Phase-1\Engine\Godot_v4.8-stable_win64.exe`؛ إن كان المحرك في مسار مختلف على جهاز المستخدم يُحدَّث سطر `GODOT_EXE` أو يُفتح المشروع مباشرةً من واجهة Godot 4.8.

---

## 2. حالة التنظيف الأمني لملف التصدير (`export_presets.cfg`)

- **تنظيف حقول التوقيع الستة (`VERIFIED`):**
  - `keystore/debug=""`
  - `keystore/debug_user=""`
  - `keystore/debug_password=""`
  - `keystore/release=""`
  - `keystore/release_user=""`
  - `keystore/release_password=""`
- **حماية `.gitignore`:** يستثني `.godot/`, `builds/`, `build/`, `export/`, `exports/`, `*.apk`, `*.aab`, `*.exe`, `*.pck`, `*.idsig`, `*.keystore`, `*.jks`, `*.pem`, `*.key`, `export_credentials.cfg`, `.env*`, `*secret*`, `*token*`, `*.tmp`, `*.avi` مع **إبقاء ملفات `*.import` النصية**.
- **عدد ملفات الأسرار/التوقيع/الثنائيات داخل المستودع:** **`0`** (`VERIFIED`).

---

## 3. حالة حزم التصدير التنفيذية

| الهدف | الحالة | السبب / شرط البدء |
| --- | --- | --- |
| **مخرجات المعاينة المختبرية (`9` صور PNG + `MP4` `7.5s`)** | **`VERIFIED`** | مولَّدة فعليًا في `evidence/screenshots/` و`evidence/teravin_reforged_gameplay.mp4` (`4,050,718 B`, `225` إطارًا). |
| **تصدير Windows (`.exe` / `.pck`)** | **`NOT_STARTED`** | بانتظار اعتماد المستخدم لشريحة تيراڤين (بوابة الخطوة 14) وتأكيد قوالب تصدير Godot 4.8 على Windows. |
| **تصدير Android (`.apk` / `.aab`)** | **`NOT_STARTED`** | بانتظار بوابة الخطوة 14 + تجهيز Android SDK الرسمي لـGodot 4.8 (`platform-tools`, `build-tools/36.1.0`, `platforms/android-36`, `cmdline-tools/latest`, `ndk/29.0.14206865`, `cmake/3.22.1`, ويفضّل `OpenJDK 17` أو `21+`) ومفتاح توقيع محلي لا يُرفع إلى Git أبدًا في الخطوة 19. |
| **إصدار iOS** | **`NOT_STARTED`** *(مؤجل)* | خارج نطاق الأولوية المعتمدة حاليًا (`Android Mobile` أساسي و`Windows` للتطوير والاختبار). |

---

## 4. تنبيه موارد `GitHub` والخصوصية

- المستودع الخاص: **`zla318699-sys/SHADOW-INK-REFORGED`** (`isPrivate: true`).
- لا تُرفع أي ملفات بناء (`.exe`, `.apk`, `.aab`, `.avi`) إلى Git، ولا يُدمج الفرع `reforged/v2-teravin-slice` في `main` دون موافقة صريحة من المستخدم.
