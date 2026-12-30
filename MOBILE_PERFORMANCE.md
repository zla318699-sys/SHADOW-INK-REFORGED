# MOBILE_PERFORMANCE.md — SHADOW INK

Last Updated: `2026-12-30` (Pass 2 — Updated with `@qa-builder` Observed Metrics)

## 1. Performance Targets & Hardware Constraints
- **Primary Performance Target:** Mid-range Android phones (Vulkan 1.0 `Mobile` renderer; OpenGL ES 3.0 / `Compatibility` fallback) targeting **30 FPS (`33.3 ms`) baseline**, with optional **60 FPS (`16.6 ms`)** on `High` preset devices.
- **Observed Windows Dev/Test Host:**
  - OS: Microsoft Windows 11 Pro (Build `26300`)
  - CPU: AMD Ryzen 5 PRO 7545U w/ Radeon 740M Graphics (6 Cores / 12 Threads)
  - GPU: AMD Radeon(TM) Graphics (Driver `32.0.32031.5009`, Vulkan `1.4.367` Forward Mobile / OpenGL `3.3.0` Core Profile)
  - Total Physical RAM: **7.28 GiB**
- **Host Safety Gate (Proven Effective):** Strictly ONE Godot process executed at a time; zero Android emulators; zero Blender concurrency; Android debug export used precompiled `android_debug.apk` template (`use_gradle_build=false`), completing cleanly with `501.4 MiB` free RAM and zero OOM.

## 2. Quality Presets (`src/core/quality_manager.gd`)
| Preset | 3D Viewport Scale (`scaling_3d_scale`) | Default FPS Cap | Paper Grain Overlay | Particle Multiplier | LOD Bias | Intended Tier |
| --- | --- | --- | --- | --- | --- | --- |
| **Low** | `0.75` | `30` | Off (`false`) | `0.40` | `0.70` | Low-end Android / weak iGPU |
| **Medium** (Default) | `0.90` | `30` | On (`true`) | `0.75` | `1.00` | Mid-range Android / `7.28 GiB` dev laptop |
| **High** | `1.00` | `60` (optional) | On (`true`) | `1.00` | `1.35` | Flagship Android / capable PC |

## 3. Architectural Optimizations Status
| Subsystem | Optimization Strategy | Desktop / Automated Status | Real Phone Hardware Status |
| --- | --- | --- | --- |
| **World Streaming (`WorldStreamer`)** | Strictly ONE of the 9 realms exists in the scene tree at a time (`remove_child` + `queue_free` before switching); verified across all 9 sequential realm swaps in `nine_realms_and_save_test.gd`. | `VERIFIED` | `BLOCKED` (no USB phone) |
| **Instanced Foliage & Rocks (`RealmBuilder`)** | Pines, bamboo clusters, and boulders rendered via `MultiMeshInstance3D` with `visibility_range_end` LOD culling. | `VERIFIED` | `BLOCKED` (no USB phone) |
| **Mobile-Safe Shaders (`assets/shaders/`)** | All 5 `.gdshader` files verified compiling with `0` errors on both Vulkan `1.4.367` Forward Mobile and OpenGL `3.3.0` Compatibility; zero `hint_screen_texture`, zero `hint_depth_texture`, zero fluid sims. | `VERIFIED` | `BLOCKED` (no USB phone) |
| **Zero-Alloc VFX (`InkVfxPool`)** | Pre-allocated bounded pools (16 slash arcs, 32 ink drops, 8 parry rings, 4 heal waves) verified in `vertical_slice_and_systems_test.gd`. | `VERIFIED` | `BLOCKED` (no USB phone) |
| **Dragon VFX (`DragonRig`)** | Single 14-bone `Skeleton3D`, pooled `ImmediateMesh` ribbon, capped 24-drop splatter pool; visually rendered in Nihilor screenshot. | `VERIFIED` | `BLOCKED` (no USB phone) |
| **Audio Footprint (`ProceduralAudio`)** | 14 synthesized 16-bit mono `22050 Hz` PCM WAV cues (zero heavy music tracks); verified in `vertical_slice_and_systems_test.gd` and keeps total APK at `53.97 MiB`. | `VERIFIED` | `BLOCKED` (no USB phone) |
| **Touch Ink Sampling (`TouchInkCaster`)** | Input decimated to `>= 12px` spacing and max `24` samples; deterministic construct collision teardown verified. | `VERIFIED` | `BLOCKED` (no USB phone) |

## 4. Measured Observations & Remaining Hardware Gates
| Check | Renderer / Target | Status | Exact Observed Measurement |
| --- | --- | --- | --- |
| **Headless Import & Compile** | Godot `4.8-stable` (Windows) | `VERIFIED` | `EXIT_CODE=0`, FreeRAM `714.3 MiB`, `36` classes, `0` errors |
| **Systems Suite (`mobile`)** | Vulkan `mobile` (Windows 740M) | `VERIFIED` | `31 PASS / 0 FAIL`, `EXIT_CODE=0`, FreeRAM `547.4 MiB` |
| **Systems Suite (`gl_compatibility`)** | OpenGL `gl_compatibility` (Windows 740M) | `VERIFIED` | `31 PASS / 0 FAIL`, `EXIT_CODE=0`, FreeRAM `383.3 MiB` |
| **9-Realms Sequential Stress (`mobile`)** | Vulkan `mobile` (Windows 740M) | `VERIFIED` | `40 PASS / 0 FAIL`, `EXIT_CODE=0`, FreeRAM `715.2 MiB` |
| **9-Realms Sequential Stress (`gl_compatibility`)** | OpenGL `gl_compatibility` (Windows 740M) | `VERIFIED` | `40 PASS / 0 FAIL`, `EXIT_CODE=0`, FreeRAM `634.6 MiB` |
| **Windowed `1280x720` Capture (`High` Preset)** | Vulkan `1.4.367` Forward Mobile (AMD Radeon 740M iGPU) | `VERIFIED` (Capture) / `PARTIAL` (FPS) | `5/5` PNGs captured cleanly (`EXIT_CODE=0`). Observed **~`10–14 FPS` during synchronous PNG screenshot readback on `High` preset** on the integrated Radeon 740M; recommends `Medium` (`0.90` scale, `30 FPS` cap) as default on integrated GPUs and mid-range phones. |
| **Android APK Size & Export Footprint** | Precompiled template (`arm64-v8a` + `armeabi-v7a`) | `VERIFIED` | `56,593,217 bytes` (`53.97 MiB`), `EXPORT_EXIT_CODE=0`, FreeRAM `501.4 MiB` |
| **Physical Android Device FPS & 20-Min Thermal** | Real USB Android phone (`adb devices`) | `BLOCKED` | `adb devices` returned empty list — requires physical Android hardware for real mobile FPS, 1% low, touch latency, and thermal profiling. |
| **iOS Metal Performance & Thermal** | Apple device via macOS + Xcode | `BLOCKED` | Unavailable on Windows 11 host. |
