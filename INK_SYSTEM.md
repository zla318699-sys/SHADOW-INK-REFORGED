# نظام الحبر العضوي والجسر والحاجز — `INK_SYSTEM.md` (`SHADOW-INK-REFORGED`)

> **الحالة:** مواصفة V2.0 متزامنة مع `src/ink/touch_ink_caster.gd` و`assets/shaders/ink_construct.gdshader` و`src/player/shadow_companion.gd` (`IMPLEMENTED_UNVERIFIED` لترقيات Wave 3 — Phase 2 لحين Phase 3).
> **العلاقة بالوثيقة السابقة:** يُحفظ [SHADOW_AND_INK_SYSTEM.md](SHADOW_AND_INK_SYSTEM.md) كما هو كمرجع تاريخي سابق، بينما تُعد هذه الوثيقة المواصفة الهندسية المحدّثة لمنظومة REFORGED V2.0.
> **القيود:** **صفر محاكاة سوائل فيزيائية** | **صفر `BoxMesh` بنية صلبة** | **صفر `SCREEN_TEXTURE`/`DEPTH_TEXTURE`** | الأسود الكربوني `#0D0D0F` حصري لحبر البطل والظل والتنين.

## 1. تشخيص العيب القاعدي والمعالجة الاقتصادية (`512 MB UMA VRAM`)

في النسخة القاعدية (`evidence/before_baseline/baseline_metrics.json`):
- مشهد `03_ink_bridge_barrier` كان الأثقل هندسيًا: **`273` Draw Calls** و**`130,358` Primitives** (`opengl3`) و**`94.41 MB` VRAM** (`vulkan`)، مع ألواح `BoxMesh` بنية صلبة وشفافية كاملة تسبّب Overdraw.
- **الحل الهندسي في Wave 3:**
  - استبدال `BoxMesh` بمجسمات **`ArrayMesh` عضوية مجمّعة (`Object Pooling`)** تحاكي ضربات فرشاة *fei-bai* ممزقة الحواف.
  - تطبيق **`ALPHA_SCISSOR_THRESHOLD = 0.36`** في `assets/shaders/ink_construct.gdshader` بدل الشفافية الكاملة `alpha_blend` للقضاء على تضخم Overdraw على `AMD Radeon 512 MB VRAM` والهواتف الاقتصادية.
  - فصل عمر المؤثر البصري (`fade_ratio`/`stage_progress`) عن عمر التصادم (`CollisionShape3D`)، وإضافة **مهلة أمان `0.25s`** عند انتهاء الجسر لمنع السقوط المفاجئ للاعب.

## 2. المراحل الست البصرية والفيزيائية (`stage_progress: 0..6`)

| المرحلة | الاسم في `touch_ink_caster.gd` | السلوك البصري (`ink_construct.gdshader`) | التصادم / الـ`Pool` |
| --- | --- | --- | --- |
| 1 | `drawing` | رسم الخط ومعاينة المسار والتقاط `Anchor` | معطّل (صفر بناء `Trimesh` أثناء السحب) |
| 2 | `spreading` | انتشار شعري عبر `ink_bleed_noise.png` (`wetness`) | معطّل |
| 3 | `forming` | تشكّل شريط *fei-bai* العضوي من `dry_brush_atlas.png` | تحجيم شكل تصادم مبسّط من الـ`Pool` |
| 4 | `shadow_anchoring` | نبض تثبيت الظل الحي (`seal_glow`) على الحافتين | التحقق من الخلو وعدم الحجب |
| 5 | `active` | بنية كربونية `#0D0D0F` نشطة ومستقرة | نشط ومطابق بصريًا |
| 6 | `cracking_dissolve` | تشقق وتلاشٍ جاف (`fade_ratio`) + مهلة `0.25s` | تعطيل التصادم وإرجاع الكائن للـ`Pool` |

## 3. الاستخدامات السبعة الكاملة (حفظ التوافق مع جميع العقود العامة)

1. **`bridge` (الجسر الحبري):** قوس فرشاة ممزق الحواف يلتقط أقرب زوج نقاط تثبيت (`anchors[0]`, `anchors[1]` في تيراڤين ودرازورا).
2. **`barrier` (الحاجز الحبري):** درع مقوّس أمام البطل يعكس مقذوفات أرفان و`corrupted_spirit`.
3. **`platform` (المنصة المؤقتة):** قرص حبري عائم عضوي للتنقل العمودي القصير.
4. **`trap` (الفخ الحبري):** دوامة حبر أرضية تبطئ وتؤذي الأعداء داخلها (خاصة `ancient_beast`).
5. **`puzzle_conduit` (وصلة اللغز):** تفعيل عُقد المجموعة **`"ink_conduit"`** القريبة لفتح بوابات وجسور روحية في تيراڤين.
6. **`hidden_path` (كشف المسار السري):** إبراز روابط مخفية نحو الملاذات والذكريات.
7. **`combat_protection` (الحماية القتالية):** صد وعكس المقذوفات والتنسيق مع `protective` في `shadow_companion.gd`.

- **حفظ العقود العامة المختبرة:** تبقى دوال `cast_from_slash`, `begin_screen_stroke`, `append_screen_stroke`, `end_screen_stroke` متاحة بالكامل في `touch_ink_caster.gd`، وتُصفَّر كل البنى المؤقتة عند الموت أو الحفظ أو تبديل العالم (بلا تخزينها في `shadow_ink_save_v2.json`).

## 4. التحقق

- اختبار انخفاض `Draw Calls` و`Primitives` لمشهد `03_ink_bridge_barrier` مقارنةً بخط الأساس (`273 DC`, `130,358 Prims`): **`BLOCKED` حتى تشغيل Phase 3 Profiler.**
- اختبار `pool_misses == 0` ومهلة `0.25s` وعدم تكرار الإصابات وتفعيل `"ink_conduit"`: **`IMPLEMENTED_UNVERIFIED` بانتظار Phase 3.**
