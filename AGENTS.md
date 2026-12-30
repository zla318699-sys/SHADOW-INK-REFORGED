# AGENTS.md — SHADOW INK (`D:\SHADOW-INK\Game\`)

## Project Identity & Authority
- **Game:** SHADOW INK (`ظلّ الحبر`) — Full 3D Stylized Animated Ink Wash (Sumi-e) Action-Adventure.
- **Engine:** Godot `4.8-stable` (standard GDScript, no .NET). Primary renderer: `Mobile` (Vulkan 1.0); fallback renderer: `Compatibility` (OpenGL 3.3 / GLES3).
- **Platform Priority:** Android/mobile-first design and performance target; Windows 11 Pro is the development and verification host. iOS requires macOS + Xcode + Apple signing and cannot be built or verified on Windows (`BLOCKED` on this host).
- **Source of Truth Hierarchy:**
  1. Explicit user decisions (Android-first mobile design priority, Full 3D Stylized Ink Wash, zero paid services).
  2. `DESIGN/canon.md` (fixed narrative, 9 realms, visual ink rules, proposal boundary).
  3. `BUILD-PLAN/approved-plan.md` (phase gates and explicit user approval rules).
  4. Root documentation in `D:\SHADOW-INK\Game\` (`GAME_DESIGN_BIBLE.md`, `TECHNICAL_DESIGN_DOCUMENT.md`, etc.).

## Immutable Canon Constraints
- **Fixed Narrative:** No player-created legend, no branching endings, no multiplayer. The warrior's autonomous shadow is a fragment of the Ink Dragon that saved the warrior during the village's destruction. Revenge evolves into recovering what was lost. The Teacher orchestrated the awakening and observed in disguise (Masked Watcher), is unmasked in Nihilor, and stands as the final, strongest boss.
- **Endgame Sequence:** Defeating the Ink Dragon causes the Shadow to fade; the Shadow sacrifices itself permanently as the Final Bridge in Nihilor; the warrior crosses without the Shadow to face the Unmasked Teacher.
- **Guardian Restoration:** Defeating any of the 8 Realm Guardians heals and restores them (peaceful post-heal presence and calm realm palette), never bloody loot drops.
- **Canonical 9 Realms (Strict Sequential Order, Reversible Exploration After Unlock):**
  1. تيراڤين (Teravin)
  2. درازورا (Drazora)
  3. نوكسيل (Noxil)
  4. سيلورا (Silora)
  5. إجنار (Ignar)
  6. بلوڤين (Blovin)
  7. أنيڤورا (Anivora)
  8. ميكاڤور (Mekavor)
  9. نيهيلور (Nihilor)
- **Proposal Boundary:** Details not specified in `DESIGN/canon.md` or `BUILD-PLAN/approved-plan.md`—specifically Part II Guardians 5, 6, and 8 (`Kalith`, `Morvan`, `Arkos`)—MUST remain explicitly tagged `[PROPOSAL]` pending user sign-off.
- **Audio Rule:** Zero soundtrack / zero background music. Only original procedural/nature ambient loops, footsteps, blade/parry impacts, calligraphy brush strokes, and realm tremors.
- **Visual Ink Rule:** Pale rice-paper lighting (`#eee7d6`) and diluted environmental washes for worlds; moving dense black ink (`#101619`) is strictly exclusive to the Warrior, the Shadow, and the Ink Dragon.

## Engineering & Host Guardrails
- **Host Spec (Observed):** Windows 11 Pro (Build 26300), AMD Ryzen 5 PRO 7545U (6C/12T), AMD Radeon(TM) Graphics (Driver `32.0.32031.5009`), **7.28 GiB RAM**.
- **Memory Discipline:** Run ONLY ONE heavy process (`Godot_v4.8-stable_win64*.exe`, export, or test runner) at a time. Never run Android Studio emulators or concurrent Godot + Blender sessions. Stream ONLY ONE realm at a time in `WorldStreamer` (unload previous before loading next).
- **Protected Directories:** Never modify `D:\SHADOW-INK\Phase-0`, `D:\SHADOW-INK\Phase-1`, or `D:\SHADOW-INK\Phase1`. All active game development occurs strictly inside `D:\SHADOW-INK\Game\`.
- **Android Build Policy:** Export Debug APKs using Godot's precompiled `android_debug.apk` template (`gradle_build/use_gradle_build=false`) to stay under ~300 MiB RAM and avoid Gradle OOM on a 7.28 GiB host.
- **Localization & RTL:** Arabic (`ar`) is the primary UI language using `res://assets/fonts/NotoSansArabic.ttf` with `Control.TEXT_DIRECTION_RTL` and `Control.LAYOUT_DIRECTION_RTL`; English (`en`) is the secondary fallback.
- **Shader Portability:** Every `.gdshader` MUST compile on both `Mobile` (Vulkan) and `Compatibility` (GLES3) without `hint_screen_texture`, `hint_depth_texture`, raytracing, or physics fluid simulations.

## Anti-Fabrication & Evidence Rules
- Use only exact status labels: `VERIFIED`, `IMPLEMENTED_UNVERIFIED`, `PARTIAL`, `BLOCKED`, `NOT_STARTED`.
- Never fabricate FPS numbers, frame times, test pass counts, APK signatures, or physical Android test runs.
- Every claim in `TEST_REPORT.md`, `BUILD_REPORT.md`, and `PROGRESS.md` must cite exact executed commands, exit codes, file paths, and observed outputs.
- Zero paid tools, paid APIs, copied IP, or unverified third-party licenses. Preserve all original license notices (`ASSET_LICENSES.md`).

## Directory & Ownership Map (`D:\SHADOW-INK\Game\`)
| Path | Responsibility |
| --- | --- |
| `src/core/` | Autoload singletons (`EventBus`, `SaveManager`, `LocalizationManager`, `ProceduralAudio`, `HapticsManager`, `QualityManager`) |
| `assets/shaders/`, `src/art/` | 5 Sumi-e shaders, `InkMeshBuilder`, 14-bone `DragonRig`, `InkVfxPool` |
| `src/player/`, `src/ink/`, `src/camera/`, `src/input/` | `WarriorController`, `WarriorAnimator`, `ShadowCompanion`, `TouchInkCaster`, `ThirdPersonCamera`, `MobileTouchHud` |
| `src/enemies/`, `src/bosses/` | `EnemyBase`, 4 archetypes, `BossBase`, Part I & II Guardians, Ink Dragon, Unmasked Teacher |
| `src/world/`, `src/narrative/`, `src/ui/` | `RealmRegistry`, `RealmBuilder`, `WorldStreamer`, `StoryDatabase`, `DialogueDirector`, 6 Sumi-e RTL UI scripts |
| `project.godot`, `main.tscn`, `src/main_game.gd`, `export_presets.cfg`, `tests/`, `builds/` | Integration root, automated QA suites, visual review capture, Windows launchers, Android Debug APK |
| `*.md` (18 root docs) | Persistent design, technical, license, performance, QA, build, and handoff documentation |
