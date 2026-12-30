# ASSET_LICENSES.md — SHADOW INK Provenance & Third-Party Notices

> **Zero-Cost, Zero-Copied-IP Policy:** Every shipped binary, font, model, shader, script, mesh, and audio asset in `D:\SHADOW-INK\Game\` has verified provenance and license clearance below. Unknown licenses block inclusion. Zero music files exist in the project.

## 1. Shipped Runtime Assets (`D:\SHADOW-INK\Game\`)
| Asset / Component | Path | License | Provenance & Hash / Verification | Distribution Requirement |
| --- | --- | --- | --- | --- |
| **Shadow Ink Warrior 3D Rig** | `assets/models/Shadow_Ink_Warrior_Phase0.glb` | Original User-Owned Asset (All Rights Reserved by Project Owner) | Original Phase-0 warrior + shadow 23-bone GLB (`303,168` bytes). Verified SHA-256: `14759B58F408DE7AC675D55637894F27CAD124C4944BE6F8703213254D668A66`. | User-owned; no third-party notice needed. |
| **Noto Sans Arabic Font** | `assets/fonts/NotoSansArabic.ttf` | **SIL Open Font License 1.1 (`SIL OFL-1.1`)** | Official Google Noto Arabic font (`844,676` bytes). Verified SHA-256: `63111B5B2E074DD48CC67692E0A2726D86EE94C1C37FE8598257B7B4E87E869E`. Upstream copy of `OFL.txt` archived in toolkit `LICENSES/upstream/notofonts/arabic/OFL.txt`. | Must include the SIL OFL-1.1 license text and copyright notice in game credits/distribution; font file itself cannot be sold standalone. |
| **Godot 4.8-stable Engine Runtime & Export Templates** | Exported Windows binary / Android APK runtime (`libgodot_android.so`) | **MIT License** (+ Godot bundled third-party components: FreeType, HarfBuzz, ICU, ENet, zlib, etc.) | Official Godot Engine `4.8-stable` (`https://godotengine.org/license/`). Upstream `LICENSE.txt` archived in toolkit `LICENSES/upstream/godotengine/godot/LICENSE.txt`. | Must include Godot MIT copyright notice and applicable third-party component notices (`Engine.get_license_text()` / credits notice) in any distributed build. |
| **5 Custom Sumi-e GLSL Shaders** | `assets/shaders/*.gdshader` (`ink_wash_environment`, `dense_black_ink`, `ink_construct`, `stylized_water`, `paper_grain_overlay`) | 100% Original Project Code (Zero-Cost, User-Owned) | Authored specifically for SHADOW INK (`src` / `assets`). | User-owned. |
| **Procedural 3D Meshes, DragonRig & VFX** | `src/art/ink_mesh_builder.gd`, `src/art/dragon_rig.gd`, `src/art/ink_vfx_pool.gd` | 100% Original Project Code (Zero-Cost, User-Owned) | 100% procedural `SurfaceTool` / `ArrayMesh` / 14-bone `Skeleton3D` geometry and pooled VFX. Zero external mesh packs bundled. | User-owned. |
| **Procedural Nature & Ink Audio** | `src/core/procedural_audio.gd` | 100% Original Project Code (Zero-Cost, User-Owned) | Synthesizes 14 zero-music 16-bit mono `22050 Hz` PCM `AudioStreamWAV` streams at runtime. Zero external WAV/OGG/MP3 downloads. | User-owned. |
| **Game Scripts, Worlds, Narrative & UI** | `src/**/*.gd`, `main.tscn`, `project.godot`, `tests/*.gd` | 100% Original Project Code (Zero-Cost, User-Owned) | Authored cleanly from `DESIGN/canon.md` and `BUILD-PLAN/approved-plan.md` with zero IP copying. | User-owned. |

## 2. Build & Development Tooling Licenses (Not Redistributed Inside Game Assets)
> GPL development tools do **not** apply GPL to original game code or assets produced with them; GPL obligations apply only if redistributing the tools themselves.

| Tool | License | Role |
| --- | --- | --- |
| **Godot Engine 4.8-stable Editor** | MIT | Development editor & CLI test/export runner |
| **Eclipse Temurin JDK 17 (`jdk-17.0.21.1+2`)** | GPL-2.0 with Classpath Exception (OpenJDK) | Keystore signing & Android build tooling (`apksigner`) |
| **Android SDK (`platforms/android-35`, `platforms/android-36`, `build-tools/35.0.0`, `build-tools/36.1.0`) & Platform Tools (`adb.exe`)** | Android SDK Terms + component-specific licenses | Android APK packaging, `aapt2`/`apksigner` verification, physical USB deployment |
| **Git for Windows (`2.56.0.windows.2`)** | GPL-2.0-only | Local source control |

## 3. Excluded / Unused Upstream Repositories
The engineering toolkit holds reference-only license records for `godot-demo-projects`, `GUT`, `godot-jolt`, `Beehave`, `Terrain3D`, `godot_dialogue_manager`, `godot-mcp`, `Poly Haven`, and `Kenney`. **None** of these third-party plugins or external asset packs are bundled into `D:\SHADOW-INK\Game\`.

## 4. Platform Store & iOS Legal Boundaries
- Local Windows/Android debug builds incur **$0** cost.
- Commercial store publication (Google Play registration fee, Apple Developer Program annual fee) is outside the zero-cost engineering scope.
- **iOS Builds (`BLOCKED` on Windows):** Building and code-signing for iOS requires macOS, Xcode, Apple SDK terms, and an Apple Developer certificate; no iOS binary is produced or claimed on this Windows host.
