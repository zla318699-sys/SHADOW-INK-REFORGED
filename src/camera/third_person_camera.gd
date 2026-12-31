class_name ThirdPersonCamera
extends Node3D

## Smooth third-person action camera for SHADOW INK — REFORGED.
## Supports EXPLORATION, COMBAT, LOCK_ON, BOSS (low wide heroic frame for 2.75m Arvan/Dragon),
## CONTEXTUAL / CINEMATIC, and Main Menu live diorama override.

enum CameraMode {
	EXPLORATION,
	COMBAT,
	LOCK_ON,
	BOSS,
	CONTEXTUAL,
}

const MIN_PITCH := -0.26
const MAX_PITCH := 0.84
const WALL_MARGIN := 0.28
const BASE_LOOK_SENS := 0.0042

var _camera: Camera3D = null
var _follow_target: Node3D = null
var _lock_target: Node3D = null

var _mode: CameraMode = CameraMode.EXPLORATION
var _yaw: float = 0.0
var _pitch: float = 0.24
var _current_distance: float = 6.2
var _current_fov: float = 60.0
var _current_pivot: Vector3 = Vector3.ZERO
var _initialized: bool = false

var _trauma: float = 0.0
var _shake_clock: float = 0.0

var _contextual_focus: Vector3 = Vector3.ZERO
var _contextual_distance: float = 7.4
var _contextual_pitch: float = 0.24

var _diorama_override: bool = false
var _diorama_pos: Vector3 = Vector3.ZERO
var _diorama_look: Vector3 = Vector3.ZERO
var _diorama_fov: float = 48.0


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
	_camera.far = 220.0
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
		if bool(save_mgr.call("get_setting", "reduce_shake", false)):
			return true
		return not bool(save_mgr.call("get_setting", "camera_shake", true))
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
		"CONTEXTUAL", "CINEMATIC":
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
	_contextual_distance = clampf(distance, 3.5, 18.0)
	_contextual_pitch = clampf(pitch_override, MIN_PITCH, MAX_PITCH)
	_mode = CameraMode.CONTEXTUAL


func set_menu_diorama_view(cam_pos: Vector3, look_target: Vector3, fov: float = 48.0) -> void:
	_ensure_camera()
	_diorama_override = true
	_diorama_pos = cam_pos
	_diorama_look = look_target
	_diorama_fov = fov
	if _camera != null:
		_camera.global_position = cam_pos
		if cam_pos.distance_to(look_target) > 0.05:
			_camera.look_at(look_target, Vector3.UP)
		_camera.fov = fov


func clear_menu_diorama_view() -> void:
	_diorama_override = false


func apply_look_delta(delta_px: Vector2) -> void:
	if _diorama_override:
		return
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
	_pitch = 0.24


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
	if not _diorama_override and event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var mm: InputEventMouseMotion = event as InputEventMouseMotion
		apply_look_delta(mm.relative)


func _process(delta: float) -> void:
	_ensure_camera()
	if _diorama_override:
		_camera.global_position = _diorama_pos
		if _diorama_pos.distance_to(_diorama_look) > 0.05:
			_camera.look_at(_diorama_look, Vector3.UP)
		_camera.fov = _diorama_fov
		return
	_update_camera_transform(delta, false)


func _get_mode_params() -> Dictionary:
	match _mode:
		CameraMode.COMBAT:
			return {"dist": 6.8, "height": 2.22, "fov": 63.0, "shoulder": 0.42}
		CameraMode.LOCK_ON:
			return {"dist": 6.5, "height": 2.18, "fov": 62.0, "shoulder": 0.62}
		CameraMode.BOSS:
			# Lower & wider heroic angle so 2.75m Arvan & the 14-bone Dragon tower dramatically!
			return {"dist": 9.4, "height": 2.35, "fov": 68.0, "shoulder": 0.0}
		CameraMode.CONTEXTUAL:
			return {"dist": _contextual_distance, "height": 2.40, "fov": 56.0, "shoulder": 0.0}
		_:
			return {"dist": 6.2, "height": 2.08, "fov": 60.0, "shoulder": 0.34}


func _update_camera_transform(delta: float, instant: bool) -> void:
	if _camera == null:
		return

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
	var target_dist: float = float(params.get("dist", 6.2))
	var target_height: float = float(params.get("height", 2.08))
	var target_fov: float = float(params.get("fov", 60.0))
	var shoulder_x: float = float(params.get("shoulder", 0.34))

	var base_pivot: Vector3 = global_position + Vector3(0.0, 1.38, 0.0)
	if _follow_target != null and is_instance_valid(_follow_target):
		base_pivot = _follow_target.global_position + Vector3(0.0, 1.40, 0.0)

	var look_target: Vector3 = base_pivot
	if _mode == CameraMode.CONTEXTUAL:
		look_target = base_pivot.lerp(_contextual_focus, 0.58)
		_pitch = lerpf(_pitch, _contextual_pitch, 1.0 if instant else clampf(delta * 5.0, 0.0, 1.0))
	elif _lock_target != null and (_mode == CameraMode.LOCK_ON or _mode == CameraMode.BOSS):
		var target_pos: Vector3 = _lock_target.global_position + Vector3(0.0, 1.75 if _mode == CameraMode.BOSS else 1.25, 0.0)
		var to_enemy: Vector3 = target_pos - base_pivot
		var to_flat := Vector3(to_enemy.x, 0.0, to_enemy.z)
		if to_flat.length_squared() > 0.25:
			var desired_yaw: float = atan2(-to_flat.x, -to_flat.z)
			var yaw_blend: float = 1.0 if instant else (1.0 - exp(-7.5 * maxf(delta, 0.001)))
			_yaw = lerp_angle(_yaw, desired_yaw, yaw_blend)
		look_target = base_pivot.lerp(target_pos, 0.46 if _mode == CameraMode.BOSS else 0.34)

	var pivot_blend: float = 1.0 if (instant or not _initialized) else (1.0 - exp(-12.0 * maxf(delta, 0.001)))
	_current_pivot = _current_pivot.lerp(base_pivot, pivot_blend) if _initialized else base_pivot
	_initialized = true

	var local_offset := Vector3(shoulder_x, target_height + sin(_pitch) * target_dist * 0.48, cos(_pitch) * target_dist)
	var rotated_offset: Vector3 = local_offset.rotated(Vector3.UP, _yaw)
	var desired_pos: Vector3 = _current_pivot + rotated_offset
	var desired_len: float = rotated_offset.length()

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

	var shake_offset := Vector3.ZERO
	if _trauma > 0.0:
		_shake_clock += delta * 28.0
		_trauma = maxf(0.0, _trauma - delta * 1.9)
		if not _is_reduce_shake_enabled():
			var shake_mag: float = _trauma * _trauma * 0.22
			shake_offset = Vector3(sin(_shake_clock * 1.7) * shake_mag, cos(_shake_clock * 2.3) * shake_mag * 0.85, sin(_shake_clock * 1.1) * shake_mag * 0.4)

	_camera.global_position = final_pos + shake_offset
	if _camera.global_position.distance_to(look_target) > 0.05:
		_camera.look_at(look_target, Vector3.UP)

	var fov_blend: float = 1.0 if instant else (1.0 - exp(-6.0 * maxf(delta, 0.001)))
	_current_fov = lerpf(_current_fov, target_fov, fov_blend)
	_camera.fov = _current_fov
