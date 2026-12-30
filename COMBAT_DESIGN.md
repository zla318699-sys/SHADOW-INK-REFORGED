# COMBAT_DESIGN.md — SHADOW INK

## 1. Combat Philosophy
Combat blends deliberate third-person martial discipline (spacing, timed parries, armor-breaking heavy strikes, telegraphed boss phases) with live **Ink Craft** (barriers that intercept projectiles and charges, bridges that close chasms mid-fight). Every clash must remain readable on a 6-inch mobile screen via clean silhouettes, crimson telegraphs, crisp parry sparks, and mobile vibration feedback (`HapticsManager`).

## 2. Warrior Moveset & Frame Rules (`src/player/warrior_controller.gd`)
| Action | Input (Touch / PC Dev) | Behavior & Tuning |
| --- | --- | --- |
| **Walk / Run / Sprint** | Virtual Joystick (deadzone `0.14`, outer ring `>0.85` auto-sprint) / `WASD` + `Shift` | Weighted acceleration/deceleration, slope handling (`floor_max_angle = 48°`, `floor_snap_length = 0.28`), lowered traction on Blovin ice (`set_ice_traction(true)`). |
| **Jump & Landing** | Jump Button / `Space` | Vertical clear over ground ember waves and chasm hops; brief grounded recovery pose. |
| **3-Hit Light Combo** | Light Attack Button / `LMB` / `J` | Buffered 3-step calligraphic slash chain; quick recovery; blocked frontally by `seal_guard`. |
| **Heavy Cleave** | Heavy Attack Button / `RMB` / `K` | Slower windup, high posture damage; breaks shielded `seal_guard` defenses and armored boss stances (`heavy_cleave` enhances armor break). |
| **Directional Dodge / Shadow Step** | Dodge Button / `L` / `Ctrl` | `0.28s` invulnerability frames (`i-frames`); extends into a longer ink-dash once `shadow_step` is unlocked in Silora. |
| **Guard & Timed Parry** | Hold Guard Button / `Q` / `F` | Sustained block reduces incoming blockable damage; the **first `0.22s`** of raising guard acts as a **Timed Parry** window (`EventBus.parry_succeeded`). |
| **Parry Counterattack** | Light/Heavy after Parry | Successful parry triggers `35ms` haptic pulse, `parry_clang` SFX, parry VFX ring, puts the attacker into `STAGGER` (`1.6s`), and grants a **`1.5x` Counterattack** damage multiplier. |
| **Shadow Lunge** | Shadow Ability Button / `E` | Detaches the Shadow silhouette to dash along facing direction (`ShadowCompanion.trigger_shadow_lunge`), unlocked after healing Nothir; disabled while Shadow is suppressed (Noxil) or sacrificed (Nihilor). |

## 3. Animation & Hit Feedback (`src/player/warrior_animator.gd`)
- Blends the 3 embedded GLB clips (`Idle`, `Run`, `InkSlash`) on the 23-bone `Shadow_Ink_Warrior_Phase0.glb` rig while applying additive `Skeleton3D` pose offsets (`process_priority = animator.process_priority + 1`) for `heavy_attack`, `dodge`, `guard`, `parry_counter`, `jump`, `land`, `hurt`, and `shadow_lunge`.
- Strictly restores all bone poses upon returning to `Idle` so weapon limbs (`Forearm.R`) never lock or drift.
- Combat feedback layers: `InkVfxPool` slash arcs & parry rings, `ProceduralAudio` steel/brush cues, subtle trauma shake (`ThirdPersonCamera`, respecting `reduce_shake`), and throttled `HapticsManager` pulses (`parry=35ms`, `heavy_impact=55ms`, `damage=70ms`).

## 4. Enemy AI Framework & Four Archetypes (`src/enemies/`)
All standard enemies inherit `EnemyBase` (`CharacterBody3D`, Layer 8) running an explicit 14-state Finite State Machine:
`IDLE`, `PATROL`, `DETECT`, `INVESTIGATE`, `CHASE`, `POSITION`, `TELEGRAPH`, `ATTACK`, `DEFEND`, `DODGE`, `RECOVER`, `STAGGER`, `RETREAT`, `DEFEATED`.
- **Anti-Clumping Steering:** Active enemies apply separation forces against peers in the `"enemies"` scene group so groups surround rather than stack.
- **Fair Readability:** Every attack enters `TELEGRAPH` with a crimson visual cue before damage frames and exits into an explicit `RECOVER` punish window.
- **Barrier Interception:** Enemy projectiles (Layer 32) raycast/collide against Layer 4 (`InkConstruct`), cleanly shattering against player-drawn Ink Barriers.

| Archetype ID | Role & Sculpted Silhouette | Primary Counterplay |
| --- | --- | --- |
| `ink_stalker` | Fast melee flanker that retreats after lunges | Timed parry (`0.22s`) → `1.5x` counter |
| `gale_archer` | Mid-range wind-ink archer | Draw an **Ink Barrier** to block volleys, then advance |
| `seal_guard` | Shielded heavy defender blocking frontal light strikes | Break stance with **Heavy Cleave** or **Parry** |
| `eclipse_wisp` | Hovering shadow-leech that strafes and telegraphs lunges | Dodge/parry lunge or intercept with Ink Barrier |

## 5. Multi-Phase Boss Framework (`src/bosses/boss_base.gd`)
All 8 Realm Guardians and 2 Nihilor endgame bosses inherit `BossBase`:
- **Structure:** Cinematic intro focus (`ThirdPersonCamera` `BOSS` mode + `80ms` intro haptic), Phase 1 → Phase 2 escalation at `50% HP`, telegraphed pattern cycles with recovery windows, stagger gauge, clean retry reset on warrior death (`reset_encounter()`), and `heal_guardian()` peaceful restoration upon victory (for all 8 Guardians).
- **Guardian Matrix:**
  - **Part I (Canonical):** Arvan (barrier + parry), Valzar (chasm bridges), Nothir (Shadow-Suppression Obelisk melee duel), Ilarion (pillar/barrier cover vs razor squalls).
  - **Part II:** Kalith `[PROPOSAL]` (ember rings + heavy guard break), Morvan `[PROPOSAL]` (tremors + frost waves + anchored bridges), Anivora Warden `[PROPOSAL]` + Ink Dragon swoops, Arkos `[PROPOSAL]` (dual Barrier + Bridge vs rotating seal beams).
  - **Nihilor Endgame (Canonical):** Ink Dragon (14-bone aerial erasure duel → triggers Shadow fading) and Unmasked Teacher (mirror calligraphy strikes, feints, rapid parryable flurries fought without the Shadow—the hardest duel in the game).

## 6. Third-Person Camera & Touch Ergonomics (`src/camera/`, `src/input/`)
- **Camera Modes:** `EXPLORATION`, `COMBAT`, `LOCK_ON`, `BOSS`, `CONTEXTUAL`; spring/raycast collision against Layer 1 (Terrain) only so ink barriers or enemies never jerk the camera.
- **Mobile Multi-Touch Layout (`MobileTouchHud`):** Left virtual joystick (deadzone `0.14`, auto-sprint `>0.85`), right camera drag zone, ergonomic radial combat cluster (Light, Heavy, Dodge, Guard/Parry hold, Jump, Shadow, Lock-On, Interact), and a dedicated **Ink Draw Toggle / Hold-to-Draw Canvas** (`رسم الحبر`) so finger drawing never conflicts with camera pan or combat buttons. Supports Safe Areas, Left-Handed mirror layout, button scaling (`0.8`–`1.35`), and simultaneous PC keyboard/mouse input.
