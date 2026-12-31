class_name EnemyArchetypes
extends RefCounted

## Factory for all 6 canonical REFORGED non-black-ink enemy families + 4 legacy IDs.
## STRICT: ZERO #0D0D0F Carbon Black on any enemy (minimum wash floor >= #2F343A).

const ARCHETYPE_IDS: Array[String] = [
	"broken_guardian",
	"ink_hunter",
	"hollow_warrior",
	"corrupted_spirit",
	"wind_sentinel",
	"ancient_beast",
	"ink_stalker",
	"gale_archer",
	"seal_guard",
	"eclipse_wisp",
]


static func get_archetype_ids() -> PackedStringArray:
	return PackedStringArray(ARCHETYPE_IDS)


static func get_archetype_config(archetype_id: String) -> Dictionary:
	match archetype_id:
		"hollow_warrior":
			return {
				"archetype_id": "hollow_warrior",
				"display_name_ar": "المحارب الأجوف",
				"max_hp": 58.0,
				"move_speed": 4.2,
				"attack_damage": 11.0,
				"attack_reach": 2.55,
				"detect_range": 14.5,
				"lose_interest_range": 22.0,
				"preferred_range": 2.35,
				"retreat_range": 0.0,
				"telegraph_duration": 0.52,
				"attack_duration": 0.28,
				"recover_duration": 0.72,
				"attack_cooldown": 1.05,
				"is_ranged": false,
				"is_hovering": false,
				"lunge_speed": 8.4,
				"has_frontal_shield": false,
				"can_dodge": false,
				"retreat_dodge": false,
				"flank_bias": 0.65,
				"poise_max": 30.0,
				"mesh_height": 1.85,
				"shoulder_width": 0.62,
				"horned": false,
				"has_shield": false,
				"has_staff": false,
				"wash_color": Color("#3a3f45"),
				"accent_color": Color("#62696c"),
			}

		"broken_guardian":
			return {
				"archetype_id": "broken_guardian",
				"display_name_ar": "الحارس المكسور",
				"max_hp": 102.0,
				"move_speed": 3.0,
				"attack_damage": 17.0,
				"attack_reach": 2.95,
				"detect_range": 14.0,
				"lose_interest_range": 22.0,
				"preferred_range": 2.6,
				"retreat_range": 0.0,
				"telegraph_duration": 0.70,
				"attack_duration": 0.34,
				"recover_duration": 0.96,
				"attack_cooldown": 1.38,
				"is_ranged": false,
				"is_hovering": false,
				"lunge_speed": 6.6,
				"has_frontal_shield": true,
				"can_dodge": false,
				"retreat_dodge": false,
				"flank_bias": 0.25,
				"poise_max": 48.0,
				"mesh_height": 2.18,
				"shoulder_width": 0.88,
				"horned": true,
				"has_shield": true,
				"has_staff": true,
				"wash_color": Color("#3a3f45"),
				"accent_color": Color("#70665c"),
			}

		"ink_hunter", "ink_stalker":
			return {
				"archetype_id": archetype_id,
				"display_name_ar": "صيّاد الرماد" if archetype_id == "ink_hunter" else "متعقّب الرماد",
				"max_hp": 55.0,
				"move_speed": 5.3,
				"attack_damage": 11.0,
				"attack_reach": 2.6,
				"detect_range": 15.0,
				"lose_interest_range": 22.0,
				"preferred_range": 2.35,
				"retreat_range": 0.0,
				"telegraph_duration": 0.45,
				"attack_duration": 0.26,
				"recover_duration": 0.65,
				"attack_cooldown": 0.95,
				"is_ranged": false,
				"is_hovering": false,
				"lunge_speed": 10.6,
				"has_frontal_shield": false,
				"can_dodge": true,
				"retreat_dodge": true,
				"flank_bias": 1.05,
				"poise_max": 28.0,
				"mesh_height": 1.76,
				"shoulder_width": 0.56,
				"horned": true,
				"has_shield": false,
				"has_staff": true,
				"wash_color": Color("#3b4348"),
				"accent_color": Color("#5b6d70"),
			}

		"wind_sentinel", "gale_archer":
			return {
				"archetype_id": archetype_id,
				"display_name_ar": "خفير الريح" if archetype_id == "wind_sentinel" else "رامي الريح",
				"max_hp": 52.0,
				"move_speed": 3.9,
				"attack_damage": 10.5,
				"attack_reach": 11.5,
				"detect_range": 17.5,
				"lose_interest_range": 25.0,
				"preferred_range": 8.2,
				"retreat_range": 4.2,
				"telegraph_duration": 0.60,
				"attack_duration": 0.24,
				"recover_duration": 0.84,
				"attack_cooldown": 1.42,
				"is_ranged": true,
				"is_hovering": false,
				"projectile_speed": 15.2,
				"has_frontal_shield": archetype_id == "wind_sentinel",
				"can_dodge": false,
				"retreat_dodge": false,
				"flank_bias": 0.58,
				"poise_max": 26.0,
				"mesh_height": 1.92,
				"shoulder_width": 0.60,
				"horned": false,
				"has_shield": archetype_id == "wind_sentinel",
				"has_staff": true,
				"wash_color": Color("#3e4f4f"),
				"accent_color": Color("#5e7a6b"),
			}

		"seal_guard":
			return {
				"archetype_id": "seal_guard",
				"display_name_ar": "حارس الختم",
				"max_hp": 92.0,
				"move_speed": 3.0,
				"attack_damage": 16.0,
				"attack_reach": 2.9,
				"detect_range": 13.5,
				"lose_interest_range": 21.0,
				"preferred_range": 2.55,
				"retreat_range": 0.0,
				"telegraph_duration": 0.68,
				"attack_duration": 0.32,
				"recover_duration": 0.95,
				"attack_cooldown": 1.35,
				"is_ranged": false,
				"is_hovering": false,
				"lunge_speed": 6.8,
				"has_frontal_shield": true,
				"can_dodge": false,
				"retreat_dodge": false,
				"flank_bias": 0.28,
				"poise_max": 45.0,
				"mesh_height": 2.1,
				"shoulder_width": 0.84,
				"horned": true,
				"has_shield": true,
				"has_staff": true,
				"wash_color": Color("#3e3c42"),
				"accent_color": Color("#705f54"),
			}

		"corrupted_spirit", "eclipse_wisp":
			return {
				"archetype_id": archetype_id,
				"display_name_ar": "طيف مشوّه" if archetype_id == "corrupted_spirit" else "طيف الكسوف",
				"max_hp": 46.0,
				"move_speed": 4.7,
				"attack_damage": 12.0,
				"attack_reach": 3.2,
				"detect_range": 15.5,
				"lose_interest_range": 23.0,
				"preferred_range": 4.6,
				"retreat_range": 0.0,
				"telegraph_duration": 0.55,
				"attack_duration": 0.34,
				"recover_duration": 0.78,
				"attack_cooldown": 1.15,
				"is_ranged": false,
				"is_hovering": true,
				"hover_height": 1.25,
				"lunge_speed": 12.0,
				"has_frontal_shield": false,
				"can_dodge": true,
				"retreat_dodge": false,
				"flank_bias": 1.15,
				"poise_max": 22.0,
				"mesh_height": 1.62,
				"shoulder_width": 0.50,
				"horned": false,
				"has_shield": false,
				"has_staff": false,
				"wash_color": Color("#414054"),
				"accent_color": Color("#7a728e"),
			}

		"ancient_beast":
			return {
				"archetype_id": "ancient_beast",
				"display_name_ar": "وحش الرماد القديم",
				"max_hp": 115.0,
				"move_speed": 4.4,
				"attack_damage": 18.0,
				"attack_reach": 3.35,
				"detect_range": 15.5,
				"lose_interest_range": 24.0,
				"preferred_range": 3.1,
				"retreat_range": 0.0,
				"telegraph_duration": 0.74,
				"attack_duration": 0.36,
				"recover_duration": 0.98,
				"attack_cooldown": 1.4,
				"is_ranged": false,
				"is_hovering": false,
				"lunge_speed": 11.2,
				"has_frontal_shield": false,
				"can_dodge": false,
				"retreat_dodge": false,
				"flank_bias": 0.45,
				"poise_max": 52.0,
				"mesh_height": 1.95,
				"shoulder_width": 0.98,
				"horned": true,
				"has_shield": false,
				"has_staff": false,
				"wash_color": Color("#44423f"),
				"accent_color": Color("#6d6255"),
			}

		_:
			return get_archetype_config("ink_stalker")


static func spawn_enemy(archetype_id: String, parent: Node3D, pos: Vector3, player_ref: Node3D) -> EnemyBase:
	var cfg: Dictionary = get_archetype_config(archetype_id)
	var enemy: EnemyBase = EnemyBase.new()
	var resolved_id: String = str(cfg.get("archetype_id", "ink_stalker"))
	enemy.name = "Enemy_%s" % resolved_id
	if parent != null:
		parent.add_child(enemy)
	enemy.setup(player_ref, pos, cfg)
	return enemy
