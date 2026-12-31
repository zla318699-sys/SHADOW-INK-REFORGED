class_name WarriorController
extends CharacterBody3D

## Primary playable warrior controller for SHADOW INK — REFORGED.
## Preserves all existing public APIs/signals/timings while adding:
##   - Safe visual Hit-Stop (never stalls physics timers or QA suites)
##   - Perfect Parry -> Counterattack + poise shock & parry snap clip
##   - Perfect Dodge reward (ink/stamina surge + counter window)
##   - Attack Commitment & late-recovery Dodge/Parry cancel windows
##   - Contextual Finisher on staggered/low-HP enemies
##   - Shadow Fusion surge (buffed ink slashes -> exhausted shadow cooldown)
##   - Nuanced 21-state animator dispatch & Main Menu showcase pose hook

signal slash_hit_window(attack_kind: String, damage: float, reach: float, facing: Vector3)
signal died()
signal interact_requested(world_pos: Vector3)

const WARRIOR_MODEL_PATH := "res://assets/models/Shadow_Ink_Warrior_Phase0.glb"

const MAX_HEALTH := 100.0
const MAX_INK_ENERGY := 100.0
const MAX_STAMINA := 100.0

const WALK_SPEED := 3.4
const RUN_SPEED := 5.8
const SPRINT_SPEED := 7.4
const GUARD_MOVE_SPEED := 1.75
const DODGE_SPEED := 11.0
const SHADOW_STEP_SPEED := 14.5
const GRAVITY := 21.0
const JUMP_VELOCITY := 7.6

const DODGE_DURATION := 0.34
const SHADOW_STEP_DURATION := 0.38
const DODGE_IFRAME_DURATION := 0.28
const PERFECT_DODGE_WINDOW := 0.18
const PARRY_WINDOW_DURATION := 0.22
const PARRY_COUNTER_WINDOW := 1.35
const INPUT_BUFFER_DURATION := 0.26
const COMBO_RESET_WINDOW := 0.45
const FUSION_DURATION := 6.5
const FALL_DEATH_Y := -14.0

var health: float = MAX_HEALTH
var max_health: float = MAX_HEALTH
var ink_energy: float = MAX_INK_ENERGY
var max_ink_energy: float = MAX_INK_ENERGY
var stamina: float = MAX_STAMINA
var max_stamina: float = MAX_STAMINA

var camera_yaw: float = 0.0
var facing: Vector3 = Vector3.FORWARD
var state: String = "idle"
var is_parry_window_active: bool = false
var is_invulnerable: bool = false
var parry_counter_ready: bool = false

var _model: Node3D = null
var _animator: WarriorAnimator = null
var _shadow: ShadowCompanion = null
var _guard_visual: MeshInstance3D = null
var _parry_flash_ring: MeshInstance3D = null
var _lock_target: Node3D = null

var _virtual_move: Vector2 = Vector2.ZERO
var _controls_enabled: bool = true
var _ice_slippery: bool = false
var _guard_held: bool = false

var _state_timer: float = 0.0
var _attack_elapsed: float = 0.0
var _attack_duration: float = 0.0
var _attack_hit_time: float = 0.0
var _attack_hit_fired: bool = false
var _attack_kind: String = ""
var _attack_damage: float = 0.0
var _attack_reach: float = 2.5
var _combo_index: int = 0
var _combo_reset_timer: float = 0.0

var _iframe_timer: float = 0.0
var _dodge_elapsed: float = 0.0
var _perfect_dodge_triggered: bool = false
var _parry_window_timer: float = 0.0
var _parry_counter_timer: float = 0.0
var _parry_flash_timer: float = 0.0
var _parry_pose_timer: float = 0.0
var _fusion_timer: float = 0.0
var _fusion_active: bool = false
var _shadow_cooldown: float = 0.0
var _coyote_timer: float = 0.0
var _air_time: float = 0.0
var _was_on_floor: bool = true
var _was_moving: bool = false
var _locomotion_burst_state: String = ""
var _locomotion_burst_timer: float = 0.0
var _prev_move_dir: Vector3 = Vector3.FORWARD
var _footstep_timer: float = 0.0
var _showcase_pose: String = ""

var _buffered_action: String = ""
var _buffer_timer: float = 0.0
var _dodge_dir: Vector3 = Vector3.FORWARD
var _knockback_vel: Vector3 = Vector3.ZERO
var _vitals_emit_timer: float = 0.0
var _last_emitted_vitals: Vector3 = Vector3(-1.0, -1.0, -1.0)


func _ready() -> void:
	collision_layer = 2
	collision_mask = 1 | 4 | 8
	floor_max_angle = deg_to_rad(48.0)
	floor_snap_length = 0.28
	add_to_group("player")

	_build_collider()
	_build_visual_rig()
	_build_guard_and_parry_vfx()
	aim(Vector3.FORWARD)
	_emit_vitals(true)


func _get_event_bus() -> Node:
	return get_node_or_null("/root/EventBus")


func _get_save_manager() -> Node:
	return get_node_or_null("/root/SaveManager")


func _has_ability(ability_id: String) -> bool:
	var save_mgr: Node = _get_save_manager()
	if save_mgr != null and save_mgr.has_method("has_ability"):
		return bool(save_mgr.call("has_ability", ability_id))
	return false


func _emit_sfx(cue_id: String) -> void:
	var bus: Node = _get_event_bus()
	if bus != null and bus.has_signal("sfx_requested"):
		bus.emit_signal("sfx_requested", cue_id, global_position)


func _emit_haptic(pattern_id: String) -> void:
	var bus: Node = _get_event_bus()
	if bus != null and bus.has_signal("haptic_requested"):
		bus.emit_signal("haptic_requested", pattern_id)


func _emit_toast(text_ar: String, duration: float = 2.4) -> void:
	var bus: Node = _get_event_bus()
	if bus != null and bus.has_signal("status_toast"):
		bus.emit_signal("status_toast", text_ar, duration)


func _emit_vitals(force: bool = false) -> void:
	var current := Vector3(health, ink_energy, stamina)
	if not force and current.distance_squared_to(_last_emitted_vitals) < 0.04:
		return
	_last_emitted_vitals = current
	var bus: Node = _get_event_bus()
	if bus != null and bus.has_signal("player_vitals_changed"):
		bus.emit_signal("player_vitals_changed", health, max_health, ink_energy, max_ink_energy, stamina)


func _build_collider() -> void:
	var shape := CapsuleShape3D.new()
	shape.radius = 0.32
	shape.height = 1.80
	var col := CollisionShape3D.new()
	col.name = "WarriorCollision"
	col.shape = shape
	col.position = Vector3(0.0, 0.90, 0.0)
	add_child(col)


func _build_visual_rig() -> void:
	if ResourceLoader.exists(WARRIOR_MODEL_PATH):
		var packed: Resource = load(WARRIOR_MODEL_PATH)
		if packed is PackedScene:
			var inst: Node = (packed as PackedScene).instantiate()
			if inst is Node3D:
				_model = inst as Node3D
				_model.name = "WarriorModel"
				_model.rotation.y = PI
				add_child(_model)

	_animator = WarriorAnimator.new()
	_animator.name = "WarriorAnimator"
	add_child(_animator)
	if _model != null:
		_animator.setup(_model)

	_shadow = ShadowCompanion.new()
	_shadow.name = "ShadowCompanion"
	add_child(_shadow)
	_shadow.bind_skeleton(_animator.get_skeleton(), self)


func _build_guard_and_parry_vfx() -> void:
	# Curved calligraphic brush-stroke guard arc (replaces primitive CylinderMesh!).
	_guard_visual = MeshInstance3D.new()
	_guard_visual.name = "InkGuardArc"
	_guard_visual.mesh = WarriorVisualRig.build_guard_arc_mesh()
	var guard_mat := StandardMaterial3D.new()
	guard_mat.albedo_color = Color(0.051, 0.051, 0.059, 0.72)
	guard_mat.roughness = 0.95
	guard_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	guard_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	guard_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_guard_visual.material_override = guard_mat
	_guard_visual.position = Vector3(0.0, 1.04, -0.62)
	_guard_visual.visible = false
	add_child(_guard_visual)

	# Crisp restrained paper-vermilion calligraphic glint on Perfect Parry (no bulky neon torus!).
	_parry_flash_ring = MeshInstance3D.new()
	_parry_flash_ring.name = "ParrySealGlint"
	_parry_flash_ring.mesh = WarriorVisualRig.build_organic_trap_mesh(0.62)
	var parry_mat := StandardMaterial3D.new()
	parry_mat.albedo_color = Color(0.722, 0.200, 0.165, 0.88)
	parry_mat.emission_enabled = true
	parry_mat.emission = Color(0.722, 0.200, 0.165, 1.0)
	parry_mat.emission_energy_multiplier = 0.95
	parry_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	parry_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	parry_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_parry_flash_ring.material_override = parry_mat
	_parry_flash_ring.position = Vector3(0.0, 1.12, -0.58)
	_parry_flash_ring.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	_parry_flash_ring.visible = false
	add_child(_parry_flash_ring)


func get_animator() -> WarriorAnimator:
	return _animator


func get_shadow() -> ShadowCompanion:
	return _shadow


func get_facing() -> Vector3:
	return facing


func get_state() -> String:
	return state


func get_combo_index() -> int:
	return _combo_index


func is_alive() -> bool:
	return health > 0.0 and state != "dead"


func is_fusion_active() -> bool:
	return _fusion_active


func set_showcase_pose(pose_name: String = "menu_heroic") -> void:
	_showcase_pose = pose_name
	if _animator != null and pose_name != "":
		_animator.play_state(pose_name, 0, 0.0, 0.05)


func set_controls_enabled(enabled: bool) -> void:
	_controls_enabled = enabled
	if not enabled:
		_virtual_move = Vector2.ZERO
		_guard_held = false


func set_lock_target(target: Node3D) -> void:
	_lock_target = target


func set_ice_traction(slippery: bool) -> void:
	_ice_slippery = slippery


func set_virtual_move(vec: Vector2) -> void:
	if vec.length() > 1.0:
		_virtual_move = vec.normalized()
	else:
		_virtual_move = vec


func has_ink_energy(amount: float) -> bool:
	return ink_energy >= amount


func consume_ink_energy(amount: float) -> bool:
	if ink_energy < amount:
		return false
	ink_energy = maxf(0.0, ink_energy - amount)
	_emit_vitals(true)
	return true


func restore_ink_energy(amount: float) -> void:
	ink_energy = minf(max_ink_energy, ink_energy + maxf(amount, 0.0))
	_emit_vitals(true)


func aim(dir: Vector3) -> void:
	var flat := Vector3(dir.x, 0.0, dir.z)
	if flat.length_squared() < 0.0004:
		return
	facing = flat.normalized()
	rotation.y = atan2(-facing.x, -facing.z)
	if _model != null:
		_model.rotation.y = PI


func _orient_toward_lock_or_input() -> void:
	if _lock_target != null and is_instance_valid(_lock_target):
		var to_target: Vector3 = _lock_target.global_position - global_position
		to_target.y = 0.0
		if to_target.length_squared() > 0.04:
			aim(to_target)
			return
	var move_world: Vector3 = _get_world_move_dir()
	if move_world.length_squared() > 0.04:
		aim(move_world)


func request_light_attack() -> void:
	if not is_alive():
		return
	if parry_counter_ready and state not in ["hurt", "dead", "finisher"]:
		_start_parry_counter()
		return
	if state in ["light_attack", "heavy_attack", "parry_counter", "dodge", "shadow_lunge", "hurt", "finisher", "shadow_fusion"]:
		_queue_buffer("light_attack")
		return
	_start_light_attack()


func request_heavy_attack() -> void:
	if not is_alive():
		return
	if parry_counter_ready and state not in ["hurt", "dead", "finisher"]:
		_start_parry_counter()
		return
	if state in ["light_attack", "heavy_attack", "parry_counter", "dodge", "shadow_lunge", "hurt", "finisher", "shadow_fusion"]:
		_queue_buffer("heavy_attack")
		return
	if _try_contextual_finisher():
		return
	_start_heavy_attack()


func request_finisher() -> bool:
	if not is_alive() or state in ["hurt", "dead", "finisher"]:
		return false
	return _try_contextual_finisher(true)


func request_dodge() -> void:
	if not is_alive():
		return
	if state in ["hurt", "dead", "dodge", "finisher"]:
		_queue_buffer("dodge")
		return
	# Attack commitment: allow crisp dodge cancel only after hit window fires!
	if state in ["light_attack", "heavy_attack", "parry_counter"] and not _attack_hit_fired:
		_queue_buffer("dodge")
		return
	_start_dodge()


func request_jump() -> void:
	if not is_alive():
		return
	if state in ["light_attack", "heavy_attack", "parry_counter", "dodge", "hurt", "shadow_lunge", "finisher"]:
		_queue_buffer("jump")
		return
	_try_jump()


func set_guard_held(held: bool) -> void:
	if not is_alive():
		_guard_held = false
		return
	var was_held: bool = _guard_held
	_guard_held = held
	if held and not was_held:
		var can_cancel_guard: bool = state in ["idle", "move", "land", "guard"] or (state == "light_attack" and _attack_hit_fired)
		if can_cancel_guard:
			state = "guard"
			_parry_window_timer = PARRY_WINDOW_DURATION
			is_parry_window_active = true
			_orient_toward_lock_or_input()
	elif not held and state == "guard":
		state = "idle"
		_parry_window_timer = 0.0
		is_parry_window_active = false


func request_shadow_ability() -> void:
	if not is_alive():
		return
	if _shadow == null or not _shadow.can_stabilize_ink():
		_emit_toast("الظل غير متاح الآن", 2.2)
		return
	if _shadow_cooldown > 0.0:
		return
	if ink_energy < 24.0:
		_emit_toast("طاقة الحبر غير كافية", 1.8)
		return

	ink_energy = maxf(0.0, ink_energy - 24.0)
	_shadow_cooldown = 1.6
	_orient_toward_lock_or_input()
	state = "shadow_lunge"
	_state_timer = 0.28
	_shadow.trigger_shadow_lunge(global_position + Vector3(0.0, 0.95, 0.0), facing, [])
	_emit_vitals(true)


func trigger_shadow_fusion() -> bool:
	if not is_alive() or _fusion_active:
		return false
	if _shadow == null or not _shadow.can_stabilize_ink():
		_emit_toast("الظل غير متاح للاندماج", 2.0)
		return false
	if ink_energy < 40.0:
		_emit_toast("طاقة الحبر غير كافية للاندماج", 1.8)
		return false
	ink_energy = maxf(0.0, ink_energy - 40.0)
	_fusion_active = true
	_fusion_timer = FUSION_DURATION
	state = "shadow_fusion"
	_state_timer = 0.45
	_iframe_timer = maxf(_iframe_timer, 0.35)
	is_invulnerable = true
	if _animator != null:
		_animator.set_fusion_visual(true, 1.0)
	if _shadow.has_method("set_fusion_mode"):
		_shadow.call("set_fusion_mode", FUSION_DURATION)
	_emit_sfx("ink_solidify")
	_emit_haptic("boss_intro")
	_emit_vitals(true)
	return true


func request_interact() -> void:
	if not is_alive():
		return
	interact_requested.emit(global_position)
	_emit_sfx("ui_tap")


func take_hit(damage: float, knockback_dir: Vector3 = Vector3.ZERO, unblockable: bool = false, attacker: Node = null) -> bool:
	if not is_alive():
		return false

	# Dodge i-frames completely avoid incoming damage (+ Perfect Dodge bonus inside early window!).
	if _iframe_timer > 0.0 or is_invulnerable:
		if state == "dodge" and _dodge_elapsed <= PERFECT_DODGE_WINDOW and not _perfect_dodge_triggered:
			_perfect_dodge_triggered = true
			parry_counter_ready = true
			_parry_counter_timer = 0.95
			ink_energy = minf(max_ink_energy, ink_energy + 18.0)
			stamina = minf(max_stamina, stamina + 14.0)
			_parry_flash_timer = 0.22
			_emit_sfx("brush_draw")
			_emit_haptic("ink_draw")
			_emit_vitals(true)
		return false

	# Guard & timed Parry window check.
	if not unblockable and (state == "guard" or (_guard_held and _parry_window_timer > 0.0)):
		if _parry_window_timer > 0.0:
			_parry_window_timer = 0.0
			is_parry_window_active = false
			parry_counter_ready = true
			_parry_counter_timer = PARRY_COUNTER_WINDOW
			_parry_flash_timer = 0.30
			_parry_pose_timer = 0.22
			stamina = minf(max_stamina, stamina + 20.0)
			var ink_gain: float = 28.0 if _has_ability("barrier_parry") else 18.0
			ink_energy = minf(max_ink_energy, ink_energy + ink_gain)
			if _animator != null:
				_animator.trigger_hit_stop(0.06)
			_emit_sfx("parry_clang")
			_emit_haptic("parry")
			var bus: Node = _get_event_bus()
			if bus != null and bus.has_signal("parry_succeeded"):
				bus.emit_signal("parry_succeeded", global_position)
			if attacker != null and is_instance_valid(attacker) and attacker.has_method("on_parried"):
				attacker.call("on_parried")
			_emit_vitals(true)
			return false

		if stamina >= 10.0:
			stamina = maxf(0.0, stamina - 14.0)
			var block_kb := Vector3(knockback_dir.x, 0.0, knockback_dir.z)
			if block_kb.length_squared() > 0.001:
				_knockback_vel = block_kb.normalized() * 2.8
			_emit_sfx("parry_clang")
			_emit_haptic("ink_draw")
			_emit_vitals(true)
			return false

	# Protective Shadow intercepts one lethal hit if available (then enters Exhausted!).
	if damage >= health and _shadow != null and _shadow.has_method("intercept_lethal_hit"):
		if bool(_shadow.call("intercept_lethal_hit", global_position)):
			_iframe_timer = 0.55
			is_invulnerable = true
			_emit_toast("الظل تصدّى للضربة القاتلة", 2.0)
			_emit_sfx("ink_solidify")
			_emit_haptic("parry")
			return false

	# Hit connects.
	health = maxf(0.0, health - maxf(damage, 0.0))
	_guard_held = false
	_parry_window_timer = 0.0
	is_parry_window_active = false
	parry_counter_ready = false
	_parry_counter_timer = 0.0
	_buffered_action = ""
	_buffer_timer = 0.0

	var kb_flat := Vector3(knockback_dir.x, 0.0, knockback_dir.z)
	if kb_flat.length_squared() > 0.001:
		_knockback_vel = kb_flat.normalized() * 6.0
	else:
		_knockback_vel = -facing * 4.2

	if _animator != null:
		_animator.trigger_hit_flash(1.0)
		_animator.trigger_hit_stop(0.04)
	_emit_sfx("player_hurt")
	_emit_haptic("damage")
	_emit_vitals(true)

	if health <= 0.0:
		state = "dead"
		_state_timer = 0.0
		velocity = Vector3.ZERO
		died.emit()
	else:
		state = "hurt"
		_state_timer = 0.30

	return true


func restore() -> void:
	health = max_health
	ink_energy = max_ink_energy
	stamina = max_stamina
	state = "idle"
	_showcase_pose = ""
	velocity = Vector3.ZERO
	_knockback_vel = Vector3.ZERO
	_virtual_move = Vector2.ZERO
	_guard_held = false
	_state_timer = 0.0
	_attack_elapsed = 0.0
	_combo_index = 0
	_combo_reset_timer = 0.0
	_iframe_timer = 0.0
	is_invulnerable = false
	_parry_window_timer = 0.0
	is_parry_window_active = false
	parry_counter_ready = false
	_parry_counter_timer = 0.0
	_parry_pose_timer = 0.0
	_fusion_active = false
	_fusion_timer = 0.0
	_buffered_action = ""
	_buffer_timer = 0.0
	_shadow_cooldown = 0.0
	_air_time = 0.0
	_locomotion_burst_state = ""
	_locomotion_burst_timer = 0.0
	if _animator != null:
		_animator.set_fusion_visual(false, 0.0)
		_animator.set_vitals_ratios(1.0, 1.0)
		_animator.reset_bone_poses()
	_emit_vitals(true)


func _queue_buffer(action_name: String) -> void:
	_buffered_action = action_name
	_buffer_timer = INPUT_BUFFER_DURATION


func _consume_buffered_action() -> bool:
	if _buffered_action == "" or _buffer_timer <= 0.0:
		return false
	var act: String = _buffered_action
	_buffered_action = ""
	_buffer_timer = 0.0
	match act:
		"light_attack":
			if parry_counter_ready:
				_start_parry_counter()
			else:
				_start_light_attack()
			return true
		"heavy_attack":
			if parry_counter_ready:
				_start_parry_counter()
			elif not _try_contextual_finisher():
				_start_heavy_attack()
			return true
		"dodge":
			return _start_dodge()
		"jump":
			return _try_jump()
	return false


func _fusion_dmg_mult() -> float:
	return 1.35 if _fusion_active else 1.0


func _try_contextual_finisher(force_check: bool = false) -> bool:
	if not is_inside_tree():
		return false
	var best_enemy: Node3D = null
	var best_dist: float = 3.2 if force_check else 2.65
	for node in get_tree().get_nodes_in_group("enemies"):
		var en: Node3D = node as Node3D
		if en == null or not is_instance_valid(en):
			continue
		if en.has_method("is_alive") and not bool(en.call("is_alive")):
			continue
		var staggered: bool = en.has_method("get_state_name") and String(en.call("get_state_name")) == "STAGGER"
		if not staggered:
			continue
		var cur_hp: Variant = en.get("current_hp")
		var m_hp: Variant = en.get("max_hp")
		if not force_check and cur_hp != null and m_hp != null and float(cur_hp) > float(m_hp) * 0.35:
			continue
		var d: float = global_position.distance_to(en.global_position)
		if d < best_dist:
			best_dist = d
			best_enemy = en
	if best_enemy == null:
		return false
	aim(best_enemy.global_position - global_position)
	state = "finisher"
	_attack_elapsed = 0.0
	_attack_hit_fired = false
	_attack_kind = "finisher"
	_attack_duration = 0.72
	_attack_hit_time = 0.30
	_attack_damage = 90.0 * _fusion_dmg_mult()
	_attack_reach = 3.4
	_iframe_timer = maxf(_iframe_timer, 0.72)
	is_invulnerable = true
	_emit_haptic("heavy_impact")
	return true


func _start_light_attack() -> void:
	if stamina < 8.0:
		return
	stamina = maxf(0.0, stamina - 10.0)
	_orient_toward_lock_or_input()
	_combo_index = (_combo_index % 3) + 1
	_combo_reset_timer = 0.0
	state = "light_attack"
	_attack_elapsed = 0.0
	_attack_hit_fired = false

	match _combo_index:
		1:
			_attack_kind = "light_1"
			_attack_duration = 0.48
			_attack_hit_time = 0.17
			_attack_damage = 22.0 * _fusion_dmg_mult()
			_attack_reach = 2.55
		2:
			_attack_kind = "light_2"
			_attack_duration = 0.50
			_attack_hit_time = 0.18
			_attack_damage = 26.0 * _fusion_dmg_mult()
			_attack_reach = 2.65
		_:
			_attack_kind = "light_3"
			_attack_duration = 0.62
			_attack_hit_time = 0.23
			_attack_damage = 36.0 * _fusion_dmg_mult()
			_attack_reach = 2.95

	_emit_vitals(true)


func _start_heavy_attack() -> void:
	if stamina < 18.0:
		return
	stamina = maxf(0.0, stamina - 22.0)
	_orient_toward_lock_or_input()
	_combo_index = 0
	state = "heavy_attack"
	_attack_elapsed = 0.0
	_attack_hit_fired = false
	_attack_kind = "heavy"
	_attack_duration = 0.78
	_attack_hit_time = 0.34
	_attack_damage = (62.0 if _has_ability("heavy_cleave") else 48.0) * _fusion_dmg_mult()
	_attack_reach = 3.15
	_emit_vitals(true)


func _start_parry_counter() -> void:
	parry_counter_ready = false
	_parry_counter_timer = 0.0
	_orient_toward_lock_or_input()
	_combo_index = 0
	state = "parry_counter"
	_attack_elapsed = 0.0
	_attack_hit_fired = false
	_attack_kind = "parry_counter"
	_attack_duration = 0.44
	_attack_hit_time = 0.14
	_attack_damage = 55.0 * _fusion_dmg_mult()
	_attack_reach = 3.25
	_iframe_timer = maxf(_iframe_timer, 0.22)
	is_invulnerable = true
	_emit_vitals(true)


func _start_dodge() -> bool:
	if stamina < 14.0:
		return false
	stamina = maxf(0.0, stamina - 18.0)
	var move_world: Vector3 = _get_world_move_dir()
	_dodge_dir = move_world.normalized() if move_world.length_squared() > 0.02 else facing
	aim(_dodge_dir)
	var has_step: bool = _has_ability("shadow_step")
	state = "dodge"
	_dodge_elapsed = 0.0
	_perfect_dodge_triggered = false
	_state_timer = SHADOW_STEP_DURATION if has_step else DODGE_DURATION
	_iframe_timer = DODGE_IFRAME_DURATION + (0.06 if has_step else 0.0)
	is_invulnerable = true
	_combo_index = 0
	_emit_sfx("footstep")
	_emit_haptic("ink_draw")
	_emit_vitals(true)
	return true


func _try_jump() -> bool:
	if not is_on_floor() and _coyote_timer <= 0.0:
		return false
	velocity.y = JUMP_VELOCITY
	_coyote_timer = 0.0
	state = "jump"
	_emit_sfx("footstep")
	return true


func _get_world_move_dir() -> Vector3:
	if not _controls_enabled:
		return Vector3.ZERO
	var axes: Vector2 = _virtual_move
	if axes.length_squared() < 0.002:
		var kb := Vector2.ZERO
		if Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT):
			kb.x -= 1.0
		if Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT):
			kb.x += 1.0
		if Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP):
			kb.y -= 1.0
		if Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN):
			kb.y += 1.0
		if kb.length_squared() > 0.001:
			axes = kb.normalized()
			if not Input.is_physical_key_pressed(KEY_SHIFT):
				axes *= 0.78
	return Vector3(axes.x, 0.0, axes.y).rotated(Vector3.UP, camera_yaw)


func _physics_process(delta: float) -> void:
	if _buffer_timer > 0.0:
		_buffer_timer = maxf(0.0, _buffer_timer - delta)
		if _buffer_timer <= 0.0:
			_buffered_action = ""

	if _iframe_timer > 0.0:
		_iframe_timer = maxf(0.0, _iframe_timer - delta)
	is_invulnerable = _iframe_timer > 0.0 or state == "dead"

	if _parry_window_timer > 0.0:
		_parry_window_timer = maxf(0.0, _parry_window_timer - delta)
	is_parry_window_active = _parry_window_timer > 0.0

	if _parry_pose_timer > 0.0:
		_parry_pose_timer = maxf(0.0, _parry_pose_timer - delta)

	if _parry_counter_timer > 0.0:
		_parry_counter_timer = maxf(0.0, _parry_counter_timer - delta)
		if _parry_counter_timer <= 0.0:
			parry_counter_ready = false

	if _fusion_active:
		_fusion_timer -= delta
		if _fusion_timer <= 0.0:
			_fusion_active = false
			_fusion_timer = 0.0
			if _animator != null:
				_animator.set_fusion_visual(false, 0.0)
			if _shadow != null and _shadow.has_method("set_exhausted"):
				_shadow.call("set_exhausted", 5.0)
			_emit_toast("انقضى اندماج الظل", 1.8)

	if _shadow_cooldown > 0.0:
		_shadow_cooldown = maxf(0.0, _shadow_cooldown - delta)

	if _combo_reset_timer > 0.0:
		_combo_reset_timer = maxf(0.0, _combo_reset_timer - delta)
		if _combo_reset_timer <= 0.0:
			_combo_index = 0

	if _locomotion_burst_timer > 0.0:
		_locomotion_burst_timer = maxf(0.0, _locomotion_burst_timer - delta)
		if _locomotion_burst_timer <= 0.0:
			_locomotion_burst_state = ""

	if _parry_flash_timer > 0.0:
		_parry_flash_timer = maxf(0.0, _parry_flash_timer - delta)
		if _parry_flash_ring != null:
			_parry_flash_ring.visible = true
			var s: float = 0.85 + (0.30 - _parry_flash_timer) * 2.8
			_parry_flash_ring.scale = Vector3(s, s, s)
	elif _parry_flash_ring != null:
		_parry_flash_ring.visible = false

	if state == "dead":
		velocity.x = move_toward(velocity.x, 0.0, 14.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 14.0 * delta)
		if not is_on_floor():
			velocity.y -= GRAVITY * delta
		move_and_slide()
		_update_visual_state(0.0, delta)
		return

	var on_floor: bool = is_on_floor()
	if on_floor:
		if not _was_on_floor and _air_time > 0.34 and state in ["jump", "idle", "move"]:
			state = "land"
			_state_timer = 0.14
			_emit_sfx("footstep")
		_coyote_timer = 0.10
		_air_time = 0.0
	else:
		_coyote_timer = maxf(0.0, _coyote_timer - delta)
		_air_time += delta
		velocity.y -= GRAVITY * delta
	_was_on_floor = on_floor

	var move_vec: Vector3 = _get_world_move_dir()
	var move_mag: float = clampf(Vector2(move_vec.x, move_vec.z).length(), 0.0, 1.0)
	var moving_now: bool = move_mag > 0.08
	if on_floor and state in ["idle", "move"]:
		if moving_now and not _was_moving:
			_locomotion_burst_state = "start"
			_locomotion_burst_timer = 0.16
		elif not moving_now and _was_moving:
			_locomotion_burst_state = "stop"
			_locomotion_burst_timer = 0.18
		elif moving_now:
			var mv_n: Vector3 = move_vec.normalized()
			if _prev_move_dir.dot(mv_n) < -0.35:
				_locomotion_burst_state = "turn"
				_locomotion_burst_timer = 0.20
			_prev_move_dir = mv_n
	_was_moving = moving_now

	var planar_target := Vector3.ZERO
	var accel: float = 24.0
	var decel: float = 28.0
	if _ice_slippery:
		var has_anchor: bool = _has_ability("frost_anchor")
		accel = 13.5 if has_anchor else 7.5
		decel = 10.5 if has_anchor else 4.2
	elif not on_floor:
		accel = 10.0
		decel = 6.0

	match state:
		"light_attack", "heavy_attack", "parry_counter", "finisher":
			_attack_elapsed += delta
			var lunge_speed: float = 0.0
			if _attack_elapsed < _attack_hit_time:
				lunge_speed = 4.2 if state == "parry_counter" else (3.6 if state == "finisher" else (2.4 if _combo_index == 3 else 1.5))
			planar_target = facing * lunge_speed
			if not _attack_hit_fired and _attack_elapsed >= _attack_hit_time:
				_attack_hit_fired = true
				ink_energy = minf(max_ink_energy, ink_energy + 6.0)
				if _animator != null:
					_animator.trigger_hit_stop(0.055 if state in ["heavy_attack", "finisher"] else 0.032)
				_emit_sfx("sword_heavy" if state in ["heavy_attack", "finisher"] else "sword_light")
				if state in ["heavy_attack", "finisher"]:
					_emit_haptic("heavy_impact")
				slash_hit_window.emit(_attack_kind, _attack_damage, _attack_reach, facing)
				_emit_vitals(true)
			if _attack_hit_fired and _buffered_action == "dodge":
				_consume_buffered_action()
			elif _attack_elapsed >= _attack_duration:
				state = "idle"
				_combo_reset_timer = COMBO_RESET_WINDOW
				if not _consume_buffered_action() and _guard_held:
					state = "guard"

		"dodge":
			_dodge_elapsed += delta
			_state_timer -= delta
			var d_speed: float = SHADOW_STEP_SPEED if _has_ability("shadow_step") else DODGE_SPEED
			planar_target = _dodge_dir * d_speed
			accel = 60.0
			if _state_timer <= 0.0:
				state = "idle"
				if not _consume_buffered_action() and _guard_held:
					state = "guard"

		"shadow_lunge", "shadow_fusion":
			_state_timer -= delta
			planar_target = facing * (3.0 if state == "shadow_lunge" else 0.0)
			if _state_timer <= 0.0:
				state = "idle"
				_consume_buffered_action()

		"hurt":
			_state_timer -= delta
			planar_target = Vector3.ZERO
			if _state_timer <= 0.0:
				state = "idle"
				if not _consume_buffered_action() and _guard_held:
					state = "guard"

		"land":
			_state_timer -= delta
			planar_target = move_vec * (WALK_SPEED * 0.6)
			if _state_timer <= 0.0:
				state = "idle"
				_consume_buffered_action()

		"guard":
			if not _guard_held:
				state = "idle"
			else:
				planar_target = move_vec * GUARD_MOVE_SPEED
				if move_mag > 0.08:
					stamina = maxf(0.0, stamina - delta * 3.5)
				if _lock_target != null and is_instance_valid(_lock_target):
					aim(_lock_target.global_position - global_position)

		_:
			if _guard_held and on_floor:
				state = "guard"
				planar_target = move_vec * GUARD_MOVE_SPEED
			else:
				var target_speed: float = 0.0
				if move_mag > 0.85 or (move_mag > 0.05 and Input.is_physical_key_pressed(KEY_SHIFT)):
					target_speed = SPRINT_SPEED
				elif move_mag > 0.45:
					target_speed = lerpf(WALK_SPEED, RUN_SPEED, (move_mag - 0.45) / 0.40)
				elif move_mag > 0.05:
					target_speed = lerpf(WALK_SPEED * 0.5, WALK_SPEED, (move_mag - 0.05) / 0.40)
				planar_target = move_vec.normalized() * target_speed if move_mag > 0.05 else Vector3.ZERO
				if move_mag > 0.05:
					aim(move_vec)
				if not on_floor:
					state = "jump"
				else:
					state = "move" if move_mag > 0.05 else "idle"

	_knockback_vel = _knockback_vel.move_toward(Vector3.ZERO, 18.0 * delta)
	var cur_planar := Vector3(velocity.x, 0.0, velocity.z)
	var target_total := planar_target + _knockback_vel
	var rate: float = accel if target_total.length_squared() > cur_planar.length_squared() else decel
	var next_planar: Vector3 = cur_planar.move_toward(target_total, rate * delta)
	velocity.x = next_planar.x
	velocity.z = next_planar.z

	move_and_slide()

	if state not in ["light_attack", "heavy_attack", "parry_counter", "dodge", "guard", "finisher"]:
		stamina = minf(max_stamina, stamina + delta * 26.0)
	var ink_regen: float = 9.5 if _fusion_active else 6.5
	ink_energy = minf(max_ink_energy, ink_energy + delta * ink_regen)

	var horiz_speed: float = Vector2(velocity.x, velocity.z).length()
	if on_floor and state == "move" and horiz_speed > 1.2:
		_footstep_timer -= delta
		if _footstep_timer <= 0.0:
			_emit_sfx("footstep")
			_footstep_timer = clampf(0.46 - horiz_speed * 0.032, 0.24, 0.44)
	else:
		_footstep_timer = 0.08

	if global_position.y < FALL_DEATH_Y and state != "dead":
		health = 0.0
		state = "dead"
		_emit_vitals(true)
		died.emit()

	_vitals_emit_timer += delta
	if _vitals_emit_timer >= 0.08:
		_vitals_emit_timer = 0.0
		_emit_vitals(false)

	var speed_ratio: float = clampf(horiz_speed / SPRINT_SPEED, 0.0, 1.35)
	_update_visual_state(speed_ratio, delta)


func _resolve_anim_state(speed_ratio: float) -> String:
	if _showcase_pose != "" and not _controls_enabled and state == "idle":
		return _showcase_pose
	if _parry_pose_timer > 0.0 and state == "guard":
		return "parry"
	if state == "jump" and velocity.y < -0.6:
		return "fall"
	if state == "move":
		if _locomotion_burst_state != "":
			return _locomotion_burst_state
		if speed_ratio > 0.88:
			return "sprint"
		if speed_ratio > 0.48:
			return "run"
		return "walk"
	if state == "idle" and _locomotion_burst_state == "stop":
		return "stop"
	return state


func _update_visual_state(speed_ratio: float, delta: float) -> void:
	if _guard_visual != null:
		_guard_visual.visible = (state == "guard")
	if _animator != null:
		_animator.set_vitals_ratios(health / maxf(max_health, 1.0), stamina / maxf(max_stamina, 1.0))
		_animator.play_state(_resolve_anim_state(speed_ratio), _combo_index, speed_ratio, delta)
	if _shadow != null:
		_shadow.set_warrior_context(state, _combo_index)
