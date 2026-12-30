# ART_DIRECTION_BIBLE.md — SHADOW INK (`ظلّ الحبر`)

## 1. Visual Identity: Full 3D Stylized Animated Ink Wash (Sumi-e)
SHADOW INK renders a living East-Asian-inspired ink-wash scroll in **full 3D**. Every camera frame balances generous **negative space** (pale warm rice paper), **diluted misty environmental ink washes**, and razor-sharp **moving dense black ink silhouettes**.

## 2. Color Palette & Strict Ink Exclusivity Rule
| Role | Hex / RGB | Usage Rule |
| --- | --- | --- |
| **Rice Paper Sky & Ground Base** | `#eee7d6` (`0.933, 0.906, 0.839`) | Primary background paper tone, distant distance-fog fade, UI backing (`#f2ede2`) |
| **Diluted Environmental Wash** | Realm-tuned muted slate/indigo/jade/ash (default `#526369`) | Mountains, terrain terraces, pines, bamboo, architecture, and regular/corrupted enemies |
| **Moving Dense Black Ink (EXCLUSIVE)** | `#101619` (`0.05, 0.07, 0.09`) with `#2e3842` rim | **STRICTLY EXCLUSIVE** to the **Warrior**, the **Autonomous Shadow**, active **Ink Constructs**, and the **Ink Dragon** |
| **Crimson Seal Accent** | `#b73e29` | Used sparingly for combat attack telegraphs, corrupted Guardian wounds, sanctuary seals, and dialogue vertical seal bars |
| **Healed Realm Wash** | Soft calm jade/silver/warm-mist tints | Replaces crimson wound cues when a Realm Guardian is healed |

> **Hard Silhouette Rule (`DESIGN/canon.md`):** Regular enemies, Realm Guardians, and environmental props MUST NEVER use the hero's moving dense black ink shader. Corrupted Guardians use dark slate/ash washes accented by crimson wound seals so the player, their Shadow, and the Ink Dragon read instantly at mobile screen sizes.

## 3. Mobile-Safe Shader Suite (`assets/shaders/`)
All 5 shaders are engineered to compile identically on **Godot 4.8 Mobile (Vulkan 1.0)** and **Compatibility (OpenGL 3.3 / GLES3)** with **zero `hint_screen_texture`**, **zero `hint_depth_texture`**, **zero raytracing**, and **zero fluid simulation loops**. Distance fog is computed analytically from view-space `length(VERTEX)` or world distance to `CAMERA_POSITION_WORLD`.

| Shader File | Type / Render Mode | Key Uniforms & Visual Role |
| --- | --- | --- |
| `ink_wash_environment.gdshader` | `spatial` (`diffuse_toon, specular_disabled`) | `paper_color`, `wash_color`, `accent_color`, `fog_color`, `fog_start` (`18.0`), `fog_end` (`78.0`), `brush_scale` (`2.4`), `heal_blend` (`0.0`). Blends vertex colors, procedural directional brush-stroke fBM, Fresnel calligraphic rim ink, and paper-distance fog. |
| `dense_black_ink.gdshader` | `spatial` (`cull_disabled`) | `ink_core`, `ink_rim`, `flow_speed` (`1.6`), `edge_wobble` (`0.015`), `hit_flash`, `dissolve`. Subtle normal-aligned vertex wobble plus flowing sumi-ink edge silhouette and Dragon dissolve animation. |
| `ink_construct.gdshader` | `spatial` (`cull_disabled`) | `wetness` (`0`=wet translucent stroke → `1`=solidified ink), `fade_ratio` (expiry dissolve pulse), `seal_glow`, `ink_color`. Drives real-time visual feedback for Ink Bridges and Ink Barriers. |
| `stylized_water.gdshader` | `spatial` (`unshaded`) | `water_paper`, `ripple_ink`, `flow_speed` (`0.6`). Painterly ink-wash ripples and calligraphic water streaks without expensive reflections. |
| `paper_grain_overlay.gdshader` | `canvas_item` (`blend_mul, unshaded`) | `grain_strength` (`0.045`), `vignette_strength` (`0.08`). Lightweight full-screen paper fiber texture and scroll vignette; toggleable off on `Low` preset. |

## 4. Sculpted 3D Geometry Standard (`src/art/ink_mesh_builder.gd`)
Naked untextured primitive boxes (`BoxMesh`) are prohibited for organic scenery, landmarks, enemies, and bosses. All procedural 3D meshes are sculpted via `SurfaceTool` into cached `ArrayMesh` resources:
- **Landscape:** Displaced Sumi-e mountain ridges (`build_mountain_ridge`) with vertex-colored misty rice-paper bases and dark-ink crests.
- **Vegetation & Props (Instanced via `MultiMeshInstance3D`):** Gnarled calligraphic pines (`build_gnarled_pine_mesh`), segmented swaying bamboo clusters (`build_bamboo_cluster_mesh`), and faceted Sumi-e boulders (`build_organic_rock_mesh`).
- **Architecture & Landmarks:** Curved sanctuary Torii arches (`build_torii_arch_mesh`), shrine/quest stone lanterns (`build_lantern_mesh`), broken stone cover pillars (`build_ruined_pillar_mesh`), and Mekavor rotating clockwork rings (`build_clockwork_ring_mesh`).
- **Character Silhouettes:** Multi-part sculpted fighters (`build_sculpted_fighter_mesh` with conical/horned headgear, draped cloaks, broad shoulders, limbs, and weapons) giving each enemy archetype and Guardian an unmistakable 3D silhouette.

## 5. VFX & Readability Budget (`src/art/ink_vfx_pool.gd`)
- Pre-allocated pools with **zero combat-frame heap allocations**: 16 slash arcs, 32 ink splash drops, 8 parry ring bursts, and 4 expanding healing-wash rings.
- **Combat Telegraph Readability:** Every dangerous enemy or boss strike projects a crisp crimson ring/flash cue before impact so players on 6-inch mobile displays can distinguish parryable strikes from unblockable sweeps without HUD clutter.

## 6. UI Visual Language (`src/ui/ink_ui_theme.gd`)
- Minimalist Sumi-e calligraphy panels using warm rice-paper fills (`#f2ede2`), deep slate-ink text (`#172224`), thin ink borders, and vermilion crimson seal accents (`#b73e29`).
- **Zero web dashboards, zero neon sci-fi glow, zero dense bento grids.** Negative space frames the 3D world rather than crowding touch controls.
- All Arabic text renders cleanly in RTL using `NotoSansArabic.ttf`.
