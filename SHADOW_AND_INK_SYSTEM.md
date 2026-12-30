# SHADOW_AND_INK_SYSTEM.md — SHADOW INK

## 1. Narrative & Mechanical Identity
The warrior's Shadow is not a decorative silhouette—it is a living fragment of the **Ink Dragon** that clung to the warrior when Anivora fell. Mechanically, the warrior's blade or finger draws **wet ink**, and the **Shadow briefly anchors and solidifies it** into physical 3D geometry. Because the Shadow is autonomous, its availability is tied directly to world hazards (Noxil's Shadow-Suppression Obelisk) and the story's climax (its permanent sacrifice as the Final Bridge in Nihilor).

## 2. Touch Ink Drawing Pipeline (`src/ink/touch_ink_caster.gd`)
Designed **mobile-first** for finger drawing on touchscreens (and identically exercisable via mouse drag on Windows with `emulate_touch_from_mouse=true`), alongside a quick-cast slash fallback (`cast_from_slash`) for frantic combat moments.

### Step-by-Step Stroke Lifecycle
1. **Input Capture (`MobileTouchHud` → `TouchInkCaster`):**
   - Player holds/toggles the dedicated **Ink Draw** control (`رسم الحبر`), preventing accidental clashes with camera pan or attack buttons.
   - `begin_screen_stroke(screen_pos, cam)` opens the wet ink preview (`Line2D` in 2D HUD + `ImmediateMesh` in 3D world using `ink_construct.gdshader` at `wetness = 0.0`).
   - `append_screen_stroke(screen_pos)` simplifies input points with a minimum **`12px` spacing** and a cap of **`24` samples** to guarantee low mobile CPU cost.
2. **Screen-to-World Projection & Validation (`end_screen_stroke`):**
   - Projects touch samples through `cam.project_ray_origin()` / `cam.project_ray_normal()` onto the active ground/anchor plane.
   - **Validation Gates:**
     * Minimum length: **`1.0 m`** (rejects micro-taps/accidental jitter).
     * Maximum length: **`8.5 m`** default, expanded to **`11.0 m`** once `extended_bridge` is unlocked from Valzar.
     * Maximum slope: **`< 35°`** (rejects vertical cliff wall misfires).
     * **Forbidden Zone Rejection:** Rejects strokes landing inside marked forbidden volumes (`forbidden_zones`).
     * **Player Non-Entrapment Safety:** Barriers are pushed a minimum **`0.9 m`** clear of the warrior's physics capsule so a player can never trap themselves inside solid ink geometry.
3. **Construct Classification (Bridge vs. Barrier):**
   - **Ink Bridge:** If the projected stroke spans/crosses a valid chasm anchor pair `(a, b)` from the active realm's `anchors` array, endpoints **snap cleanly** to `(a, b)` so bridges never spawn crooked or unwalkable. Generates a walkable `StaticBody3D` on Collision Layer `4` (`InkConstruct`).
   - **Ink Barrier:** Any valid non-chasm stroke forms an oriented solid **Ink Barrier** (`StaticBody3D` on Layer `4`) that intercepts Layer `32` enemy projectiles (`gale_archer`, Arvan wind scrolls, Ilarion razor squalls, Arkos beams) and halts enemy charges.
4. **Resource Cost, Caps & Stabilization:**
   - **Ink Energy Cost:** `18` per construct.
   - **Cooldown:** `0.45 s` between casts.
   - **Max Active Constructs:** `1` normally; increases to **`2` (1 Bridge + 1 Barrier simultaneously)** after unlocking `dual_construct` in Mekavor.
   - **Shadow Stabilization Delay:** Emits `EventBus.ink_construct_pending` while the Shadow dashes/tethers to anchor the wet ink (`wetness: 0.0 -> 1.0`), then emits `EventBus.ink_construct_stabilized`.
5. **Lifetime & Deterministic Teardown:**
   - **Bridge Duration:** `7.0 s`
   - **Barrier Duration:** `4.2 s`
   - Near expiry, `ink_construct.gdshader` pulses `fade_ratio` to warn the player visually.
   - On expiry or realm unload, the construct immediately removes its physics collider (`remove_child` + `queue_free`) and emits `EventBus.ink_construct_expired`, preventing ghost collisions.

## 3. Autonomous Shadow State Machine (`src/player/shadow_companion.gd`)
`ShadowCompanion` cleanly decouples logical state (`mode`) from 3D visuals (driving `ShadowRoot`, `ShadowBody`, `ShadowHead`, `ShadowArm.L`, `ShadowArm.R` bones on the warrior's GLB skeleton plus a detachable dense-black ink tether & dash silhouette):

| Shadow Mode | Trigger | Gameplay Effect |
| --- | --- | --- |
| `following` | Default exploration & combat | Trails slightly behind or anticipates turns autonomously; ready to stabilize ink (`can_stabilize_ink() == true`). |
| `anchoring` | `command_anchor(target_pos, delay)` | Detaches a visible dense-black ink tether to solidify a pending Ink Bridge or Ink Barrier. |
| `attacking` | `trigger_shadow_lunge(origin, dir, targets)` | Launches forward in a high-speed shadow strike along the player's facing vector (unlocked via Noxil). |
| `suppressed` | `set_suppressed(true, obelisk_pos)` in Noxil | Visually pinned toward Nothir's Shadow-Suppression Obelisk; **disables ink anchoring and Shadow Lunge** until freed or obelisk shattered. |
| `sacrificed` | `sacrifice_for_final_bridge(start, end)` in Nihilor | Permanently forms the unbreakable black **Final Bridge** across Nihilor's abyss, hides the hero's shadow (`SaveManager.state.shadow_lost = true`), and leaves the warrior alone against the Unmasked Teacher. |

## 4. Ink System Ability Progression
| Unlock Source | Ability ID | System Upgrade |
| --- | --- | --- |
| Arvan (Teravin) | `barrier_parry` | Reinforced Ink Barrier deflection & parry synergy |
| Valzar (Drazora) | `extended_bridge` | Increases max bridge span from `8.5 m` to `11.0 m` |
| Nothir (Noxil) | `shadow_lunge` | Enables autonomous Shadow Lunge attack |
| Ilarion (Silora) | `shadow_step` | Extends dodge into longer ink-infused Shadow Step |
| Morvan (Blovin `[PROPOSAL]`) | `frost_anchor` | Stabilizes anchored Ink Bridges over ice-slip & tremor hazards |
| Arkos (Mekavor `[PROPOSAL]`) | `dual_construct` | Raises active construct limit to 2 (1 Bridge + 1 Barrier) |
