# دليل التوجه الفني — `ART_DIRECTION_BIBLE.md` (`SHADOW-INK-REFORGED`)

> **الحالة:** مواصفة V2.0 متزامنة مع مستودع اللعبة الفعلي (`IMPLEMENTED_UNVERIFIED` لتحديثات Wave 3 — Phase 2 لحين إتمام الفحص البصري والقياسي في Phase 3؛ لا ادعاء باكتمال بوابة الجودة البصرية بعد).
> **المرجعية:** `AGENTS.md` ← `SHADOW-INK-ENGINEERING-TOOLKIT/REFORGED/ART_DIRECTION_BIBLE.md` ← `DESIGN/canon.md`.
> **القيود الثابتة:** **صفر موسيقى** | لا أصول منسوخة أو مدفوعة | **الأسود الكربوني الكثيف `#0D0D0F` حصري للبطل والظل والتنين وحبرهم فقط** | القرمزي `#B8332A` أقل من `5%` من الشاشة.

## 1. الرؤية الإبداعية ونقد النسخة القاعدية المرفوضة (`evidence/before_baseline/`)

الهوية المعتمدة: **اللوحة الحبرية الحية ثلاثية الأبعاد (`Full 3D Stylized Ink Wash — Living Ink Painting`)** — استلهام مبادئ *Sumi-e* وتوازن الفراغ المقصود (`Ma`) والخط الشرقي/العربي دون أي نسخ لألعاب أو شخصيات قائمة.

| المشهد المرفوض (`BEFORE` — `baseline_metrics.json`) | العيب المرصود (`VERIFIED`) | المعالجة المستهدفة في Wave 3 |
| --- | --- | --- |
| `01_main_menu` (`19 DC`, Vulkan `37.28 MB`) | فراغ يساري 60%+ وأزرار إدارية وختم أحمر بدائي | ديوراما تيراڤين 3D حية في 62% اليسرى + عمود ورقي أنيق 38% يمينًا (`main_menu_ui.gd` + `main_game.gd`) |
| `02_teravin_hud` (`250 DC`, `118K Prims`, Vulkan `92.58 MB`) | أرضية عائمة، أشجار مخروطية، ظل كسمكة قرش، بطل لامع، 9 أزرار دائرية مزدحمة | 7 مناطق تضاريس متصلة، صنوبر ملتوٍ Catmull-Rom + `MultiMesh`، HUD مدمج `<10%`، 4 أختام لمس رئيسية |
| `03_ink_bridge_barrier` (`273 DC`, `130K Prims`) | ألواح `BoxMesh` بنية وحلقة `TorusMesh` برتقالية فجة | شرائط `ArrayMesh` عضوية *fei-bai* مجمّعة بـ`ALPHA_SCISSOR_THRESHOLD = 0.36` وقوس فرشاة أرضي |
| `04_arvan_boss` (`191 DC`, Vulkan `94.42 MB`) | زعيم صغير بقرص أصفر مسطح و5 كتل برتقالية فوق مربع خالٍ | أرفان `2.75m` + هالة 7 تعاويذ قماشية + رمح `3.4m` + شفرات رياح فرشاة داخل ساحة دائرية بـ6 أعمدة |
| `05_nihilor_dragon` (`210 DC`, `65K Prims`) | تنين بلاستيكي بذيل مبتور وأرضية مبلطة ملطخة بالوردي | خامة `#0D0D0F` مطفية `ROUGHNESS 0.95`، قرون/شعيرات، ذيل بـ7 أشرطة متلاشية + أرضية ورق نظيفة |

## 2. لوحة الألوان وقاعدة الحبر الكربوني الحصري

*(قيم `Linear RGB` ونسب `WCAG 2.1` مطابقة للجدول المحسوب في `SHADOW-INK-ENGINEERING-TOOLKIT/REFORGED/ART_DIRECTION_BIBLE.md`.)*

| الاسم | Hex | `Linear RGB (r, g, b)` | ميزانية الشاشة `[مقترح]` | الدور الصارم |
| --- | --- | --- | --- | --- |
| **Warm Parchment** | `#EFE6D5` | `(0.8632, 0.7913, 0.6654)` | `35% – 50%` | لون الورق الأساسي والضباب الخلفي |
| **Ivory** | `#F7F2E7` | `(0.9301, 0.8879, 0.7991)` | `10% – 20%` | أبرز مناطق الضوء و`Rim Light` وخلفيات الرقّ |
| **Carbon Black** | `#0D0D0F` | `(0.0040, 0.0040, 0.0048)` | `2% – 8%` (حتى `15%` قرب التنين) | **حصري للبطل، الظل الحي، التنين، وحبرهم فقط** |
| **Diluted Ink Gray** | `#4A4E52` | `(0.0685, 0.0762, 0.0844)` | `12% – 22%` | المعمار الأمامي، الجذوع، ملابس الأعداء، ظلال العالم |
| **Mist Gray** | `#B9BEB8` | `(0.4851, 0.5149, 0.4793)` | `15% – 28%` | الطبقة الوسطى، الجبال البعيدة، الغسل الضبابي |
| **Muted Jade** | `#5E7A6B` | `(0.1119, 0.1946, 0.1470)` | `5% – 14%` | الصنوبر، التحمّل، علامات شفاء تيراڤين |
| **Vermilion Red** | `#B8332A` | `(0.4793, 0.0331, 0.0232)` | **`< 5%` صارمًا** | الختم القرمزي، العافية، الإصابات ونقطة التركيز |

- **أرضية السطوع للأعداء والزعماء والبيئة:** الحد الأدنى للأعداء **`#3A3F45`** وللزخارف/البيئة **`#2F343A`** (`ink_wash_environment.gdshader` و`ink_wash_lut.png`). **ممنوع `#0D0D0F` أو `#000000` أو `#FFFFFF` أو البرتقالي/الأصفر الفاقع.**
- **هويات العوالم 1–9 (`[مقترح]` لـ5–8):** تيراڤين `#5E7A6B`، درازورا `#8A755B`، نوكسيل `#4E5869`، سيلورا `#688284`، إجنار `#8C584A`، بلوڤين `#5B6670`، أنيڤورا `#8D7B68`، ميكاڤور `#6D725F`، نيهيلور `#9A9D99` (تمزج بنسبة `<= 25%` فوق الورق).

## 3. الأطالس المسبقة الحساب والشيدرات السبعة (`assets/textures/` & `assets/shaders/`)

بسبب سقف **`512 MB UMA VRAM`** على `AMD Radeon(TM) Graphics`، أُلغيت حلقات الضوضاء الثقيلة واستُبدلت بـ4 أطالس `RGBA8` (`338.8 KB` إجمالًا على القرص) و7 شيدرات خالية تمامًا من `SCREEN_TEXTURE` و`DEPTH_TEXTURE` و`hint_screen_texture` و`hint_depth_texture`:

| الملف | الأبعاد / الحجم | الدور وملاحظات التوافق (`gl_compatibility` / `mobile`) |
| --- | --- | --- |
| `assets/textures/ink_wash_lut.png` | `256×32` (`7,180 B`) | 4 صفوف غسل سومي-إي (`0`: حجر/ورق، `1`: جادي تيراڤين، `2`: سيبيا معبد، `3`: ضباب أزرق رمادي)؛ أدنى RGB `#2F343A` |
| `assets/textures/parchment_grain_tile.png` | `512×512` (`158,255 B`) | ألياف *washi* غير ملحومة بدل الشبكة المربعة |
| `assets/textures/dry_brush_atlas.png` | `512×512` (`86,316 B`) | `Q0` ضربة سيف هلالية، `Q1` شعيرات *fei-bai*، `Q2` قطرات حبر، `Q3` ختم قرمزي مثمن أصلي |
| `assets/textures/ink_bleed_noise.png` | `256×256` (`95,209 B`) | `R`=انتشار شعري، `G`=تشقق جفاف، `B`=انسياب ضباب |
| `assets/shaders/ink_wash_environment.gdshader` | Spatial | أسطح العالم والأعداء والزعماء، `lut_row`, `wind_sway` (`COLOR.r`), أرضية سطوع `>= #2F343A` |
| `assets/shaders/dense_black_ink.gdshader` | Spatial | حصري `#0D0D0F`، `ROUGHNESS=0.95`, `METALLIC=0.0`, `SPECULAR=0.04`، تلاشي `COLOR.g` |
| `assets/shaders/ink_construct.gdshader` | Spatial | مراحل الحبر 1–6 (`stage_progress`) مع **`ALPHA_SCISSOR_THRESHOLD = 0.36`** لتفادي Overdraw |
| `assets/shaders/paper_grain_overlay.gdshader` | CanvasItem | قراءة Texture واحدة متكررة من `parchment_grain_tile.png` + vignette دافئ |
| `assets/shaders/stylized_water.gdshader` | Spatial | قراءتا UV سريعتان من `ink_bleed_noise.png` دون حلقات `exp()` ثقيلة |
| `assets/shaders/stylized_ink_fog.gdshader` | Spatial | بطاقات ضباب طبقي (`depth_draw_never`) بأقل Overdraw |
| `assets/shaders/brush_slash_vfx.gdshader` | Spatial | هلال ضربات السيف ورياح أرفان عبر `dry_brush_atlas.png` |

## 4. الواجهة العربية RTL والتحكم اللمسي والصوت البيئي

- **الشاشات الـ12 (`src/ui/`):** ثيم ورقي شفاف (`ink_ui_theme.gd`)، خط `NotoSansArabic.ttf` (`OFL-1.1`)، `LAYOUT_DIRECTION_LTR` للحاويات مع `TEXT_DIRECTION_RTL` للنصوص العربية؛ `main_menu_ui.gd` (62% يسار شفاف للمشهد الحي + 38% يمين مقتصد)، `gameplay_hud.gd` (شريط مدمج `<10%`، إخفاء `FPS` افتراضيًا خلف خيار `show_fps`، بانر وصول يتلاشى، `Boss HUD` نحيف، سجل قصة، شاشات تحميل/موت/نصر)، `pause_settings_ui.gd` (`Low/Balanced/High`، حد `30/60 FPS`، اهتزاز الكاميرا، `haptics_enabled`، حجم وشفافية الأزرار)، `world_map_overlay.gd`، و`dialogue_overlay.gd`.
- **التحكم اللمسي (`src/input/mobile_touch_hud.gd`):** الإبقاء على `9 BUTTON_IDS` في الـAPI مع خفض الازدحام البصري إلى **4 أختام لمس رئيسية** (`light_attack` بضغط/مطوّل، `dodge`، `guard`، `ink_draw`) + زر `interact` سياقي + كبسولات جانبية شفافة لـ`jump`/`shadow`/`lock_on` تحترم `Safe Areas`.
- **الصوت البيئي والاهتزازات (`src/core/procedural_audio.gd` + `haptics_manager.gd`):** **صفر موسيقى**؛ 14 بث `AudioStreamWAV` (`22050 Hz` Mono) للريح والمطر والماء والخطوات والنصل والحبر وأجراس الريح غير الميلودية + اهتزازات متدرجة قابلة للتعطيل.

## 5. بوابة الجودة البصرية (9 لقطات مطلوبة — `BLOCKED` / `NOT_STARTED` لتنفيذ Wave 3)

تُراجع مقارنة `Before/After` ضد `evidence/before_baseline/01..05*.png` عبر 9 لقطات من داخل Godot:
`1. Main Menu Diorama`, `2. Teravin Overview`, `3. Living Pine Forest`, `4. Hero & Shadow Close-up`, `5. Ink Bridge & Barrier`, `6. Combat vs Enemy`, `7. Arvan 2.75m Arena`, `8. Ink Dragon 3/4 Flight`, `9. Minimalist RTL HUD` — تُوسم النتيجة الجديدة `BLOCKED` حتى تشغيل Phase 3 واعتماد المستخدم البصري.
