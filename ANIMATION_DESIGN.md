# تصميم الأنيميشن والكاميرا السينمائية — `ANIMATION_DESIGN.md` (`SHADOW-INK-REFORGED`)

> **الحالة:** مواصفة V2.0 جديدة داخل مستودع اللعبة، متزامنة مع `src/player/warrior_animator.gd` و`src/camera/third_person_camera.gd` و`src/art/dragon_rig.gd` (`IMPLEMENTED_UNVERIFIED` لترقيات Wave 3 — Phase 2 بانتظار التحقق الفعلي في Phase 3).
> **المرجعية:** `AGENTS.md` ← `SHADOW-INK-ENGINEERING-TOOLKIT/REFORGED/ANIMATION_DESIGN.md`.
> **قاعدة صارمة:** تحريك العظام الإجرائي وحده لا يكفي للأنيميشن البشري النهائي؛ يُستخدم كدعم انتقالي/مؤقت فائق الكفاءة فوق الهيكل `Shadow_Ink_Warrior_Phase0.glb` (23 عظمة) لحين اعتماد أصول حركة مخصصة إضافية بعد تيراڤين.

## 1. منظومة حالات البطل الـ21 (`src/player/warrior_animator.gd`)

يُحافظ على جميع العقود العامة المختبرة (`get_skeleton()`, `get_animator()`, `get_current_state()`, `get_active_clip()`, `get_bone_index()`, `trigger_hit_flash()`, `reset_bone_poses()`, `play_state()`) مع توسعة التغطية عبر `AnimationLibrary` + `AnimationPlayer` وانتقالات مزج ناعمة:

| المجموعة | الحالات المغطاة | ملاحظات الجودة والإحساس |
| --- | --- | --- |
| **التنقل الأساسي** | `idle` (تنوّع تنفّس ووقفة)، `walk`، `run`، `sprint`، `start`، `stop`، `turn` | مطابقة سرعة الخطوة مع سرعة الحركة لمنع الانزلاق الأرضي (`Anti-Slide`) |
| **الرأسية والمراوغة** | `jump`، `fall` / `land`، `dodge` | استقرار الأقدام عند الهبوط، وتمديد قصير لعباءة/وشاح `BoneAttachment3D` |
| **الهجوم والدفاع** | `attack_1`، `attack_2`، `attack_3`، `heavy_attack`، `guard`، `parry`، `counterattack` | فصل واضح بين `Anticipation` و`Active Cleave` و`Follow-through` لإظهار وزن نصل القصب (`1.38m`) |
| **ردود الفعل والذروة** | `hit`، `stagger`، `knockdown`، `recovery`، `finisher`، `shadow_fusion` | تعديل وضعية الإصابة (`<30% HP`) والإرهاق (`<20% stamina`) وقراءة فورية بلا تداخل |

- **إجراءات القوائم:** وضعية بطولية هادئة للقائمة الرئيسية عبر `warrior_visual_rig.gd` (`set_showcase_pose`) دون تجمّد صلب.

## 2. الكاميرا السينمائية والإخراج (`src/camera/third_person_camera.gd`)

تعتمد الكاميرا على `SpringArm3D` / تفادي العوائق لتجنب اختراق الجروف أو الصنوبر، وتغطي **5 أوضاع صريحة**:
1. **`Exploration`:** ارتفاع ومسافة متوازنان يكشفان معلم المعبد وطبقات الضباب الجبلية الثلاث (`Ma` وتكوين قاعدة الثلثات).
2. **`Combat`:** تركيز أوضح على قوس السلاح وإشارات `Telegraph` الخاصة بالأعداء دون تغطية البطل.
3. **`Boss`:** زاوية **أخفض وأوسع** لإبراز هيبة `أرفان` (`2.75m`) وأعمدة التثبيت الستة، ولاحقًا حجم التنين الحبري في نيهيلور.
4. **`Lock-on`:** تتبّع ناعم للهدف المقفول عليه مع تحرير آمن عند `Target Loss` أو موت/شفاء العدو.
5. **`Cinematic`:** تأطير القائمة الرئيسية الحية (ديوراما تيراڤين بالـ62% اليسرى) ولحظة دخول الحارس وشفائه.

- **الراحة البصرية وإمكانية الوصول:** تنعيم لمس الكاميرا دون تضارب مع وضع رسم الحبر، واحترام إعداد **`SaveManager.get_setting("camera_shake", true)`** لتعطيل الاهتزاز بالكامل (`0%`) عند رغبة اللاعب.

## 3. الحركة الهجينة للتنين الحبري والظل الحي

- **التنين الحبري (`src/art/dragon_rig.gd`):** 14 عظمة (`DragonSkeleton`) مع حركة موجية مترابطة لإظهار طيران ثعباني ملتف (`3/4 serpentine S-curve`) وتفكك ذيل من 7 أشرطة فرشاة.
- **الظل الحي (`src/player/shadow_companion.gd`):** حركة سيولة ومجسات غير بشرية (`5` مجسات موجية) منفصلة كليًا عن قوام الإنسان.

## 4. بوابات التحقق

- اختبار العقود العامة في `vertical_slice_and_systems_test.gd` (الانتقال بين الحالات، `hit_flash`, `reset_bone_poses`): **`IMPLEMENTED_UNVERIFIED` لـWave 3 بانتظار Phase 3**.
- فحص بصري لمنع انزلاق الأقدام وقصّ `SpringArm3D` داخل تيراڤين وساحة أرفان: **`BLOCKED` لحين التقاط اللقطات التسع ومراجعة الفيديو.**
