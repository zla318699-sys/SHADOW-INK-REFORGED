# سجل تراخيص الأصول والمصدر — `ASSET_LICENSES.md` (`SHADOW-INK-REFORGED`)

> **سياسة المجانية المطلقة ومنع النسخ:** كل أصل وخط وشيدر ومجسم وكود صوتي داخل `zla318699-sys/SHADOW-INK-REFORGED` أصلي ومجاني 100% أو مرخّص برخصة مفتوحة مدقَّقة. **صفر خدمات مدفوعة، صفر أصول منسوخة من ألعاب أخرى، صفر موسيقى، وصفر ملفات برخصة مجهولة.**
> **الحالة:** البصمات `SHA-256` وأحجام الملفات المذكورة أدناه متحقق منها برمجيًا (`VERIFIED`)؛ بينما نسخ الأطالس الأربعة داخل `assets/textures/` يُستكمل بواسطة Wave 3 — Phase 2 (`IMPLEMENTED_UNVERIFIED` لمطابقة المسار المستورد بعد Phase 3).

## 1. الأصول الفعلية داخل مستودع اللعبة (`SHADOW-INK-REFORGED`)

| المعرّف / الأصل | المسار | الرخصة والإسناد | الحجم / البصمة `SHA-256` / التفاصيل الفنية | الحالة |
| --- | --- | --- | --- | --- |
| **Shadow Ink Warrior 3D Rig** | `assets/models/Shadow_Ink_Warrior_Phase0.glb` | أصل أصلي مملوك للمستخدم (جميع الحقوق محفوظة للمالك) | `303,168 B` — `23` عظمة (`ShadowInkRig`, `Warrior_Skinned`)، استُورد بـ`0` أخطاء (`baseline_import.log`). `SHA-256: 14759b58f408de7ac675d55637894f27cad124c4944be6f8703213254d668a66` | `VERIFIED` |
| **Noto Sans Arabic Font** | `assets/fonts/NotoSansArabic.ttf` | **`SIL Open Font License 1.1` (`OFL-1.1`)** — يتطلب إرفاق نص الرخصة والإسناد في `Credits`/التوزيع ولا يُباع منفردًا | `844,676 B` — `SHA-256: 63111b5b2e074dd48cc67692e0a2726d86ee94c1c37fe8598257b7b4e87e869e`؛ نسخة `OFL.txt` محفوظة بمستودع الأدوات | `VERIFIED` |
| **`ink_wash_lut.png`** | `assets/textures/ink_wash_lut.png` (من `reforged-ink-sandbox/textures/`) | كود توليدي أصلي (`generate_ink_atlases.py`) — مملوك للمستخدم | `7,180 B`, `256×32` `RGBA8`, 4 صفوف غسل سومي-إي (حد أدنى `#2F343A`). `SHA-256: 1d8b0f304b1c0bf0c4dc4633cf22f2c92e3ff8f07b502346620c4c54823c9e54` | `IMPLEMENTED_UNVERIFIED` *(مُتحقَّق بالـsandbox، بانتظار import Phase 3)* |
| **`parchment_grain_tile.png`** | `assets/textures/parchment_grain_tile.png` | كود توليدي أصلي — مملوك للمستخدم | `158,255 B`, `512×512` `RGBA8`, ألياف *washi* غير ملحومة. `SHA-256: 28ee93e5c2730df7b857525ca669a3093825c96d391834abdf04ce83af15c1e0` | `IMPLEMENTED_UNVERIFIED` |
| **`dry_brush_atlas.png`** | `assets/textures/dry_brush_atlas.png` | كود توليدي أصلي — مملوك للمستخدم (ختم مثمن أصلي بلا كانجي) | `86,316 B`, `512×512` `RGBA8`, 4 أرباع `Q0–Q3`. `SHA-256: a2cca124fc144defd6a411edacf0e300537ff9750501b511af7957bb70723020` | `IMPLEMENTED_UNVERIFIED` |
| **`ink_bleed_noise.png`** | `assets/textures/ink_bleed_noise.png` | كود توليدي أصلي — مملوك للمستخدم | `95,209 B`, `256×256` `RGBA8`, قنوات `R/G/B` غير ملحومة. `SHA-256: e4a68281dc91236075617bc71aa49db9c6dc63818e37af106a7fe0ed4ae2e1bd` | `IMPLEMENTED_UNVERIFIED` |
| **7 Sumi-e Shaders** | `assets/shaders/*.gdshader` (`ink_wash_environment`, `dense_black_ink`, `ink_construct`, `paper_grain_overlay`, `stylized_water`, `stylized_ink_fog`, `brush_slash_vfx`) | كود أصلي 100% — مملوك للمستخدم، مجاني، خالٍ من `SCREEN_TEXTURE`/`DEPTH_TEXTURE` | إجمالي 7 شيدرات متوافقة مع `gl_compatibility` و`mobile` | `IMPLEMENTED_UNVERIFIED` |
| **المجسمات الإجرائية والأنيميشن والشخصيات** | `src/art/*.gd`, `src/player/warrior_visual_rig.gd`, `shadow_companion.gd`, `src/ink/touch_ink_caster.gd`, `src/world/realm_builder.gd`, `src/bosses/*.gd`, `src/enemies/*.gd` | كود `GDScript` / `SurfaceTool` / `ArrayMesh` أصلي 100% — صفر حزم خارجية مضمّنة | صفر أصول 3D مستوردة من `Quaternius` / `Poly Haven` / `Kenney` حاليًا | `IMPLEMENTED_UNVERIFIED` |
| **الصوت البيئي الإجرائي (صفر موسيقى)** | `src/core/procedural_audio.gd` | كود توليدي أصلي 100% — مملوك للمستخدم | يولّد 14 بثًا صوتيًا بيئيًا وحبريًا (`16-bit Mono`, `22050 Hz` `AudioStreamWAV`) وقت التشغيل؛ **صفر ملفات موسيقى أو WAV/MP3 خارجية** | `VERIFIED` *(بخط الأساس)* |
| **محرك Godot runtime** | `Godot 4.8-stable` + قوالب التصدير (عند التوزيع) | **`MIT License`** (+ إشعارات مكونات الطرف الثالث `FreeType`, `HarfBuzz`, `ICU`, `zlib` عبر `Engine.get_license_text()`) | يجب تضمين إشعار Godot `MIT` في `Credits` وأي حزمة موزّعة | `VERIFIED` *(لا حزمة تصدير بعد — `BLOCKED`)* |

## 2. أدوات التطوير والحجر الأمني للمورّدين

- **أدوات البناء (لا تُوزَّع داخل أصول اللعبة):** `Godot 4.8-stable` (`MIT`)، `OpenJDK` (`GPL-2.0 with Classpath Exception`)، `Android SDK / ADB` (شروط Android SDK)، `Git` (`GPL-2.0-only`). **رخص أدوات `GPL` لا تمتد إلى كود أو أصول اللعبة الأصلية.**
- **إضافات وأصول طرف ثالث غير مدمجة:** لا يوجد أي كود أو ملحق من `GUT` أو `godot-jolt` أو `Beehave` أو `LimboAI` أو `Terrain3D` أو `Dialogue Manager` أو `godot-mcp` أو `Quaternius` أو `Poly Haven` أو `Kenney` مدمجًا داخل `SHADOW-INK-REFORGED`. عند استيراد أي أصل `Quaternius` مستقبلًا يجب **فحص كل حزمة فرديًا** لتمييز `CC0` عن `QAL`، وتعبئة مخطط الحقول الـ10 (مع `SHA-256`).
- **الأمان والخصوصية:** أُزيلت جميع حقول `keystore/*` الستة من `export_presets.cfg` إلى `""`؛ **ممنوع رفع أي `.keystore`/`.jks`/مفتاح/رمز إلى Git**.
- **حدود المتاجر وiOS:** البناء المحلي مجاني (`$0`)؛ رسوم النشر على Google Play أو Apple Developer خارج النطاق، وبناء iOS **`BLOCKED`** دون macOS/Xcode.
