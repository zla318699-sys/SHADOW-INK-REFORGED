class_name ThirdPersonCamera
extends Node3D

## Smooth third-person action camera for SHADOW INK.
## Supports EXPLORATION, COMBAT, LOCK_ON, BOSS, and CONTEXTUAL framing modes,
## Layer-1-only wall collision avoidance, touch/mouse look delta, target lock-on,
## recenter behind warrior, and accessibility-aware trauma shake.

enum CameraMode {
	EXPLORATION,
	COMBAT,
	LOCK_ON,
	BOSS,
	CONTEXTUAL,
}

const MIN_PITCH := -0.24
const MAX_PITCH := 0.84
const WALL_MARGIN := 0.28
const BASE_LOOK_SENS := 0.0042

var _camera: Camera3D = null
var _follow_target: Node3D = null
var _lock_target: Node3D = null

var _mode: CameraMode = CameraMode.EXPLORATION
var _yaw: float = 0.0
var _pitch: float = 0.26
var _current_distance: float = 6.0
var _current_fov: float = 60.0
var _current_pivot: Vector3 = Vector3.ZERO
var _initialized: bool = false

var _trauma: float = 0.0
var _shake_clock: float = 0.0

var _contextual_focus: Vector3 = Vector3.ZERO
var _contextual_distance: float = 7.4
var _contextual_pitch: float = 0.24


func _ready() -> void:
	_ensure_camera()


func _ensure_camera() -> void:
	if _camera != null and is_instance_valid(_camera):
		return
	for child in get_children():
		if child is Camera3D:
			_camera = child as Camera3D
			break
	if _camera == null:
		_camera = Camera3D.new()
		_camera.name = "MainCamera3D"
		add_child(_camera)
	_camera.fov = _current_fov
	_camera.near = 0.1
	_camera.far = 180.0
	_camera.current = true


func _get_save_manager() -> Node:
	return get_node_or_null("/root/SaveManager")


func _get_camera_sensitivity() -> float:
	var save_mgr: Node = _get_save_manager()
	if save_mgr != null and save_mgr.has_method("get_setting"):
		return clampf(float(save_mgr.call("get_setting", "camera_sens", 1.0)), 0.35, 2.5)
	return 1.0


func _is_reduce_shake_enabled() -> bool:
	var save_mgr: Node = _get_save_manager()
	if save_mgr != null and save_mgr.has_method("get_setting"):
		return bool(save_mgr.call("get_setting", "reduce_shake", false))
	return false


func get_camera() -> Camera3D:
	_ensure_camera()
	return _camera


func get_yaw() -> float:
	return _yaw


func get_pitch() -> float:
	return _pitch


func set_follow_target(target: Node3D) -> void:
	_follow_target = target
	_initialized = false


func set_lock_target(target: Node3D) -> void:
	if target != null and is_instance_valid(target):
		_lock_target = target
		if _mode != CameraMode.BOSS and _mode != CameraMode.CONTEXTUAL:
			_mode = CameraMode.LOCK_ON
	else:
		_lock_target = null
		if _mode == CameraMode.LOCK_ON:
			_mode = CameraMode.EXPLORATION


func get_lock_target() -> Node3D:
	if _lock_target != null and not is_instance_valid(_lock_target):
		_lock_target = null
	return _lock_target


func set_mode(mode_name: String) -> void:
	var key: String = mode_name.to_upper().strip_edges()
	match key:
		"EXPLORATION":
			_mode = CameraMode.EXPLORATION
		"COMBAT":
			_mode = CameraMode.COMBAT
		"LOCK_ON":
			_mode = CameraMode.LOCK_ON
		"BOSS":
			_mode = CameraMode.BOSS
		"CONTEXTUAL":
			_mode = CameraMode.CONTEXTUAL
		_:
			_mode = CameraMode.EXPLORATION


func get_mode_name() -> String:
	match _mode:
		CameraMode.EXPLORATION:
			return "EXPLORATION"
		CameraMode.COMBAT:
			return "COMBAT"
		CameraMode.LOCK_ON:
			return "LOCK_ON"
		CameraMode.BOSS:
			return "BOSS"
		CameraMode.CONTEXTUAL:
			return "CONTEXTUAL"
	return "EXPLORATION"


func set_contextual_focus(world_pos: Vector3, distance: float = 7.4, pitch_override: float = 0.24) -> void:
	_contextual_focus = world_pos
	_contextual_distance = clampf(distance, 3.5, 16.0)
	_contextual_pitch = clampf(pitch_override, MIN_PITCH, MAX_PITCH)
	_mode = CameraMode.CONTEXTUAL


func apply_look_delta(delta_px: Vector2) -> void:
	var sens: float = _get_camera_sensitivity()
	_yaw -= delta_px.x * BASE_LOOK_SENS * sens
	_pitch = clampf(_pitch + delta_px.y * BASE_LOOK_SENS * sens, MIN_PITCH, MAX_PITCH)


func recenter_behind_target() -> void:
	if _follow_target == null or not is_instance_valid(_follow_target):
		return
	var facing_vec: Vector3 = Vector3.FORWARD
	if _follow_target.has_method("get_facing"):
		var f_var: Variant = _follow_target.call("get_facing")
		if f_var is Vector3:
			facing_vec = f_var
	else:
		facing_vec = -_follow_target.global_transform.basis.z
	facing_vec.y = 0.0
	if facing_vec.length_squared() > 0.001:
		facing_vec = facing_vec.normalized()
		_yaw = atan2(-facing_vec.x, -facing_vec.z)
	_pitch = 0.26


func add_trauma(amount: float) -> void:
	if _is_reduce_shake_enabled():
		_trauma = 0.0
		return
	_trauma = clampf(_trauma + maxf(amount, 0.0), 0.0, 1.0)


func snap_to_target() -> void:
	_ensure_camera()
	_initialized = false
	_update_camera_transform(1.0, true)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var mm: InputEventMouseMotion = event as InputEventMouseMotion
		apply_look_delta(mm.relative)


func _process(delta: float) -> void:
	_ensure_camera()
	_update_camera_transform(delta, false)


func _get_mode_params() -> Dictionary:
	match _mode:
		CameraMode.COMBAT:
			return {"dist": 6.7, "height": 2.30, "fov": 63.0, "shoulder": 0.42}
		CameraMode.LOCK_ON:
			return {"dist": 6.4, "height": 2.25, "fov": 62.0, "shoulder": 0.62}
		CameraMode.BOSS:
			return {"dist": 8.6, "height": 3.05, "fov": 66.0, "shoulder": 0.0}
		CameraMode.CONTEXTUAL:
			return {"dist": _contextual_distance, "height": 2.45, "fov": 58.0, "shoulder": 0.0}
		_:
			return {"dist": 6.0, "height": 2.05, "fov": 60.0, "shoulder": 0.34}


func _update_camera_transform(delta: float, instant: bool) -> void:
	if _camera == null:
		return

	# Auto-release invalid or defeated lock target.
	if _lock_target != null:
		if not is_instance_valid(_lock_target):
			_lock_target = null
			if _mode == CameraMode.LOCK_ON:
				_mode = CameraMode.EXPLORATION
		elif _lock_target.has_method("is_alive") and not bool(_lock_target.call("is_alive")):
			_lock_target = null
			if _mode == CameraMode.LOCK_ON:
				_mode = CameraMode.EXPLORATION

	var params: Dictionary = _get_mode_params()
	var target_dist: float = float(params.get("dist", 6.0))
	var target_height: float = float(params.get("height", 2.05))
	var target_fov: float = float(params.get("fov", 60.0))
	var shoulder_x: float = float(params.get("shoulder", 0.34))

	var base_pivot: Vector3 = global_position + Vector3(0.0, 1.35, 0.0)
	if _follow_target != null and is_instance_valid(_follow_target):
		base_pivot = _follow_target.global_position + Vector3(0.0, 1.38, 0.0)

	var look_target: Vector3 = base_pivot
	if _mode == CameraMode.CONTEXTUAL:
		look_target = base_pivot.lerp(_contextual_focus, 0.55)
		_pitch = lerpf(_pitch, _contextual_pitch, 1.0 if instant else clampf(delta * 5.0, 0.0, 1.0))
	elif _lock_target != null and (_mode == CameraMode.LOCK_ON or _mode == CameraMode.BOSS):
		var target_pos: Vector3 = _lock_target.global_position + Vector3(0.0, 1.25, 0.0)
		var to_enemy: Vector3 = target_pos - base_pivot
		var to_flat := Vector3(to_enemy.x, 0.0, to_enemy.z)
		if to_flat.length_squared() > 0.25:
			var desired_yaw: float = atan2(-to_flat.x, -to_flat.z)
			var yaw_blend: float = 1.0 if instant else (1.0 - exp(-7.5 * maxf(delta, 0.001)))
			_yaw = lerp_angle(_yaw, desired_yaw, yaw_blend)
		var focus_weight: float = 0.42 if _mode == CameraMode.BOSS else 0.34
		look_target = base_pivot.lerp(target_pos, focus_weight)

	var pivot_blend: float = 1.0 if (instant or not _initialized) else (1.0 - exp(-12.0 * maxf(delta, 0.001)))
	_current_pivot = _current_pivot.lerp(base_pivot, pivot_blend) if _initialized else base_pivot
	_initialized = true

	var local_offset := Vector3(
		shoulder_x,
		target_height + sin(_pitch) * target_dist * 0.52,
		cos(_pitch) * target_dist
	)
	var rotated_offset: Vector3 = local_offset.rotated(Vector3.UP, _yaw)
	var desired_pos: Vector3 = _current_pivot + rotated_offset
	var desired_len: float = rotated_offset.length()

	# Raycast collision avoidance strictly against Layer 1 (Terrain).
	var safe_dist: float = desired_len
	if is_inside_tree() and get_world_3d() != null:
		var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
		if space != null:
			var ray_q := PhysicsRayQueryParameters3D.create(_current_pivot, desired_pos, 1)
			var hit: Dictionary = space.intersect_ray(ray_q)
			if not hit.is_empty():
				var hp_var: Variant = hit.get("position", desired_pos)
				var hit_pos: Vector3 = hp_var if hp_var is Vector3 else desired_pos
				safe_dist = maxf(1.2, _current_pivot.distance_to(hit_pos) - WALL_MARGIN)

	var dist_speed: float = 22.0 if safe_dist < _current_distance else 8.0
	var dist_blend: float = 1.0 if instant else (1.0 - exp(-dist_speed * maxf(delta, 0.001)))
	_current_distance = lerpf(_current_distance, safe_dist, dist_blend)

	var final_dir: Vector3 = rotated_offset.normalized() if desired_len > 0.001 else Vector3(0.0, 0.3, 1.0).normalized()
	var final_pos: Vector3 = _current_pivot + final_dir * _current_distance

	# Trauma-based subtle camera shake respecting accessibility reduce_shake setting.
	var shake_offset := Vector3.ZERO
	if _trauma > 0.0:
		_shake_clock += delta * 28.0
		_trauma = maxf(0.0, _trauma - delta * 1.9)
		if not _is_reduce_shake_enabled():
			var shake_mag: float = _trauma * _trauma * 0.24
			shake_offset = Vector3(
				sin(_shake_clock * 1.7) * shake_mag,
				cos(_shake_clock * 2.3) * shake_mag * 0.85,
				sin(_shake_clock * 1.1) * shake_mag * 0.4
			)

	_camera.global_position = final_pos + shake_offset
	if _camera.global_position.distance_to(look_target) > 0.05:
		_camera.look_at(look_target, Vector3.UP)

	var fov_blend: float = 1.0 if instant else (1.0 - exp(-6.0 * maxf(delta, 0.001)))
	_current_fov = lerpf(_current_fov, target_fov, fov_blend)
	_camera.fov = _current_fov
