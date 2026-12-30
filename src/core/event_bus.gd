extends Node

## Central typed event bus for SHADOW INK autoload communication.
## Strictly offline, zero dependencies on other singletons.

@warning_ignore("unused_signal")
signal ink_stroke_started(screen_pos: Vector2)

@warning_ignore("unused_signal")
signal ink_construct_pending(kind: String, start_pos: Vector3, end_pos: Vector3)

@warning_ignore("unused_signal")
signal ink_construct_stabilized(kind: String, duration: float)

@warning_ignore("unused_signal")
signal ink_construct_expired(kind: String)

@warning_ignore("unused_signal")
signal player_vitals_changed(health: float, max_health: float, ink_energy: float, max_energy: float, stamina: float)

@warning_ignore("unused_signal")
signal combat_hit_landed(attacker: String, target_name: String, damage: float, is_heavy: bool, is_parry_counter: bool)

@warning_ignore("unused_signal")
signal parry_succeeded(world_pos: Vector3)

@warning_ignore("unused_signal")
signal shadow_state_changed(mode: String)

@warning_ignore("unused_signal")
signal boss_encounter_started(boss_id: String, display_name_ar: String, max_hp: float)

@warning_ignore("unused_signal")
signal boss_health_changed(boss_id: String, current_hp: float, max_hp: float, phase: int)

@warning_ignore("unused_signal")
signal boss_healed(boss_id: String, realm_id: String, unlocked_ability: String)

@warning_ignore("unused_signal")
signal realm_loaded(realm_id: String, display_name_ar: String, is_healed: bool)

@warning_ignore("unused_signal")
signal checkpoint_reached(realm_id: String, checkpoint_id: String, pos: Vector3)

@warning_ignore("unused_signal")
signal dialogue_requested(lines: Array, speaker_ar: String)

@warning_ignore("unused_signal")
signal status_toast(text_ar: String, duration: float)

@warning_ignore("unused_signal")
signal sfx_requested(cue_id: String, world_pos: Vector3)

@warning_ignore("unused_signal")
signal haptic_requested(pattern_id: String)

@warning_ignore("unused_signal")
signal settings_changed()

@warning_ignore("unused_signal")
signal side_quest_updated(quest_id: String, progress: int, target: int, completed: bool)

@warning_ignore("unused_signal")
signal game_victory_reached()
