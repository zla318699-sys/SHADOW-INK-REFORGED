# BUILD_REPORT.md — SHADOW INK Windows & Android Build Evidence

Last Updated: `2026-12-30` (Pass 2 — Verified Export & Signature Evidence from `@qa-builder`)
Windows Launchers Status: `VERIFIED`
Android Debug APK Export & Signature Status: `VERIFIED`
Physical Android Device Install/Runtime Status: `BLOCKED` (`no USB Android device attached`)
iOS Build Status: `BLOCKED` (requires macOS + Xcode + Apple signing)

## 1. Host & Toolchain Configuration (`VERIFIED`)
- **Build Host:** Microsoft Windows 11 Pro (Build `26300`), AMD Ryzen 5 PRO 7545U (6C/12T), AMD Radeon(TM) Graphics (Driver `32.0.32031.5009`), `7.28 GiB` RAM.
- **Engine:** Godot `4.8-stable` (`D:\SHADOW-INK\Phase-1\Engine\Godot_v4.8-stable_win64_console.exe` & `Godot_v4.8-stable_win64.exe`).
- **Export Templates:** `D:\SHADOW-INK\Phase-1\Engine\editor_data\export_templates\4.8.stable` (`gradle_build/use_gradle_build=false` — precompiled `android_debug.apk` template avoiding Gradle OOM on `7.28 GiB` RAM).
- **Android SDK:** `D:\SHADOW-INK-ENGINEERING-TOOLKIT\...\tools\android-sdk` — installed official `build-tools;36.1.0` and `platforms;android-36` via `android.exe sdk install` (required by Godot `4.8-stable`), alongside existing `build-tools/35.0.0`, `platforms/android-35`, and `platform-tools/adb.exe`.
- **JDK:** Eclipse Temurin `jdk-17.0.21.1+2`.
- **Signing Keystore (Dev Only):** `D:\SHADOW-INK\Phase-1\Engine\editor_data\keystores\debug.keystore` (`alias: androiddebugkey`, `CN=Android Debug, O=Android, C=US`).

## 2. Windows Build & Launchers (`VERIFIED`)
| Artifact | Verification Command | Exit Code | Error Log (`evidence\launch-error.log`) | Status |
| --- | --- | --- | --- | --- |
| `D:\SHADOW-INK\Game\Play-ShadowInk-Mobile.cmd` | `Play-ShadowInk-Mobile.cmd --quit-after 60` (`--rendering-method mobile`) | `0` | `0 bytes` | `VERIFIED` |
| `D:\SHADOW-INK\Game\Play-ShadowInk-Compatibility.cmd` | `Play-ShadowInk-Compatibility.cmd --quit-after 30` (`--rendering-method gl_compatibility`) | `0` | `0 bytes` | `VERIFIED` |

## 3. Android Debug APK Build & Verification (`VERIFIED`)
- **Export Command:**
  ```powershell
  & "D:\SHADOW-INK\Phase-1\Engine\Godot_v4.8-stable_win64_console.exe" --headless --path "D:\SHADOW-INK\Game" --export-debug "Android" "D:\SHADOW-INK\Game\builds\android\ShadowInk-v1.0-debug.apk"
  ```
- **Export Result:** `EXPORT_EXIT_CODE=0` (`FreeRAM=501.4 MiB` at export time).
- **Primary Artifact:** `D:\SHADOW-INK\Game\builds\android\ShadowInk-v1.0-debug.apk`
  - **Size:** `56,593,217 bytes` (`53.97 MiB`)
  - **SHA-256:** `E1790AEE8080CBA48720F2E2D6305C7BDB5C8FA429354F2E3DDA53C416636D1A`
  - **Signature Sidecar:** `D:\SHADOW-INK\Game\builds\android\ShadowInk-v1.0-debug.apk.idsig` (`447,922 bytes`)

### Structural ZIP & Manifest Inspection (`VERIFIED`)
- **ZIP Contents:** `182` total entries.
  - `AndroidManifest.xml`: Present (`True`)
  - `lib/arm64-v8a/libgodot_android.so`: Present (`True`)
  - `lib/armeabi-v7a/libgodot_android.so`: Present (`True`)
  - `assets/`: `82` entries including compiled `.gdc` scripts, all `5` `.gdshader` files, imported `Shadow_Ink_Warrior_Phase0.glb` `.scn`, `NotoSansArabic.ttf` `.fontdata`, and `main.scn`.
  - **Leak Check:** `0` leaked `tests/` or `evidence/` files inside the APK.
- **`aapt2 dump badging` Verified Metadata:**
  - `package`: `com.shadowink.game`
  - `versionCode`: `1` | `versionName`: `1.0`
  - `application-label`: `SHADOW INK`
  - `minSdkVersion`: `24` (Android 7.0) | `targetSdkVersion`: `36`
  - `native-code`: `arm64-v8a`, `armeabi-v7a`
  - `uses-permission`: `android.permission.VIBRATE` **ONLY** (zero `INTERNET`, zero billing, zero analytics/location/storage permissions).
- **APK Signature (`apksigner.bat verify --verbose --print-certs`):**
  - **Result:** `Verifies` (`APKSIGNER_EXIT=0`)
  - **Schemes:** APK Signature Scheme `v2=true`, `v3=true`
  - **Signer DN:** `CN=Android Debug, O=Android, C=US`

## 4. Physical Android & iOS Deployment Boundaries
| Target | Verification Attempted | Status | Reason / Next Step |
| --- | --- | --- | --- |
| **Physical Android Phone (`adb`)** | `adb.exe devices` (`ADB_EXIT=0`, empty device list) | `BLOCKED` | No USB Android device attached; Android emulator prohibited on `7.28 GiB` host. Connect a USB debugging-enabled phone and run `adb.exe install -r "D:\SHADOW-INK\Game\builds\android\ShadowInk-v1.0-debug.apk"`. |
| **iOS (`.ipa`)** | Not attempted on Windows | `BLOCKED` | Requires macOS, Xcode, Godot `4.8` iOS export templates, and Apple Developer code signing. No iOS build is claimed on Windows. |

## 5. Minor Build Notes
- **Launcher Icon:** The current debug APK uses the default Godot launcher icon because no custom `application/config/icon` PNG has been commissioned/approved yet (`KNOWN_ISSUES.md` `KI-008`).
- **Debug Keystore:** `debug.keystore` is strictly for local developer/phone testing; commercial distribution requires a private release keystore and separate store approval.
