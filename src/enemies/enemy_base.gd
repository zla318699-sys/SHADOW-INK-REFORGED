class_name EnemyBase
extends CharacterBody3D

## Base 3D Ink-Wash Enemy with complete 14-state AI Finite State Machine,
## group separation steering, crimson telegraphing, explicit recovery windows,
## parry stagger vulnerability, and Layer 4 InkConstruct barrier interception.

signal enemy_defeated(enemy: EnemyBase, archetype_id: String)
signal enemy_staggered(enemy: EnemyBase, duration: float)
signal projectile_intercepted(world_pos: Vector3)

const LAYER_TERRAIN: int = 1
const LAYER_PLAYER: int = 2
const LAYER_INK_CONSTRUCT: int = 4
const LAYER_ENEMIES: int = 8
const LAYER_PROJECTILES: int = 32

const PARRY_STAGGER_DURATION: float = 1.6
const STAGGER_DAMAGE_MULT: float = 1.5
const GRAVITY: float = 22.0

enum AIState {
	IDLE,
	PATROL,
	DETECT,
	INVESTIGATE,
	CHASE,
	POSITION,
	TELEGRAPH,
	ATTACK,
	DEFEND,
	DODGE,
	RECOVER,
	STAGGER,
	RETREAT,
	DEFEATED,
}

## Runtime state & configuration
var state: AIState = AIState.IDLE
var archetype_id: String = "ink_stalker"
var display_name_ar: String = "خصم رمادي"
var player_ref: Node3D = null
var home_pos: Vector3 = Vector3.ZERO
var cfg: Dictionary = {}

## Combat stats
var max_hp: float = 60.0
var current_hp: float = 60.0
var move_speed: float = 4.2
var attack_damage: float = 12.0
var attack_reach: float = 2.6
var detect_range: float = 14.0
var lose_interest_range: float = 22.0
var preferred_range: float = 2.4
var retreat_range: float = 0.0
var telegraph_duration: float = 0.55
var attack_duration: float = 0.28
var recover_duration: float = 0.78
var attack_cooldown_duration: float = 1.15
var is_ranged: bool = false
var is_hovering: bool = false
var hover_height: float = 1.2
var projectile_speed: float = 14.5
var lunge_speed: float = 9.0
var has_frontal_shield: bool = false
var can_dodge: bool = false
var retreat_dodge: bool = false
var flank_bias: float = 0.6
var poise_max: float = 35.0
var poise_damage_taken: float = 0.0
var pacified: bool = false

## Internal AI timers & steering
var _state_timer: float = 0.0
var _attack_cooldown: float = 0.35
var _dodge_cooldown: float = 0.0
var _hit_flash_timer: float = 0.0
var _anim_time: float = 0.0
var _strafe_sign: float = 1.0
var _patrol_index: int = 0
var _patrol_points: Array[Vector3] = []
var _last_known_player_pos: Vector3 = Vector3.ZERO
var _locked_attack_dir: Vector3 = Vector3.FORWARD
var _attack_hit_applied: bool = false
var _knockback_vel: Vector3 = Vector3.ZERO
var _parry_observed_during_hit: bool = false
var _event_bus_connected: bool = false
var intercepted_projectile_count: int = 0

## Visual nodes
var _visual_root: Node3D = null
var _body_mesh: MeshInstance3D = null
var _body_mat: ShaderMaterial = null
var _telegraph_ring: MeshInstance3D = null
var _telegraph_mat: StandardMaterial3D = null
var _stagger_ring: MeshInstance3D = null
var _stagger_mat: StandardMaterial3D = null
var _shield_mesh: MeshInstance3D = null
var _base_wash_color: Color = Color("#343d42")
var _base_accent_color: Color = Color("#59686e")
var _collider: CollisionShape3D = null

## Active projectiles managed safely by this enemy (prevents orphaned nodes)
var _active_projectiles: Array[Dictionary] = []


func _ready() -> void:
	collision_layer = LAYER_ENEMIES
	collision_mask = LAYER_TERRAIN | LAYER_PLAYER | LAYER_INK_CONSTRUCT | LAYER_ENEMIES
	if not is_in_group("enemies"):
		add_to_group("enemies")
	_ensure_collider()
	_connect_event_bus()


func _exit_tree() -> void:
	_clear_all_projectiles()
	_disconnect_event_bus()


func setup(p_player_ref: Node3D, p_home_pos: Vector3, archetype_cfg: Dictionary) -> void:
	player_ref = p_player_ref
	home_pos = p_home_pos
	cfg = archetype_cfg.duplicate(true)

	archetype_id = str(cfg.get("archetype_id", "ink_stalker"))
	display_name_ar = str(cfg.get("display_name_ar", "خصم الرماد"))
	max_hp = float(cfg.get("max_hp", 60.0))
	current_hp = max_hp
	move_speed = float(cfg.get("move_speed", 4.2))
	attack_damage = float(cfg.get("attack_damage", 12.0))
	attack_reach = float(cfg.get("attack_reach", 2.6))
	detect_range = float(cfg.get("detect_range", 14.0))
	lose_interest_range = float(cfg.get("lose_interest_range", 22.0))
	preferred_range = float(cfg.get("preferred_range", 2.4))
	retreat_range = float(cfg.get("retreat_range", 0.0))
	telegraph_duration = float(cfg.get("telegraph_duration", 0.55))
	attack_duration = float(cfg.get("attack_duration", 0.28))
	recover_duration = float(cfg.get("recover_duration", 0.78))
	attack_cooldown_duration = float(cfg.get("attack_cooldown", 1.15))
	is_ranged = bool(cfg.get("is_ranged", false))
	is_hovering = bool(cfg.get("is_hovering", false))
	hover_height = float(cfg.get("hover_height", 1.2))
	projectile_speed = float(cfg.get("projectile_speed", 14.5))
	lunge_speed = float(cfg.get("lunge_speed", 9.0))
	has_frontal_shield = bool(cfg.get("has_frontal_shield", false))
	can_dodge = bool(cfg.get("can_dodge", false))
	retreat_dodge = bool(cfg.get("retreat_dodge", false))
	flank_bias = float(cfg.get("flank_bias", 0.6))
	poise_max = float(cfg.get("poise_max", 35.0))
	poise_damage_taken = 0.0
	pacified = bool(cfg.get("pacified", false))

	var wash_val: Variant = cfg.get("wash_color", Color("#343d42"))
	if wash_val is Color:
		_base_wash_color = wash_val as Color
	var accent_val: Variant = cfg.get("accent_color", Color("#59686e"))
	if accent_val is Color:
		_base_accent_color = accent_val as Color

	_strafe_sign = -1.0 if (absi(int(home_pos.x * 13.0 + home_pos.z * 7.0)) % 2 == 0) else 1.0
	_patrol_points.clear()
	_patrol_points.append(home_pos + Vector3(2.8, 0.0, 1.4))
	_patrol_points.append(home_pos + Vector3(-2.6, 0.0, 2.2))
	_patrol_points.append(home_pos + Vector3(0.4, 0.0, -2.5))
	_patrol_index = 0
	_last_known_player_pos = home_pos

	collision_layer = LAYER_ENEMIES
	collision_mask = LAYER_TERRAIN | LAYER_PLAYER | LAYER_INK_CONSTRUCT | LAYER_ENEMIES
	if not is_in_group("enemies"):
		add_to_group("enemies")

	_ensure_collider()
	_build_sculpted_visuals()
	_connect_event_bus()

	if is_inside_tree():
		global_position = home_pos + (Vector3(0.0, hover_height, 0.0) if is_hovering else Vector3.ZERO)
	else:
		position = home_pos + (Vector3(0.0, hover_height, 0.0) if is_hovering else Vector3.ZERO)

	_enter_state(AIState.IDLE)


func take_damage(amount: float, is_heavy: bool = false, knockback: Vector3 = Vector3.ZERO) -> bool:
	if not is_alive():
		return false
	if pacified:
		return false

	var effective_damage: float = maxf(0.0, amount)
	var is_parry_counter: bool = false

	# Check frontal shield defense for Seal Guard (broken by Heavy Cleave or Stagger)
	if has_frontal_shield and state != AIState.STAGGER and state != AIState.RECOVER:
		var attacker_in_front: bool = true
		if player_ref != null and is_instance_valid(player_ref):
			var to_player: Vector3 = _flat_dir_to(_node_pos(player_ref))
			var forward_dir: Vector3 = -(global_transform.basis.z if is_inside_tree() else transform.basis.z)
			forward_dir.y = 0.0
			if forward_dir.length_squared() > 0.001:
				forward_dir = forward_dir.normalized()
				attacker_in_front = forward_dir.dot(to_player) > 0.25

		if attacker_in_front:
			if is_heavy:
				# Heavy Cleave shatters shield guard into immediate STAGGER!
				_emit_bus(&"sfx_requested", ["parry_clang", _self_pos()])
				_emit_bus(&"haptic_requested", ["heavy_impact"])
				_enter_state(AIState.STAGGER)
				_state_timer = 1.5
				enemy_staggered.emit(self, _state_timer)
				effective_damage *= 1.15
			elif state == AIState.DEFEND or state == AIState.CHASE or state == AIState.POSITION:
				# Light frontal strike is blocked by shield
				_enter_state(AIState.DEFEND)
				_state_timer = 0.55
				_emit_bus(&"sfx_requested", ["parry_clang", _self_pos()])
				effective_damage *= 0.15
				knockback *= 0.25

	# Parry / Stagger counter damage bonus (1.5x)
	if state == AIState.STAGGER:
		effective_damage *= STAGGER_DAMAGE_MULT
		is_parry_counter = true

	current_hp = maxf(0.0, current_hp - effective_damage)
	_hit_flash_timer = 0.16
	_knockback_vel = Vector3(knockback.x, 0.0, knockback.z)

	_emit_bus(&"combat_hit_landed", ["player", archetype_id, effective_damage, is_heavy, is_parry_counter])
	_emit_bus(&"sfx_requested", ["sword_heavy" if is_heavy else "sword_light", _self_pos()])

	if current_hp <= 0.0:
		_enter_state(AIState.DEFEATED)
		return true

	# Alert if hit from IDLE/PATROL/INVESTIGATE
	if state == AIState.IDLE or state == AIState.PATROL or state == AIState.INVESTIGATE:
		if player_ref != null and is_instance_valid(player_ref):
			_last_known_player_pos = _node_pos(player_ref)
		_enter_state(AIState.CHASE)

	# Poise break check
	if state != AIState.STAGGER:
		poise_damage_taken += effective_damage * (1.6 if is_heavy else 0.6)
		if poise_damage_taken >= poise_max:
			poise_damage_taken = 0.0
			_enter_state(AIState.STAGGER)
			_state_timer = 1.25
			enemy_staggered.emit(self, _state_timer)
		elif can_dodge and _dodge_cooldown <= 0.0 and state != AIState.ATTACK and state != AIState.TELEGRAPH and current_hp < max_hp * 0.65:
			_dodge_cooldown = 3.2
			_enter_state(AIState.DODGE)

	return true


func on_parried() -> void:
	if not is_alive():
		return
	poise_damage_taken = 0.0
	_attack_hit_applied = true
	_knockback_vel = -_locked_attack_dir * 3.8
	_enter_state(AIState.STAGGER)
	_state_timer = PARRY_STAGGER_DURATION
	_emit_bus(&"sfx_requested", ["parry_clang", _self_pos()])
	_emit_bus(&"haptic_requested", ["parry"])
	enemy_staggered.emit(self, PARRY_STAGGER_DURATION)


func is_alive() -> bool:
	return state != AIState.DEFEATED and current_hp > 0.0


func get_state_name() -> String:
	var keys: Array = AIState.keys()
	var idx: int = int(state)
	if idx >= 0 and idx < keys.size():
		return str(keys[idx])
	return "IDLE"


func get_archetype_id() -> String:
	return archetype_id


func get_health_ratio() -> float:
	if max_hp <= 0.0:
		return 0.0
	return clampf(current_hp / max_hp, 0.0, 1.0)


func set_pacified(is_pacified: bool) -> void:
	pacified = is_pacified
	if pacified and is_alive():
		_clear_all_projectiles()
		_enter_state(AIState.IDLE)
		if _body_mat != null:
			_body_mat.set_shader_parameter("heal_blend", 0.75)


func reset_to_home() -> void:
	_clear_all_projectiles()
	current_hp = max_hp
	poise_damage_taken = 0.0
	_knockback_vel = Vector3.ZERO
	_attack_cooldown = 0.4
	collision_layer = LAYER_ENEMIES
	collision_mask = LAYER_TERRAIN | LAYER_PLAYER | LAYER_INK_CONSTRUCT | LAYER_ENEMIES
	if _visual_root != null:
		_visual_root.visible = true
		_visual_root.scale = Vector3.ONE
		_visual_root.rotation = Vector3.ZERO
	if is_inside_tree():
		global_position = home_pos + (Vector3(0.0, hover_height, 0.0) if is_hovering else Vector3.ZERO)
	else:
		position = home_pos + (Vector3(0.0, hover_height, 0.0) if is_hovering else Vector3.ZERO)
	_enter_state(AIState.IDLE)


func _physics_process(delta: float) -> void:
	var dt: float = clampf(delta, 0.001, 0.05)
	_anim_time += dt
	_attack_cooldown = maxf(0.0, _attack_cooldown - dt)
	_dodge_cooldown = maxf(0.0, _dodge_cooldown - dt)
	_update_projectiles(dt)

	if state == AIState.DEFEATED:
		_update_visual_animation(dt)
		return

	_state_timer = maxf(0.0, _state_timer - dt)

	if pacified:
		velocity = velocity.move_toward(Vector3.ZERO, 12.0 * dt)
		_apply_gravity_or_hover(dt)
		if is_inside_tree():
			move_and_slide()
		_update_visual_animation(dt)
		return

	var has_player: bool = player_ref != null and is_instance_valid(player_ref)
	var dist_to_player: float = 999.0
	var dir_to_player: Vector3 = Vector3.FORWARD
	if has_player:
		var p_pos: Vector3 = _node_pos(player_ref)
		var diff: Vector3 = p_pos - _self_pos()
		diff.y = 0.0
		dist_to_player = diff.length()
		if dist_to_player > 0.001:
			dir_to_player = diff / dist_to_player

	match state:
		AIState.IDLE:
			velocity.x = move_toward(velocity.x, 0.0, 10.0 * dt)
			velocity.z = move_toward(velocity.z, 0.0, 10.0 * dt)
			if has_player and dist_to_player <= detect_range:
				_last_known_player_pos = _node_pos(player_ref)
				_enter_state(AIState.DETECT)
			elif has_player and dist_to_player <= detect_range * 1.25:
				_last_known_player_pos = _node_pos(player_ref)
				_enter_state(AIState.INVESTIGATE)
			elif _state_timer <= 0.0:
				_enter_state(AIState.PATROL)

		AIState.PATROL:
			if has_player and dist_to_player <= detect_range:
				_last_known_player_pos = _node_pos(player_ref)
				_enter_state(AIState.DETECT)
			else:
				var target_pt: Vector3 = _patrol_points[_patrol_index] if not _patrol_points.is_empty() else home_pos
				var to_pt: Vector3 = target_pt - _self_pos()
				to_pt.y = 0.0
				if to_pt.length() < 0.75 or _state_timer <= 0.0:
					_patrol_index = (_patrol_index + 1) % maxi(1, _patrol_points.size())
					_enter_state(AIState.IDLE)
				else:
					var desired: Vector3 = (to_pt.normalized() + _compute_separation_vector() * 0.5).normalized()
					velocity.x = desired.x * move_speed * 0.55
					velocity.z = desired.z * move_speed * 0.55
					_face_direction(desired, dt * 6.0)

		AIState.DETECT:
			velocity.x = move_toward(velocity.x, 0.0, 14.0 * dt)
			velocity.z = move_toward(velocity.z, 0.0, 14.0 * dt)
			if has_player:
				_face_direction(dir_to_player, dt * 10.0)
			if _state_timer <= 0.0:
				if is_ranged or is_hovering:
					_enter_state(AIState.POSITION)
				else:
					_enter_state(AIState.CHASE)

		AIState.INVESTIGATE:
			if has_player and dist_to_player <= detect_range:
				_last_known_player_pos = _node_pos(player_ref)
				_enter_state(AIState.CHASE)
			else:
				var to_last: Vector3 = _last_known_player_pos - _self_pos()
				to_last.y = 0.0
				if to_last.length() < 1.1 or _state_timer <= 0.0:
					_enter_state(AIState.PATROL)
				else:
					var step_dir: Vector3 = to_last.normalized()
					velocity.x = step_dir.x * move_speed * 0.65
					velocity.z = step_dir.z * move_speed * 0.65
					_face_direction(step_dir, dt * 6.0)

		AIState.CHASE:
			if not has_player or dist_to_player > lose_interest_range:
				_enter_state(AIState.INVESTIGATE)
			else:
				_last_known_player_pos = _node_pos(player_ref)
				if retreat_range > 0.0 and dist_to_player < retreat_range:
					_enter_state(AIState.RETREAT)
				elif dist_to_player <= preferred_range * 1.18:
					if _attack_cooldown <= 0.0:
						_enter_state(AIState.TELEGRAPH)
					else:
						_enter_state(AIState.POSITION)
				else:
					var sep: Vector3 = _compute_separation_vector()
					var move_dir: Vector3 = (dir_to_player + sep * 0.85).normalized()
					velocity.x = move_dir.x * move_speed
					velocity.z = move_dir.z * move_speed
					_face_direction(dir_to_player, dt * 8.0)

		AIState.POSITION:
			if not has_player or dist_to_player > lose_interest_range:
				_enter_state(AIState.INVESTIGATE)
			else:
				_last_known_player_pos = _node_pos(player_ref)
				_face_direction(dir_to_player, dt * 9.0)
				if retreat_range > 0.0 and dist_to_player < retreat_range:
					_enter_state(AIState.RETREAT)
				elif dist_to_player > preferred_range * 1.45:
					_enter_state(AIState.CHASE)
				elif _attack_cooldown <= 0.0 and _state_timer <= 0.0:
					_enter_state(AIState.TELEGRAPH)
				else:
					var tangent: Vector3 = Vector3(-dir_to_player.z, 0.0, dir_to_player.x) * _strafe_sign
					var radial_err: float = clampf((dist_to_player - preferred_range) * 0.6, -1.0, 1.0)
					var sep: Vector3 = _compute_separation_vector()
					var steer: Vector3 = tangent * flank_bias + dir_to_player * radial_err + sep * 1.1
					if steer.length_squared() > 0.001:
						steer = steer.normalized()
					velocity.x = steer.x * move_speed * 0.72
					velocity.z = steer.z * move_speed * 0.72

		AIState.TELEGRAPH:
			velocity.x = move_toward(velocity.x, 0.0, 16.0 * dt)
			velocity.z = move_toward(velocity.z, 0.0, 16.0 * dt)
			# Track during first half of telegraph, lock direction on second half so player can dodge
			if has_player and _state_timer > telegraph_duration * 0.45:
				_locked_attack_dir = dir_to_player
			_face_direction(_locked_attack_dir, dt * 12.0)
			if _state_timer <= 0.0:
				_enter_state(AIState.ATTACK)

		AIState.ATTACK:
			_tick_attack(dt)
			if _state_timer <= 0.0:
				_attack_cooldown = attack_cooldown_duration
				_enter_state(AIState.RECOVER)

		AIState.DEFEND:
			velocity.x = move_toward(velocity.x, 0.0, 14.0 * dt)
			velocity.z = move_toward(velocity.z, 0.0, 14.0 * dt)
			if has_player:
				_face_direction(dir_to_player, dt * 10.0)
			if _state_timer <= 0.0:
				_enter_state(AIState.POSITION)

		AIState.DODGE:
			var evade_dir: Vector3 = Vector3(-_locked_attack_dir.z * _strafe_sign, 0.0, _locked_attack_dir.x * _strafe_sign)
			evade_dir = (evade_dir - _locked_attack_dir * 0.55).normalized()
			velocity.x = evade_dir.x * move_speed * 1.65
			velocity.z = evade_dir.z * move_speed * 1.65
			if _state_timer <= 0.0:
				_strafe_sign *= -1.0
				_enter_state(AIState.POSITION)

		AIState.RECOVER:
			velocity.x = move_toward(velocity.x, 0.0, 12.0 * dt)
			velocity.z = move_toward(velocity.z, 0.0, 12.0 * dt)
			if _state_timer <= 0.0:
				if retreat_dodge and has_player and dist_to_player < preferred_range * 1.1:
					_enter_state(AIState.RETREAT)
				else:
					_enter_state(AIState.POSITION)

		AIState.STAGGER:
			velocity.x = move_toward(velocity.x, 0.0, 10.0 * dt)
			velocity.z = move_toward(velocity.z, 0.0, 10.0 * dt)
			if _state_timer <= 0.0:
				_enter_state(AIState.POSITION)

		AIState.RETREAT:
			if not has_player:
				_enter_state(AIState.IDLE)
			else:
				_face_direction(dir_to_player, dt * 8.0)
				var sep: Vector3 = _compute_separation_vector()
				var back_dir: Vector3 = (-dir_to_player + sep * 0.7).normalized()
				velocity.x = back_dir.x * move_speed * 1.05
				velocity.z = back_dir.z * move_speed * 1.05
				if _state_timer <= 0.0 or dist_to_player >= maxf(preferred_range * 0.9, retreat_range + 2.2):
					if retreat_dodge and _dodge_cooldown <= 0.0:
						_dodge_cooldown = 2.8
						_locked_attack_dir = dir_to_player
						_enter_state(AIState.DODGE)
					else:
						_enter_state(AIState.POSITION)

	# Apply knockback decay
	if _knockback_vel.length_squared() > 0.01:
		velocity.x += _knockback_vel.x
		velocity.z += _knockback_vel.z
		_knockback_vel = _knockback_vel.move_toward(Vector3.ZERO, 24.0 * dt)

	_apply_gravity_or_hover(dt)
	if is_inside_tree():
		move_and_slide()
	_update_visual_animation(dt)


func _enter_state(new_state: AIState) -> void:
	state = new_state
	_attack_hit_applied = false

	match new_state:
		AIState.IDLE:
			_state_timer = 1.2
		AIState.PATROL:
			_state_timer = 4.0
		AIState.DETECT:
			_state_timer = 0.35
			_emit_bus(&"sfx_requested", ["brush_draw", _self_pos()])
		AIState.INVESTIGATE:
			_state_timer = 2.6
		AIState.CHASE:
			_state_timer = 0.0
		AIState.POSITION:
			_state_timer = 0.42
		AIState.TELEGRAPH:
			_state_timer = telegraph_duration
			if player_ref != null and is_instance_valid(player_ref):
				_locked_attack_dir = _flat_dir_to(_node_pos(player_ref))
			_emit_bus(&"sfx_requested", ["brush_draw", _self_pos()])
		AIState.ATTACK:
			_state_timer = attack_duration
		AIState.DEFEND:
			_state_timer = 0.65
		AIState.DODGE:
			_state_timer = 0.30
			_emit_bus(&"sfx_requested", ["footstep", _self_pos()])
		AIState.RECOVER:
			_state_timer = recover_duration
		AIState.STAGGER:
			_state_timer = PARRY_STAGGER_DURATION
		AIState.RETREAT:
			_state_timer = 0.85
		AIState.DEFEATED:
			_state_timer = 0.0
			_clear_all_projectiles()
			collision_layer = 0
			collision_mask = 0
			velocity = Vector3.ZERO
			enemy_defeated.emit(self, archetype_id)

	_refresh_ring_visibility()


func _tick_attack(dt: float) -> void:
	if is_ranged:
		velocity.x = move_toward(velocity.x, 0.0, 14.0 * dt)
		velocity.z = move_toward(velocity.z, 0.0, 14.0 * dt)
		if not _attack_hit_applied:
			_attack_hit_applied = true
			var origin: Vector3 = _self_pos() + Vector3(0.0, 1.15, 0.0) + _locked_attack_dir * 0.65
			var aim_dir: Vector3 = _locked_attack_dir
			if player_ref != null and is_instance_valid(player_ref):
				var target_pt: Vector3 = _node_pos(player_ref) + Vector3(0.0, 1.0, 0.0)
				var raw_dir: Vector3 = target_pt - origin
				if raw_dir.length_squared() > 0.01:
					aim_dir = raw_dir.normalized()
			spawn_projectile(origin, aim_dir, projectile_speed, attack_damage)
			_emit_bus(&"sfx_requested", ["brush_draw", origin])
		return

	# Melee or hover lunge attack
	var active_lunge: float = lunge_speed if _state_timer > attack_duration * 0.35 else 1.5
	velocity.x = _locked_attack_dir.x * active_lunge
	velocity.z = _locked_attack_dir.z * active_lunge

	# Check if an InkConstruct barrier (Layer 4) blocks our melee charge!
	if _raycast_blocked_by_layer(_self_pos() + Vector3.UP * 0.9, _self_pos() + Vector3.UP * 0.9 + _locked_attack_dir * 1.15, LAYER_INK_CONSTRUCT):
		_knockback_vel = -_locked_attack_dir * 4.5
		_attack_hit_applied = true
		_emit_bus(&"sfx_requested", ["ink_solidify", _self_pos()])
		_enter_state(AIState.RECOVER)
		return

	if not _attack_hit_applied and player_ref != null and is_instance_valid(player_ref):
		var to_player: Vector3 = _node_pos(player_ref) - _self_pos()
		var flat_dist: float = Vector2(to_player.x, to_player.z).length()
		var vert_dist: float = absf(to_player.y)
		if flat_dist <= attack_reach and vert_dist <= 2.2:
			# Ensure no Ink Barrier sits directly between us and the player
			if _raycast_blocked_by_layer(_self_pos() + Vector3.UP * 0.9, _node_pos(player_ref) + Vector3.UP * 0.9, LAYER_INK_CONSTRUCT):
				_attack_hit_applied = true
				_emit_bus(&"sfx_requested", ["ink_solidify", _self_pos()])
				return
			_attack_hit_applied = true
			_apply_hit_to_player(attack_damage, _locked_attack_dir * 5.0, false)


func spawn_projectile(origin: Vector3, direction: Vector3, speed: float, damage: float, lifetime: float = 3.2) -> Area3D:
	var proj_area: Area3D = Area3D.new()
	proj_area.name = "EnemyInkProjectile"
	proj_area.collision_layer = LAYER_PROJECTILES
	proj_area.collision_mask = LAYER_TERRAIN | LAYER_PLAYER | LAYER_INK_CONSTRUCT

	var shape_node: CollisionShape3D = CollisionShape3D.new()
	var sphere: SphereShape3D = SphereShape3D.new()
	sphere.radius = 0.24
	shape_node.shape = sphere
	proj_area.add_child(shape_node)

	var mesh_inst: MeshInstance3D = MeshInstance3D.new()
	mesh_inst.mesh = InkMeshBuilder.build_calligraphic_blade_mesh(0.95, 0.34)
	mesh_inst.rotation_degrees = Vector3(0.0, 0.0, 12.0)
	var bolt_mat: ShaderMaterial = InkMeshBuilder.make_brush_slash_material(0, Color("#5e7a6b") if archetype_id == "wind_sentinel" else Color("#b8332a"), 0.90, 1.0, 0.0)
	mesh_inst.material_override = bolt_mat
	proj_area.add_child(mesh_inst)

	var host: Node = get_parent() if get_parent() != null else self
	host.add_child(proj_area)
	if proj_area.is_inside_tree():
		proj_area.global_position = origin
		if direction.length_squared() > 0.001:
			var look_target: Vector3 = origin + direction.normalized()
			if not is_equal_approx(absf(direction.normalized().dot(Vector3.UP)), 1.0):
				proj_area.look_at(look_target, Vector3.UP)
	else:
		proj_area.position = origin

	var entry: Dictionary = {
		"node": proj_area,
		"pos": origin,
		"dir": direction.normalized() if direction.length_squared() > 0.001 else Vector3.FORWARD,
		"speed": speed,
		"damage": damage,
		"ttl": lifetime,
	}
	_active_projectiles.append(entry)
	return proj_area


func _update_projectiles(dt: float) -> void:
	if _active_projectiles.is_empty():
		return

	var space_state: PhysicsDirectSpaceState3D = null
	if is_inside_tree() and get_world_3d() != null:
		space_state = get_world_3d().direct_space_state

	var i: int = _active_projectiles.size() - 1
	while i >= 0:
		var entry: Dictionary = _active_projectiles[i]
		var proj_node: Area3D = entry.get("node") as Area3D
		var ttl: float = float(entry.get("ttl", 0.0)) - dt
		entry["ttl"] = ttl

		if proj_node == null or not is_instance_valid(proj_node) or ttl <= 0.0:
			if proj_node != null and is_instance_valid(proj_node):
				proj_node.queue_free()
			_active_projectiles.remove_at(i)
			i -= 1
			continue

		var cur_pos: Vector3 = entry.get("pos", Vector3.ZERO) as Vector3
		var dir: Vector3 = entry.get("dir", Vector3.FORWARD) as Vector3
		var spd: float = float(entry.get("speed", 14.0))
		var dmg: float = float(entry.get("damage", 10.0))
		var next_pos: Vector3 = cur_pos + dir * spd * dt
		var destroyed: bool = false

		# 1. Physics raycast step — guarantees thin Layer 4 InkConstruct barriers intercept projectiles!
		if space_state != null:
			var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(cur_pos, next_pos)
			query.collision_mask = LAYER_TERRAIN | LAYER_PLAYER | LAYER_INK_CONSTRUCT
			query.collide_with_bodies = true
			query.collide_with_areas = true
			query.exclude = [get_rid()]
			var hit: Dictionary = space_state.intersect_ray(query)
			if not hit.is_empty():
				var collider_obj: Object = hit.get("collider") as Object
				var hit_pos: Vector3 = hit.get("position", next_pos) as Vector3
				destroyed = _handle_projectile_collision(collider_obj, hit_pos, dir, dmg)

		# 2. Area3D overlap check (catches barriers spawned directly onto projectile)
		if not destroyed and proj_node.is_inside_tree():
			proj_node.global_position = next_pos
			for body: Node3D in proj_node.get_overlapping_bodies():
				if body == self:
					continue
				if _handle_projectile_collision(body, next_pos, dir, dmg):
					destroyed = true
					break

		# 3. Direct proximity check for player in tests without physics step overlap
		if not destroyed and player_ref != null and is_instance_valid(player_ref):
			var p_center: Vector3 = _node_pos(player_ref) + Vector3(0.0, 0.95, 0.0)
			if next_pos.distance_to(p_center) <= 0.72:
				_apply_hit_to_player(dmg, dir * 4.0, false)
				destroyed = true

		if destroyed:
			proj_node.queue_free()
			_active_projectiles.remove_at(i)
		else:
			entry["pos"] = next_pos
			if not proj_node.is_inside_tree():
				proj_node.position = next_pos

		i -= 1


func _handle_projectile_collision(collider_obj: Object, hit_pos: Vector3, dir: Vector3, dmg: float) -> bool:
	if collider_obj == null or collider_obj == self:
		return false

	if collider_obj is CollisionObject3D:
		var col_obj: CollisionObject3D = collider_obj as CollisionObject3D
		if (col_obj.collision_layer & LAYER_INK_CONSTRUCT) != 0 or col_obj.is_in_group("ink_construct") or col_obj.is_in_group("ink_barrier"):
			intercepted_projectile_count += 1
			_emit_bus(&"sfx_requested", ["ink_solidify", hit_pos])
			projectile_intercepted.emit(hit_pos)
			return true
		if (col_obj.collision_layer & LAYER_PLAYER) != 0 or col_obj == player_ref:
			_apply_hit_to_player(dmg, dir * 4.0, false)
			return true
		if (col_obj.collision_layer & LAYER_TERRAIN) != 0:
			return true

	return false


func _clear_all_projectiles() -> void:
	for entry: Dictionary in _active_projectiles:
		var proj_node: Area3D = entry.get("node") as Area3D
		if proj_node != null and is_instance_valid(proj_node):
			proj_node.queue_free()
	_active_projectiles.clear()


func _apply_hit_to_player(damage: float, knockback_vec: Vector3, unblockable: bool) -> void:
	if player_ref == null or not is_instance_valid(player_ref):
		return
	if not player_ref.has_method("take_hit"):
		return
	_parry_observed_during_hit = false
	var prev_state: AIState = state
	var landed: Variant = false
	if player_ref is WarriorController:
		landed = (player_ref as WarriorController).take_hit(damage, knockback_vec, unblockable, self)
	else:
		landed = player_ref.call("take_hit", damage, knockback_vec, unblockable)
	if _parry_observed_during_hit and not (prev_state != AIState.STAGGER and state == AIState.STAGGER):
		on_parried()
		return
	if bool(landed):
		_emit_bus(&"combat_hit_landed", [archetype_id, "player", damage, false, false])


func _compute_separation_vector() -> Vector3:
	if not is_inside_tree():
		return Vector3.ZERO
	var tree: SceneTree = get_tree()
	if tree == null:
		return Vector3.ZERO
	var sep: Vector3 = Vector3.ZERO
	var my_pos: Vector3 = _self_pos()
	var peers: Array[Node] = tree.get_nodes_in_group("enemies")
	for node: Node in peers:
		if node == self or not (node is Node3D) or not is_instance_valid(node):
			continue
		if node.has_method("is_alive") and not bool(node.call("is_alive")):
			continue
		var peer_pos: Vector3 = _node_pos(node as Node3D)
		var away: Vector3 = my_pos - peer_pos
		away.y = 0.0
		var dist_sq: float = away.length_squared()
		if dist_sq > 0.0001 and dist_sq < 6.25:
			var dist: float = sqrt(dist_sq)
			sep += (away / dist) * ((2.5 - dist) / 2.5)
	if sep.length_squared() > 1.0:
		sep = sep.normalized()
	return sep


func _apply_gravity_or_hover(dt: float) -> void:
	if is_hovering:
		var target_y: float = home_pos.y + hover_height + sin(_anim_time * 3.1) * 0.22
		if player_ref != null and is_instance_valid(player_ref):
			target_y = _node_pos(player_ref).y + hover_height + sin(_anim_time * 3.1) * 0.22
		var cur_y: float = _self_pos().y
		velocity.y = clampf((target_y - cur_y) * 5.0, -4.5, 4.5)
	else:
		if not is_on_floor():
			velocity.y -= GRAVITY * dt
		elif velocity.y < 0.0:
			velocity.y = -0.5


func _ensure_collider() -> void:
	if _collider != null and is_instance_valid(_collider):
		return
	_collider = CollisionShape3D.new()
	_collider.name = "BodyCollider"
	var capsule: CapsuleShape3D = CapsuleShape3D.new()
	capsule.radius = 0.45
	capsule.height = 1.85
	_collider.shape = capsule
	_collider.position = Vector3(0.0, 0.92, 0.0)
	add_child(_collider)


func _build_sculpted_visuals() -> void:
	if _visual_root != null and is_instance_valid(_visual_root):
		_visual_root.queue_free()

	_visual_root = Node3D.new()
	_visual_root.name = "SculptedVisualRoot"
	add_child(_visual_root)

	var h: float = float(cfg.get("mesh_height", 1.9))
	var sw: float = float(cfg.get("shoulder_width", 0.65))
	var horned: bool = bool(cfg.get("horned", false))
	var shield_vis: bool = bool(cfg.get("has_shield", false))
	var staff_vis: bool = bool(cfg.get("has_staff", true))

	_body_mesh = MeshInstance3D.new()
	_body_mesh.name = "FighterSilhouette"
	_body_mesh.mesh = InkMeshBuilder.build_sculpted_fighter_mesh(h, sw, horned, shield_vis, staff_vis)
	# Strictly non-black-ink wash material (Hero/Shadow/Dragon hold exclusive dense black ink)
	_body_mat = InkMeshBuilder.make_env_material(_base_wash_color, _base_accent_color).duplicate() as ShaderMaterial
	_body_mesh.material_override = _body_mat
	_visual_root.add_child(_body_mesh)

	# Archetype-specific sculpted Sumi-e detail accents
	_build_archetype_accents(h, sw)

	# Refined thin calligraphic ground brush-stroke telegraph ring (<=0.07m)
	_telegraph_ring = MeshInstance3D.new()
	_telegraph_ring.name = "TelegraphRing"
	_telegraph_ring.mesh = InkMeshBuilder.build_brush_ground_arc_mesh(0.92, 0.99, 24)
	_telegraph_ring.position = Vector3(0.0, 0.05, 0.0)
	_telegraph_mat = InkMeshBuilder.make_seal_material(Color("#b8332a")).duplicate() as StandardMaterial3D
	_telegraph_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_telegraph_mat.albedo_color = Color(0.722, 0.200, 0.165, 0.58)
	_telegraph_mat.emission_energy_multiplier = 0.42
	_telegraph_ring.material_override = _telegraph_mat
	_telegraph_ring.visible = false
	_visual_root.add_child(_telegraph_ring)

	# Stagger vulnerability ring (clear parry-counter window)
	_stagger_ring = MeshInstance3D.new()
	_stagger_ring.name = "StaggerRing"
	_stagger_ring.mesh = InkMeshBuilder.build_brush_ground_arc_mesh(0.78, 0.85, 20)
	_stagger_ring.position = Vector3(0.0, h * 0.68, 0.0)
	_stagger_mat = InkMeshBuilder.make_seal_material(Color("#d9b468")).duplicate() as StandardMaterial3D
	_stagger_mat.emission_energy_multiplier = 0.55
	_stagger_ring.material_override = _stagger_mat
	_stagger_ring.visible = false
	_visual_root.add_child(_stagger_ring)


func _build_archetype_accents(h: float, sw: float) -> void:
	var seal_mat: StandardMaterial3D = InkMeshBuilder.make_seal_material(Color("#b8332a")).duplicate() as StandardMaterial3D
	seal_mat.emission_energy_multiplier = 0.40
	var jade_halo_mat: StandardMaterial3D = InkMeshBuilder.make_seal_material(Color("#5e7a6b")).duplicate() as StandardMaterial3D
	jade_halo_mat.emission_energy_multiplier = 0.30
	match archetype_id:
		"seal_guard", "broken_guardian":
			_shield_mesh = MeshInstance3D.new()
			_shield_mesh.name = "SealCrest"
			var crest: CylinderMesh = CylinderMesh.new()
			crest.top_radius = 0.28
			crest.bottom_radius = 0.20
			crest.height = 0.08
			crest.radial_segments = 8
			_shield_mesh.mesh = crest
			_shield_mesh.rotation_degrees = Vector3(90.0, 0.0, 0.0)
			_shield_mesh.position = Vector3(-sw * 0.62, h * 0.56, -0.40)
			_shield_mesh.material_override = seal_mat
			_visual_root.add_child(_shield_mesh)
		"gale_archer", "wind_sentinel":
			var bow_arc: MeshInstance3D = MeshInstance3D.new()
			bow_arc.name = "WindBladeArc"
			bow_arc.mesh = InkMeshBuilder.build_calligraphic_blade_mesh(1.15, 0.26)
			bow_arc.position = Vector3(sw * 0.58, h * 0.58, -0.26)
			bow_arc.rotation_degrees = Vector3(0.0, 0.0, 78.0)
			bow_arc.material_override = _body_mat
			_visual_root.add_child(bow_arc)
		"eclipse_wisp", "corrupted_spirit":
			var halo: MeshInstance3D = MeshInstance3D.new()
			halo.name = "SpiritBrushHalo"
			halo.mesh = InkMeshBuilder.build_brush_ground_arc_mesh(0.42, 0.46, 20)
			halo.rotation_degrees = Vector3(0.0, 0.0, 0.0)
			halo.position = Vector3(0.0, 0.14, 0.0)
			halo.material_override = jade_halo_mat
			_visual_root.add_child(halo)
		"ancient_beast":
			_visual_root.scale = Vector3(1.22, 0.90, 1.32)
			var ridge: MeshInstance3D = MeshInstance3D.new()
			ridge.name = "BeastHornRidge"
			ridge.mesh = InkMeshBuilder.build_calligraphic_blade_mesh(1.35, 0.32)
			ridge.position = Vector3(0.0, h * 0.85, 0.12)
			ridge.rotation_degrees = Vector3(25.0, 90.0, 0.0)
			ridge.material_override = seal_mat
			_visual_root.add_child(ridge)
		"hollow_warrior":
			var scarf: MeshInstance3D = MeshInstance3D.new()
			scarf.name = "HollowTatter"
			scarf.mesh = InkMeshBuilder.build_calligraphic_blade_mesh(0.85, 0.20)
			scarf.position = Vector3(0.0, h * 0.68, 0.32)
			scarf.rotation_degrees = Vector3(75.0, 0.0, 90.0)
			scarf.material_override = _body_mat
			_visual_root.add_child(scarf)
		_:
			var crest_stalker: MeshInstance3D = MeshInstance3D.new()
			crest_stalker.name = "StalkerSash"
			crest_stalker.mesh = InkMeshBuilder.build_calligraphic_blade_mesh(0.76, 0.18)
			crest_stalker.position = Vector3(0.0, h * 0.64, 0.28)
			crest_stalker.rotation_degrees = Vector3(68.0, 0.0, 90.0)
			crest_stalker.material_override = seal_mat
			_visual_root.add_child(crest_stalker)


func _refresh_ring_visibility() -> void:
	if _telegraph_ring != null:
		_telegraph_ring.visible = (state == AIState.TELEGRAPH)
	if _stagger_ring != null:
		_stagger_ring.visible = (state == AIState.STAGGER)


func _update_visual_animation(dt: float) -> void:
	if _visual_root == null or not is_instance_valid(_visual_root):
		return

	# Hit flash shader pulse
	if _hit_flash_timer > 0.0:
		_hit_flash_timer = maxf(0.0, _hit_flash_timer - dt)
		if _body_mat != null:
			var t: float = _hit_flash_timer / 0.16
			_body_mat.set_shader_parameter("wash_color", _base_wash_color.lerp(Color("#d45b44"), t * 0.75))
	elif _body_mat != null and not pacified:
		_body_mat.set_shader_parameter("wash_color", _base_wash_color)

	match state:
		AIState.TELEGRAPH:
			var ratio: float = 1.0 - clampf(_state_timer / maxf(0.01, telegraph_duration), 0.0, 1.0)
			_visual_root.rotation.x = lerpf(0.0, -0.24, ratio)
			if _telegraph_ring != null:
				var pulse: float = 1.0 + sin(_anim_time * 24.0) * 0.14 + ratio * 0.35
				_telegraph_ring.scale = Vector3(pulse, 1.0, pulse)
		AIState.ATTACK:
			_visual_root.rotation.x = lerpf(_visual_root.rotation.x, 0.32, dt * 16.0)
		AIState.STAGGER:
			_visual_root.rotation.x = lerpf(_visual_root.rotation.x, -0.35, dt * 10.0)
			_visual_root.rotation.z = sin(_anim_time * 16.0) * 0.09
			if _stagger_ring != null:
				_stagger_ring.rotation.y += dt * 4.5
		AIState.DEFEND:
			_visual_root.rotation.x = lerpf(_visual_root.rotation.x, 0.08, dt * 10.0)
			_visual_root.rotation.z = lerpf(_visual_root.rotation.z, 0.12, dt * 10.0)
		AIState.DEFEATED:
			_visual_root.rotation.x = lerpf(_visual_root.rotation.x, 1.45, dt * 6.0)
			_visual_root.scale = _visual_root.scale.lerp(Vector3(0.05, 0.05, 0.05), dt * 3.5)
			if _visual_root.scale.x < 0.12:
				_visual_root.visible = false
		_:
			var speed_h: float = Vector2(velocity.x, velocity.z).length()
			var bob: float = sin(_anim_time * (8.5 if speed_h > 0.6 else 2.6)) * (0.06 if speed_h > 0.6 else 0.025)
			_visual_root.position.y = bob
			_visual_root.rotation.x = lerpf(_visual_root.rotation.x, 0.10 if speed_h > 1.2 else 0.0, dt * 8.0)
			_visual_root.rotation.z = lerpf(_visual_root.rotation.z, 0.0, dt * 8.0)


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


func _raycast_blocked_by_layer(from_pos: Vector3, to_pos: Vector3, mask: int) -> bool:
	if not is_inside_tree() or get_world_3d() == null:
		return false
	var space_state: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	if space_state == null:
		return false
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(from_pos, to_pos)
	query.collision_mask = mask
	query.collide_with_bodies = true
	query.collide_with_areas = true
	query.exclude = [get_rid()]
	var hit: Dictionary = space_state.intersect_ray(query)
	return not hit.is_empty()


func _self_pos() -> Vector3:
	return global_position if is_inside_tree() else position


func _node_pos(n: Node3D) -> Vector3:
	return n.global_position if n.is_inside_tree() else n.position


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
