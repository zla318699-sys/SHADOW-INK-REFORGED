# PROGRESS.md — SHADOW INK Live Milestone Tracker

Last Updated: `2026-12-30` (Pass 2 — Final Verified QA & Build State)
Strict Status Legend: `VERIFIED` | `IMPLEMENTED_UNVERIFIED` | `PARTIAL` | `BLOCKED` | `NOT_STARTED`

## 1. Subsystem Implementation & Verification Matrix
| Subsystem | Owner | Key Files (`D:\SHADOW-INK\Game\`) | Final Status | Evidence Summary |
| --- | --- | --- | --- | --- |
| **Toolkit, Host & Asset Provenance** | Coordinator / `docs-writer` | `Shadow_Ink_Warrior_Phase0.glb`, `NotoSansArabic.ttf`, Godot `4.8-stable`, JDK `17`, Android SDK `35`/`36` | `VERIFIED` | SHA-256 hashes, local paths, licenses, and `7.28 GiB` host specs confirmed. |
| **Core Autoloads (6 scripts)** | `core-arch` | `src/core/{event_bus,save_manager,localization_manager,procedural_audio,haptics_manager,quality_manager}.gd` | `VERIFIED` | `0` compile errors; Arabic glyph/RTL, 14 WAV cues, haptics, presets, and SHA-256 atomic save + `.bak` recovery passed automated QA on both renderers. |
| **Sumi-e Shaders, Sculpted Meshes, 14-Bone DragonRig & VFX Pool** | `art-shaders` | `assets/shaders/*.gdshader` (5), `src/art/{ink_mesh_builder,dragon_rig,ink_vfx_pool}.gd` | `VERIFIED` | Compiled with `0` errors on Vulkan `1.4.367` Mobile & OpenGL `3.3.0` Compatibility; 14-bone `DragonRig` + 5 poses + 5 Vulkan PNG captures verified. |
| **Warrior, Animator, Shadow, Touch Ink, Camera & Touch HUD** | `player-combat` | `src/player/*.gd`, `src/ink/touch_ink_caster.gd`, `src/camera/third_person_camera.gd`, `src/input/mobile_touch_hud.gd` | `VERIFIED` | Movement, parry/counter, 23-bone GLB poses, Touch Ink projection/bridge snap/Layer-4 barrier interception/expiry verified (`31/31` PASS x2 renderers). |
| **Enemy FSM, 4 Archetypes, 8 Guardians & Nihilor Bosses** | `enemies-bosses` | `src/enemies/*.gd`, `src/bosses/*.gd` | `VERIFIED` (Code/QA) / `PARTIAL` (Part II `[PROPOSAL]` Sign-Off) | Off-tree `get_tree()` defect fixed (#15/#16) and re-verified `0` errors. Part II Guardians 5/6/8 (`Kalith`, `Morvan`, `Arkos`) remain `[PROPOSAL]` pending user sign-off. |
| **9 Connected Realms, Single-Realm Streamer, Story & RTL UI** | `worlds-ui` | `src/world/*.gd`, `src/narrative/*.gd`, `src/ui/*.gd` | `VERIFIED` | All 9 realms sequentially streamed/unloaded, healed states, Nihilor Final Bridge Shadow sacrifice, and Arabic RTL UI verified (`40/40` PASS x2 renderers + screenshots). |
| **Main Integration, Automated QA & Visual Capture** | `qa-builder` | `project.godot`, `main.tscn`, `src/main_game.gd`, `tests/*.gd` (3), `evidence/screenshots/*.png` (5) | `VERIFIED` | **`142/142 PASS` (`0 FAIL`)** across `mobile` & `gl_compatibility`; **5/5** `1280x720` Vulkan screenshots verified. |
| **Windows Launchers (`Mobile` & `Compatibility`)** | `qa-builder` | `Play-ShadowInk-Mobile.cmd`, `Play-ShadowInk-Compatibility.cmd` | `VERIFIED` | Both launchers smoke-tested (`EXIT_CODE=0`, `evidence\launch-error.log` = `0 bytes`). |
| **Android Debug APK Export & Signing** | `qa-builder` | `export_presets.cfg`, `builds/android/ShadowInk-v1.0-debug.apk` | `VERIFIED` | `56,593,217 bytes` (`53.97 MiB`), `arm64-v8a` + `armeabi-v7a`, `VIBRATE`-only permission, `0` test leaks, `apksigner` `v2`/`v3` verified (`EXIT_CODE=0`). |
| **Physical Android Device Runtime** | User + Physical Phone | Real USB Android phone (`adb devices`) | `BLOCKED` | `adb devices` returned empty list; no emulator permitted. Requires user's USB Android phone to install & profile. |
| **iOS Build & Runtime** | Future (macOS) | macOS + Xcode + Apple signing | `BLOCKED` | Cannot compile/sign iOS on Windows host. |
| **Persistent Root Documentation (18 files)** | `docs-writer` | `D:\SHADOW-INK\Game\*.md` (18 files) | `VERIFIED` | All 18 persistent markdown files finalized with exact verified Pass 2 QA, screenshot, and APK build evidence. |

## 2. User Decision Gates Preserved (`BUILD-PLAN/approved-plan.md`)
- **Visual Ink Direction Review:** Ready for user inspection via the 5 verified screenshots in `D:\SHADOW-INK\Game\evidence\screenshots\`.
- **Part II Guardian Canon Review:** `Kalith`, `Morvan`, `Anivora Warden`, and `Arkos` are explicitly marked `[PROPOSAL]` for user approval or rename.
- **Physical Phone Acceptance Gate:** Ready for `adb install -r` as soon as a physical Android phone is connected over USB.
- **Custom App Icon & Release Keystore:** Deferred cleanly until user approval before any public distribution.
