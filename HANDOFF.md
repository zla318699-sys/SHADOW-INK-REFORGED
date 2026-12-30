# HANDOFF.md — SHADOW INK Project Handoff

Last Updated: `2026-12-30` (Pass 2 — Final Verified Handoff)
Desktop Playable & Automated QA Status: `VERIFIED` (**142/142 PASS**, `0 FAIL`, **5/5** Vulkan screenshots)
Android Debug APK Export & Signing Status: `VERIFIED` (`53.97 MiB`, `apksigner` `v2`/`v3` valid)
Physical Android Device Runtime Status: `BLOCKED` (`no USB Android device attached`)
iOS Build Status: `BLOCKED` (requires macOS + Xcode + Apple signing)

## 1. Verified Paths & Protected Boundaries
- **Active Game Project:** `D:\SHADOW-INK\Game\`
- **Verified Android Debug APK:** `D:\SHADOW-INK\Game\builds\android\ShadowInk-v1.0-debug.apk` (`56,593,217 bytes` / `53.97 MiB`, SHA-256 `E1790AEE8080CBA48720F2E2D6305C7BDB5C8FA429354F2E3DDA53C416636D1A`)
- **Verified Visual Review Screenshots (`1280x720`, Vulkan Forward Mobile):**
  1. `D:\SHADOW-INK\Game\evidence\screenshots\01-main-menu-arabic-rtl.png` (`661,027 B`) — Arabic RTL Sumi-e main menu on rice paper
  2. `D:\SHADOW-INK\Game\evidence\screenshots\02-teravin-ink-wash-hud.png` (`893,405 B`) — Teravin ink-wash world, Warrior, Shadow, Mobile Touch HUD
  3. `D:\SHADOW-INK\Game\evidence\screenshots\03-touch-ink-bridge-barrier.png` (`914,205 B`) — Active Touch Ink Bridge, Barrier, and Shadow anchor
  4. `D:\SHADOW-INK\Game\evidence\screenshots\04-arvan-boss-encounter.png` (`870,531 B`) — Arvan boss arena, HP bar, wind-scroll fan telegraph
  5. `D:\SHADOW-INK\Game\evidence\screenshots\05-nihilor-3d-ink-dragon.png` (`882,949 B`) — Nihilor 14-bone 3D serpentine Ink Dragon boss swoop
- **Engineering Toolkit (Reference Only):** `D:\SHADOW-INK-ENGINEERING-TOOLKIT\SHADOW-INK-ENGINEERING-TOOLKIT-41d3eb1d8e58e95538c55d76c504b04214e70c1b\`
- **Protected Historical Folders (Untouched):** `D:\SHADOW-INK\Phase-0`, `D:\SHADOW-INK\Phase-1`, `D:\SHADOW-INK\Phase1`

## 2. How to Play Immediately on Windows 11
- **Primary (Vulkan Forward Mobile):** Double-click or run `D:\SHADOW-INK\Game\Play-ShadowInk-Mobile.cmd` (verified `EXIT_CODE=0`, `0`-byte `evidence\launch-error.log`).
- **Fallback (OpenGL 3.3 Compatibility):** Double-click or run `D:\SHADOW-INK\Game\Play-ShadowInk-Compatibility.cmd` (verified `EXIT_CODE=0`, `0`-byte `evidence\launch-error.log`).
- **Recommended Graphics Preset on 740M iGPU:** `Medium` (`0.90` 3D scale, `30 FPS` cap) or `Low` (`0.75` scale).
- **Controls:** Mobile touch controls work directly via mouse click/drag (`emulate_touch_from_mouse=true`) alongside simultaneous keyboard/mouse dev controls (`WASD`, `Space` jump, `LMB`/`J` light combo, `RMB`/`K` heavy cleave, `L`/`Ctrl` dodge, `Q`/`F` guard/timed parry, `E` shadow ability, `رسم الحبر` toggle to draw Ink Bridges/Barriers).

## 3. How to Install & Test on a Physical Android Phone (Clears `KI-001`)
1. Enable Developer Options & USB Debugging on a physical Android phone (Android 7.0+ / API 24+, `arm64-v8a` or `armeabi-v7a`) and plug it in via USB.
2. Confirm authorization:
   ```powershell
   & "D:\SHADOW-INK-ENGINEERING-TOOLKIT\SHADOW-INK-ENGINEERING-TOOLKIT-41d3eb1d8e58e95538c55d76c504b04214e70c1b\tools\android-sdk\platform-tools\adb.exe" devices
   ```
3. Install the verified signed Debug APK:
   ```powershell
   & "D:\SHADOW-INK-ENGINEERING-TOOLKIT\SHADOW-INK-ENGINEERING-TOOLKIT-41d3eb1d8e58e95538c55d76c504b04214e70c1b\tools\android-sdk\platform-tools\adb.exe" install -r "D:\SHADOW-INK\Game\builds\android\ShadowInk-v1.0-debug.apk"
   ```
4. Launch **SHADOW INK** (`com.shadowink.game`), verify finger-drawn Ink Bridges/Barriers, Arabic RTL readability, Blovin vibration haptics (`android.permission.VIBRATE`), and 20-minute thermal/FPS behavior on `Medium` preset.

## 4. How to Re-Run Automated Verification (One Process at a Time!)
```powershell
$GODOT = "D:\SHADOW-INK\Phase-1\Engine\Godot_v4.8-stable_win64_console.exe"
& $GODOT --headless --path "D:\SHADOW-INK\Game" --rendering-method mobile --script res://tests/vertical_slice_and_systems_test.gd
& $GODOT --headless --path "D:\SHADOW-INK\Game" --rendering-method gl_compatibility --script res://tests/vertical_slice_and_systems_test.gd
& $GODOT --headless --path "D:\SHADOW-INK\Game" --rendering-method mobile --script res://tests/nine_realms_and_save_test.gd
& $GODOT --headless --path "D:\SHADOW-INK\Game" --rendering-method gl_compatibility --script res://tests/nine_realms_and_save_test.gd
```

## 5. Next User Decisions & Follow-Up Backlog
1. **Visual Sign-Off:** Review the 5 PNGs in `D:\SHADOW-INK\Game\evidence\screenshots\`.
2. **Part II Guardian Proposals (`[PROPOSAL]`):** Approve or rename `Kalith` (Ignar), `Morvan` (Blovin), `Anivora Warden` (Anivora), and `Arkos` (Mekavor).
3. **Physical Phone Playtest (`KI-001`):** Run the verified APK on real Android hardware to record device FPS & thermal telemetry.
4. **Custom Launcher Icon (`KI-008`):** Commission/approve a custom Sumi-e brush-seal `application/config/icon` PNG to replace the default Godot icon before any release.
5. **Release Keystore & Publishing:** Separate future decision (Google Play release keystore; macOS + Xcode for iOS).
