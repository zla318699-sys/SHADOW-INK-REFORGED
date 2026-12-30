class_name EnemyArchetypes
extends RefCounted

## Factory for the 4 distinct 3D sculpted non-black-ink enemy archetypes:
## 1. "ink_stalker"  — fast melee flanker, dodges back on retreat
## 2. "gale_archer"  — ranged wind-ink shooter countered by Ink Barriers
## 3. "seal_guard"   — heavy frontal shield defender broken by Heavy Cleave or Parry
## 4. "eclipse_wisp" — hovering shadow-leech strafer with bright telegraphed lunges

const ARCHETYPE_IDS: Array[String] = [
	"ink_stalker",
	"gale_archer",
	"seal_guard",
	"eclipse_wisp",
]


static func get_archetype_ids() -> PackedStringArray:
	return PackedStringArray(ARCHETYPE_IDS)


static func get_archetype_config(archetype_id: String) -> Dictionary:
	match archetype_id:
		"ink_stalker":
			return {
				"archetype_id": "ink_stalker",
				"display_name_ar": "متعقّب الرماد",
				"max_hp": 55.0,
				"move_speed": 5.2,
				"attack_damage": 11.0,
				"attack_reach": 2.55,
				"detect_range": 14.5,
				"lose_interest_range": 22.0,
				"preferred_range": 2.35,
				"retreat_range": 0.0,
				"telegraph_duration": 0.45,
				"attack_duration": 0.26,
				"recover_duration": 0.65,
				"attack_cooldown": 0.95,
				"is_ranged": false,
				"is_hovering": false,
				"lunge_speed": 10.5,
				"has_frontal_shield": false,
				"can_dodge": true,
				"retreat_dodge": true,
				"flank_bias": 1.05,
				"poise_max": 28.0,
				"mesh_height": 1.75,
				"shoulder_width": 0.56,
				"horned": true,
				"has_shield": false,
				"has_staff": true,
				"wash_color": Color("#2f383d"),
				"accent_color": Color("#4d5c62"),
			}

		"gale_archer":
			return {
				"archetype_id": "gale_archer",
				"display_name_ar": "رامي الريح",
				"max_hp": 48.0,
				"move_speed": 3.8,
				"attack_damage": 10.0,
				"attack_reach": 11.0,
				"detect_range": 17.5,
				"lose_interest_range": 25.0,
				"preferred_range": 8.5,
				"retreat_range": 4.2,
				"telegraph_duration": 0.62,
				"attack_duration": 0.24,
				"recover_duration": 0.85,
				"attack_cooldown": 1.45,
				"is_ranged": true,
				"is_hovering": false,
				"projectile_speed": 15.0,
				"has_frontal_shield": false,
				"can_dodge": false,
				"retreat_dodge": false,
				"flank_bias": 0.55,
				"poise_max": 24.0,
				"mesh_height": 1.85,
				"shoulder_width": 0.58,
				"horned": false,
				"has_shield": false,
				"has_staff": true,
				"wash_color": Color("#3a4a4c"),
				"accent_color": Color("#6e807d"),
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
				"wash_color": Color("#36353a"),
				"accent_color": Color("#6b584d"),
			}

		"eclipse_wisp":
			return {
				"archetype_id": "eclipse_wisp",
				"display_name_ar": "طيف الكسوف",
				"max_hp": 44.0,
				"move_speed": 4.6,
				"attack_damage": 12.0,
				"attack_reach": 3.1,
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
				"lunge_speed": 12.2,
				"has_frontal_shield": false,
				"can_dodge": true,
				"retreat_dodge": false,
				"flank_bias": 1.15,
				"poise_max": 22.0,
				"mesh_height": 1.55,
				"shoulder_width": 0.52,
				"horned": false,
				"has_shield": false,
				"has_staff": false,
				"wash_color": Color("#3b394d"),
				"accent_color": Color("#7c6f8e"),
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
