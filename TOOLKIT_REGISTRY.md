# سجل الأدوات والبيئات — `TOOLKIT_REGISTRY.md` (`SHADOW-INK-REFORGED`)

> **السياسة:** أدوات مجانية ومفتوحة المصدر 100% فقط — **صفر اشتراكات، صفر APIs مدفوعة، صفر نسخ تجريبية، صفر أسرار أو حسابات سحابية مخفية.**
> **مصدر الحقيقة:** `SHADOW-INK-ENGINEERING-TOOLKIT/REFORGED/TOOLKIT_REGISTRY.md` + الفحوص الفعلية المسجّلة في `#16` و`#30` (`evidence/before_baseline/`).

## 1. مقارنة البيئات الثلاث (`VERIFIED` مقابل `BLOCKED`)

| البيئة | العتاد / النظام | المحرك والأدوات المتحقق منها | حدود الدليل والاستخدام |
| --- | --- | --- | --- |
| **مضيف المستخدم (Windows)** | Windows 11 Pro (Build 26300)، `AMD Ryzen 5 PRO 7545U` (6C/12T)، **`AMD Radeon(TM) Graphics` (`512 MB UMA VRAM`, Driver `32.0.32031.5009`)**، **`7.28 GiB RAM`** | وفق سجل المضيف السابق: `Godot 4.8-stable` (Win64)، `Export Templates 4.8.stable`، `Temurin JDK 17` (`17.0.21.1+2`)، `Android SDK` (`android-35/36`, `build-tools 35.0.0/36.1.0`)، `adb.exe`، `Git 2.56.0`، و`debug.keystore` محلي (مسح من Git). | **بيئة الحقيقة لأداء Windows `512 MB VRAM`!** لم يُعَد قياس بناء Wave 3 عليها بعد (`BLOCKED` لحين سحب الفرع وتشغيل `.cmd`). |
| **البيئة السحابية (Cloud VM)** | Ubuntu 24.04 x86_64، `15 GiB RAM`، `85 GiB` قرص حر | **`Godot 4.8.stable.official.6b1d9928d`** (`/home/antigravity/.local/bin/godot` — `SHA-512` مطابق)، `xvfb-run`، `Mesa 25.2.8` (`OpenGL 4.5` و`Vulkan 1.4.318` CPU **`llvmpipe`**)، `ffmpeg 6.1.1`، `python3-pil 10.2.0` / `numpy 1.26.4` (عبر `/usr/bin/python3`)، `OpenJDK 21.0.13.0.3`، `adb 1.0.41/37.0.1`، `sdkmanager`، `git 2.56.1`، `gh`، خطوط `Noto Arabic`. | **فحص برمجي واختبارات headless ومعاينة بصرية فقط.** رندرة **`Mesa llvmpipe` ليست دليلًا على أداء Windows `512 MB VRAM` أو هاتف Android حقيقي.** |
| **هاتف Android فعلي** | لم يُربط بعد في هذه الجلسة | غير متوفر (`adb devices` بلا جهاز متصل) | **`BLOCKED`** — مؤجّل لبوابة المرحلة 7 واختبار الحرارة واللمس الحقيقي. |

## 2. دليل اختيار `gl_compatibility` على `AMD Radeon 512 MB VRAM`

| المشهد (`evidence/before_baseline/baseline_metrics.json` — `BEFORE`) | `gl_compatibility` (`opengl3`) VRAM | `mobile` (Vulkan) VRAM | نسبة زيادة Vulkan | ملاحظة هندسية |
| --- | --- | --- | --- | --- |
| `01_main_menu` | `20.32 MB` | `37.28 MB` | `1.83×` | — |
| `02_teravin_hud` (`250 DC`, `118K Prims`) | `28.74 MB` | `92.58 MB` | **`3.22×`** | استنزاف كبير لذاكرة `512 MB UMA` |
| `03_ink_bridge_barrier` (`273 DC`, `130K Prims`) | `28.79 MB` | `94.41 MB` | **`3.28×`** | أعلى عبء هندسي + Overdraw |
| `04_arvan_boss` (`191 DC`, `38K Prims`) | `28.83 MB` | `94.42 MB` | **`3.28×`** | — |
| `05_nihilor_dragon` (`210 DC`, `65K Prims`) | `29.23 MB` | `94.87 MB` | **`3.25×`** | — |

- **القرار الهندسي في Wave 3:** ضبط **`gl_compatibility`** كافتراضي في `project.godot` (سطح المكتب والموبايل) لحماية ميزانية `512 MB UMA VRAM` والهواتف الاقتصادية، مع الإبقاء على `Play-ShadowInk-Compatibility.cmd` و`Play-ShadowInk-Mobile.cmd` لاختبار المقارنة لاحقًا على جهاز المستخدم.
- **ملاحظة JDK بين البيئتين:** في سجل Windows السابق استُخدم `Temurin JDK 17`؛ أما في Cloud VM فيوجد `OpenJDK 21.0.13.0.3` (لم يُستخدم لتصدير APK هنا — بناء APK خارج نطاق Wave 3 Phase 2).

## 3. الأدوات المؤجَّلة / المستبعدة والمهارات المرجعية

| الأداة / المنظومة | الحالة | السبب / القيد |
| --- | --- | --- |
| **Blender / Krita / Inkscape / Audacity** | `BLOCKED` / غير مثبّتة في Cloud VM | الحد الأدنى لـBlender (`8 GB` RAM) يتجاوز `7.28 GiB` على مضيف المستخدم؛ يُكتفى بـ`Shadow_Ink_Warrior_Phase0.glb` والأصول الإجرائية في Wave 3. |
| **Android Studio / AVD Emulator** | مستبعد بالسياسة | يخنق `7.28 GiB RAM` ولا يعكس الحرارة/GPU الهاتف الفعلي؛ البديل: هاتف حقيقي عبر `ADB` في المرحلة 7. |
| **iOS Toolchain (macOS + Xcode)** | `BLOCKED` | يتطلب macOS وحساب وتوقيع Apple؛ خارج نطاق Windows وCloud VM. |
| **MCPs / إضافات طرف ثالث** | غير مفعّلة (`NOT_INSTALLED`) | لا اعتماد على `godot-mcp` أو `context7` أو `GUT`/`Beehave`/`LimboAI`/`Terrain3D`/`blender-game-assets`؛ جميع أدوات المشروع نقية بـ`GDScript`. |
| **مكتبة المهارات المخصصة** | **`36` مهارة (`NOT_INSTALLED`)** | محفوظة ومفهرسة في المستودع المستقل `zla318699-sys/SHADOW-INK-ENGINEERING-TOOLKIT` (`CUSTOM-SKILLS/README.md` و`REGISTRIES/activation.json` — `17` مرقّاة + `19` جديدة، وبقيت مهارات المورّدين معطَّلة). |
