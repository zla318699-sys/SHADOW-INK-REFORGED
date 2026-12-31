class_name BossBase
extends CharacterBody3D

## Reusable multi-phase 3D Ink-Wash Boss & Realm Guardian framework.
## Supports unique non-black-ink sculpted silhouettes with crimson wound accents
## that transition to serene healed silver/jade wash upon Guardian restoration,
## cinematic intro focus, Phase 1 -> Phase 2 shift at 50% HP, telegraphed pattern
## rotation, explicit recovery windows, stagger bar, Layer 4 InkConstruct barrier
## & Layer 1 stone cover checks, and clean retry/reset on player respawn.

signal boss_healed_signal(boss_id: String, realm_id: String, unlocked_ability: String)
signal arena_hazard_spawned(hazard_info: Dictionary)

const LAYER_TERRAIN: int = 1
const LAYER_PLAYER: int = 2
const LAYER_INK_CONSTRUCT: int = 4
const LAYER_ENEMIES: int = 8
const LAYER_PROJECTILES: int = 32

const GRAVITY: float = 22.0
const STAGGER_DURATION: float = 2.1
const STAGGER_COUNTER_MULT: float = 1.5

enum BossState {
	DORMANT,
	INTRO,
	NEUTRAL,
	TELEGRAPH,
	EXECUTE,
	RECOVER,
	PHASE_SHIFT,
	STAGGERED,
	HEALING,
	HEALED,
}

## Identity & canonical metadata (configured by subclasses)
var boss_id: String = "guardian"
var display_name_ar: String = "الحارس"
var display_name_en: String = "Guardian"
var realm_id: String = "teravin"
var unlocked_ability: String = ""
var is_endgame_boss: bool = false

## Core combat tuning
var max_hp: float = 280.0
var current_hp: float = 280.0
var phase: int = 1
var move_speed: float = 4.4
var preferred_range: float = 5.0
var trigger_radius: float = 16.5
var stagger_max: float = 95.0
var stagger_value: float = 0.0
var uses_gravity: bool = true
var uses_default_fighter_visual: bool = true
var supports_three_phases: bool = false

## Visual palette (non-black-ink wash + crimson wounds -> serene healed silver/jade)
var corrupt_wash_color: Color = Color("#3a444a")
var corrupt_accent_color: Color = Color("#5d686d")
var healed_wash_color: Color = Color("#7e9b94")
var healed_accent_color: Color = Color("#c8d6cd")
var mesh_height: float = 2.45
var mesh_shoulder_width: float = 0.82
var mesh_horned: bool = true
var mesh_has_shield: bool = false
var mesh_has_staff: bool = true

## References & arena anchors
var player_ref: Node3D = null
var ink_caster_ref: Node3D = null
var arena_center: Vector3 = Vector3.ZERO
var home_pos: Vector3 = Vector3.ZERO

## Runtime state machine
var state: BossState = BossState.DORMANT
var _healed: bool = false
var _encounter_active: bool = false
var _phase2_triggered: bool = false
var _state_timer: float = 0.0
var _pattern_duration: float = 0.8
var _pattern_elapsed: float = 0.0
var _pattern_index: int = 0
var _active_pattern: Dictionary = {}
var _locked_dir: Vector3 = Vector3.FORWARD
var _anim_time: float = 0.0
var _heal_progress: float = 0.0
var _hit_flash_timer: float = 0.0
var _knockback_vel: Vector3 = Vector3.ZERO
var _parry_observed_during_hit: bool = false
var _event_bus_connected: bool = false
var _orbit_sign: float = 1.0
var intercepted_projectile_count: int = 0

## Visual hierarchy
var _visual_root: Node3D = null
var _body_mesh: MeshInstance3D = null
var _body_mat: ShaderMaterial = null
var _wound_nodes: Array[MeshInstance3D] = []
var _wound_mat: StandardMaterial3D = null
var _heal_halo: MeshInstance3D = null
var _heal_halo_mat: StandardMaterial3D = null
var _telegraph_ring: MeshInstance3D = null
var _telegraph_mat: StandardMaterial3D = null
var _stagger_ring: MeshInstance3D = null
var _collider: CollisionShape3D = null

## Managed arena hazards (cleaned automatically on reset/heal/exit)
var _active_projectiles: Array[Dictionary] = []
var _active_rings: Array[Dictionary] = []
var _active_telegraphs: Array[Dictionary] = []


func _ready() -> void:
	collision_layer = LAYER_ENEMIES
	collision_mask = LAYER_TERRAIN | LAYER_PLAYER | LAYER_INK_CONSTRUCT
	if not is_in_group("bosses"):
		add_to_group("bosses")
	if not is_in_group("enemies"):
		add_to_group("enemies")
	_ensure_collider()
	_connect_event_bus()


func _exit_tree() -> void:
	_cleanup_hazards()
	_on_cleanup_custom()
	_disconnect_event_bus()


func setup_boss(p_player_ref: Node3D, p_arena_center: Vector3, p_realm_id: String, p_ink_caster_ref: Node3D = null) -> void:
	player_ref = p_player_ref
	arena_center = p_arena_center
	if p_realm_id != "":
		realm_id = p_realm_id
	ink_caster_ref = p_ink_caster_ref
	home_pos = p_arena_center + Vector3(0.0, 0.0, -4.5)

	_configure_boss_profile()
	current_hp = max_hp
	phase = 1
	stagger_value = 0.0
	_healed = false
	_encounter_active = false
	_phase2_triggered = false
	_pattern_index = 0
	_heal_progress = 0.0

	collision_layer = LAYER_ENEMIES
	collision_mask = LAYER_TERRAIN | LAYER_PLAYER | LAYER_INK_CONSTRUCT
	if not is_in_group("bosses"):
		add_to_group("bosses")
	if not is_in_group("enemies"):
		add_to_group("enemies")

	_ensure_collider()
	_build_boss_visuals()
	_connect_event_bus()

	if is_inside_tree():
		global_position = home_pos
	else:
		position = home_pos
	rotation.y = PI

	_enter_state(BossState.DORMANT)


func activate_encounter() -> void:
	if _healed or _encounter_active:
		return
	_encounter_active = true
	_enter_state(BossState.INTRO)
	_emit_bus(&"boss_encounter_started", [boss_id, display_name_ar, max_hp])
	_emit_bus(&"boss_health_changed", [boss_id, current_hp, max_hp, phase])
	_emit_bus(&"haptic_requested", ["boss_intro"])
	_emit_bus(&"status_toast", [display_name_ar, 2.6])
	arena_hazard_spawned.emit({
		"type": "boss_intro_focus",
		"boss_id": boss_id,
		"display_name_ar": display_name_ar,
		"focus_pos": get_camera_focus_point(),
		"duration": 1.3,
	})


func take_damage(amount: float, is_heavy: bool = false, knockback: Vector3 = Vector3.ZERO) -> bool:
	if _healed or state == BossState.HEALING or state == BossState.HEALED:
		return false

	# If struck before trigger walk-in (or in unit tests), start encounter smoothly
	if state == BossState.DORMANT:
		_encounter_active = true
		_enter_state(BossState.NEUTRAL)
		_emit_bus(&"boss_encounter_started", [boss_id, display_name_ar, max_hp])

	var modified_amount: float = _modify_incoming_damage(maxf(0.0, amount), is_heavy)
	var is_parry_counter: bool = false
	if state == BossState.STAGGERED:
		modified_amount *= STAGGER_COUNTER_MULT
		is_parry_counter = true

	current_hp = maxf(0.0, current_hp - modified_amount)
	_hit_flash_timer = 0.16
	_knockback_vel = Vector3(knockback.x, 0.0, knockback.z) * 0.45

	_emit_bus(&"combat_hit_landed", ["player", boss_id, modified_amount, is_heavy, is_parry_counter])
	_emit_bus(&"sfx_requested", ["sword_heavy" if is_heavy else "sword_light", _self_pos()])
	_emit_bus(&"boss_health_changed", [boss_id, current_hp, max_hp, phase])

	if current_hp <= 0.0:
		_on_zero_hp()
		return true

	# Phase transitions (supports 3-phase bosses like Arvan; defaults to 2-phase at 50% HP)
	if supports_three_phases:
		if phase < 2 and current_hp <= max_hp * 0.65:
			_phase2_triggered = true
			phase = 2
			_enter_state(BossState.PHASE_SHIFT)
			_emit_bus(&"boss_health_changed", [boss_id, current_hp, max_hp, phase])
			_emit_bus(&"haptic_requested", ["heavy_impact"])
			_emit_bus(&"sfx_requested", ["dragon_rumble", _self_pos()])
			_on_phase_two_entered()
			return true
		elif phase < 3 and current_hp <= max_hp * 0.30:
			phase = 3
			_enter_state(BossState.PHASE_SHIFT)
			_emit_bus(&"boss_health_changed", [boss_id, current_hp, max_hp, phase])
			_emit_bus(&"haptic_requested", ["heavy_impact"])
			_emit_bus(&"sfx_requested", ["dragon_rumble", _self_pos()])
			_on_phase_three_entered()
			return true
	elif not _phase2_triggered and current_hp <= max_hp * 0.5:
		_phase2_triggered = true
		phase = 2
		_enter_state(BossState.PHASE_SHIFT)
		_emit_bus(&"boss_health_changed", [boss_id, current_hp, max_hp, phase])
		_emit_bus(&"haptic_requested", ["heavy_impact"])
		_emit_bus(&"sfx_requested", ["dragon_rumble", _self_pos()])
		_on_phase_two_entered()
		return true

	# Stagger buildup
	if state != BossState.STAGGERED and state != BossState.PHASE_SHIFT:
		var stagger_gain: float = modified_amount * (1.75 if is_heavy else 0.7)
		stagger_value += stagger_gain
		if stagger_value >= stagger_max:
			stagger_value = 0.0
			_enter_state(BossState.STAGGERED)
			_emit_bus(&"haptic_requested", ["heavy_impact"])
			_emit_bus(&"sfx_requested", ["parry_clang", _self_pos()])

	return true


func on_parried() -> void:
	if _healed or state == BossState.HEALING or state == BossState.HEALED:
		return
	stagger_value = 0.0
	_knockback_vel = -_locked_dir * 3.2
	_enter_state(BossState.STAGGERED)
	_emit_bus(&"sfx_requested", ["parry_clang", _self_pos()])
	_emit_bus(&"haptic_requested", ["parry"])
	_on_parried_custom()


func reset_encounter() -> void:
	if _healed:
		return
	_cleanup_hazards()
	_on_reset_custom()
	current_hp = max_hp
	phase = 1
	stagger_value = 0.0
	_encounter_active = false
	_phase2_triggered = false
	_pattern_index = 0
	_active_pattern = {}
	_knockback_vel = Vector3.ZERO
	velocity = Vector3.ZERO

	collision_layer = LAYER_ENEMIES
	collision_mask = LAYER_TERRAIN | LAYER_PLAYER | LAYER_INK_CONSTRUCT
	if not is_in_group("enemies"):
		add_to_group("enemies")

	_apply_corrupt_visuals()
	if is_inside_tree():
		global_position = home_pos
	else:
		position = home_pos
	rotation.y = PI

	_enter_state(BossState.DORMANT)
	_emit_bus(&"boss_health_changed", [boss_id, current_hp, max_hp, phase])


func set_already_healed() -> void:
	_cleanup_hazards()
	_on_healed_custom()
	_healed = true
	_encounter_active = false
	current_hp = max_hp
	_heal_progress = 1.0
	collision_layer = 0
	collision_mask = LAYER_TERRAIN
	if is_in_group("enemies"):
		remove_from_group("enemies")
	_apply_healed_visuals(1.0)
	_enter_state(BossState.HEALED)


func is_healed() -> bool:
	return _healed


func is_alive() -> bool:
	return not _healed


func is_encounter_active() -> bool:
	return _encounter_active and not _healed


func get_phase() -> int:
	return phase


func get_hp() -> float:
	return current_hp


func get_max_hp() -> float:
	return max_hp


func get_boss_id() -> String:
	return boss_id


func get_display_name_ar() -> String:
	return display_name_ar


func get_unlocked_ability() -> String:
	return unlocked_ability


func get_stagger_ratio() -> float:
	if stagger_max <= 0.0:
		return 0.0
	return clampf(stagger_value / stagger_max, 0.0, 1.0)


func get_state_name() -> String:
	var keys: Array = BossState.keys()
	var idx: int = int(state)
	if idx >= 0 and idx < keys.size():
		return str(keys[idx])
	return "DORMANT"


func get_camera_focus_point() -> Vector3:
	return _self_pos() + Vector3(0.0, mesh_height * 0.65, 0.0)


func heal_guardian() -> void:
	if _healed:
		return
	_healed = true
	_encounter_active = false
	_heal_progress = 0.0
	_cleanup_hazards()
	_on_healed_custom()

	collision_layer = 0
	collision_mask = LAYER_TERRAIN
	velocity = Vector3.ZERO
	if is_in_group("enemies"):
		remove_from_group("enemies")

	_enter_state(BossState.HEALING)
	_emit_bus(&"sfx_requested", ["heal_chime", _self_pos()])
	_emit_bus(&"boss_healed", [boss_id, realm_id, unlocked_ability])
	_emit_bus(&"status_toast", ["تمّ شفاء %s" % display_name_ar, 3.2])
	boss_healed_signal.emit(boss_id, realm_id, unlocked_ability)


func _physics_process(delta: float) -> void:
	var dt: float = clampf(delta, 0.001, 0.05)
	_anim_time += dt
	_update_hazards(dt)
	_on_boss_physics_tick(dt)

	if state == BossState.HEALED:
		_update_boss_visual_animation(dt)
		return

	if state == BossState.HEALING:
		_heal_progress = minf(1.0, _heal_progress + dt * 0.65)
		_apply_healed_visuals(_heal_progress)
		if _heal_progress >= 1.0:
			_enter_state(BossState.HEALED)
		_update_boss_visual_animation(dt)
		return

	_state_timer = maxf(0.0, _state_timer - dt)

	var has_player: bool = player_ref != null and is_instance_valid(player_ref)
	var dist_to_player: float = 999.0
	var dir_to_player: Vector3 = Vector3.FORWARD
	if has_player:
		var diff: Vector3 = _node_pos(player_ref) - _self_pos()
		diff.y = 0.0
		dist_to_player = diff.length()
		if dist_to_player > 0.001:
			dir_to_player = diff / dist_to_player

	match state:
		BossState.DORMANT:
			velocity.x = move_toward(velocity.x, 0.0, 12.0 * dt)
			velocity.z = move_toward(velocity.z, 0.0, 12.0 * dt)
			if has_player and dist_to_player <= trigger_radius:
				activate_encounter()

		BossState.INTRO:
			velocity.x = move_toward(velocity.x, 0.0, 14.0 * dt)
			velocity.z = move_toward(velocity.z, 0.0, 14.0 * dt)
			if has_player:
				_face_direction(dir_to_player, dt * 8.0)
			if _state_timer <= 0.0:
				_enter_state(BossState.NEUTRAL)

		BossState.NEUTRAL:
			if has_player:
				_face_direction(dir_to_player, dt * 7.5)
				_tick_neutral_movement(dir_to_player, dist_to_player, dt)
			if _state_timer <= 0.0:
				_active_pattern = _select_next_pattern()
				_pattern_index += 1
				_enter_state(BossState.TELEGRAPH)

		BossState.TELEGRAPH:
			velocity.x = move_toward(velocity.x, 0.0, 16.0 * dt)
			velocity.z = move_toward(velocity.z, 0.0, 16.0 * dt)
			var tele_total: float = float(_active_pattern.get("telegraph", 0.7))
			if has_player and _state_timer > tele_total * 0.4:
				_locked_dir = dir_to_player
			_face_direction(_locked_dir, dt * 11.0)
			if _state_timer <= 0.0:
				_enter_state(BossState.EXECUTE)

		BossState.EXECUTE:
			_pattern_elapsed += dt
			var progress: float = clampf(_pattern_elapsed / maxf(0.05, _pattern_duration), 0.0, 1.0)
			var p_name: String = str(_active_pattern.get("name", "strike"))
			_on_pattern_tick(p_name, progress, dt)
			if _state_timer <= 0.0:
				_on_pattern_end(p_name)
				_enter_state(BossState.RECOVER)

		BossState.RECOVER:
			velocity.x = move_toward(velocity.x, 0.0, 14.0 * dt)
			velocity.z = move_toward(velocity.z, 0.0, 14.0 * dt)
			if _state_timer <= 0.0:
				_orbit_sign *= -1.0
				_enter_state(BossState.NEUTRAL)

		BossState.PHASE_SHIFT:
			velocity.x = move_toward(velocity.x, 0.0, 16.0 * dt)
			velocity.z = move_toward(velocity.z, 0.0, 16.0 * dt)
			if has_player:
				_face_direction(dir_to_player, dt * 10.0)
			if _state_timer <= 0.0:
				_enter_state(BossState.NEUTRAL)

		BossState.STAGGERED:
			velocity.x = move_toward(velocity.x, 0.0, 12.0 * dt)
			velocity.z = move_toward(velocity.z, 0.0, 12.0 * dt)
			if _state_timer <= 0.0:
				_enter_state(BossState.NEUTRAL)

	if _knockback_vel.length_squared() > 0.01:
		velocity.x += _knockback_vel.x
		velocity.z += _knockback_vel.z
		_knockback_vel = _knockback_vel.move_toward(Vector3.ZERO, 22.0 * dt)

	if uses_gravity:
		if not is_on_floor():
			velocity.y -= GRAVITY * dt
		elif velocity.y < 0.0:
			velocity.y = -0.5

	if is_inside_tree():
		move_and_slide()
	_update_boss_visual_animation(dt)


func _enter_state(new_state: BossState) -> void:
	state = new_state
	match new_state:
		BossState.DORMANT:
			_state_timer = 0.0
		BossState.INTRO:
			_state_timer = 1.3
		BossState.NEUTRAL:
			_state_timer = 0.85 if phase == 1 else 0.62
		BossState.TELEGRAPH:
			_state_timer = float(_active_pattern.get("telegraph", 0.72))
			if player_ref != null and is_instance_valid(player_ref):
				_locked_dir = _flat_dir_to(_node_pos(player_ref))
			_emit_bus(&"sfx_requested", ["brush_draw", _self_pos()])
			_on_pattern_telegraph(str(_active_pattern.get("name", "")))
		BossState.EXECUTE:
			_pattern_duration = float(_active_pattern.get("duration", 0.65))
			_state_timer = _pattern_duration
			_pattern_elapsed = 0.0
			_on_pattern_start(str(_active_pattern.get("name", "")))
		BossState.RECOVER:
			_state_timer = float(_active_pattern.get("recover", 0.95))
		BossState.PHASE_SHIFT:
			_state_timer = 1.05
		BossState.STAGGERED:
			_state_timer = STAGGER_DURATION
		BossState.HEALING:
			_state_timer = 1.6
		BossState.HEALED:
			_state_timer = 0.0

	if _telegraph_ring != null:
		_telegraph_ring.visible = (new_state == BossState.TELEGRAPH)
	if _stagger_ring != null:
		_stagger_ring.visible = (new_state == BossState.STAGGERED)


## --- Virtual Hooks for Boss Subclasses ---

func _configure_boss_profile() -> void:
	pass


func _select_next_pattern() -> Dictionary:
	return {"name": "basic_slash", "telegraph": 0.68, "duration": 0.42, "recover": 0.95}


func _on_pattern_telegraph(_pattern_name: String) -> void:
	pass


func _on_pattern_start(_pattern_name: String) -> void:
	pass


func _on_pattern_tick(_pattern_name: String, _progress: float, _dt: float) -> void:
	pass


func _on_pattern_end(_pattern_name: String) -> void:
	pass


func _on_phase_two_entered() -> void:
	_emit_bus(&"status_toast", ["%s — المرحلة الثانية" % display_name_ar, 2.2])


func _on_phase_three_entered() -> void:
	_emit_bus(&"status_toast", ["%s — المرحلة الثالثة" % display_name_ar, 2.4])


func _modify_incoming_damage(amount: float, _is_heavy: bool) -> float:
	return amount


func _on_parried_custom() -> void:
	pass


func _on_boss_physics_tick(_dt: float) -> void:
	pass


func _on_reset_custom() -> void:
	pass


func _on_healed_custom() -> void:
	pass


func _on_cleanup_custom() -> void:
	pass


func _on_zero_hp() -> void:
	heal_guardian()


func _tick_neutral_movement(dir_to_player: Vector3, dist_to_player: float, _dt: float) -> void:
	var speed_mult: float = 1.0 if phase == 1 else 1.22
	var radial: float = clampf((dist_to_player - preferred_range) * 0.55, -0.8, 1.0)
	var tangent: Vector3 = Vector3(-dir_to_player.z, 0.0, dir_to_player.x) * _orbit_sign * 0.55
	var steer: Vector3 = dir_to_player * radial + tangent
	if steer.length_squared() > 0.001:
		steer = steer.normalized()
	velocity.x = steer.x * move_speed * speed_mult
	velocity.z = steer.z * move_speed * speed_mult


func _build_custom_boss_meshes(_visual_parent: Node3D) -> void:
	pass


## --- Shared Boss Visuals ---

func _ensure_collider() -> void:
	if _collider != null and is_instance_valid(_collider):
		return
	_collider = CollisionShape3D.new()
	_collider.name = "BossCollider"
	var capsule: CapsuleShape3D = CapsuleShape3D.new()
	capsule.radius = 0.72
	capsule.height = 2.45
	_collider.shape = capsule
	_collider.position = Vector3(0.0, 1.22, 0.0)
	add_child(_collider)


func _build_boss_visuals() -> void:
	if _visual_root != null and is_instance_valid(_visual_root):
		_visual_root.queue_free()
	_wound_nodes.clear()

	_visual_root = Node3D.new()
	_visual_root.name = "BossVisualRoot"
	add_child(_visual_root)

	if uses_default_fighter_visual:
		_body_mesh = MeshInstance3D.new()
		_body_mesh.name = "BossSilhouette"
		_body_mesh.mesh = InkMeshBuilder.build_sculpted_fighter_mesh(
			mesh_height,
			mesh_shoulder_width,
			mesh_horned,
			mesh_has_shield,
			mesh_has_staff
		)
		_body_mat = InkMeshBuilder.make_env_material(corrupt_wash_color, corrupt_accent_color).duplicate() as ShaderMaterial
		_body_mesh.material_override = _body_mat
		_visual_root.add_child(_body_mesh)

		# Subtle vermilion wound seal ribbons (fade out cleanly when Guardian is healed!)
		_wound_mat = InkMeshBuilder.make_seal_material(Color("#b8332a")).duplicate() as StandardMaterial3D
		_wound_mat.emission_energy_multiplier = 0.52
		for idx: int in range(2):
			var band: MeshInstance3D = MeshInstance3D.new()
			band.name = "CrimsonWoundBand_%d" % idx
			band.mesh = InkMeshBuilder.build_brush_ground_arc_mesh(mesh_shoulder_width * (0.44 + float(idx) * 0.14), mesh_shoulder_width * (0.50 + float(idx) * 0.14), 16)
			band.position = Vector3(0.0, mesh_height * (0.54 + float(idx) * 0.18), 0.0)
			band.rotation_degrees = Vector3(16.0 if idx == 0 else -18.0, 0.0, 12.0 if idx == 0 else -10.0)
			band.material_override = _wound_mat
			_visual_root.add_child(band)
			_wound_nodes.append(band)

	# Calm sanctuary glow halo (visible only when healing / healed)
	_heal_halo = MeshInstance3D.new()
	_heal_halo.name = "HealedSanctuaryHalo"
	_heal_halo.mesh = InkMeshBuilder.build_brush_ground_arc_mesh(1.05, 1.32, 22)
	_heal_halo.position = Vector3(0.0, 0.10, 0.0)
	_heal_halo_mat = InkMeshBuilder.make_seal_material(Color("#5e7a6b")).duplicate() as StandardMaterial3D
	_heal_halo_mat.albedo_color = Color("#7da191")
	_heal_halo_mat.emission_enabled = true
	_heal_halo_mat.emission = Color("#8eb8a6")
	_heal_halo_mat.emission_energy_multiplier = 0.85
	_heal_halo.material_override = _heal_halo_mat
	_heal_halo.visible = false
	_visual_root.add_child(_heal_halo)

	# Calligraphic crimson telegraph ground arc (ZERO crude orange torus!)
	_telegraph_ring = MeshInstance3D.new()
	_telegraph_ring.name = "BossTelegraphRing"
	_telegraph_ring.mesh = InkMeshBuilder.build_brush_ground_arc_mesh(1.38, 1.72, 22)
	_telegraph_ring.position = Vector3(0.0, 0.07, 0.0)
	_telegraph_mat = InkMeshBuilder.make_seal_material(Color("#b8332a")).duplicate() as StandardMaterial3D
	_telegraph_mat.emission_energy_multiplier = 0.65
	_telegraph_ring.material_override = _telegraph_mat
	_telegraph_ring.visible = false
	_visual_root.add_child(_telegraph_ring)

	# Stagger break halo
	_stagger_ring = MeshInstance3D.new()
	_stagger_ring.name = "BossStaggerRing"
	_stagger_ring.mesh = InkMeshBuilder.build_brush_ground_arc_mesh(0.96, 1.16, 18)
	_stagger_ring.position = Vector3(0.0, mesh_height * 0.72, 0.0)
	_stagger_ring.material_override = InkMeshBuilder.make_seal_material(Color("#d9b468")).duplicate() as StandardMaterial3D
	_stagger_ring.visible = false
	_visual_root.add_child(_stagger_ring)

	_build_custom_boss_meshes(_visual_root)
	_apply_corrupt_visuals()


func _apply_corrupt_visuals() -> void:
	if _body_mat != null:
		_body_mat.set_shader_parameter("wash_color", corrupt_wash_color)
		_body_mat.set_shader_parameter("accent_color", corrupt_accent_color)
		_body_mat.set_shader_parameter("heal_blend", 0.0)
	for band: MeshInstance3D in _wound_nodes:
		if is_instance_valid(band):
			band.visible = true
			band.scale = Vector3.ONE
	if _heal_halo != null:
		_heal_halo.visible = false


func _apply_healed_visuals(blend: float) -> void:
	var t: float = clampf(blend, 0.0, 1.0)
	if _body_mat != null:
		_body_mat.set_shader_parameter("wash_color", corrupt_wash_color.lerp(healed_wash_color, t))
		_body_mat.set_shader_parameter("accent_color", corrupt_accent_color.lerp(healed_accent_color, t))
		_body_mat.set_shader_parameter("heal_blend", t)
	for band: MeshInstance3D in _wound_nodes:
		if is_instance_valid(band):
			var inv: float = maxf(0.01, 1.0 - t)
			band.scale = Vector3(inv, inv, inv)
			band.visible = t < 0.92
	if _heal_halo != null:
		_heal_halo.visible = t > 0.08
		var s: float = lerpf(0.6, 1.15, t)
		_heal_halo.scale = Vector3(s, 1.0, s)


func _update_boss_visual_animation(dt: float) -> void:
	if _visual_root == null or not is_instance_valid(_visual_root):
		return

	if _hit_flash_timer > 0.0:
		_hit_flash_timer = maxf(0.0, _hit_flash_timer - dt)
		if _body_mat != null and not _healed:
			var t: float = _hit_flash_timer / 0.16
			_body_mat.set_shader_parameter("wash_color", corrupt_wash_color.lerp(Color("#d45b44"), t * 0.65))
	elif _body_mat != null and not _healed:
		_body_mat.set_shader_parameter("wash_color", corrupt_wash_color)

	match state:
		BossState.TELEGRAPH:
			_visual_root.rotation.x = lerpf(_visual_root.rotation.x, -0.22, dt * 10.0)
			if _telegraph_ring != null:
				var p: float = 1.0 + sin(_anim_time * 22.0) * 0.16
				_telegraph_ring.scale = Vector3(p, 1.0, p)
		BossState.EXECUTE:
			_visual_root.rotation.x = lerpf(_visual_root.rotation.x, 0.28, dt * 14.0)
		BossState.PHASE_SHIFT:
			_visual_root.position.y = sin(_anim_time * 26.0) * 0.08 + 0.15
			_visual_root.rotation.x = lerpf(_visual_root.rotation.x, -0.30, dt * 8.0)
		BossState.STAGGERED:
			_visual_root.position.y = lerpf(_visual_root.position.y, -0.28, dt * 8.0)
			_visual_root.rotation.x = lerpf(_visual_root.rotation.x, 0.34, dt * 8.0)
			if _stagger_ring != null:
				_stagger_ring.rotation.y += dt * 4.2
		BossState.HEALING, BossState.HEALED:
			_visual_root.position.y = sin(_anim_time * 1.8) * 0.03
			_visual_root.rotation.x = lerpf(_visual_root.rotation.x, 0.12, dt * 4.0)
			_visual_root.rotation.z = lerpf(_visual_root.rotation.z, 0.0, dt * 4.0)
			if _heal_halo != null:
				_heal_halo.rotation.y += dt * 0.8
		_:
			var speed_h: float = Vector2(velocity.x, velocity.z).length()
			_visual_root.position.y = sin(_anim_time * (6.5 if speed_h > 0.6 else 2.2)) * 0.04
			_visual_root.rotation.x = lerpf(_visual_root.rotation.x, 0.08 if speed_h > 1.0 else 0.0, dt * 7.0)
			_visual_root.rotation.z = lerpf(_visual_root.rotation.z, 0.0, dt * 7.0)


## --- Shared Boss Attack & Hazard Helpers ---

func _spawn_boss_projectile(
	origin: Vector3,
	direction: Vector3,
	speed: float,
	damage: float,
	radius: float = 0.34,
	color: Color = Color("#5e7a6b"),
	lifetime: float = 3.5,
	blockable_by_barrier: bool = true
) -> Node3D:
	var proj: Area3D = Area3D.new()
	proj.name = "BossInkProjectile"
	proj.collision_layer = LAYER_PROJECTILES
	proj.collision_mask = LAYER_TERRAIN | LAYER_PLAYER | LAYER_INK_CONSTRUCT

	var cshape: CollisionShape3D = CollisionShape3D.new()
	var sphere: SphereShape3D = SphereShape3D.new()
	sphere.radius = radius
	cshape.shape = sphere
	proj.add_child(cshape)

	# Sweeping calligraphic crescent blade projectile (ZERO crude orange spheres!)
	var mesh_inst: MeshInstance3D = MeshInstance3D.new()
	mesh_inst.mesh = InkMeshBuilder.build_calligraphic_blade_mesh(maxf(1.25, radius * 3.8), maxf(0.36, radius * 1.15))
	var mat: ShaderMaterial = InkMeshBuilder.make_brush_slash_material(0, color, 0.92, 1.0, 0.0)
	mesh_inst.material_override = mat
	proj.add_child(mesh_inst)

	var host: Node = get_parent() if get_parent() != null else self
	host.add_child(proj)
	var norm_dir: Vector3 = direction.normalized() if direction.length_squared() > 0.001 else Vector3.FORWARD
	if proj.is_inside_tree():
		proj.global_position = origin
		if not is_equal_approx(absf(norm_dir.dot(Vector3.UP)), 1.0):
			proj.look_at(origin + norm_dir, Vector3.UP)
	else:
		proj.position = origin

	_active_projectiles.append({
		"node": proj,
		"pos": origin,
		"dir": norm_dir,
		"speed": speed,
		"damage": damage,
		"radius": radius,
		"ttl": lifetime,
		"blockable": blockable_by_barrier,
	})
	return proj


func _spawn_expanding_ring(
	center: Vector3,
	start_radius: float,
	max_radius: float,
	expand_speed: float,
	damage: float,
	jump_clear_height: float = 0.85,
	color: Color = Color("#b8332a"),
	applies_frost: bool = false
) -> void:
	var ring_mesh_inst: MeshInstance3D = MeshInstance3D.new()
	ring_mesh_inst.name = "BossShockwaveRing"
	ring_mesh_inst.mesh = InkMeshBuilder.build_brush_ground_arc_mesh(0.84, 1.0, 24)
	var mat: ShaderMaterial = InkMeshBuilder.make_brush_slash_material(1, color, 0.84, 1.0, 0.0, 0.8)
	ring_mesh_inst.material_override = mat

	var host: Node = get_parent() if get_parent() != null else self
	host.add_child(ring_mesh_inst)
	if ring_mesh_inst.is_inside_tree():
		ring_mesh_inst.global_position = center + Vector3(0.0, 0.14, 0.0)
	else:
		ring_mesh_inst.position = center + Vector3(0.0, 0.14, 0.0)
	ring_mesh_inst.scale = Vector3(start_radius, 0.55, start_radius)

	_active_rings.append({
		"node": ring_mesh_inst,
		"center": center,
		"radius": start_radius,
		"max_radius": max_radius,
		"speed": expand_speed,
		"damage": damage,
		"jump_height": jump_clear_height,
		"applies_frost": applies_frost,
		"hit_player": false,
	})
	arena_hazard_spawned.emit({
		"type": "expanding_ring",
		"boss_id": boss_id,
		"center": center,
		"max_radius": max_radius,
		"applies_frost": applies_frost,
	})


func _spawn_telegraph_indicator(pos: Vector3, radius: float, duration: float, is_line: bool = false, length: float = 10.0, dir: Vector3 = Vector3.FORWARD) -> MeshInstance3D:
	var ind: MeshInstance3D = MeshInstance3D.new()
	ind.name = "BossTelegraphZone"
	if is_line:
		var plane: PlaneMesh = PlaneMesh.new()
		plane.size = Vector2(radius * 2.0, length)
		ind.mesh = plane
	else:
		ind.mesh = InkMeshBuilder.build_brush_ground_arc_mesh(maxf(0.1, radius * 0.78), radius, 22)
	var mat: StandardMaterial3D = InkMeshBuilder.make_seal_material(Color("#b73e29")).duplicate() as StandardMaterial3D
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(0.718, 0.243, 0.161, 0.65)
	ind.material_override = mat

	var host: Node = get_parent() if get_parent() != null else self
	host.add_child(ind)
	var placed: Vector3 = pos + Vector3(0.0, 0.09, 0.0)
	if is_line:
		var n_dir: Vector3 = Vector3(dir.x, 0.0, dir.z)
		if n_dir.length_squared() < 0.001:
			n_dir = Vector3.FORWARD
		else:
			n_dir = n_dir.normalized()
		placed += n_dir * (length * 0.5)
		if ind.is_inside_tree():
			ind.global_position = placed
		else:
			ind.position = placed
		ind.rotation.y = atan2(-n_dir.x, -n_dir.z)
	else:
		if ind.is_inside_tree():
			ind.global_position = placed
		else:
			ind.position = placed

	_active_telegraphs.append({
		"node": ind,
		"ttl": duration,
	})
	return ind


func _deal_melee_strike(
	origin: Vector3,
	facing: Vector3,
	reach: float,
	half_angle_deg: float,
	damage: float,
	knockback_strength: float,
	unblockable: bool = false,
	barrier_stops: bool = true
) -> bool:
	if player_ref == null or not is_instance_valid(player_ref):
		return false
	var p_pos: Vector3 = _node_pos(player_ref)
	var diff: Vector3 = p_pos - origin
	var flat_dist: float = Vector2(diff.x, diff.z).length()
	if flat_dist > reach or absf(diff.y) > 2.6:
		return false

	var flat_facing: Vector3 = Vector3(facing.x, 0.0, facing.z).normalized()
	var to_p: Vector3 = Vector3(diff.x, 0.0, diff.z).normalized() if flat_dist > 0.01 else flat_facing
	var min_dot: float = cos(deg_to_rad(half_angle_deg))
	if flat_facing.dot(to_p) < min_dot:
		return false

	if barrier_stops and _has_cover_between(origin, p_pos, LAYER_INK_CONSTRUCT):
		_emit_bus(&"sfx_requested", ["ink_solidify", origin.lerp(p_pos, 0.5)])
		return false

	return _apply_hit_to_player(damage, to_p * knockback_strength, unblockable)


func _has_cover_between(origin: Vector3, target: Vector3, mask: int = LAYER_TERRAIN | LAYER_INK_CONSTRUCT) -> bool:
	if not is_inside_tree() or get_world_3d() == null:
		return false
	var space_state: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	if space_state == null:
		return false
	var from_pt: Vector3 = origin + Vector3(0.0, 1.05, 0.0)
	var to_pt: Vector3 = target + Vector3(0.0, 1.05, 0.0)
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(from_pt, to_pt)
	query.collision_mask = mask
	query.collide_with_bodies = true
	query.collide_with_areas = true
	query.exclude = [get_rid()]
	var hit: Dictionary = space_state.intersect_ray(query)
	return not hit.is_empty()


func _apply_hit_to_player(damage: float, knockback_vec: Vector3, unblockable: bool) -> bool:
	if player_ref == null or not is_instance_valid(player_ref):
		return false
	if not player_ref.has_method("take_hit"):
		return false
	_parry_observed_during_hit = false
	var prev_state: BossState = state
	var landed: Variant = false
	if player_ref is WarriorController:
		landed = (player_ref as WarriorController).take_hit(damage, knockback_vec, unblockable, self)
	else:
		landed = player_ref.call("take_hit", damage, knockback_vec, unblockable)
	if _parry_observed_during_hit and not (prev_state != BossState.STAGGERED and state == BossState.STAGGERED):
		on_parried()
		return false
	if bool(landed):
		_emit_bus(&"combat_hit_landed", [boss_id, "player", damage, true, false])
		return true
	return false


func _update_hazards(dt: float) -> void:
	var space_state: PhysicsDirectSpaceState3D = null
	if is_inside_tree() and get_world_3d() != null:
		space_state = get_world_3d().direct_space_state

	# 1. Projectiles
	var i: int = _active_projectiles.size() - 1
	while i >= 0:
		var entry: Dictionary = _active_projectiles[i]
		var proj: Area3D = entry.get("node") as Area3D
		var ttl: float = float(entry.get("ttl", 0.0)) - dt
		entry["ttl"] = ttl

		if proj == null or not is_instance_valid(proj) or ttl <= 0.0:
			if proj != null and is_instance_valid(proj):
				proj.queue_free()
			_active_projectiles.remove_at(i)
			i -= 1
			continue

		var cur_pos: Vector3 = entry.get("pos", Vector3.ZERO) as Vector3
		var dir: Vector3 = entry.get("dir", Vector3.FORWARD) as Vector3
		var spd: float = float(entry.get("speed", 14.0))
		var dmg: float = float(entry.get("damage", 14.0))
		var rad: float = float(entry.get("radius", 0.34))
		var blockable: bool = bool(entry.get("blockable", true))
		var next_pos: Vector3 = cur_pos + dir * spd * dt
		var destroyed: bool = false

		if space_state != null:
			var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(cur_pos, next_pos)
			query.collision_mask = LAYER_TERRAIN | LAYER_PLAYER | (LAYER_INK_CONSTRUCT if blockable else 0)
			query.collide_with_bodies = true
			query.collide_with_areas = true
			query.exclude = [get_rid()]
			var hit: Dictionary = space_state.intersect_ray(query)
			if not hit.is_empty():
				var col_obj: Object = hit.get("collider") as Object
				var hit_pos: Vector3 = hit.get("position", next_pos) as Vector3
				if col_obj is CollisionObject3D:
					var co: CollisionObject3D = col_obj as CollisionObject3D
					if blockable and ((co.collision_layer & LAYER_INK_CONSTRUCT) != 0 or co.is_in_group("ink_construct") or co.is_in_group("ink_barrier")):
						intercepted_projectile_count += 1
						_emit_bus(&"sfx_requested", ["ink_solidify", hit_pos])
						arena_hazard_spawned.emit({"type": "projectile_blocked", "boss_id": boss_id, "pos": hit_pos})
						destroyed = true
					elif (co.collision_layer & LAYER_PLAYER) != 0 or co == player_ref:
						_apply_hit_to_player(dmg, dir * 5.0, false)
						destroyed = true
					elif (co.collision_layer & LAYER_TERRAIN) != 0:
						destroyed = true

		if not destroyed and proj.is_inside_tree():
			proj.global_position = next_pos
			for body: Node3D in proj.get_overlapping_bodies():
				if body == self:
					continue
				if body is CollisionObject3D:
					var bco: CollisionObject3D = body as CollisionObject3D
					if blockable and ((bco.collision_layer & LAYER_INK_CONSTRUCT) != 0 or bco.is_in_group("ink_construct")):
						intercepted_projectile_count += 1
						_emit_bus(&"sfx_requested", ["ink_solidify", next_pos])
						arena_hazard_spawned.emit({"type": "projectile_blocked", "boss_id": boss_id, "pos": next_pos})
						destroyed = true
						break

		if not destroyed and player_ref != null and is_instance_valid(player_ref):
			var p_center: Vector3 = _node_pos(player_ref) + Vector3(0.0, 0.95, 0.0)
			if next_pos.distance_to(p_center) <= rad + 0.55:
				_apply_hit_to_player(dmg, dir * 5.0, false)
				destroyed = true

		if destroyed:
			proj.queue_free()
			_active_projectiles.remove_at(i)
		else:
			entry["pos"] = next_pos
			if not proj.is_inside_tree():
				proj.position = next_pos
		i -= 1

	# 2. Expanding Ground Rings
	var r_idx: int = _active_rings.size() - 1
	while r_idx >= 0:
		var r_entry: Dictionary = _active_rings[r_idx]
		var r_node: MeshInstance3D = r_entry.get("node") as MeshInstance3D
		var radius: float = float(r_entry.get("radius", 1.0)) + float(r_entry.get("speed", 7.0)) * dt
		var max_r: float = float(r_entry.get("max_radius", 14.0))
		r_entry["radius"] = radius

		if r_node == null or not is_instance_valid(r_node) or radius >= max_r:
			if r_node != null and is_instance_valid(r_node):
				r_node.queue_free()
			_active_rings.remove_at(r_idx)
			r_idx -= 1
			continue

		r_node.scale = Vector3(radius, 0.55, radius)

		if not bool(r_entry.get("hit_player", false)) and player_ref != null and is_instance_valid(player_ref):
			var center: Vector3 = r_entry.get("center", arena_center) as Vector3
			var p_pos: Vector3 = _node_pos(player_ref)
			var flat_d: float = Vector2(p_pos.x - center.x, p_pos.z - center.z).length()
			var jump_h: float = float(r_entry.get("jump_height", 0.85))
			if absf(flat_d - radius) <= 0.72 and (p_pos.y - center.y) < jump_h:
				r_entry["hit_player"] = true
				var push: Vector3 = Vector3(p_pos.x - center.x, 0.0, p_pos.z - center.z)
				push = push.normalized() if push.length_squared() > 0.01 else Vector3.FORWARD
				var hit_landed: bool = _apply_hit_to_player(float(r_entry.get("damage", 16.0)), push * 6.0, true)
				if hit_landed and bool(r_entry.get("applies_frost", false)):
					_on_frost_ring_hit_player()
		r_idx -= 1

	# 3. Telegraph Indicators
	var t_idx: int = _active_telegraphs.size() - 1
	while t_idx >= 0:
		var t_entry: Dictionary = _active_telegraphs[t_idx]
		var t_node: MeshInstance3D = t_entry.get("node") as MeshInstance3D
		var ttl_t: float = float(t_entry.get("ttl", 0.0)) - dt
		t_entry["ttl"] = ttl_t
		if t_node == null or not is_instance_valid(t_node) or ttl_t <= 0.0:
			if t_node != null and is_instance_valid(t_node):
				t_node.queue_free()
			_active_telegraphs.remove_at(t_idx)
		t_idx -= 1


func _on_frost_ring_hit_player() -> void:
	pass


func _cleanup_hazards() -> void:
	for p_entry: Dictionary in _active_projectiles:
		var pn: Area3D = p_entry.get("node") as Area3D
		if pn != null and is_instance_valid(pn):
			pn.queue_free()
	_active_projectiles.clear()

	for r_entry: Dictionary in _active_rings:
		var rn: MeshInstance3D = r_entry.get("node") as MeshInstance3D
		if rn != null and is_instance_valid(rn):
			rn.queue_free()
	_active_rings.clear()

	for t_entry: Dictionary in _active_telegraphs:
		var tn: MeshInstance3D = t_entry.get("node") as MeshInstance3D
		if tn != null and is_instance_valid(tn):
			tn.queue_free()
	_active_telegraphs.clear()


func _face_direction(dir: Vector3, weight: float) -> void:
	var flat: Vector3 = Vector3(dir.x, 0.0, dir.z)
	if flat.length_squared() < 0.0001:
		return
	var target_yaw: float = atan2(-flat.x, -flat.z)
	rotation.y = lerp_angle(rotation.y, target_yaw, clampf(weight, 0.0, 1.0))


func _flat_dir_to(target_pos: Vector3) -> Vector3:
	var d: Vector3 = target_pos - _self_pos()
	d.y = 0.0
	if d.length_squared() < 0.0001:
		return Vector3.FORWARD
	return d.normalized()


func _self_pos() -> Vector3:
	return global_position if is_inside_tree() else position


func _node_pos(n: Node3D) -> Vector3:
	return n.global_position if n.is_inside_tree() else n.position


func _get_player_shadow() -> Node:
	if player_ref != null and is_instance_valid(player_ref) and player_ref.has_method("get_shadow"):
		var sh: Variant = player_ref.call("get_shadow")
		if sh is Node:
			return sh as Node
	return null


func _get_event_bus() -> Node:
	if not is_inside_tree():
		return null
	var tree: SceneTree = get_tree()
	if tree == null or tree.root == null:
		return null
	return tree.root.get_node_or_null("EventBus")


func _connect_event_bus() -> void:
	if _event_bus_connected:
		return
	var bus: Node = _get_event_bus()
	if bus != null and bus.has_signal(&"parry_succeeded"):
		var cb: Callable = Callable(self, "_on_event_bus_parry")
		if not bus.is_connected(&"parry_succeeded", cb):
			bus.connect(&"parry_succeeded", cb)
		_event_bus_connected = true


func _disconnect_event_bus() -> void:
	if not _event_bus_connected:
		return
	var bus: Node = _get_event_bus()
	if bus != null and bus.has_signal(&"parry_succeeded"):
		var cb: Callable = Callable(self, "_on_event_bus_parry")
		if bus.is_connected(&"parry_succeeded", cb):
			bus.disconnect(&"parry_succeeded", cb)
	_event_bus_connected = false


func _on_event_bus_parry(_world_pos: Vector3) -> void:
	_parry_observed_during_hit = true


func _emit_bus(sig_name: StringName, args: Array = []) -> void:
	var bus: Node = _get_event_bus()
	if bus == null or not bus.has_signal(sig_name):
		return
	match args.size():
		0:
			bus.emit_signal(sig_name)
		1:
			bus.emit_signal(sig_name, args[0])
		2:
			bus.emit_signal(sig_name, args[0], args[1])
		3:
			bus.emit_signal(sig_name, args[0], args[1], args[2])
		4:
			bus.emit_signal(sig_name, args[0], args[1], args[2], args[3])
		5:
			bus.emit_signal(sig_name, args[0], args[1], args[2], args[3], args[4])
