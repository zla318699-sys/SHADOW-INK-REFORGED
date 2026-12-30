# TOOLKIT_REGISTRY.md — SHADOW INK Toolchain & Provenance

Source toolkit reference: `D:\SHADOW-INK-ENGINEERING-TOOLKIT\SHADOW-INK-ENGINEERING-TOOLKIT-41d3eb1d8e58e95538c55d76c504b04214e70c1b\TOOLKIT_REGISTRY.json`.
Policy: **Zero paid software, zero paid APIs, zero expiring trials, zero hidden cloud dependencies.** Free tooling does not imply store publishing fees are free (Google Play / Apple App Store fees remain out of scope).

## 1. Active Local Toolchain (Observed on Host `2026-12-30`)
| Tool | Version / Artifact | Verified Local Path | License | Status |
| --- | --- | --- | --- | --- |
| **Godot Engine (Standard)** | `4.8-stable` (Win64 GUI & Console, GDScript) | `D:\SHADOW-INK\Phase-1\Engine\Godot_v4.8-stable_win64.exe` & `Godot_v4.8-stable_win64_console.exe` | MIT (+ bundled third-party notices) | `VERIFIED` (import, 142 tests, visual capture, and APK export exit `0`) |
| **Godot Export Templates** | `4.8.stable` | `D:\SHADOW-INK\Phase-1\Engine\editor_data\export_templates\4.8.stable` (mirror in toolkit `tools\godot-export-templates\4.8.stable`) | MIT (+ bundled third-party notices) | `VERIFIED` (`ShadowInk-v1.0-debug.apk` exported with `use_gradle_build=false`) |
| **Eclipse Temurin JDK 17** | `jdk-17.0.21.1+2` | `...\tools\jdk\jdk-17.0.21.1+2` | GPL-2.0 with Classpath Exception (OpenJDK) | `VERIFIED` (used with `apksigner` verification) |
| **Android SDK Command-Line & Build Tools** | `platforms/android-35` & `android-36`, `build-tools/35.0.0` & `36.1.0` (added via official `android.exe sdk install` for Godot 4.8), `cmdline-tools` | `...\tools\android-sdk\` | Android SDK Terms + component-specific licenses | `VERIFIED` (`aapt2` badging & `apksigner` `v2`/`v3` verified) |
| **Android Platform Tools (ADB)** | `adb.exe` | `...\tools\android-sdk\platform-tools\adb.exe` (mirror in `...\tools\adb\platform-tools\`) | Android SDK Terms + component licenses | `VERIFIED` (`adb devices` ran exit `0`; physical phone `BLOCKED`: none attached) |
| **Debug Keystore (Local Dev)** | `debug.keystore` (`androiddebugkey`) | `D:\SHADOW-INK\Phase-1\Engine\editor_data\keystores\debug.keystore` | Local self-signed debug key (not for store release) | `VERIFIED` (path configured in `export_presets.cfg`) |
| **Git for Windows** | `git version 2.56.0.windows.2` | System `PATH` | GPL-2.0-only | `VERIFIED` (`git --version` observed) |

## 2. Deferred / Inactive Tools & Platform Boundaries
| Tool / Platform | Priority / Status | License & Reason |
| --- | --- | --- |
| **Blender** | `BLOCKED` / Deferred (`P2`) | GPL-3.0-or-later. Minimum `8 GB` RAM exceeds this host's `7.28 GiB`; replaced cleanly by verified user GLB + procedural `InkMeshBuilder` & `DragonRig`. Never run alongside Godot. |
| **Krita / Inkscape / Audacity / Material Maker** | `NOT_STARTED` / Optional (`P2`–`P3`) | Not required for current build; procedural shaders and `ProceduralAudio` cover art & SFX cleanly offline. |
| **Android Studio / AVD Emulator** | Excluded by policy | Heavy RAM footprint prohibited on `7.28 GiB` host; use physical Android device via USB debugging (`adb`) only. |
| **MCP Servers (`godot-mcp`, `context7`, `github-mcp`)** | Inactive / Excluded (`P4`) | Native Godot CLI is lighter and zero-quota; `context7` excluded due to remote service quota/paid tiers. |
| **iOS Build Toolchain (macOS + Xcode + Apple Developer Signing)** | `BLOCKED` on Windows host | Apple prohibits compiling/signing iOS IPA packages on Windows. Shipping iOS later requires a macOS machine, Xcode, Godot 4.8 iOS export templates, and an Apple Developer signing identity. No iOS build is claimed on this host. |

## 3. Toolkit Skill Registries (Reference Only)
The engineering toolkit contains 12 mobile/Antigravity skills (`si-android-first`, `si-touch-ink-gesture`, `si-dragon-technical-art`, `si-mobile-shader-budget`, `si-godot-architecture`, `si-gdscript-regression`, `si-android-export-triage`, `si-asset-pipeline`, `si-resource-gate`, `si-antigravity-workspace`, `si-gameplay-quality-gate`, `si-nature-haptics-mobile`) and 17 historical custom skills (`REGISTRIES/activation.json`). Vendor hooks and upstream plugins (`GUT`, `godot-jolt`, `Beehave`, `Terrain3D`, `Dialogue Manager`) remain **inactive reference-only** (`REFERENCE_ONLY`); the game uses pure zero-dependency Godot 4.8 GDScript.
