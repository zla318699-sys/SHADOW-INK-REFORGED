class_name WarriorAnimator
extends Node

## Drives AnimationPlayer clips (Idle, Run, InkSlash) with layered additive
## Skeleton3D bone pose offsets across all 21 REFORGED animation states on the
## 23-bone Shadow_Ink_Warrior_Phase0.glb rig, plus sculptural BoneAttachment3D gear.
## Runs strictly after AnimationPlayer (process_priority = animator.process_priority + 1)
## and cleanly restores Forearm.R and all warrior bones to pure Idle.

const DENSE_INK_SHADER_PATH := "res://assets/shaders/dense_black_ink.gdshader"
const BLEED_NOISE_PATH := "res://assets/textures/ink_bleed_noise.png"

const WARRIOR_BONE_NAMES: PackedStringArray = [
	"Hips",
	"Spine",
	"Chest",
	"Head",
	"Scarf",
	"UpperArm.L",
	"Forearm.L",
	"Hand.L",
	"UpperArm.R",
	"Forearm.R",
	"Hand.R",
	"Thigh.L",
	"Shin.L",
	"Foot.L",
	"Thigh.R",
	"Shin.R",
	"Foot.R",
]

const BONE_HIPS := 0
const BONE_SPINE := 1
const BONE_CHEST := 2
const BONE_HEAD := 3
const BONE_SCARF := 4
const BONE_UPPER_ARM_L := 5
const BONE_FOREARM_L := 6
const BONE_HAND_L := 7
const BONE_UPPER_ARM_R := 8
const BONE_FOREARM_R := 9
const BONE_HAND_R := 10
const BONE_THIGH_L := 11
const BONE_SHIN_L := 12
const BONE_FOOT_L := 13
const BONE_THIGH_R := 14
const BONE_SHIN_R := 15
const BONE_FOOT_R := 16

const SUPPORTED_STATES: PackedStringArray = [
	"idle", "walk", "run", "sprint", "start", "stop", "turn",
	"jump", "fall", "land", "dodge",
	"light_attack", "attack_1", "attack_2", "attack_3", "heavy_attack",
	"guard", "parry", "counterattack", "parry_counter",
	"hit", "hurt", "stagger", "knockdown", "recovery",
	"finisher", "shadow_fusion", "shadow_lunge", "menu_heroic", "dead",
]

var _model_root: Node3D = null
var _animator: AnimationPlayer = null
var _skeleton: Skeleton3D = null
var _warrior_mesh: MeshInstance3D = null
var _warrior_ink_mat: ShaderMaterial = null
var _rig_parts: Dictionary = {}

var _bone_ids: PackedInt32Array = PackedInt32Array()
var _cur_rot: Array[Quaternion] = []
var _tgt_rot: Array[Quaternion] = []
var _applied_rot: Array[Quaternion] = []
var _cur_pos: Array[Vector3] = []
var _tgt_pos: Array[Vector3] = []
var _applied_pos: Array[Vector3] = []

var _current_state: String = "idle"
var _current_attack_index: int = 0
var _speed_ratio: float = 0.0
var _state_time: float = 0.0
var _idle_clock: float = 0.0
var _state_updated_this_frame: bool = false
var _hit_flash: float = 0.0
var _hit_stop_left: float = 0.0
var _last_clip: StringName = &"Idle"
var _hp_ratio: float = 1.0
var _stamina_ratio: float = 1.0
var _fusion_active: bool = false
var _fusion_amount: float = 0.0


func setup(model_root: Node3D) -> void:
	_model_root = model_root
	_animator = null
	_skeleton = null
	_warrior_mesh = null
	_warrior_ink_mat = null
	_rig_parts = {}

	if _model_root == null:
		return

	var anim_nodes: Array[Node] = _model_root.find_children("*", "AnimationPlayer", true, false)
	if not anim_nodes.is_empty():
		_animator = anim_nodes[0] as AnimationPlayer

	var skel_nodes: Array[Node] = _model_root.find_children("*", "Skeleton3D", true, false)
	if not skel_nodes.is_empty():
		_skeleton = skel_nodes[0] as Skeleton3D

	var mesh_nodes: Array[Node] = _model_root.find_children("*", "MeshInstance3D", true, false)
	for node in mesh_nodes:
		var mi: MeshInstance3D = node as MeshInstance3D
		if mi != null and mi.name.contains("Warrior"):
			_warrior_mesh = mi
			break

	_apply_dense_ink_material()
	_init_bone_tables()

	# Attach sculptural mythic armor, hat, cloak, scarf, bracers, greaves & reed-nib blade.
	if _skeleton != null:
		var mat_for_rig: Material = _warrior_ink_mat if _warrior_ink_mat != null else _warrior_mesh.material_override if _warrior_mesh != null else null
		if mat_for_rig != null:
			_rig_parts = WarriorVisualRig.build_and_attach(_skeleton, mat_for_rig)

	if _animator != null:
		process_priority = _animator.process_priority + 1
		for loop_clip in ["Idle", "Run"]:
			if _animator.has_animation(loop_clip):
				var anim: Animation = _animator.get_animation(loop_clip)
				if anim != null:
					anim.loop_mode = Animation.LOOP_LINEAR
		if _animator.has_animation("InkSlash"):
			var slash_anim: Animation = _animator.get_animation("InkSlash")
			if slash_anim != null:
				slash_anim.loop_mode = Animation.LOOP_NONE
		if _animator.has_animation("Idle"):
			_animator.play(&"Idle")
			_last_clip = &"Idle"
			_animator.advance(0.0)


func _apply_dense_ink_material() -> void:
	if _warrior_mesh == null:
		return
	if ResourceLoader.exists(DENSE_INK_SHADER_PATH):
		var shader_res: Resource = load(DENSE_INK_SHADER_PATH)
		if shader_res is Shader:
			var mat := ShaderMaterial.new()
			mat.shader = shader_res as Shader
			# Matte exclusive #0D0D0F carbon ink with soft paper rim for silhouette separation.
			mat.set_shader_parameter("ink_core", Color(0.051, 0.051, 0.059, 1.0))
			mat.set_shader_parameter("ink_rim", Color(0.55, 0.56, 0.52, 1.0))
			mat.set_shader_parameter("flow_speed", 1.55)
			mat.set_shader_parameter("edge_wobble", 0.009)
			mat.set_shader_parameter("hit_flash", 0.0)
			mat.set_shader_parameter("dissolve", 0.0)
			mat.set_shader_parameter("wisp_amplitude", 0.085)
			if ResourceLoader.exists(BLEED_NOISE_PATH):
				mat.set_shader_parameter("ink_bleed_noise", load(BLEED_NOISE_PATH))
			_warrior_ink_mat = mat
			_warrior_mesh.material_override = mat
			return
	var fallback := StandardMaterial3D.new()
	fallback.albedo_color = Color(0.051, 0.051, 0.059, 1.0)
	fallback.roughness = 0.95
	fallback.metallic = 0.0
	_warrior_mesh.material_override = fallback


func _init_bone_tables() -> void:
	var count: int = WARRIOR_BONE_NAMES.size()
	_bone_ids.resize(count)
	_cur_rot.clear()
	_tgt_rot.clear()
	_applied_rot.clear()
	_cur_pos.clear()
	_tgt_pos.clear()
	_applied_pos.clear()

	for i in range(count):
		var b_idx: int = -1
		if _skeleton != null:
			b_idx = _skeleton.find_bone(WARRIOR_BONE_NAMES[i])
		_bone_ids[i] = b_idx
		_cur_rot.append(Quaternion.IDENTITY)
		_tgt_rot.append(Quaternion.IDENTITY)
		_applied_rot.append(Quaternion.IDENTITY)
		_cur_pos.append(Vector3.ZERO)
		_tgt_pos.append(Vector3.ZERO)
		_applied_pos.append(Vector3.ZERO)


func get_skeleton() -> Skeleton3D:
	return _skeleton


func get_animator() -> AnimationPlayer:
	return _animator


func get_ink_material() -> ShaderMaterial:
	return _warrior_ink_mat


func get_current_state() -> String:
	return _current_state


func get_active_clip() -> StringName:
	return _last_clip


func get_bone_index(bone_name: String) -> int:
	if _skeleton == null:
		return -1
	return _skeleton.find_bone(bone_name)


func get_supported_states() -> PackedStringArray:
	return SUPPORTED_STATES


func trigger_hit_flash(intensity: float = 1.0) -> void:
	_hit_flash = clampf(intensity, 0.0, 1.0)


func trigger_hit_stop(duration: float = 0.045) -> void:
	_hit_stop_left = maxf(_hit_stop_left, clampf(duration, 0.0, 0.12))


func set_vitals_ratios(hp_ratio: float, stamina_ratio: float) -> void:
	_hp_ratio = clampf(hp_ratio, 0.0, 1.0)
	_stamina_ratio = clampf(stamina_ratio, 0.0, 1.0)


func set_fusion_visual(active: bool, amount: float = 1.0) -> void:
	_fusion_active = active
	_fusion_amount = clampf(amount, 0.0, 1.0) if active else 0.0
	if _warrior_ink_mat != null:
		_warrior_ink_mat.set_shader_parameter("wisp_amplitude", lerpf(0.085, 0.19, _fusion_amount))
		_warrior_ink_mat.set_shader_parameter("flow_speed", lerpf(1.55, 2.85, _fusion_amount))
		_warrior_ink_mat.set_shader_parameter("ink_rim", Color(0.55, 0.56, 0.52, 1.0).lerp(Color(0.95, 0.92, 0.84, 1.0), _fusion_amount * 0.65))


func reset_bone_poses() -> void:
	_current_state = "idle"
	_current_attack_index = 0
	_speed_ratio = 0.0
	_state_time = 0.0
	_hit_stop_left = 0.0
	for i in range(_bone_ids.size()):
		_cur_rot[i] = Quaternion.IDENTITY
		_tgt_rot[i] = Quaternion.IDENTITY
		_applied_rot[i] = Quaternion.IDENTITY
		_cur_pos[i] = Vector3.ZERO
		_tgt_pos[i] = Vector3.ZERO
		_applied_pos[i] = Vector3.ZERO
	if _animator != null and _animator.has_animation("Idle"):
		_animator.speed_scale = 1.0
		_animator.play(&"Idle", 0.0)
		_last_clip = &"Idle"
		_animator.advance(0.0)


func play_state(state_name: String, attack_index: int, speed_ratio: float, delta: float) -> void:
	var normalized: String = state_name.to_lower()
	var dt: float = clampf(delta, 0.0, 0.2)
	var state_changed: bool = (normalized != _current_state) or (
		(normalized == "light_attack" or normalized == "attack") and attack_index != _current_attack_index
	)

	if state_changed:
		_current_state = normalized
		_current_attack_index = attack_index
		_state_time = 0.0
		_trigger_base_clip(normalized, attack_index, speed_ratio)
	else:
		_state_time += dt

	_idle_clock += dt
	_speed_ratio = clampf(speed_ratio, 0.0, 1.6)
	_update_clip_playback(normalized, _speed_ratio)
	_compute_target_offsets(normalized, attack_index, _speed_ratio, _state_time)
	_apply_injury_exhaustion_overlay(normalized)
	_blend_offsets(dt, normalized == "idle" and _hp_ratio >= 0.30 and _stamina_ratio >= 0.20 and not _fusion_active)
	_state_updated_this_frame = true

	if normalized == "idle" and _animator != null and not is_inside_tree():
		_apply_offsets_to_skeleton()


func _trigger_base_clip(state_name: String, attack_index: int, speed_ratio: float) -> void:
	if _animator == null:
		return

	match state_name:
		"idle", "menu_heroic":
			_animator.speed_scale = 1.0
			if _animator.has_animation("Idle"):
				_animator.play(&"Idle", 0.14)
				_last_clip = &"Idle"
		"move", "walk", "run", "sprint", "start", "stop", "turn":
			if _animator.has_animation("Run"):
				_animator.play(&"Run", 0.10 if state_name == "start" else 0.12)
				_last_clip = &"Run"
			_animator.speed_scale = _matched_stride_scale(state_name, speed_ratio)
		"light_attack", "attack", "attack_1", "attack_2", "attack_3":
			var eff_idx: int = attack_index
			if state_name == "attack_1":
				eff_idx = 1
			elif state_name == "attack_2":
				eff_idx = 2
			elif state_name == "attack_3":
				eff_idx = 3
			if _animator.has_animation("InkSlash"):
				var slash_len: float = _animator.get_animation("InkSlash").length
				var target_dur: float = 0.48
				if eff_idx == 2:
					target_dur = 0.50
				elif eff_idx >= 3:
					target_dur = 0.62
				var spd: float = slash_len / maxf(target_dur, 0.1)
				_animator.stop()
				_animator.speed_scale = 1.0
				if eff_idx == 2:
					_animator.play(&"InkSlash", 0.05, -spd, true)
				else:
					_animator.play(&"InkSlash", 0.05, spd, false)
				_last_clip = &"InkSlash"
		"heavy_attack":
			if _animator.has_animation("InkSlash"):
				var heavy_len: float = _animator.get_animation("InkSlash").length
				_animator.stop()
				_animator.speed_scale = 1.0
				_animator.play(&"InkSlash", 0.08, heavy_len / 0.78, false)
				_last_clip = &"InkSlash"
		"finisher":
			if _animator.has_animation("InkSlash"):
				var fin_len: float = _animator.get_animation("InkSlash").length
				_animator.stop()
				_animator.speed_scale = 1.0
				_animator.play(&"InkSlash", 0.06, fin_len / 0.72, false)
				_last_clip = &"InkSlash"
		"parry_counter", "counterattack":
			if _animator.has_animation("InkSlash"):
				var pc_len: float = _animator.get_animation("InkSlash").length
				_animator.stop()
				_animator.speed_scale = 1.0
				_animator.play(&"InkSlash", 0.03, pc_len / 0.42, false)
				_last_clip = &"InkSlash"
		"shadow_lunge":
			if _animator.has_animation("InkSlash"):
				var sl_len: float = _animator.get_animation("InkSlash").length
				_animator.stop()
				_animator.speed_scale = 1.0
				_animator.play(&"InkSlash", 0.04, sl_len / 0.36, false)
				_last_clip = &"InkSlash"
		"dodge":
			if _animator.has_animation("Run"):
				_animator.play(&"Run", 0.05)
				_last_clip = &"Run"
			_animator.speed_scale = 1.65
		_:
			_animator.speed_scale = 1.0
			if _animator.has_animation("Idle"):
				_animator.play(&"Idle", 0.08)
				_last_clip = &"Idle"


func _matched_stride_scale(state_name: String, speed_ratio: float) -> float:
	if state_name == "stop":
		return 0.45
	if state_name == "turn":
		return 0.90
	if state_name == "walk":
		return clampf(0.72 + speed_ratio * 0.40, 0.72, 1.05)
	if state_name == "sprint":
		return clampf(1.18 + speed_ratio * 0.32, 1.15, 1.55)
	return clampf(0.76 + speed_ratio * 0.65, 0.74, 1.52)


func _update_clip_playback(state_name: String, speed_ratio: float) -> void:
	if _animator == null:
		return
	if _hit_stop_left > 0.0:
		_animator.speed_scale = 0.04
		return
	if state_name in ["move", "walk", "run", "sprint", "start", "stop", "turn"]:
		if _animator.current_animation != &"Run" and _animator.has_animation("Run"):
			_animator.play(&"Run", 0.12)
			_last_clip = &"Run"
		_animator.speed_scale = _matched_stride_scale(state_name, speed_ratio)
	elif state_name in ["idle", "menu_heroic"]:
		if (not _animator.is_playing() or _animator.current_animation != &"Idle") and _animator.has_animation("Idle"):
			_animator.speed_scale = 1.0
			_animator.play(&"Idle", 0.14)
			_last_clip = &"Idle"


func _clear_targets() -> void:
	for i in range(_tgt_rot.size()):
		_tgt_rot[i] = Quaternion.IDENTITY
		_tgt_pos[i] = Vector3.ZERO


func _set_rot(slot: int, euler_deg: Vector3) -> void:
	if slot < 0 or slot >= _tgt_rot.size():
		return
	_tgt_rot[slot] = Quaternion.from_euler(Vector3(
		deg_to_rad(euler_deg.x),
		deg_to_rad(euler_deg.y),
		deg_to_rad(euler_deg.z)
	))


func _add_rot(slot: int, euler_deg: Vector3) -> void:
	if slot < 0 or slot >= _tgt_rot.size():
		return
	var dq := Quaternion.from_euler(Vector3(
		deg_to_rad(euler_deg.x),
		deg_to_rad(euler_deg.y),
		deg_to_rad(euler_deg.z)
	))
	_tgt_rot[slot] = (_tgt_rot[slot] * dq).normalized()


func _set_pos(slot: int, offset: Vector3) -> void:
	if slot < 0 or slot >= _tgt_pos.size():
		return
	_tgt_pos[slot] = offset


func _apply_injury_exhaustion_overlay(state_name: String) -> void:
	if state_name in ["dead", "defeated", "knockdown", "menu_heroic", "finisher", "shadow_fusion"]:
		return
	var exh: float = clampf((0.20 - _stamina_ratio) / 0.20, 0.0, 1.0)
	var inj: float = clampf((0.30 - _hp_ratio) / 0.30, 0.0, 1.0)
	if exh > 0.01:
		var pant: float = sin(_idle_clock * 5.2) * exh
		_add_rot(BONE_SPINE, Vector3(13.0 * exh + 2.5 * pant, 0.0, 0.0))
		_add_rot(BONE_CHEST, Vector3(8.0 * exh, 0.0, 0.0))
		_add_rot(BONE_HEAD, Vector3(8.0 * exh, 0.0, 0.0))
		_add_rot(BONE_UPPER_ARM_R, Vector3(10.0 * exh, 0.0, 8.0 * exh))
	elif inj > 0.01:
		_add_rot(BONE_SPINE, Vector3(8.0 * inj, -5.0 * inj, 6.0 * inj))
		_add_rot(BONE_HEAD, Vector3(4.0 * inj, 4.0 * inj, 0.0))
		_add_rot(BONE_UPPER_ARM_L, Vector3(-12.0 * inj, 14.0 * inj, 0.0))
	if _fusion_active:
		_add_rot(BONE_SCARF, Vector3(24.0 * _fusion_amount, sin(_idle_clock * 9.0) * 18.0 * _fusion_amount, 0.0))


func _compute_target_offsets(state_name: String, attack_index: int, speed_ratio: float, t: float) -> void:
	_clear_targets()

	match state_name:
		"idle":
			# Clean base Idle (Forearm.R strictly neutral) with subtle alive breathing variation after 5s.
			var breath: float = sin(_idle_clock * 1.9) * 1.4
			_set_rot(BONE_SCARF, Vector3(4.0 + breath * 2.2, sin(_idle_clock * 1.4) * 6.0, 0.0))
			if _idle_clock > 5.0 and fmod(_idle_clock, 9.0) > 6.4:
				var look_w: float = sin(clampf((fmod(_idle_clock, 9.0) - 6.4) / 2.6, 0.0, 1.0) * PI)
				_set_rot(BONE_HEAD, Vector3(0.0, -14.0 * look_w, 0.0))

		"menu_heroic":
			var wind: float = sin(t * 2.2)
			_set_pos(BONE_HIPS, Vector3(0.0, -0.04, 0.0))
			_set_rot(BONE_SPINE, Vector3(4.0, -14.0, 0.0))
			_set_rot(BONE_CHEST, Vector3(2.0, -18.0, 0.0))
			_set_rot(BONE_HEAD, Vector3(-4.0, 18.0, 0.0))
			_set_rot(BONE_UPPER_ARM_R, Vector3(12.0, -16.0, -14.0))
			_set_rot(BONE_FOREARM_R, Vector3(-14.0, 0.0, 0.0))
			_set_rot(BONE_UPPER_ARM_L, Vector3(-8.0, 10.0, 14.0))
			_set_rot(BONE_SCARF, Vector3(26.0 + wind * 8.0, -28.0 + wind * 10.0, 10.0))

		"start":
			var push: float = sin(clampf(t / 0.18, 0.0, 1.0) * PI)
			_set_pos(BONE_HIPS, Vector3(0.0, -0.06 * push, 0.08 * push))
			_set_rot(BONE_SPINE, Vector3(16.0 * push, 0.0, 0.0))
			_set_rot(BONE_CHEST, Vector3(10.0 * push, 0.0, 0.0))
			_set_rot(BONE_SCARF, Vector3(28.0 * push, 0.0, 0.0))

		"stop":
			var skid: float = sin(clampf(t / 0.20, 0.0, 1.0) * PI)
			_set_pos(BONE_HIPS, Vector3(0.0, -0.10 * skid, -0.05 * skid))
			_set_rot(BONE_SPINE, Vector3(-14.0 * skid, 8.0 * skid, 0.0))
			_set_rot(BONE_SCARF, Vector3(-18.0 * skid, 14.0 * skid, 0.0))

		"turn":
			var piv: float = sin(clampf(t / 0.22, 0.0, 1.0) * PI)
			_set_rot(BONE_SPINE, Vector3(10.0 * piv, 28.0 * piv, -10.0 * piv))
			_set_rot(BONE_CHEST, Vector3(6.0 * piv, 22.0 * piv, -6.0 * piv))
			_set_rot(BONE_SCARF, Vector3(26.0 * piv, -32.0 * piv, 14.0 * piv))

		"move", "walk", "run", "sprint":
			var sprint_extra: float = 7.0 if state_name == "sprint" else 0.0
			var lean: float = clampf(speed_ratio * 10.5 + sprint_extra, 0.0, 19.0)
			var scarf_wave: float = sin(t * (7.5 + speed_ratio * 5.2)) * (9.0 + speed_ratio * 11.0)
			_set_rot(BONE_SPINE, Vector3(lean * 0.52, 0.0, 0.0))
			_set_rot(BONE_CHEST, Vector3(lean * 0.42, 0.0, 0.0))
			_set_rot(BONE_SCARF, Vector3(14.0 + speed_ratio * 22.0, scarf_wave, scarf_wave * 0.42))

		"light_attack", "attack", "attack_1", "attack_2", "attack_3":
			var idx: int = attack_index
			if state_name == "attack_1":
				idx = 1
			elif state_name == "attack_2":
				idx = 2
			elif state_name == "attack_3":
				idx = 3
			var whip: float = sin(clampf(t / 0.46, 0.0, 1.0) * PI)
			if idx == 2:
				_set_rot(BONE_SPINE, Vector3(8.0 * whip, -20.0 * whip, 0.0))
				_set_rot(BONE_CHEST, Vector3(6.0 * whip, -24.0 * whip, 0.0))
				_set_rot(BONE_SCARF, Vector3(24.0 * whip, 28.0 * whip, 0.0))
			elif idx >= 3:
				_set_pos(BONE_HIPS, Vector3(0.0, -0.07 * whip, 0.12 * whip))
				_set_rot(BONE_SPINE, Vector3(18.0 * whip, 28.0 * whip, 0.0))
				_set_rot(BONE_CHEST, Vector3(14.0 * whip, 30.0 * whip, -8.0 * whip))
				_set_rot(BONE_UPPER_ARM_R, Vector3(-20.0 * whip, 16.0 * whip, 0.0))
				_set_rot(BONE_FOREARM_R, Vector3(-16.0 * whip, 0.0, 0.0))
				_set_rot(BONE_SCARF, Vector3(36.0 * whip, -34.0 * whip, 10.0 * whip))
			else:
				_set_rot(BONE_SPINE, Vector3(7.0 * whip, 16.0 * whip, 0.0))
				_set_rot(BONE_SCARF, Vector3(20.0 * whip, -20.0 * whip, 0.0))

		"heavy_attack":
			var phase: float = clampf(t / 0.78, 0.0, 1.0)
			if phase < 0.42:
				var w: float = sin((phase / 0.42) * PI * 0.5)
				_set_pos(BONE_HIPS, Vector3(0.0, -0.09 * w, -0.07 * w))
				_set_rot(BONE_SPINE, Vector3(-16.0 * w, -26.0 * w, 0.0))
				_set_rot(BONE_CHEST, Vector3(-18.0 * w, -24.0 * w, 10.0 * w))
				_set_rot(BONE_UPPER_ARM_R, Vector3(-44.0 * w, -20.0 * w, 14.0 * w))
				_set_rot(BONE_FOREARM_R, Vector3(-34.0 * w, 0.0, 8.0 * w))
				_set_rot(BONE_UPPER_ARM_L, Vector3(-24.0 * w, 18.0 * w, -12.0 * w))
				_set_rot(BONE_SCARF, Vector3(-18.0 * w, 24.0 * w, 0.0))
			else:
				var c: float = sin(clampf((phase - 0.42) / 0.58, 0.0, 1.0) * PI)
				_set_pos(BONE_HIPS, Vector3(0.0, -0.15 * c, 0.16 * c))
				_set_rot(BONE_SPINE, Vector3(28.0 * c, 32.0 * c, 0.0))
				_set_rot(BONE_CHEST, Vector3(24.0 * c, 34.0 * c, -12.0 * c))
				_set_rot(BONE_UPPER_ARM_R, Vector3(38.0 * c, 22.0 * c, -16.0 * c))
				_set_rot(BONE_FOREARM_R, Vector3(26.0 * c, 10.0 * c, 0.0))
				_set_rot(BONE_UPPER_ARM_L, Vector3(14.0 * c, -18.0 * c, 12.0 * c))
				_set_rot(BONE_SCARF, Vector3(44.0 * c, -36.0 * c, 12.0 * c))

		"dodge":
			var arc: float = sin(clampf(t / 0.34, 0.0, 1.0) * PI)
			_set_pos(BONE_HIPS, Vector3(0.0, -0.22 * arc, 0.12 * arc))
			_set_rot(BONE_SPINE, Vector3(32.0 * arc, 12.0 * arc, 0.0))
			_set_rot(BONE_CHEST, Vector3(24.0 * arc, -10.0 * arc, 8.0 * arc))
			_set_rot(BONE_HEAD, Vector3(-18.0 * arc, 0.0, 0.0))
			_set_rot(BONE_UPPER_ARM_L, Vector3(28.0 * arc, 0.0, 18.0 * arc))
			_set_rot(BONE_UPPER_ARM_R, Vector3(34.0 * arc, 0.0, -18.0 * arc))
			_set_rot(BONE_FOREARM_R, Vector3(-22.0 * arc, 0.0, 0.0))
			_set_rot(BONE_THIGH_L, Vector3(-22.0 * arc, 0.0, 0.0))
			_set_rot(BONE_SHIN_L, Vector3(28.0 * arc, 0.0, 0.0))
			_set_rot(BONE_SCARF, Vector3(52.0 * arc, sin(t * 24.0) * 14.0, 0.0))

		"guard":
			var breathe: float = sin(t * 3.0) * 2.0
			_set_pos(BONE_HIPS, Vector3(0.0, -0.09, -0.03))
			_set_rot(BONE_SPINE, Vector3(8.0 + breathe * 0.4, -18.0, 0.0))
			_set_rot(BONE_CHEST, Vector3(6.0, -18.0, 4.0))
			_set_rot(BONE_HEAD, Vector3(-4.0, 30.0, 0.0))
			_set_rot(BONE_UPPER_ARM_R, Vector3(-34.0, 28.0, -18.0))
			_set_rot(BONE_FOREARM_R, Vector3(-46.0, 14.0, 22.0))
			_set_rot(BONE_HAND_R, Vector3(12.0, 0.0, -16.0))
			_set_rot(BONE_UPPER_ARM_L, Vector3(-26.0, -20.0, 16.0))
			_set_rot(BONE_FOREARM_L, Vector3(-36.0, -12.0, -14.0))
			_set_rot(BONE_THIGH_L, Vector3(-12.0, 0.0, 4.0))
			_set_rot(BONE_SHIN_L, Vector3(16.0, 0.0, 0.0))
			_set_rot(BONE_THIGH_R, Vector3(10.0, 0.0, -4.0))
			_set_rot(BONE_SHIN_R, Vector3(14.0, 0.0, 0.0))
			_set_rot(BONE_SCARF, Vector3(10.0, 16.0 + breathe * 2.0, 0.0))

		"parry":
			var snap: float = sin(clampf(t / 0.24, 0.0, 1.0) * PI)
			_set_pos(BONE_HIPS, Vector3(0.0, -0.06 * snap, 0.05 * snap))
			_set_rot(BONE_SPINE, Vector3(4.0 * snap, -32.0 * snap, 0.0))
			_set_rot(BONE_CHEST, Vector3(-4.0 * snap, -28.0 * snap, -10.0 * snap))
			_set_rot(BONE_UPPER_ARM_R, Vector3(-48.0 * snap, -28.0 * snap, 22.0 * snap))
			_set_rot(BONE_FOREARM_R, Vector3(-36.0 * snap, 20.0 * snap, 18.0 * snap))
			_set_rot(BONE_SCARF, Vector3(32.0 * snap, 30.0 * snap, 0.0))

		"parry_counter", "counterattack":
			var burst: float = sin(clampf(t / 0.42, 0.0, 1.0) * PI)
			_set_pos(BONE_HIPS, Vector3(0.0, -0.08 * burst, 0.16 * burst))
			_set_rot(BONE_SPINE, Vector3(18.0 * burst, 36.0 * burst, 0.0))
			_set_rot(BONE_CHEST, Vector3(14.0 * burst, 34.0 * burst, -10.0 * burst))
			_set_rot(BONE_HEAD, Vector3(-8.0 * burst, -26.0 * burst, 0.0))
			_set_rot(BONE_UPPER_ARM_R, Vector3(-24.0 * burst, 36.0 * burst, -24.0 * burst))
			_set_rot(BONE_FOREARM_R, Vector3(-18.0 * burst, 18.0 * burst, -12.0 * burst))
			_set_rot(BONE_UPPER_ARM_L, Vector3(26.0 * burst, -24.0 * burst, 18.0 * burst))
			_set_rot(BONE_SCARF, Vector3(44.0 * burst, -40.0 * burst, 16.0 * burst))

		"jump", "fall":
			var lift: float = clampf(t * 4.5, 0.0, 1.0)
			var is_fall: bool = (state_name == "fall")
			_set_rot(BONE_SPINE, Vector3((16.0 if is_fall else 10.0) * lift, 0.0, 0.0))
			_set_rot(BONE_CHEST, Vector3(8.0 * lift, 0.0, 0.0))
			_set_rot(BONE_UPPER_ARM_L, Vector3((-34.0 if is_fall else -22.0) * lift, 0.0, -28.0 * lift))
			_set_rot(BONE_UPPER_ARM_R, Vector3((-28.0 if is_fall else -18.0) * lift, 0.0, 28.0 * lift))
			_set_rot(BONE_THIGH_L, Vector3((-24.0 if is_fall else -36.0) * lift, 0.0, 0.0))
			_set_rot(BONE_SHIN_L, Vector3((28.0 if is_fall else 48.0) * lift, 0.0, 0.0))
			_set_rot(BONE_THIGH_R, Vector3(-20.0 * lift, 0.0, 0.0))
			_set_rot(BONE_SHIN_R, Vector3(32.0 * lift, 0.0, 0.0))
			_set_rot(BONE_SCARF, Vector3((58.0 if is_fall else 38.0) * lift, sin(t * 10.0) * 10.0, 0.0))

		"land":
			var squash: float = sin(clampf(t / 0.16, 0.0, 1.0) * PI)
			_set_pos(BONE_HIPS, Vector3(0.0, -0.18 * squash, 0.04 * squash))
			_set_rot(BONE_SPINE, Vector3(22.0 * squash, 0.0, 0.0))
			_set_rot(BONE_CHEST, Vector3(14.0 * squash, 0.0, 0.0))
			_set_rot(BONE_UPPER_ARM_L, Vector3(14.0 * squash, 0.0, -22.0 * squash))
			_set_rot(BONE_UPPER_ARM_R, Vector3(14.0 * squash, 0.0, 22.0 * squash))
			_set_rot(BONE_THIGH_L, Vector3(-24.0 * squash, 0.0, 0.0))
			_set_rot(BONE_SHIN_L, Vector3(34.0 * squash, 0.0, 0.0))
			_set_rot(BONE_THIGH_R, Vector3(-24.0 * squash, 0.0, 0.0))
			_set_rot(BONE_SHIN_R, Vector3(34.0 * squash, 0.0, 0.0))
			_set_rot(BONE_SCARF, Vector3(24.0 * squash, 0.0, 0.0))

		"hurt", "hit":
			var recoil: float = sin(clampf(t / 0.30, 0.0, 1.0) * PI)
			_set_pos(BONE_HIPS, Vector3(0.0, -0.05 * recoil, -0.10 * recoil))
			_set_rot(BONE_SPINE, Vector3(-24.0 * recoil, -12.0 * recoil, 8.0 * recoil))
			_set_rot(BONE_CHEST, Vector3(-22.0 * recoil, -10.0 * recoil, 6.0 * recoil))
			_set_rot(BONE_HEAD, Vector3(-24.0 * recoil, 14.0 * recoil, 0.0))
			_set_rot(BONE_UPPER_ARM_L, Vector3(-16.0 * recoil, 0.0, -34.0 * recoil))
			_set_rot(BONE_UPPER_ARM_R, Vector3(-18.0 * recoil, 0.0, 34.0 * recoil))
			_set_rot(BONE_FOREARM_R, Vector3(-14.0 * recoil, 0.0, 0.0))
			_set_rot(BONE_SCARF, Vector3(-26.0 * recoil, 18.0 * recoil, 0.0))

		"stagger":
			var sway: float = sin(t * 7.5)
			_set_pos(BONE_HIPS, Vector3(0.0, -0.12, -0.08))
			_set_rot(BONE_SPINE, Vector3(-14.0 + sway * 5.0, sway * 14.0, sway * 6.0))
			_set_rot(BONE_CHEST, Vector3(-10.0, sway * 10.0, 0.0))
			_set_rot(BONE_UPPER_ARM_L, Vector3(0.0, 0.0, -42.0))
			_set_rot(BONE_UPPER_ARM_R, Vector3(0.0, 0.0, 42.0))

		"knockdown":
			var fall_k: float = clampf(t * 3.8, 0.0, 1.0)
			_set_pos(BONE_HIPS, Vector3(0.0, -0.62 * fall_k, -0.12 * fall_k))
			_set_rot(BONE_SPINE, Vector3(-68.0 * fall_k, 10.0 * fall_k, 0.0))
			_set_rot(BONE_HEAD, Vector3(24.0 * fall_k, 0.0, 0.0))
			_set_rot(BONE_THIGH_L, Vector3(18.0 * fall_k, 0.0, -14.0 * fall_k))
			_set_rot(BONE_THIGH_R, Vector3(22.0 * fall_k, 0.0, 14.0 * fall_k))

		"recovery":
			var up_r: float = 1.0 - clampf(t / 0.36, 0.0, 1.0)
			_set_pos(BONE_HIPS, Vector3(0.0, -0.34 * up_r, 0.08 * up_r))
			_set_rot(BONE_SPINE, Vector3(28.0 * up_r, 0.0, 0.0))
			_set_rot(BONE_THIGH_L, Vector3(-36.0 * up_r, 0.0, 0.0))
			_set_rot(BONE_SHIN_L, Vector3(48.0 * up_r, 0.0, 0.0))

		"finisher":
			# Serene ceremonial restoration/finisher arc (honors Guardian healing canon).
			var fin_p: float = clampf(t / 0.72, 0.0, 1.0)
			var hold: float = sin(fin_p * PI)
			_set_pos(BONE_HIPS, Vector3(0.0, -0.12 * hold, 0.22 * hold))
			_set_rot(BONE_SPINE, Vector3(16.0 * hold, 38.0 * hold, 0.0))
			_set_rot(BONE_CHEST, Vector3(12.0 * hold, 34.0 * hold, -10.0 * hold))
			_set_rot(BONE_UPPER_ARM_R, Vector3(-32.0 * hold, 28.0 * hold, -18.0 * hold))
			_set_rot(BONE_SCARF, Vector3(52.0 * hold, -42.0 * hold, 14.0 * hold))

		"shadow_fusion":
			var fus: float = sin(clampf(t / 0.50, 0.0, 1.0) * PI * 0.5)
			_set_pos(BONE_HIPS, Vector3(0.0, -0.05 * fus, 0.0))
			_set_rot(BONE_SPINE, Vector3(-12.0 * fus, 0.0, 0.0))
			_set_rot(BONE_CHEST, Vector3(-14.0 * fus, 0.0, 0.0))
			_set_rot(BONE_HEAD, Vector3(-10.0 * fus, 0.0, 0.0))
			_set_rot(BONE_UPPER_ARM_L, Vector3(12.0 * fus, 0.0, -34.0 * fus))
			_set_rot(BONE_UPPER_ARM_R, Vector3(12.0 * fus, 0.0, 34.0 * fus))
			_set_rot(BONE_SCARF, Vector3(42.0 * fus, sin(t * 14.0) * 18.0, 0.0))

		"shadow_lunge":
			var surge: float = sin(clampf(t / 0.36, 0.0, 1.0) * PI)
			_set_pos(BONE_HIPS, Vector3(0.0, -0.12 * surge, 0.18 * surge))
			_set_rot(BONE_SPINE, Vector3(28.0 * surge, 18.0 * surge, 0.0))
			_set_rot(BONE_CHEST, Vector3(22.0 * surge, 20.0 * surge, 0.0))
			_set_rot(BONE_HEAD, Vector3(-18.0 * surge, -14.0 * surge, 0.0))
			_set_rot(BONE_UPPER_ARM_R, Vector3(-48.0 * surge, 12.0 * surge, -10.0 * surge))
			_set_rot(BONE_FOREARM_R, Vector3(-12.0 * surge, 0.0, 0.0))
			_set_rot(BONE_UPPER_ARM_L, Vector3(34.0 * surge, -18.0 * surge, 22.0 * surge))
			_set_rot(BONE_SCARF, Vector3(56.0 * surge, -24.0 * surge, 12.0 * surge))

		"dead", "defeated":
			var slump: float = clampf(t * 3.0, 0.0, 1.0)
			_set_pos(BONE_HIPS, Vector3(0.0, -0.42 * slump, 0.08 * slump))
			_set_rot(BONE_SPINE, Vector3(38.0 * slump, 0.0, 0.0))
			_set_rot(BONE_CHEST, Vector3(26.0 * slump, 0.0, 0.0))
			_set_rot(BONE_HEAD, Vector3(34.0 * slump, 0.0, 0.0))
			_set_rot(BONE_THIGH_L, Vector3(-48.0 * slump, 0.0, 0.0))
			_set_rot(BONE_SHIN_L, Vector3(72.0 * slump, 0.0, 0.0))
			_set_rot(BONE_THIGH_R, Vector3(-44.0 * slump, 0.0, 0.0))
			_set_rot(BONE_SHIN_R, Vector3(68.0 * slump, 0.0, 0.0))


func _blend_offsets(dt: float, returning_to_idle: bool) -> void:
	var rate: float = 20.0 if returning_to_idle else 16.0
	var weight: float = 1.0 - exp(-rate * maxf(dt, 0.001))
	for i in range(_bone_ids.size()):
		var next_q: Quaternion = _cur_rot[i].slerp(_tgt_rot[i], weight).normalized()
		if returning_to_idle and next_q.angle_to(Quaternion.IDENTITY) < 0.0025:
			next_q = Quaternion.IDENTITY
		_cur_rot[i] = next_q
		var next_p: Vector3 = _cur_pos[i].lerp(_tgt_pos[i], weight)
		if returning_to_idle and next_p.length_squared() < 0.00001:
			next_p = Vector3.ZERO
		_cur_pos[i] = next_p


func _process(delta: float) -> void:
	if _hit_stop_left > 0.0:
		_hit_stop_left = maxf(0.0, _hit_stop_left - delta)

	if _warrior_ink_mat != null and _hit_flash > 0.0:
		_hit_flash = maxf(0.0, _hit_flash - delta * 4.5)
		_warrior_ink_mat.set_shader_parameter("hit_flash", _hit_flash)

	if not _state_updated_this_frame:
		if _current_state == "idle":
			_idle_clock += delta
			_compute_target_offsets("idle", 0, 0.0, _state_time)
			_apply_injury_exhaustion_overlay("idle")
			_blend_offsets(delta, _hp_ratio >= 0.30 and _stamina_ratio >= 0.20 and not _fusion_active)
		else:
			_state_time += delta
			_idle_clock += delta
			_compute_target_offsets(_current_state, _current_attack_index, _speed_ratio, _state_time)
			_apply_injury_exhaustion_overlay(_current_state)
			_blend_offsets(delta, false)
	_state_updated_this_frame = false

	_apply_offsets_to_skeleton()


func _apply_offsets_to_skeleton() -> void:
	if _skeleton == null:
		return

	var anim_playing: bool = _animator != null and _animator.is_playing()
	if _current_state == "idle" and _animator != null and (not anim_playing or _animator.current_animation != &"Idle"):
		if _animator.has_animation("Idle"):
			_animator.speed_scale = 1.0
			_animator.play(&"Idle", 0.12)
			_animator.advance(0.0)
			anim_playing = true

	for i in range(_bone_ids.size()):
		var bone_idx: int = _bone_ids[i]
		if bone_idx < 0:
			continue

		var rot_off: Quaternion = _cur_rot[i]
		var pos_off: Vector3 = _cur_pos[i]
		var prev_rot: Quaternion = _applied_rot[i]
		var prev_pos: Vector3 = _applied_pos[i]

		var has_new_rot: bool = rot_off.angle_to(Quaternion.IDENTITY) > 0.0005
		var has_new_pos: bool = pos_off.length_squared() > 0.000001
		var had_prev_rot: bool = prev_rot.angle_to(Quaternion.IDENTITY) > 0.0005
		var had_prev_pos: bool = prev_pos.length_squared() > 0.000001

		if has_new_rot or (not anim_playing and had_prev_rot):
			var base_rot: Quaternion = _skeleton.get_bone_pose_rotation(bone_idx)
			if not anim_playing and had_prev_rot:
				base_rot = (base_rot * prev_rot.inverse()).normalized()
			if has_new_rot:
				_skeleton.set_bone_pose_rotation(bone_idx, (base_rot * rot_off).normalized())
				_applied_rot[i] = rot_off
			else:
				_skeleton.set_bone_pose_rotation(bone_idx, base_rot)
				_applied_rot[i] = Quaternion.IDENTITY
		else:
			_applied_rot[i] = Quaternion.IDENTITY

		if has_new_pos or (not anim_playing and had_prev_pos):
			var base_pos: Vector3 = _skeleton.get_bone_pose_position(bone_idx)
			if not anim_playing and had_prev_pos:
				base_pos -= prev_pos
			if has_new_pos:
				_skeleton.set_bone_pose_position(bone_idx, base_pos + pos_off)
				_applied_pos[i] = pos_off
			else:
				_skeleton.set_bone_pose_position(bone_idx, base_pos)
				_applied_pos[i] = Vector3.ZERO
		else:
			_applied_pos[i] = Vector3.ZERO
