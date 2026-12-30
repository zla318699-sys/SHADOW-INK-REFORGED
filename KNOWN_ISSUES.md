# KNOWN_ISSUES.md — SHADOW INK Issues, Risks & Blockers

Last Updated: `2026-12-30` (Pass 2 — Verified QA & Build State)

## 1. Active Platform Blockers (`BLOCKED`)
| ID | Area | Severity | Status | Description & Resolution Path |
| --- | --- | --- | --- | --- |
| `KI-001` | Physical Android Device Testing | High | `BLOCKED` | `adb.exe devices` returned an empty device list (`ADB_EXIT=0`). Real-device touch latency, phone Vulkan/GLES3 FPS, vibration feel, and 20-minute thermal stability cannot be verified without a physical Android phone connected over USB (Android emulators are prohibited on this `7.28 GiB` host). **Next step:** Connect phone over USB debugging and run `adb.exe install -r "D:\SHADOW-INK\Game\builds\android\ShadowInk-v1.0-debug.apk"`. |
| `KI-002` | iOS Build & Runtime | Medium | `BLOCKED` | iOS `.ipa` export, Metal validation, and Apple code signing require macOS + Xcode + Apple Developer credentials and cannot run on Windows 11. No iOS build is claimed on this host. |

## 2. Open Non-Blocking Items & Pending User Decisions (`PARTIAL` / Minor)
| ID | Area | Severity | Status | Description & Mitigation |
| --- | --- | --- | --- | --- |
| `KI-003` | Part II Guardian Canon Sign-Off | Medium | `PARTIAL` | Guardians 5, 6, and 8 (`Kalith / كاليث`, `Morvan / مورڤان`, `Arkos / أركوس`) and Realm 7's Guardian title (`Anivora Warden`) remain explicitly marked `[PROPOSAL]` per `DESIGN/canon.md` until the user approves or renames them. |
| `KI-008` | Default Godot Launcher Icon in Debug APK | Low | `PARTIAL` | `ShadowInk-v1.0-debug.apk` currently uses the default Godot launcher icon because no custom `application/config/icon` PNG has been authored/approved yet. Does not affect APK installation or gameplay; add custom Sumi-e brush-seal icon before release. |
| `KI-009` | Windows iGPU Frame Rate During High-Preset Capture | Low | `PARTIAL` | During windowed `1280x720` synchronous screenshot readback on `High` preset, the host's integrated AMD Radeon 740M ran at ~`10–14 FPS`. Synchronous PNG capture stalls the GPU pipeline; use `Medium` (`0.90` scale, `30 FPS` cap) or `Low` (`0.75` scale) during interactive play on weak iGPUs, and measure steady-state FPS on real Android hardware once `KI-001` unblocks. |
| `KI-012` | Dragon Ribbon-Trail Initial-Frame Artifact (Cosmetic) | Low | `PARTIAL` | Coordinator visual review of `05-nihilor-3d-ink-dragon.png` (#19) observed a faint thin diagonal ribbon-trail line extending from the Dragon's tail on the initial Nihilor capture frame (prior to ribbon history buffer warm-up). Cosmetic only; clear or pre-seed the `ImmediateMesh` trail buffer on `DragonRig` spawn/teleport in a future polish pass. |

## 3. Resolved & Mitigated Items (`VERIFIED`)
| ID | Area | Status | Resolution Evidence |
| --- | --- | --- | --- |
| `KI-004` | Host `7.28 GiB` RAM Concurrency Limit | `VERIFIED` (Mitigated) | Strictly sequential Godot runs + `use_gradle_build=false` precompiled APK export + single-realm `WorldStreamer` completed all 142 tests and APK export cleanly (`383`–`715 MiB` FreeRAM maintained, zero OOM). |
| `KI-005` | Pass 1 Pre-QA Unverified Code State | `VERIFIED` (Resolved) | Resolved by `@qa-builder` Pass 2: headless import (`0` errors), `142/142 PASS` across `mobile` & `gl_compatibility`, `5/5` Vulkan PNG screenshots, Windows launchers (`EXIT_CODE=0`), and signed Android Debug APK (`53.97 MiB`, `apksigner` `v2`/`v3` verified). |
| `KI-006` | `Game Design Research Bible` File Absent | `VERIFIED` (Documented) | No separate 55-game / 15-game research file existed on `D:\` (`NOT_FOUND`). Disclosed transparently in `GAME_DESIGN_BIBLE.md` and `DECISION_LOG.md` (`ADR-001`). |
| `KI-007` | Debug Keystore Not For Store Distribution | `VERIFIED` (Expected) | `ShadowInk-v1.0-debug.apk` uses local `debug.keystore` (`CN=Android Debug, O=Android, C=US`) strictly for local testing. Store releases require a separate private release keystore. |
| `KI-010` | Off-Tree `get_tree()` Error in `enemy_base.gd` / `boss_base.gd` | `VERIFIED` (Fixed) | Detected during `nine_realms_and_save_test.gd` (#15), fixed by `@enemies-bosses` (#16) with `is_inside_tree()` guards, re-verified with `0` errors across all 40 tests on both renderers. |
| `KI-011` | Windows `.cmd` Launcher Parenthesis Syntax Bug | `VERIFIED` (Fixed) | Fixed by `@qa-builder` in `Play-ShadowInk-Mobile.cmd` and `Play-ShadowInk-Compatibility.cmd`; both verified with `EXIT_CODE=0` and `0`-byte `evidence\launch-error.log`. |
