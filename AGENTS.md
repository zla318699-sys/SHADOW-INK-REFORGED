# AGENTS.md — SHADOW INK — REFORGED V2.0 (`SHADOW-INK-REFORGED`)

> **حالة المستودع:** المستودع **الخاص** الرسمي لكود اللعبة (`zla318699-sys/SHADOW-INK-REFORGED` — `private: true`؛ **ممنوع جعله عامًا أبدًا، وممنوع `git merge` لأي PR أو الانتقال التلقائي لمرحلة دون موافقة صريحة من المستخدم**).
> **النسخة القاعدية المحمية:** `ae0529c` (`main`, `backup/pre-reforged-main`, `restore-point/pre-reforged-baseline`)؛ قياسات `BEFORE`: `35873a5`؛ فرع العمل النشط: `reforged/v2-teravin-slice`.

## 1. هوية المشروع ومصدر الحقيقة (V2.0 Authority)

- **اللعبة:** `SHADOW INK` (`ظلّ الحبر`) — مغامرة قتال وحركة ثلاثية الأبعاد كاملة بأسلوب اللوحة الحبرية الحية (**Full 3D Stylized Ink Wash — Living Ink Painting**).
- **أولوية V2.0 المعتمدة:**
  - **تيراڤين (Teravin)** هي الشريحة الرأسية القابلة للعب ومعيار الجودة (`Playable Vertical Slice & Quality Benchmark` — 7 مناطق مترابطة، `15–25` دقيقة `[مقترح — بانتظار اعتماد المستخدم]`) قبل التوسع إلى بقية العوالم الثمانية.
  - **Android Mobile** هو منصة الهدف الأساسية للمنتج النهائي وتجربة التحكم، و**Windows** هو مضيف التطوير والاختبار الأولي (و**iOS مؤجّل** — `BLOCKED` على Windows لمتطلبات macOS/Xcode/Apple Signing).
  - جودة اللعب والمتعة والأداء الميداني تتقدّم على عدد الأنظمة أو مساحة الخرائط.
- **المحرك واللغة:** `Godot 4.8-stable` (`4.8.stable.official.6b1d9928d`، النسخة القياسية غير .NET)، **`GDScript`** مكتوب بأنواع ثابتة.
- **المحرك الرسومي الافتراضي المعتمد في Wave 3:** **`gl_compatibility`** (OpenGL 3.3 / GLES3) افتراضيًا على سطح المكتب والموبايل! السبب الموثق: على بطاقة المستخدم **`AMD Radeon(TM) Graphics` بذاكرة مشتركة `512 MB UMA VRAM`**، أثبت قياس خط الأساس (`evidence/before_baseline/baseline_metrics.json`) أن `mobile` (Vulkan) يستهلك **`3.2×–3.3×` VRAM أعلى** (`92.58–94.87 MB` مقابل `28.74–29.23 MB` تحت `gl_compatibility`). يظل `Play-ShadowInk-Mobile.cmd` متاحًا للمقارنة فقط.
- **تسلسل المرجعية:** قرارات المستخدم الحالية ← `SHADOW INK — REFORGED MASTER PROMPT V2.0` ← `BUILD-PLAN/approved-plan.md` ← `DESIGN/canon.md` ← وثائق الجذر هنا (ومستودع الأدوات المستقل `zla318699-sys/SHADOW-INK-ENGINEERING-TOOLKIT`).

## 2. ثوابت القصة والقيود غير القابلة للتفاوض (`DESIGN/canon.md`)

- **القصة الثابتة:** الظل المستقل شظية من التنين الحبري أنقذت المحارب عند دمار قريته؛ يتحول الانتقام إلى استعادة ما فُقد. المعلّم المقنّع دبّر اليقظة وراقب متنكرًا ويُكشف في نيهيلور كزعيم أخير أقوى. يُهزم التنين فيتلاشى الظل ويضحّي بنفسه كالكوبري الأخير في نيهيلور؛ يعبر البطل وحده لمواجهة المعلّم. **لا أسطورة يبنيها اللاعب، لا نهايات متفرعة، لا تعدد لاعبين.**
- **شفاء الحرّاس لا قتلهم:** هزيمة كل حارس تُشفيه وتستعيده وتُهدّئ ألوان عالمه (لا إسقاط غنائم عشوائية).
- **العوالم التسعة بالترتيب الثابت (فتح متسلسل وعودة قابلة للانعكاس بعد الفتح):**
  `1. تيراڤين` ← `2. درازورا` ← `3. نوكسيل` ← `4. سيلورا` ← `5. إجنار` ← `6. بلوڤين` ← `7. أنيڤورا` ← `8. ميكاڤور` ← `9. نيهيلور`.
  - **حد المقترحات:** أي تفاصيل غير منصوص عليها في الكانون أو الخطة المعتمدة — وبخاصة أسماء حرّاس العوالم 5 و6 و8 الموجودة في `src/world/realm_registry.gd` (`Kalith`، `Morvan`، `Arkos`) وجروح العوالم 5–8 وميزانيات التوازن — **يجب أن تبقى موسومة `[مقترح — بانتظار اعتماد المستخدم]`**.
- **صفر موسيقى (`Zero Soundtrack`):** لا موسيقى خلفية إطلاقًا؛ فقط أصوات طبيعة ومؤثرات حبر ورياح وأجراس ريح غير ميلودية وخطوات ونصل عبر `src/core/procedural_audio.gd` (`AudioStreamWAV`, `22050 Hz` Mono) مع اهتزازات لمسية متدرجة (`src/core/haptics_manager.gd`).
- **قاعدة الحبر الكربوني الحصري:** ورق دافئ فاتح (`#EFE6D5`) وغسل بيئي مخفف (`#4A4E52` / `#5E7A6B` / `#B9BEB8`، وأرضية سطوع للأعداء `>= #3A3F45` وللزخارف/البيئة `>= #2F343A`). **الأسود الكربوني الكثيف المطفي `#0D0D0F` حصري للبطل والظل الحي والتنين الحبري وحبرهم فقط.** الختم القرمزي `#B8332A` أقل من `5%` من الشاشة.
- **المجانية الكاملة والأمان:** صفر أدوات أو APIs مدفوعة، صفر نسخ أصول، صفر مفاتيح توقيع أو كلمات مرور في Git (`export_presets.cfg` مُنقّى من الحقول الستة لـkeystore إلى `""` و`.gitignore` يستثني `*.keystore`, `*.jks`, `*.apk`, `.env*`, `export_credentials.cfg`).

## 3. ضوابط العتاد والأمان والبيئات

| البيئة | المواصفات المؤكدة | الدور المسموح |
| --- | --- | --- |
| **مضيف المستخدم (Windows)** | Windows 11 Pro (Build 26300)، `AMD Ryzen 5 PRO 7545U` (6C/12T)، **`AMD Radeon(TM) Graphics` (`512 MB UMA VRAM`, Driver `32.0.32031.5009`)**، **`7.28 GiB RAM`** | بيئة التطوير والاختبار الحقيقية (`VERIFIED` من ملف المشروع السابق، يتطلب إعادة تحقق ميداني لكل بناء جديد). |
| **البيئة السحابية (Cloud VM)** | Ubuntu 24.04 x86_64، `15 GiB RAM`، `85 GiB` قرص حر، `Godot 4.8.stable.official.6b1d9928d`، **`Mesa llvmpipe` (رندرة CPU برمجية فقط)** | فحوص برمجية، استيراد، اختبارات headless، ومعاينة بصرية؛ **ليست دليلًا على أداء Windows `512 MB VRAM` أو Android حقيقي.** |

- **حوكمة الذاكرة (`7.28 GiB RAM`):** عملية ثقيلة واحدة فقط في كل مرة؛ لا محاكي Android Studio؛ عالم واحد فقط محمّل داخل `WorldStreamer`؛ تصدير Android المستقبلي بـ`gradle_build/use_gradle_build=false` لتجنب استنزاف RAM (متاح فقط عند إذن المرحلة 7 وهاتف فعلي).
- **العربية أولًا (`RTL`):** الخط الأساسي `assets/fonts/NotoSansArabic.ttf` (`SIL OFL-1.1`)، وتجنب عكس التسميات عبر `TEXT_DIRECTION_RTL` للنصوص مع ضبط تخطيط الحاويات المقصود (`LAYOUT_DIRECTION_LTR` حيث يلزم في `ink_ui_theme.gd`).
- **توافق الشيدرات:** جميع ملفات `assets/shaders/*.gdshader` يجب أن تعمل على `gl_compatibility` و`mobile` دون `SCREEN_TEXTURE` أو `DEPTH_TEXTURE` أو `hint_screen_texture` أو `hint_depth_texture` أو `VolumetricFog` أو محاكاة سوائل.

## 4. بروتوكول منع التلفيق والحالات الست المعتمدة

استخدم **فقط** الحالات الست التالية ولا تدّعِ اجتياز اختبارات Wave 3 أو تصدير APK أو اختبار هاتف فعلي دون دليل مرصود:
`VERIFIED` | `IMPLEMENTED_UNVERIFIED` | `PARTIAL` | `BLOCKED` | `NOT_STARTED` | `PENDING_USER_APPROVAL`.

- **الحقيقة القاعدية الحالية (`VERIFIED` في `evidence/before_baseline/`):**
  - استيراد `ae0529c` تحت Godot 4.8: `exit 0` (`0` أخطاء و`0` تحذيرات).
  - الاختبارات القاعدية (`baseline_tests.log`): `nine_realms_and_save_test.gd` = `40/40 PASS`، `vertical_slice_and_systems_test.gd` = `31/31 PASS` (الإجمالي **`71/71 PASS, 0 FAIL`** — يُرفض الاستشهاد بالرقم التاريخي غير المثبت "142 اختبارًا" كدليل جودة).
  - **تنبيه:** أي تغييرات من Wave 3 — Phase 2 على `src/` أو `assets/` أو `project.godot` تُعدّ `IMPLEMENTED_UNVERIFIED` حتى يُنهي التحقق الفعلي في Phase 3.

## 5. خريطة الملفات الحقيقية (`SHADOW-INK-REFORGED/`)

| المسار | المسؤولية |
| --- | --- |
| `src/core/` | `event_bus.gd`, `save_manager.gd` (`SAVE_VERSION = 2`), `localization_manager.gd`, `procedural_audio.gd`, `haptics_manager.gd`, `quality_manager.gd` |
| `assets/textures/`, `assets/shaders/`, `src/art/` | 4 أطالس PNG (`ink_wash_lut`, `parchment_grain_tile`, `dry_brush_atlas`, `ink_bleed_noise`)، 7 شيدرات اقتصادية، `ink_mesh_builder.gd`, `dragon_rig.gd`, `ink_vfx_pool.gd` |
| `src/player/`, `src/ink/`, `src/camera/`, `src/input/` | `warrior_visual_rig.gd`, `warrior_controller.gd`, `warrior_animator.gd`, `shadow_companion.gd`, `touch_ink_caster.gd`, `third_person_camera.gd`, `mobile_touch_hud.gd` |
| `src/enemies/`, `src/bosses/` | `enemy_archetypes.gd`, `enemy_base.gd`, `boss_base.gd`, `guardians_part1.gd`, `guardians_part2.gd`, `endgame_bosses.gd` |
| `src/world/`, `src/narrative/`, `src/ui/` | `realm_registry.gd`, `realm_builder.gd`, `world_streamer.gd`, `story_database.gd`, `dialogue_director.gd`, `ink_ui_theme.gd`, `main_menu_ui.gd`, `gameplay_hud.gd`, `pause_settings_ui.gd`, `world_map_overlay.gd`, `dialogue_overlay.gd` |
| `assets/models/`, `assets/fonts/` | `Shadow_Ink_Warrior_Phase0.glb` (23 عظمة)، `NotoSansArabic.ttf` (`OFL-1.1`) |
| `tests/`, `evidence/` | `nine_realms_and_save_test.gd`, `vertical_slice_and_systems_test.gd`, `visual_review_capture.gd`, `evidence/before_baseline/` |
| `project.godot`, `main.tscn`, `src/main_game.gd` | إعدادات المحرك (`gl_compatibility`), المشهد الجذري، ومنسّق القائمة واللعب |
