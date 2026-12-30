# WORLD_DESIGN_BIBLE.md — SHADOW INK (The Nine Realms)

## 1. World Structure & Streaming Policy
- **Connected Explorable Realms:** Each of the 9 realms is constructed as ONE connected, open, explorable 3D Ink-Wash region (`RealmBuilder.build_realm()`), featuring continuous terrain paths, elevation terraces, water basins, layered mountain ridges, instanced vegetation/rocks (`MultiMeshInstance3D` + LOD), checkpoints, roadside enemies, a 3-landmark atmospheric side quest, bridge anchors, an integrated Guardian boss arena, and a travel portal back to the World Map.
- **Strict Sequential Unlock, Reversible Exploration:** Realms unlock one after another in canonical order (`RealmRegistry.REALM_ORDER`). Once a realm is unlocked or healed, the player can return at any time via `WorldMapOverlay`.
- **Single-Realm Memory Streaming:** `WorldStreamer` keeps strictly **one** realm loaded in memory at a time, unloading (`remove_child` + `queue_free`) the previous realm before instantiating the next to protect 7.28 GiB Windows hosts and mobile RAM budgets.
- **Healed Realm Transformation:** Passing `is_healed == true` shifts the realm to its calm healed wash palette, pacifies hostile spawns, and places the restored Guardian peacefully at the realm shrine.

## 2. Part I — The First Four Realms (Canonical Group)

### Realm 1: تيراڤين — Teravin (`teravin`)
- **Theme & Palette:** Windswept pine sanctuary in diluted pine-slate wash and warm rice paper; ambient `wind_loop`.
- **Landmarks & Layout:** Curved sanctuary Torii gate (`build_torii_arch_mesh`), pine terraces, chasm with 2 bridge anchor pairs, 3 wind-bell stone lanterns (side quest), roadside `gale_archer` + `ink_stalker`, and Arvan's courtyard arena.
- **Guardian:** **أرفان (Arvan)** — Canonical Wind Guardian. Teaches **Ink Barrier** interception against wind-scroll volleys and timed parries; unlocks `barrier_parry`.

### Realm 2: درازورا — Drazora (`drazora`)
- **Theme & Palette:** Split ink-cliff canyons suspended over misty river basins; ambient `water_loop`.
- **Landmarks & Layout:** Multi-chasm cliff steps with 4 anchor pairs, hermit pavilion side quest, `gale_archer` + `seal_guard`, and Valzar's split-cliff boss arena.
- **Guardian:** **ڤالزار (Valzar)** — Canonical Cliff Colossus. Teaches dynamic **Ink Bridge** crossings mid-combat to close distance after shockwaves; unlocks `extended_bridge` (extends max bridge span from `8.5m` to `11.0m`).

### Realm 3: نوكسيل — Noxil (`noxil`)
- **Theme & Palette:** Dense eclipsed bamboo hollow in cool twilight-indigo wash; ambient `wind_loop`.
- **Landmarks & Layout:** Instanced bamboo groves, an active **Shadow-Suppression Zone** (`has_shadow_suppression = true`), 3 ink-mirror shrines (side quest), `eclipse_wisp` + `ink_stalker`, and Nothir's eclipse arena.
- **Guardian:** **نوثير (Nothir)** — Canonical Eclipse Weaver. Pins the warrior's Shadow via a Shadow-Suppression Obelisk, forcing pure martial parries and heavy attacks to shatter the obelisk or stagger Nothir; unlocks `shadow_lunge`.

### Realm 4: سيلورا — Silora (`silora`)
- **Theme & Palette:** Stepped lotus-water terraces lashed by periodic squalls (`has_gale_cover = true`); ambient `rain_loop`.
- **Landmarks & Layout:** Water basins (`stylized_water.gdshader`), sculpted ruined cover pillars (`build_ruined_pillar_mesh`), periodic sweeping wind-gale hazards, 3 reed-stones (side quest), and Ilarion's terrace arena.
- **Guardian:** **إيلاريون (Ilarion)** — Canonical Reed-Storm Guardian. Teaches advancing cover-to-cover behind stone pillars and self-drawn Ink Barriers between razor-squall sweeps; unlocks `shadow_step`.

## 3. Part II — The Remaining Five Realms & Endgame

> **Canon vs. Proposal Notice (`DESIGN/canon.md`):** All five Part II **realm names** (`إجنار، بلوڤين، أنيڤورا، ميكاڤور، نيهيلور`), Anivora's ruined home village, and Nihilor's endgame (Ink Dragon defeat → Final Bridge Shadow sacrifice → Unmasked Teacher final boss) are **canonical**. The Guardian names and boss mechanics for Realms 5, 6, and 8 (`Kalith`, `Morvan`, `Arkos`) and the Realm 7 Guardian title (`Anivora Warden`) are explicitly marked **`[PROPOSAL]`** pending user review.

### Realm 5: إجنار — Ignar (`ignar`)
- **Theme & Palette:** Scorched caldera ridges with muted charcoal wash and sparse crimson ash fissures; ambient `wind_loop`.
- **Landmarks & Layout:** Caldera walkways, 3 kiln-seals (side quest), `seal_guard` + `ink_stalker`, caldera boss arena.
- **Guardian (`[PROPOSAL]`):** **كاليث (Kalith — Ash Forger `[PROPOSAL]`)**. Expanding ember-ring ground waves (jump/dodge) and armored stances broken by Heavy Cleave; unlocks `heavy_cleave`.

### Realm 6: بلوڤين — Blovin (`blovin`)
- **Theme & Palette:** High snow-paper mountain ridges with pale frost wash; ambient `wind_loop`.
- **Landmarks & Layout:** Ice-traction paths (`has_ice_slip = true` lowering warrior friction), periodic mountain tremors emitting `blovin_tremor` haptics/SFX, 3 wayfarer cairns (side quest), frost arena.
- **Guardian (`[PROPOSAL]`):** **مورڤان (Morvan — Frost Guardian `[PROPOSAL]`)**. Tremor stomps and frost-slide waves countered by anchored Ink Bridges; unlocks `frost_anchor`.

### Realm 7: أنيڤورا — Anivora (`anivora`)
- **Theme & Palette:** The warrior's ruined childhood village in somber ash-and-paper wash; ambient `rain_loop`.
- **Landmarks & Layout:** Ruined timber/stone village arches, 3 glowing village memory shrines (side quest), Masked Watcher silhouette landmark, and village courtyard arena beneath overhead **Ink Dragon** swoops.
- **Guardian (`[PROPOSAL]` Guardian / Canonical Dragon Presence):** **حارس الأطلال (Anivora Warden `[PROPOSAL]`)** paired with live `DragonRig` overhead ink hazards; unlocks `blade_shadow_union`.

### Realm 8: ميكاڤور — Mekavor (`mekavor`)
- **Theme & Palette:** Monumental clockwork seal terraces with rotating ink-etched gears (`build_clockwork_ring_mesh`); ambient `wind_loop`.
- **Landmarks & Layout:** Chasm bridge anchors combined with cover pillars, rotating seal rings, 3 celestial rings (side quest), foundry arena.
- **Guardian (`[PROPOSAL]`):** **أركوس (Arkos — Gear Architect `[PROPOSAL]`)**. Rotating seal-beam sweeps and chasm shifts demanding simultaneous Barrier and Bridge tactics; unlocks `dual_construct` (raises active construct cap from 1 to 2: one Bridge + one Barrier).

### Realm 9: نيهيلور — Nihilor (`nihilor`)
- **Theme & Palette:** Stark bright raw white paper void suspended with floating architectural shards from the previous 8 realms (`has_final_bridge = true`); ambient `wind_loop`.
- **Three-Stage Endgame Flow (Canonical):**
  1. **Stage 1 — التنين الحبري (The Ink Dragon):** 14-bone 3D `DragonRig` circles the void, sweeps away outer paper platforms (**Paper-Edge Erasure**), and swoops low for counter-strikes. Defeating the Dragon unravels the warrior's Shadow.
  2. **Stage 2 — الكوبري الأخير (The Final Bridge):** At the uncrossable abyss leading to the final white-page shrine, triggering the Final Bridge causes the Shadow to permanently sacrifice itself (`ShadowCompanion.sacrifice_for_final_bridge()`), solidifying an eternal black ink bridge and setting `SaveManager.state.shadow_lost = true`.
  3. **Stage 3 — المعلّم بلا قناع (The Unmasked Teacher):** Across the bridge, the Teacher removes the mask and challenges the Shadowless warrior in the game's strongest martial duel, culminating in `EventBus.game_victory_reached` and Credits.
