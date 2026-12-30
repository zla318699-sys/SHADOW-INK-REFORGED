# TECHNICAL_DESIGN_DOCUMENT.md — SHADOW INK

## 1. Engine, Target Architecture & Constraints
- **Engine:** Godot `4.8-stable` (standard GDScript, strict static typing, no C#/.NET).
- **Renderers:**
  - Primary: `Mobile` (Vulkan 1.0) — target for modern Android phones and Windows Vulkan GPUs.
  - Fallback: `Compatibility` (OpenGL 3.3 / GLES3) — compatibility safety net for older GPUs and low-end devices.
- **Viewport & Orientation:** Base resolution `1280x720`, landscape orientation (`display/window/handheld/orientation=0`), stretch mode `canvas_items`, aspect `expand`, `input_devices/pointing/emulate_touch_from_mouse=true` so Windows mouse input exercises the exact mobile touch pipeline.
- **Offline Zero-Network Design:** Zero HTTP requests, zero cloud APIs, zero remote asset downloads, zero Android `INTERNET` or billing permissions.

## 2. Scene Tree & Runtime Architecture
The application boots into `res://main.tscn` managed by `src/main_game.gd`, coordinated by six global Autoload singletons configured in `project.godot`:

```
/root
├── EventBus              (src/core/event_bus.gd)           # Decoupled typed signal bus
├── SaveManager           (src/core/save_manager.gd)        # Atomic SHA-256 JSON + .bak recovery
├── LocalizationManager   (src/core/localization_manager.gd)# NotoSansArabic.ttf + AR RTL / EN LTR
├── ProceduralAudio       (src/core/procedural_audio.gd)    # 16-bit 22050Hz mono PCM WAV synth (no music)
├── HapticsManager        (src/core/haptics_manager.gd)     # Throttled mobile handheld vibration patterns
├── QualityManager        (src/core/quality_manager.gd)     # Low/Medium/High scale, FPS cap, LOD & grain
└── MainGame (main.tscn / src/main_game.gd)
    ├── WorldStreamer     (src/world/world_streamer.gd)     # Streams strictly ONE realm Node3D at a time
    ├── WarriorController (src/player/warrior_controller.gd)# CharacterBody3D + WarriorAnimator + ShadowCompanion
    ├── TouchInkCaster    (src/ink/touch_ink_caster.gd)     # Screen-to-world ink stroke -> Bridge / Barrier
    ├── ThirdPersonCamera (src/camera/third_person_camera.gd)
    ├── InkVfxPool        (src/art/ink_vfx_pool.gd)         # Bounded pre-allocated VFX pool (0 runtime allocs)
    ├── DialogueDirector  (src/narrative/dialogue_director.gd)
    ├── PaperGrainOverlay (CanvasLayer + paper_grain_overlay.gdshader)
    └── UILayer (CanvasLayer)
        ├── MainMenuUi        (src/ui/main_menu_ui.gd)
        ├── GameplayHud       (src/ui/gameplay_hud.gd)
        ├── MobileTouchHud    (src/input/mobile_touch_hud.gd)
        ├── DialogueOverlay   (src/ui/dialogue_overlay.gd)
        ├── PauseSettingsUi   (src/ui/pause_settings_ui.gd)
        └── WorldMapOverlay   (src/ui/world_map_overlay.gd)
```

## 3. Physics Collision Layers
Consistent bitmask layers across `WarriorController`, `TouchInkCaster`, `ThirdPersonCamera`, `EnemyBase`, `BossBase`, and `RealmBuilder`:

| Layer Bit | Name | Purpose |
| --- | --- | --- |
| `1` | Terrain | Realm terrain, platforms, chasm edges, stone cover pillars, camera wall raycasts |
| `2` | Player | `WarriorController` capsule |
| `4` | InkConstruct | Player-drawn Ink Bridges (walkable) & Ink Barriers (intercept enemy projectiles/charges) |
| `8` | Enemies/Bosses | Regular enemy archetypes, Realm Guardians, Ink Dragon, Unmasked Teacher |
| `16` | Anchors/Interactables | Bridge anchor pairs, checkpoints, side-quest shrines, world-map travel portals |
| `32` | Projectiles/Hazards | Enemy wind arrows, shockwaves, ember rings, seal beams, gale hazards |

## 4. Core Autoload Contracts (`src/core/`)
- **`EventBus`:** Central typed signal hub covering ink strokes/constructs (`ink_stroke_started`, `ink_construct_pending`, `ink_construct_stabilized`, `ink_construct_expired`), vitals/combat (`player_vitals_changed`, `combat_hit_landed`, `parry_succeeded`), shadow state (`shadow_state_changed`), boss lifecycle (`boss_encounter_started`, `boss_health_changed`, `boss_healed`), world/progression (`realm_loaded`, `checkpoint_reached`, `side_quest_updated`, `game_victory_reached`), dialogue/UI (`dialogue_requested`, `status_toast`, `settings_changed`), and feedback (`sfx_requested`, `haptic_requested`).
- **`SaveManager`:**
  - Format: `SAVE_VERSION = 2`, default path `user://shadow_ink_save_v2.json` (overridable via `override_path` for isolated QA runs).
  - Integrity & Atomicity: Computes SHA-256 over canonical JSON payload (`{"payload": state, "sha256": hash}`), writes to `<path>.tmp`, backs up existing valid save to `<path>.bak`, then atomically renames via `DirAccess.rename_absolute()`.
  - Recovery: `load_game()` validates JSON structure, schema version, and SHA-256 digest; on corruption or mismatch, automatically recovers from `<path>.bak`.
  - Tracked State: `current_realm`, `checkpoint_id`, `checkpoint_pos`, `healed_realms`, `defeated_bosses`, `unlocked_abilities`, `completed_side_quests`, `unlocked_memories`, `shadow_lost`, and `settings` (`lang`, `quality`, `fps_cap`, `left_handed`, `button_scale`, `camera_sens`, `reduce_shake`, `haptics`, `sfx_volume`).
- **`LocalizationManager`:** Safely loads `res://assets/fonts/NotoSansArabic.ttf` with null-guard, provides `tr_key(key)` for full Arabic (`ar`) and English (`en`) tables (including all 9 realm names), and applies `Control.TEXT_DIRECTION_RTL` + `Control.LAYOUT_DIRECTION_RTL` via `apply_rtl(ctrl)`.
- **`ProceduralAudio`:** Synthesizes 14 zero-music 16-bit mono 22050 Hz PCM `AudioStreamWAV` assets in `_ready()` (`wind_loop`, `water_loop`, `rain_loop`, `footstep`, `brush_draw`, `ink_solidify`, `sword_light`, `sword_heavy`, `parry_clang`, `player_hurt`, `dragon_rumble`, `heal_chime`, `ui_tap`, `blovin_tremor`). Uses an 8-player SFX pool + 1 ambient loop player; skips hardware playback cleanly when audio driver is `Dummy`/headless while keeping generated WAV buffers inspectable by tests.
- **`HapticsManager`:** Throttled (`0.08s` cooldown) mobile vibration patterns (`parry=35ms`, `heavy_impact=55ms`, `damage=70ms`, `shadow_activate=25ms`, `blovin_tremor=45ms`, `boss_intro=80ms`, `ink_draw=15ms`), respecting `SaveManager` `"haptics"` toggle and calling `Input.vibrate_handheld(ms)` only on mobile platforms.
- **`QualityManager`:** Applies `Low`, `Medium`, and `High` presets to `Viewport.scaling_3d_scale`, `Engine.max_fps`, paper-grain overlay visibility, particle multiplier, and LOD bias.

## 5. Character Rig & Procedural 3D Asset Architecture
- **Warrior & Shadow Rig:** Uses the verified original asset `res://assets/models/Shadow_Ink_Warrior_Phase0.glb` (303,168 bytes, 23 bones: `Hips`, `Spine`, `Chest`, `Head`, `Scarf`, `UpperArm.L/R`, `Forearm.L/R`, `Hand.L/R`, `Thigh.L/R`, `Shin.L/R`, `Foot.L/R`, `ShadowRoot`, `ShadowBody`, `ShadowHead`, `ShadowArm.L`, `ShadowArm.R`; embedded clips: `Idle`, `Run`, `InkSlash`; rotated `PI` around Y because GLB faces `+Z`).
- **Layered Procedural Animation (`WarriorAnimator`):** Combines `AnimationPlayer` clip blending with additive `Skeleton3D` bone pose offsets (`process_priority = animator.process_priority + 1`) for heavy attacks, dodge, guard, parry counter, jump, land, hurt, and shadow lunge—cleanly resetting poses on return to `Idle`.
- **Sculpted 3D World & Character Mesh Pipeline (`InkMeshBuilder`):** Generates cached `ArrayMesh` geometry via `SurfaceTool` for mountain ridges, gnarled pines, bamboo clusters, chiseled rocks, curved sanctuary Torii gates, stone lanterns, ruined cover pillars, Mekavor clockwork rings, and multi-part sculpted enemy/Guardian fighter silhouettes. Vegetation and rocks use `MultiMeshInstance3D` with `visibility_range_end` LOD culling.
- **3D Serpentine Ink Dragon (`DragonRig`):** Procedural 14-bone `Skeleton3D` (`Spine0`..`Spine11`, `Head`, `Jaw`) driving a skinned serpentine `ArrayMesh` with `dense_black_ink.gdshader`, pooled `ImmediateMesh` ribbon trail, and 24-drop ink splatter pool.

## 6. World Streaming & Memory Lifecycle
- `WorldStreamer` enforces **single-realm residency**: before constructing a requested realm via `RealmBuilder.build_realm()`, it explicitly removes and frees (`remove_child` + `queue_free`) the previous realm tree, clears transient ink constructs, and updates ambient audio.
- `InkVfxPool` pre-allocates bounded pools (16 slash arcs, 32 ink splash drops, 8 parry ring bursts, 4 healing wave rings) to avoid per-frame GC/heap spikes during mobile combat.

## 7. Verification & Build Automation
- **Automated Test Suites (`tests/`):**
  - `tests/vertical_slice_and_systems_test.gd` — gameplay, combat, touch ink drawing, enemies, Part I bosses, 14-bone DragonRig, Arabic glyph shaping, procedural audio, haptics.
  - `tests/nine_realms_and_save_test.gd` — sequential load/unload of all 9 realms, healed states, Nihilor Final Bridge Shadow sacrifice, atomic save/load + `.bak` corruption recovery.
  - `tests/visual_review_capture.gd` — windowed `1280x720` capture of 5 key gameplay/UI/boss/dragon screenshots to `evidence/screenshots/`.
- **Status:** `VERIFIED` on Windows host (`36` registered global classes, `0` import/shader errors, `142/142 PASS` across `mobile` and `gl_compatibility`, `5/5` Vulkan PNG screenshots, and verified `53.97 MiB` signed Android Debug APK); full details in `TEST_REPORT.md` and `BUILD_REPORT.md`. Physical Android hardware runtime remains `BLOCKED` (no USB phone attached).
