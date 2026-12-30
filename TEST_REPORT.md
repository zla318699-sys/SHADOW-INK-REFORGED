# TEST_REPORT.md — SHADOW INK Automated & Visual QA Report

Last Updated: `2026-12-30` (Pass 2 — Verified QA Evidence from `@qa-builder`)
Overall Desktop/Automated QA Status: `VERIFIED` (**142/142 PASS, 0 FAIL** across both renderers; **5/5** Vulkan visual screenshots verified)
Physical Android Device Runtime Status: `BLOCKED` (no USB Android device attached; no emulator permitted)

## 1. Host & Engine Environment
- **Host:** Microsoft Windows 11 Pro (Build `26300`), AMD Ryzen 5 PRO 7545U (6C/12T), AMD Radeon(TM) Graphics (Driver `32.0.32031.5009`), `7.28 GiB` RAM.
- **Engine:** `D:\SHADOW-INK\Phase-1\Engine\Godot_v4.8-stable_win64_console.exe` & `Godot_v4.8-stable_win64.exe` (`4.8-stable`).
- **Execution Discipline:** Strictly sequential (one Godot process at a time, FreeRAM verified before each run).

## 2. Executed Verification Matrix
| Gate / Suite | Renderer | Command / Script | Exit Code | Free RAM | Status | Observed Result |
| --- | --- | --- | --- | --- | --- | --- |
| **Project Import & Parse Gate** | Headless | `--headless --path D:\SHADOW-INK\Game --editor --import --quit` | `0` | `714.3 MiB` | `VERIFIED` | `36` global classes registered; `NotoSansArabic.ttf` & `Shadow_Ink_Warrior_Phase0.glb` imported cleanly; `0` script/shader errors. |
| **Vertical Slice & Systems Suite** | `mobile` (Vulkan) | `tests/vertical_slice_and_systems_test.gd --rendering-method mobile` | `0` | `547.4 MiB` | `VERIFIED` | **31 PASS / 0 FAIL** |
| **Vertical Slice & Systems Suite** | `gl_compatibility` (OpenGL 3.3) | `tests/vertical_slice_and_systems_test.gd --rendering-method gl_compatibility` | `0` | `383.3 MiB` | `VERIFIED` | **31 PASS / 0 FAIL** |
| **9-Realms Streaming & Save Suite** | `mobile` (Vulkan) | `tests/nine_realms_and_save_test.gd --rendering-method mobile` | `0` | `715.2 MiB` | `VERIFIED` | **40 PASS / 0 FAIL** |
| **9-Realms Streaming & Save Suite** | `gl_compatibility` (OpenGL 3.3) | `tests/nine_realms_and_save_test.gd --rendering-method gl_compatibility` | `0` | `634.6 MiB` | `VERIFIED` | **40 PASS / 0 FAIL** |
| **Visual Review Capture (5 PNGs)** | `mobile` (Vulkan `1.4.367` Forward Mobile) | `tests/visual_review_capture.gd` (`1280x720` windowed) | `0` | — | `VERIFIED` | **5/5 PNGs captured & visually inspected** (all non-empty, `661 KB`–`914 KB`). |
| **Compatibility Windowed Smoke** | `gl_compatibility` (OpenGL `3.3.0` Core Profile) | Windowed run `--quit-after 30` | `0` | — | `VERIFIED` | `0` shader/runtime errors. |
| **Windows Mobile Launcher** | `mobile` | `Play-ShadowInk-Mobile.cmd --quit-after 60` | `0` | — | `VERIFIED` | Clean launch & exit; `evidence\launch-error.log` = `0 bytes`. |
| **Windows Compatibility Launcher** | `gl_compatibility` | `Play-ShadowInk-Compatibility.cmd --quit-after 30` | `0` | — | `VERIFIED` | Clean launch & exit; `evidence\launch-error.log` = `0 bytes`. |
| **Physical Android Device Playtest** | Real USB Phone | `adb.exe devices` | `0` (empty) | — | `BLOCKED` | No USB Android device attached (`adb devices` empty). |

**Aggregate Automated Test Score:** `31 + 31 + 40 + 40 =` **`142 PASS / 0 FAIL`** (`100%` pass rate across Vulkan `mobile` and OpenGL `gl_compatibility`).

## 3. Systems Covered by Passing Automated Tests
- **Warrior & Rig (`vertical_slice_and_systems_test.gd`):** Movement, sprint, jump, directional dodge (`0.28s` i-frames), block + timed parry (`0.22s`) + `1.5x` counterattack, 3-hit light combo + armor-breaking heavy cleave, 23-bone `Shadow_Ink_Warrior_Phase0.glb` rig & `WarriorAnimator` pose reset.
- **Touch Ink & Shadow (`TouchInkCaster`, `ShadowCompanion`):** Screen-to-world ray projection, `12px`/`24`-sample simplification, out-of-bounds/forbidden-zone/short-stroke rejection, chasm anchor bridge snapping & traversal, Layer-4 Ink Barrier projectile interception, deterministic expiry collision teardown.
- **Enemies, Guardians & 3D Dragon:** Enemy 14-state FSM & `seal_guard` heavy break; Arvan barrier/parry, Valzar chasm shockwaves, Nothir Shadow-Suppression Obelisk, Ilarion cover squall; 14-bone `DragonRig` bone count (`14`) across all 5 poses (`circle_sky`, `swoop_attack`, `erase_sweep`, `staggered`, `dissolving`); `InkVfxPool` bounded zero-allocation pools.
- **Localization, Audio, Haptics & Quality:** `NotoSansArabic.ttf` glyph verification (`has_char(0x0639)`) + Arabic RTL layout; `14` synthesized zero-music `22050 Hz` WAV streams in `ProceduralAudio`; `HapticsManager` trigger/cooldown/disable behavior; `QualityManager` `Low`/`Medium`/`High` presets.
- **9 Realms & Atomic Save (`nine_realms_and_save_test.gd`):** Sequential load/unload of all 9 realms (`teravin` → `drazora` → `noxil` → `silora` → `ignar` → `blovin` → `anivora` → `mekavor` → `nihilor`), healed realm reload states, Nihilor 3-stage climax & permanent Final Bridge Shadow sacrifice (`shadow_lost = true`), atomic SHA-256 Save/Load + automatic `.bak` recovery on both malformed JSON and tampered SHA-256 digests.

## 4. Visual Review Captures (`1280x720`, Vulkan Forward Mobile)
All 5 screenshots exist in `D:\SHADOW-INK\Game\evidence\screenshots\` (and in `@qa-builder`'s verification artifacts) and **PASSED** independent Coordinator visual quality review (`read_file` verified, board #19): crisp Arabic RTL shaping (`NotoSansArabic.ttf`), strong dense-black Warrior/Shadow/Dragon silhouette contrast against warm rice paper and diluted Sumi-e terrain/pines/torii, clean radial Mobile Touch HUD with zero control overlap, active Touch Ink Bridge & Barrier + Shadow anchoring, Arvan boss encounter & telegraph, and the 14-bone 3D serpentine Dragon in Nihilor. One minor cosmetic note (`KI-012` in `KNOWN_ISSUES.md`): a faint thin diagonal ribbon-trail line extends from the Dragon's tail on the initial Nihilor capture frame.
| # | File (`D:\SHADOW-INK\Game\evidence\screenshots\`) | Size | Status | Verified Content |
| --- | --- | --- | --- | --- |
| 1 | `01-main-menu-arabic-rtl.png` | `661,027 B` | `VERIFIED` | Arabic RTL Sumi-e main menu on rice paper |
| 2 | `02-teravin-ink-wash-hud.png` | `893,405 B` | `VERIFIED` | Teravin ink-wash world, Warrior, Shadow, Mobile Touch HUD |
| 3 | `03-touch-ink-bridge-barrier.png` | `914,205 B` | `VERIFIED` | Active Touch Ink Bridge, Barrier, and Shadow anchor |
| 4 | `04-arvan-boss-encounter.png` | `870,531 B` | `VERIFIED` | Arvan boss arena, HP bar, wind-scroll fan telegraph |
| 5 | `05-nihilor-3d-ink-dragon.png` | `882,949 B` | `VERIFIED` | Nihilor 14-bone 3D serpentine Ink Dragon boss swoop |

## 5. Defects Caught & Resolved During QA
1. **Off-Tree `get_tree()` Null Error (`enemy_base.gd` & `boss_base.gd`):** Caught during `nine_realms_and_save_test.gd` when `RealmBuilder` configured nodes before tree entry (`Parameter "data.tree" is null`). Routed to `@enemies-bosses`, fixed with `if not is_inside_tree():` guards in `enemy_base.gd` (`_get_event_bus`, `_compute_separation_vector`) and `boss_base.gd` (`_get_event_bus`), and re-verified with `0` errors.
2. **Windows `.cmd` Launcher Parenthesis Bug:** Fixed syntax issue in `Play-ShadowInk-Mobile.cmd` and `Play-ShadowInk-Compatibility.cmd`; both launchers subsequently passed with exit code `0` and `0`-byte `evidence\launch-error.log`.
