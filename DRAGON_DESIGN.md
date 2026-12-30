# DRAGON_DESIGN.md — The 3D Ink Dragon (`التنين الحبري`)

## 1. Narrative & Visual Role
The **Ink Dragon** is the source of the ink-wound across the nine realms and the original entity from which the warrior's autonomous Shadow broke off when Anivora burned.
- **Visual Exclusivity (`DESIGN/canon.md`):** Alongside the Warrior and the Shadow, the Ink Dragon is the ONLY entity rendered with **`dense_black_ink.gdshader`**—a moving, calligraphic sumi-ink silhouette contrasting starkly against bright pale rice paper (`#eee7d6`).
- **Two Canonical Appearances:**
  1. **Anivora (`أنيڤورا` — Realm 7):** Manifests overhead in the ruined childhood village during the Anivora Warden encounter, performing intimidating aerial swoops that drop ink hazards onto the courtyard.
  2. **Nihilor (`نيهيلور` — Realm 9, Stage 1):** Full climax boss encounter (`"ink_dragon"` in `src/bosses/endgame_bosses.gd`) set above an open white-paper void.

## 2. Mobile-Budget 3D Rig & Skinned Mesh (`src/art/dragon_rig.gd`)
Built completely procedurally in GDScript with zero paid assets, zero Blender dependency, and zero fluid simulation loops:
- **Real `Skeleton3D` Hierarchy (14 Bones):**
  - `Spine0` through `Spine11` (12 articulated serpentine spine segments driving sinusoidal wave undulation)
  - `Head` (horned dragon skull with sweeping calligraphic whiskers)
  - `Jaw` (animated bite/roar articulation during swoops and paper-erasure sweeps)
- **Skinned `ArrayMesh`:** Tapered serpentine body sculpted via `SurfaceTool` with dorsal ink-brush ridges, horned head profile, whiskers, crimson `BoneAttachment3D` eyes, and a pointed calligraphy brush-tip tail—bound with bone indices and smooth multi-bone skin weights.
- **Shader Integration:** Uses `assets/shaders/dense_black_ink.gdshader` (`ink_core`, `ink_rim`, `flow_speed`, `edge_wobble`, `hit_flash`, and `dissolve` transitioning `0.0 -> 1.0` upon defeat).
- **Bounded Mobile VFX:**
  - Pooled ink ribbon trail rendered via `ImmediateMesh` (zero runtime mesh reallocations).
  - Bounded **24-drop** pooled ink splatter system trailing aggressive maneuvers.
- **Public Rig API:** `set_behavior_pose(mode, dt, target_pos)`, `get_bone_count() -> int` (verified `14`), `get_head_global_position() -> Vector3`, `set_hit_flash(amount)`, `get_behavior_mode() -> String`, `get_dissolve() -> float`, `cleanup()`.
- **Visual & Automated Verification (`VERIFIED`):** All 14 bones and all 5 poses passed `vertical_slice_and_systems_test.gd` across both renderers and were visually captured in `evidence/screenshots/05-nihilor-3d-ink-dragon.png` (`882,949 B`).

## 3. Behavior Poses & Nihilor Encounter Mechanics
| Behavior Mode | Visual Motion | Combat / Gameplay Role |
| --- | --- | --- |
| `circle_sky` | High sinusoidal figure-eight glide around the paper arena | Framing, anticipation, and environmental menace in Anivora and Nihilor |
| `swoop_attack` | Rapid diving arc with jaw open and trailing 24-drop ink splatter | Telegraphed dive that brings the Dragon's `Head` low into melee/counter reach for punish windows |
| `erase_sweep` | Wide brush-tail sweep grazing the arena perimeter | **Paper-Edge Erasure:** Temporarily disables outer Nihilor platform segments over the white void, forcing the warrior to draw live **Ink Bridges** across surviving shards |
| `staggered` | Coiled recoil with crimson/white `hit_flash` feedback | Heavy cleave or parry-window reward opening sustained damage |
| `dissolving` | Drives `dissolve` shader uniform `0.0 -> 1.0` while slowing spine undulation | Canonical defeat sequence that breaks the Shadow's tether and triggers Stage 2 (The Final Bridge) |

## 4. Climax Transition: Dragon Defeat → Final Bridge → Teacher
1. Defeating `"ink_dragon"` completes Nihilor Stage 1 and plays the `dissolving` sequence (`DragonRig` fades into scattered sumi-ink wisps).
2. Because the Shadow is a fragment of the Dragon, defeating the Dragon destabilizes the Shadow.
3. Approaching the abyss leading to the final shrine triggers Stage 2 (`ShadowCompanion.sacrifice_for_final_bridge()`), turning the Shadow into the permanent solid black **Final Bridge** and leaving the warrior Shadowless (`shadow_lost = true`) for Stage 3 against the **Unmasked Teacher**.
