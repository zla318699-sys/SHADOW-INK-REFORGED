# TASK_GRAPH.md — SHADOW INK Swarm Execution & Dependency Graph

## 1. Execution Dependency DAG
```
[T0: Canon, Toolkit & Host Baseline] (VERIFIED)
   ├──> [T1: Core Autoloads (core-arch)] ─────────┐
   ├──> [T2: Shaders, Rig & VFX (art-shaders)] ───┼──> [T3: Player, Shadow, Touch Ink, Cam, Touch HUD (player-combat)]
   │                                              ├──> [T4: Enemy FSM, 4 Archetypes, 8 Guardians, Dragon, Teacher (enemies-bosses)]
   │                                              └──> [T5: 9 Realms, Streamer, Narrative & Arabic RTL UI (worlds-ui)]
   ├──> [T6: Project Config, Export Presets & Launchers (qa-builder Phase A)]
   └──> [T7: Docs Pass 1 — Files 1..15 (docs-writer)]
                                                        │
        ┌───────────────────────────────────────────────┘
        ▼
[T8: MainGame Integration & Test/Capture Harness (qa-builder Phase B)]
        │
        ▼
[T9: Sequential Verification — ONE Godot process at a time (qa-builder Phase C)]
   ├──> T9a: Headless --editor --import --quit (script & shader compile gate)
   ├──> T9b: vertical_slice_and_systems_test.gd (mobile + gl_compatibility)
   ├──> T9c: nine_realms_and_save_test.gd (mobile + gl_compatibility)
   ├──> T9d: visual_review_capture.gd (5 PNGs at 1280x720 mobile + gl_compatibility smoke)
   ├──> T9e: Windows Launcher Smoke Test
   └──> T9f: Android Debug APK Export + ZIP/apksigner Verify + adb devices Check
        │
        ▼
[T10: Docs Pass 2 — Final Evidence Update Files 1..18 (docs-writer)]
```

## 2. Workstream Ownership & Live Status Table
| ID | Owner | Deliverable Scope (`D:\SHADOW-INK\Game\`) | Dependencies | Status |
| --- | --- | --- | --- | --- |
| `T0` | Coordinator | Host inspection (`7.28 GiB` RAM, Ryzen 5 PRO 7545U, Radeon 740M), GLB/TTF hash checks, toolkit audit | None | `VERIFIED` |
| `T1` | `core-arch` | `src/core/{event_bus,save_manager,localization_manager,procedural_audio,haptics_manager,quality_manager}.gd` | `T0` | `VERIFIED` |
| `T2` | `art-shaders` | `assets/shaders/*.gdshader` (5), `src/art/{ink_mesh_builder,dragon_rig,ink_vfx_pool}.gd` | `T0` | `VERIFIED` |
| `T3` | `player-combat` | `src/player/{warrior_controller,warrior_animator,shadow_companion}.gd`, `src/ink/touch_ink_caster.gd`, `src/camera/third_person_camera.gd`, `src/input/mobile_touch_hud.gd` | `T1`, `T2` | `VERIFIED` |
| `T4` | `enemies-bosses` | `src/enemies/{enemy_base,enemy_archetypes}.gd`, `src/bosses/{boss_base,guardians_part1,guardians_part2,endgame_bosses}.gd` | `T1`, `T2` | `VERIFIED` |
| `T5` | `worlds-ui` | `src/world/{realm_registry,realm_builder,world_streamer}.gd`, `src/narrative/{story_database,dialogue_director}.gd`, `src/ui/{ink_ui_theme,main_menu_ui,gameplay_hud,dialogue_overlay,pause_settings_ui,world_map_overlay}.gd` | `T1`, `T2`, `T4` | `VERIFIED` |
| `T6` | `qa-builder` | `project.godot`, `export_presets.cfg`, `Play-ShadowInk-Mobile.cmd`, `Play-ShadowInk-Compatibility.cmd` | `T0` | `VERIFIED` |
| `T7` | `docs-writer` | Pass 1 root docs 1–15 (`AGENTS.md` through `KNOWN_ISSUES.md`) | `T0` | `VERIFIED` |
| `T8` | `qa-builder` | `main.tscn`, `src/main_game.gd`, `tests/{vertical_slice_and_systems_test,nine_realms_and_save_test,visual_review_capture}.gd` | `T1`–`T6` | `VERIFIED` |
| `T9` | `qa-builder` | Sequential Godot import (`0` errors), dual-renderer QA (`142/142 PASS`), `5/5` Vulkan PNGs, Windows launchers (`EXIT_CODE=0`), signed Android Debug APK (`53.97 MiB`, `apksigner` `v2`/`v3` valid), `adb devices` check (empty -> physical runtime `BLOCKED`) | `T8` | `VERIFIED` |
| `T10` | `docs-writer` | Pass 2 finalization of all 18 root docs with exact verified QA, screenshot, and APK build evidence | `T9` | `VERIFIED` |
| `T11` | User (Physical Phone) | Real Android USB install (`adb install`) & thermal/touch playtest | `T9` + Physical USB Phone | `BLOCKED` |
| `T12` | User (macOS + Xcode) | iOS Metal export, signing, and iPhone verification | macOS + Xcode + Apple Dev ID | `BLOCKED` |
