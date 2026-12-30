# GAME_DESIGN_BIBLE.md — SHADOW INK (`ظلّ الحبر`)

## 1. High Concept & Vision
**SHADOW INK (`ظلّ الحبر`)** is a single-player, offline, full-3D stylized animated **Ink Wash (Sumi-e)** action-adventure built in Godot 4.8 for mobile-first touch play (Android primary) and Windows PC development/play. You play a lone warrior whose autonomous shadow—secretly a living fragment of the Ink Dragon—saves you from your village's destruction and binds itself to your blade. Every brush-slash or finger-drawn ink stroke leaves wet ink that your Shadow briefly anchors into solid **Ink Bridges** across chasms or **Ink Barriers** that intercept enemy projectiles and charges.

## 2. Provenance of Design Principles (Anti-Fabrication Disclosure)
> **Audit Disclosure:** No separate `Game Design Research Bible` (55-game or 15-game research file) existed anywhere on `D:\` (`NOT_FOUND`). Rather than inventing citations or pretending such a document exists, all gameplay and UX principles below were derived cleanly from the five named creative inspirations with **zero IP copying, zero lifted assets, and zero copied character/world designs**:

| Inspiration | Distilled Design Principle Applied (Original Execution) |
| --- | --- |
| **Shadow Fight 2 / 3** | High-contrast silhouette readability against pale atmospheric backdrops; crisp telegraphed strikes, spacing, and mobile-ergonomic combat cadence. |
| **Black Myth: Wukong** | Distinct multi-phase mythic Guardians whose fights teach and test mechanical mastery; deliberate weight, dodge timing, and armor-breaking heavy attacks. |
| **Ghost of Tsushima** | Minimalist diegetic visual clarity, windswept natural environments, zero cluttered HUD dashboards, disciplined blade parries and counter-windows, reverence for healing the land. |
| **Ghost of Yotei** | Stark painterly wilderness framing, lone-wanderer revenge arc maturing into purpose, atmospheric environmental storytelling across contrasting regions. |

## 3. Core Pillars
1. **Ink Is Both Weapon and World-Craft:** Finger-drawn touch strokes (and slash quick-cast fallback) project directly into 3D space to create temporary **Ink Bridges** (snapped to chasm anchor pairs) and **Ink Barriers** (defensive cover against wind volleys, projectiles, and charges).
2. **Autonomous Shadow Bond & Eventual Loss:** The Shadow is an active 3D partner—anchored visually and mechanically to ink stabilization and Shadow Lunge—whose suppression in Noxil foreshadows its permanent, heartbreaking sacrifice as the Final Bridge in Nihilor.
3. **Healing Over Destruction:** Defeating each Realm Guardian does not kill or loot them; it purges their ink-wound, restores their peaceful stance, calms the realm's palette, and grants a new traversal or martial technique.
4. **Silence & Nature Audio:** No musical score. Wind, flowing water, rain, footsteps, steel parry clangs, brush strokes, and frost tremors carry the emotional tone.
5. **Arabic-First Minimalist Calligraphy UI:** Primary Arabic RTL typography (`NotoSansArabic.ttf`) paired with rice-paper scroll geometry and negative space, with full English fallback.

## 4. Core Gameplay Loop
1. **Explore** a single connected 3D Ink-Wash realm (`WorldStreamer` streams one realm at a time).
2. **Traverse** chasms and environmental hazards by drawing/casting Ink Bridges between anchors and erecting Ink Barriers against gusts or ranged enemies.
3. **Fight** sculpted realm enemies (Flanker, Archer, Shielded Guard, Floating Wisp) using 3-hit light combos, armor-breaking heavy cleaves, directional dodges (0.28s i-frames), and timed parries (0.22s window opening 1.5x counter damage).
4. **Discover** atmospheric side quests (3 realm landmarks/shrines each) and village memory beats.
5. **Heal the Guardian** in a 2-phase telegraphed boss duel tailored to a core lesson, restoring the realm and unlocking both a new ability and the next sequential realm.
6. **Return Freely** via the World Map scroll to any previously unlocked or healed realm to explore its calm state and complete side quests.

## 5. Fixed Narrative & Canonical Arc (`DESIGN/canon.md`)
- **No Player-Created Legend:** The story is fixed and authored.
- **Inciting Event:** The warrior's village in **Anivora (`أنيڤورا`)** was destroyed. The warrior survived only because a stray fragment of the **Ink Dragon** clung to them as an autonomous **Shadow**.
- **Emotional Shift:** Driven first by revenge, the warrior traverses wounded realms guided by the **Teacher** and observed quietly by a **Masked Watcher**. Healing each Guardian shifts revenge into recovering what was lost.
- **Part I — Four Realms (`تيراڤين` → `درازورا` → `نوكسيل` → `سيلورا`):** Introduces Barrier defense (Arvan), Bridge traversal (Valzar), fighting without the Shadow during suppression (Nothir), and cover-to-cover gale advancement (Ilarion). Four village memories surface along the way.
- **Part II — Five Realms (`إجنار` → `بلوڤين` → `أنيڤورا` → `ميكاڤور` → `نيهيلور`):** Escalates into ash calderas, trembling frost ridges, the ruined home village of Anivora (where the Ink Dragon manifests overhead and the Masked Watcher is sighted), clockwork seal terraces, and finally **Nihilor (`نيهيلور`)**—a white paper void built from floating shards of the prior eight realms.
- **Nihilor Climax (3-Stage Sequence):**
  1. **Ink Dragon Duel:** The 3D serpentine Ink Dragon circles the paper void, erases outer paper edges (forcing live Ink Bridge crossings), and swoops to strike. Defeating the Dragon breaks its fragment's hold—the warrior's Shadow begins to fade.
  2. **The Final Bridge:** Facing an uncrossable void before the final shrine, the dying Shadow permanently sacrifices itself (`shadow_lost = true`) to form an unbreakable solid black Ink Bridge.
  3. **The Unmasked Teacher:** Across the bridge, the Teacher sheds the Masked Watcher's disguise, revealing they orchestrated the warrior's awakening and trials. Stripped of the Shadow, the warrior faces the **Unmasked Teacher**—the strongest final boss—relying purely on mastered martial skill, parries, and hard-won discipline.

## 6. Progression & Unlocked Abilities
| Order | Realm (AR / EN) | Guardian | Canon / Proposal Status | Core Lesson | Ability Unlocked |
| --- | --- | --- | --- | --- | --- |
| 1 | تيراڤين / Teravin | أرفان (Arvan) | Canonical | Ink Barrier vs projectiles & parry | `barrier_parry` |
| 2 | درازورا / Drazora | ڤالزار (Valzar) | Canonical | Ink Bridge across chasm combat | `extended_bridge` |
| 3 | نوكسيل / Noxil | نوثير (Nothir) | Canonical | Fighting with Shadow suppressed | `shadow_lunge` |
| 4 | سيلورا / Silora | إيلاريون (Ilarion) | Canonical | Advancing cover-to-cover in gales | `shadow_step` |
| 5 | إجنار / Ignar | كاليث (Kalith) | `[PROPOSAL]` | Jump/dodge ash waves & heavy guard break | `heavy_cleave` |
| 6 | بلوڤين / Blovin | مورڤان (Morvan) | `[PROPOSAL]` | Ice traction, tremor haptics & anchored bridges | `frost_anchor` |
| 7 | أنيڤورا / Anivora | حارس الأطلال (Anivora Warden + Dragon) | Canonical setting / Guardian `[PROPOSAL]` title | Ruined village duel under Dragon swoops | `blade_shadow_union` |
| 8 | ميكاڤور / Mekavor | أركوس (Arkos) | `[PROPOSAL]` | Dual Barrier + Bridge vs rotating seal beams | `dual_construct` |
| 9 | نيهيلور / Nihilor | التنين الحبري → المعلّم بلا قناع | Canonical | Dragon erasure → Final Bridge Shadow sacrifice → Strongest Teacher duel | Game Victory & Credits |

## 7. Save, Accessibility & UX Standards
- **Save From Day One:** Atomic JSON save (`user://shadow_ink_save_v2.json`, version `2`) with SHA-256 integrity hash and automatic `.bak` corruption recovery.
- **Accessibility & Comfort:** Left-handed mirrored touch layout, adjustable button scale (`0.8`–`1.35`), camera sensitivity slider, reduced screen-shake toggle, haptics toggle, SFX volume control, Arabic/English toggle, and Low/Medium/High quality presets with 30/60 FPS cap.
- **Zero Monetization / Offline Only:** No ads, no microtransactions, no telemetry, no internet permissions.
