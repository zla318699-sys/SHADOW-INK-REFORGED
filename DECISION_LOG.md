# سجل القرارات المعمارية والفنية والحوكمة — SHADOW INK: REFORGED (V2.0)

> **سلطة المرجع:** `SHADOW INK — REFORGED MASTER PROMPT V2.0` وقرارات المستخدم المعتمدة (تيراڤين كـVertical Slice ومعيار جودة إلزامي أولًا، Android منصة الهدف وWindows للتطوير والاختبار، Full 3D Stylized Ink Wash، مستودع لعبة خاص منفصل عن مستودع الأدوات).
> **الحالات المعتمدة (القسم 33):** `VERIFIED` · `IMPLEMENTED_UNVERIFIED` · `PARTIAL` · `BLOCKED` · `NOT_STARTED` · `PENDING_USER_APPROVAL`.

---

## 1. القرارات الهندسية والفنية المعتمدة والمنفّذة في Wave 3

| المعرّف | القرار | الدليل / المبرّر التقني | الحالة |
| --- | --- | --- | --- |
| **DEC-V2-01** | **تحويل الافتراضي إلى `gl_compatibility` في `project.godot`** (`renderer/rendering_method` و`.mobile`). | أثبت القياس القاعدي (`baseline_metrics.json`) و`after_reforged_metrics.json` أن Vulkan يستهلك **`2.9×–3.5×` VRAM أعلى** (`92.6–97.5 MB` مقابل `27.0–33.8 MB`)؛ وهذا حاسم لكرت **`AMD Radeon(TM) Graphics (512 MB UMA VRAM)`** وللهواتف. | `VERIFIED` *(مقيس على `llvmpipe`)* |
| **DEC-V2-02** | **استبدال الضوضاء الثقيلة بأطالس مسبقة الحساب وحظر `SCREEN_TEXTURE` / `DEPTH_TEXTURE`.** | أُزيلت حلقات `28` hash/بكسل و`9` hash21/بكسل وحلقات `exp()` واستُبدلت بـ4 أطالس PNG (`ink_wash_lut`, `parchment_grain_tile`, `dry_brush_atlas`, `ink_bleed_noise`, `~339 KB`). | `VERIFIED` |
| **DEC-V2-03** | **استخدام `ALPHA_SCISSOR_THRESHOLD` بدل الشفافية الكاملة (`ALPHA`) في الحبر والظل.** | `0.36` في `ink_construct.gdshader` و`0.40` في `dense_black_ink.gdshader` لمعالجة Overdraw الذي سبّب انهيار `14 -> 6 FPS`. | `VERIFIED` |
| **DEC-V2-04** | **حصرية `#0D0D0F` الكربوني المطفي (`ROUGHNESS=0.95`, `SPECULAR=0.04`).** | محصور بالبطل والظل الحي والتنين وحبرهم فقط؛ جميع الأعداء والزعماء والبيئة بأرضية سطوع `>= #2F343A` (والأعداء `>= #3A3F45`) مع سقف سطوع بيئي دافئ لمنع التبييض الفاقع. | `VERIFIED` |
| **DEC-V2-05** | **فصل `LAYOUT_DIRECTION_LTR` للحاويات التخطيطية عن `TEXT_DIRECTION_RTL` للنصوص العربية.** | أُبقيت `LocalizationManager` على `LAYOUT_DIRECTION_RTL` لاجتياز عقد `vertical_slice_and_systems_test.gd` (`31/31`) مع تثبيت `LAYOUT_DIRECTION_LTR` صراحةً على `content_row` (`main_menu_ui.gd`) و`top_row` (`gameplay_hud.gd`) لتثبيت القائمة اليمنى وبطاقة الحيوية دون عكس أو تداخل. | `VERIFIED` |
| **DEC-V2-06** | **اشتراط صحة حرجة (`<= 35% HP`) للإجهاز التلقائي على `Heavy Attack`.** | يمنع `_try_contextual_finisher(false)` خطف `Heavy Cleave` إلى `finisher` على عدو مترنح بصحة كاملة، مع بقاء `request_finisher()` (`force_check=true`) متاحًا ضمن `3.2m`؛ أعاد اختبار القتال إلى `31/31 PASS`. | `VERIFIED` |
| **DEC-V2-07** | **استبدال الحلقات والكرات الضخمة بأختام أرضية نحيفة ولهب فانوس داخلي.** | أُلغيت حلقات `TorusMesh` البرتقالية والكرة الطافية (`r=0.28, y=2.05`)؛ حُوّلت إلى أختام أرضية رفيعة (`0.42–0.51m`) وفتيل داخل الفانوس (`r=0.11, y=1.24`). | `VERIFIED` |
| **DEC-V2-08** | **إعادة تشكيل التحكم اللمسي مع حفظ كامل عقود الـAPI.** | 4 أختام إبهام رئيسية (`هجوم` Tap/Hold، `مراوغة`، `صد`، `الحبر`) + كبسولات `قفل/قفز/الظل` واضحة (`27×sc`, خط `>= 13px`) + `تفاعل` سياقي، مع بقاء الـ9 `BUTTON_IDS` متاحة للاختبارات. | `VERIFIED` |
| **DEC-V2-09** | **الظل الحي (8 حالات) ورسم الحبر المجمّع (6 مراحل / 7 استخدامات).** | إخفاء `Shadow_taper` (سمكة القرش)، بناء شظية تنين سائلة بمجسات خطية، واستخدام `Object Pooling` لـ`ArrayMesh` عضوية مع مهلة أمان `0.25s` عند انتهاء الجسر. | `VERIFIED` |
| **DEC-V2-10** | **منع الموسيقى نهائيًا (`صفر Soundtrack`) والالتزام بالكانون الثابت.** | 14 بثًا صوتيًا بيئيًا/قتاليًا بلا موسيقى؛ ترتيب العوالم الـ9 ثابت؛ أسماء الحراس/الجروح 5–8 غير المؤكدة تبقى `[مقترح — بانتظار اعتماد المستخدم]`؛ لا تعدد لاعبين ولا أسطورة لاعب. | `VERIFIED` |
| **DEC-V2-11** | **عزل المستودع الخاص وتطهير الأسرار وحماية `main`.** | المستودع **`zla318699-sys/SHADOW-INK-REFORGED`** خاص (`isPrivate: true`) ومنفصل عن `SHADOW-INK-ENGINEERING-TOOLKIT`؛ مسح حقول `keystore/*` الستة؛ حفظ `main`/`backup`/`restore-point` عند `ae0529c`؛ والرفع محصور بالفرع `reforged/v2-teravin-slice` دون دمج PR. | `VERIFIED` |
| **DEC-V2-12** | **تقليص `TRAIL_MAX_POINTS` في `dragon_rig.gd` ومسح الذيل عند القفز `> 3.5m`.** | إزالة الخط القطري والذيل الممتد الشاذ عبر `05-nihilor-3d-ink-dragon.png`؛ مع استخدام `set_anchors_and_offsets_preset` لملء إطار `1280×720` دون قص. | `VERIFIED` |
| **DEC-V2-13** | **إبعاد ديوراما التنين لليسار في القائمة الرئيسية (`01`) + تيجان الصنوبر المقبّبة.** | إبقاء عنوان **`ظلّ الحبر`** والختم القرمزي نظيفَين 100%؛ وتحسين `_emit_pine_pad` إلى كتل عضوية ثلاثية الطبقات بدل الأقراص المسطحة. | `VERIFIED` |

---

## 2. القرارات المعلقة بانتظار موافقة المستخدم (`PENDING_USER_APPROVAL`)

- **بوابة الخطوة 14:** تجربة المستخدم لشريحة **تيراڤين** على جهاز Windows المحلي والموافقة الصريحة قبل تعميم الأسلوب على العوالم 2–8 أو تصدير `Windows .exe` / `Android .apk`.
- **اعتماد مقترحات العوالم 5–8 وتفاصيل التوازن الرقمي** الموسومة بـ`[مقترح — بانتظار اعتماد المستخدم]` في `WORLD_DESIGN_BIBLE.md` و`BOSS_DESIGN.md`.
- **معالجة التحسينات البصرية الصغرى (`KI-VIS-01..05`)** أو اعتمادها لموجة الصقل التالية.
- **موافقة دمج الفرع `reforged/v2-teravin-slice` في `main`** (لا يوجد دمج تلقائي).
