class_name ShadowCompanion
extends Node3D

## Autonomous Shadow Companion (dragon fragment bound to the warrior).
## Separates pure ShadowLogic state transitions from 3D bone dynamics,
## dense-black ink anchoring tether, Shadow Lunge dash silhouette, Noxil
## suppression tether, and Nihilor permanent Final Bridge sacrifice.

signal mode_changed(new_mode: String)
signal shadow_lunge_hit(target: Node3D, damage: float)

const DENSE_INK_SHADER_PATH := "res://assets/shaders/dense_black_ink.gdshader"
const LUNGE_DURATION := 0.42
const LUNGE_RANGE := 6.6
const LUNGE_HALF_WIDTH := 1.65
const BASE_LUNGE_DAMAGE := 36.0
const UNION_LUNGE_DAMAGE := 52.0


class ShadowLogic extends RefCounted:
	var mode: String = "following"
	var anchor_target: Vector3 = Vector3.ZERO
	var anchor_timer: float = 0.0
	var lunge_timer: float = 0.0
	var lunge_origin: Vector3 = Vector3.ZERO
	var lunge_dir: Vector3 = Vector3.FORWARD
	var suppressed_obelisk_pos: Vector3 = Vector3.ZERO
	var sacrificed: bool = false
	var autonomous_clock: float = 0.0
	var warrior_state: String = "idle"
	var warrior_attack_index: int = 0

	func can_stabilize_ink() -> bool:
		return (not sacrificed) and mode != "suppressed" and mode != "sacrificed"

	func set_mode(new_mode: String) -> bool:
		if sacrificed and new_mode != "sacrificed":
			return false
		if mode == new_mode:
			return false
		mode = new_mode
		return true

	func step(delta: float) -> String:
		autonomous_clock += delta
		if sacrificed:
			mode = "sacrificed"
			return ""
		if mode == "suppressed":
			return ""
		if mode == "anchoring":
			anchor_timer -= delta
			if anchor_timer <= 0.0:
				anchor_timer = 0.0
				mode = "following"
				return "following"
		elif mode == "attacking":
			lunge_timer -= delta
			if lunge_timer <= 0.0:
				lunge_timer = 0.0
				mode = "following"
				return "following"
		return ""


var logic: ShadowLogic = ShadowLogic.new()

var _skeleton: Skeleton3D = null
var _owner_node: Node3D = null
var _shadow_mesh: MeshInstance3D = null
var _shadow_ink_mat: ShaderMaterial = null

var _bone_root: int = -1
var _bone_body: int = -1
var _bone_head: int = -1
var _bone_arm_l: int = -1
var _bone_arm_r: int = -1
var _shadow_root_base: Vector3 = Vector3(0.83, 0.28, -0.22)
var _cur_root_offset: Vector3 = Vector3.ZERO

var _tether_mesh_inst: MeshInstance3D = null
var _tether_imm: ImmediateMesh = null
var _tether_mat: Material = null
var _suppress_mat: StandardMaterial3D = null

var _dash_root: Node3D = null
var _dash_trail_inst: MeshInstance3D = null
var _dash_trail_imm: ImmediateMesh = null
var _final_bridge: StaticBody3D = null


func _ready() -> void:
	top_level = true
	_ensure_visual_nodes()
	_sync_saved_loss_state()


func _get_event_bus() -> Node:
	return get_node_or_null("/root/EventBus")


func _get_save_manager() -> Node:
	return get_node_or_null("/root/SaveManager")


func _emit_shadow_state(new_mode: String) -> void:
	mode_changed.emit(new_mode)
	var bus: Node = _get_event_bus()
	if bus != null and bus.has_signal("shadow_state_changed"):
		bus.emit_signal("shadow_state_changed", new_mode)


func _make_dense_ink_mat(flow: float = 1.9, wobble: float = 0.018) -> Material:
	if ResourceLoader.exists(DENSE_INK_SHADER_PATH):
		var shader_res: Resource = load(DENSE_INK_SHADER_PATH)
		if shader_res is Shader:
			var sm := ShaderMaterial.new()
			sm.shader = shader_res as Shader
			sm.set_shader_parameter("ink_core", Color(0.03, 0.04, 0.06, 1.0))
			sm.set_shader_parameter("ink_rim", Color(0.16, 0.20, 0.25, 1.0))
			sm.set_shader_parameter("flow_speed", flow)
			sm.set_shader_parameter("edge_wobble", wobble)
			sm.set_shader_parameter("hit_flash", 0.0)
			sm.set_shader_parameter("dissolve", 0.0)
			return sm
	var fallback := StandardMaterial3D.new()
	fallback.albedo_color = Color(0.04, 0.05, 0.07, 1.0)
	fallback.roughness = 0.9
	fallback.cull_mode = BaseMaterial3D.CULL_DISABLED
	return fallback


func _ensure_visual_nodes() -> void:
	if _tether_mesh_inst != null:
		return

	_tether_mat = _make_dense_ink_mat(2.6, 0.012)
	_suppress_mat = StandardMaterial3D.new()
	_suppress_mat.albedo_color = Color(0.42, 0.11, 0.09, 0.92)
	_suppress_mat.emission_enabled = true
	_suppress_mat.emission = Color(0.72, 0.24, 0.16, 1.0)
	_suppress_mat.emission_energy_multiplier = 0.65
	_suppress_mat.cull_mode = BaseMaterial3D.CULL_DISABLED

	_tether_imm = ImmediateMesh.new()
	_tether_mesh_inst = MeshInstance3D.new()
	_tether_mesh_inst.name = "ShadowInkTether"
	_tether_mesh_inst.mesh = _tether_imm
	_tether_mesh_inst.material_override = _tether_mat
	_tether_mesh_inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_tether_mesh_inst.visible = false
	add_child(_tether_mesh_inst)

	_dash_root = Node3D.new()
	_dash_root.name = "ShadowDashSilhouette"
	_dash_root.visible = false
	add_child(_dash_root)

	var dash_mat: Material = _make_dense_ink_mat(3.2, 0.025)
	var torso := MeshInstance3D.new()
	var torso_cap := CapsuleMesh.new()
	torso_cap.radius = 0.22
	torso_cap.height = 1.05
	torso.mesh = torso_cap
	torso.material_override = dash_mat
	torso.rotation_degrees = Vector3(68.0, 0.0, 0.0)
	_dash_root.add_child(torso)

	var head := MeshInstance3D.new()
	var head_sph := SphereMesh.new()
	head_sph.radius = 0.16
	head_sph.height = 0.34
	head.mesh = head_sph
	head.material_override = dash_mat
	head.position = Vector3(0.0, 0.18, -0.45)
	_dash_root.add_child(head)

	for side in [-1.0, 1.0]:
		var claw := MeshInstance3D.new()
		var claw_mesh := CylinderMesh.new()
		claw_mesh.top_radius = 0.02
		claw_mesh.bottom_radius = 0.09
		claw_mesh.height = 0.85
		claw.mesh = claw_mesh
		claw.material_override = dash_mat
		claw.position = Vector3(side * 0.26, 0.04, -0.35)
		claw.rotation_degrees = Vector3(84.0, side * -12.0, 0.0)
		_dash_root.add_child(claw)

	_dash_trail_imm = ImmediateMesh.new()
	_dash_trail_inst = MeshInstance3D.new()
	_dash_trail_inst.name = "ShadowDashTrail"
	_dash_trail_inst.mesh = _dash_trail_imm
	_dash_trail_inst.material_override = dash_mat
	_dash_trail_inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_dash_trail_inst.visible = false
	add_child(_dash_trail_inst)


func _sync_saved_loss_state() -> void:
	var save_mgr: Node = _get_save_manager()
	if save_mgr == null:
		return
	var lost: bool = false
	if save_mgr.has_method("is_shadow_lost"):
		lost = bool(save_mgr.call("is_shadow_lost"))
	else:
		var state_var: Variant = save_mgr.get("state")
		if state_var is Dictionary:
			lost = bool((state_var as Dictionary).get("shadow_lost", false))
	if lost:
		logic.sacrificed = true
		logic.mode = "sacrificed"
		if _shadow_mesh != null:
			_shadow_mesh.visible = false


func bind_skeleton(skel: Skeleton3D, owner_node: Node3D) -> void:
	_skeleton = skel
	_owner_node = owner_node
	_shadow_mesh = null
	_shadow_ink_mat = null
	_ensure_visual_nodes()

	if _skeleton != null:
		_bone_root = _skeleton.find_bone("ShadowRoot")
		_bone_body = _skeleton.find_bone("ShadowBody")
		_bone_head = _skeleton.find_bone("ShadowHead")
		_bone_arm_l = _skeleton.find_bone("ShadowArm.L")
		_bone_arm_r = _skeleton.find_bone("ShadowArm.R")
		if _bone_root >= 0:
			_shadow_root_base = _skeleton.get_bone_pose_position(_bone_root)

	if _owner_node != null:
		var anim_nodes: Array[Node] = _owner_node.find_children("*", "AnimationPlayer", true, false)
		if not anim_nodes.is_empty():
			var anim_player: AnimationPlayer = anim_nodes[0] as AnimationPlayer
			if anim_player != null:
				process_priority = anim_player.process_priority + 2
		else:
			process_priority = 2

		var mesh_nodes: Array[Node] = _owner_node.find_children("*", "MeshInstance3D", true, false)
		for node in mesh_nodes:
			var mi: MeshInstance3D = node as MeshInstance3D
			if mi != null and mi.name.contains("Shadow"):
				_shadow_mesh = mi
				var mat: Material = _make_dense_ink_mat(2.1, 0.018)
				if mat is ShaderMaterial:
					_shadow_ink_mat = mat as ShaderMaterial
				_shadow_mesh.material_override = mat
				break

	_sync_saved_loss_state()
	if logic.sacrificed and _shadow_mesh != null:
		_shadow_mesh.visible = false


func set_warrior_context(warrior_state: String, attack_index: int) -> void:
	logic.warrior_state = warrior_state
	logic.warrior_attack_index = attack_index


func can_stabilize_ink() -> bool:
	var save_mgr: Node = _get_save_manager()
	if save_mgr != null:
		var lost: bool = false
		if save_mgr.has_method("is_shadow_lost"):
			lost = bool(save_mgr.call("is_shadow_lost"))
		else:
			var state_var: Variant = save_mgr.get("state")
			if state_var is Dictionary:
				lost = bool((state_var as Dictionary).get("shadow_lost", false))
		if lost:
			logic.sacrificed = true
			logic.mode = "sacrificed"
	return logic.can_stabilize_ink()


func get_mode() -> String:
	return logic.mode


func get_final_bridge() -> StaticBody3D:
	return _final_bridge


func command_anchor(target_pos: Vector3, delay: float) -> void:
	if not can_stabilize_ink():
		return
	logic.anchor_target = target_pos
	logic.anchor_timer = maxf(delay, 0.16)
	if logic.set_mode("anchoring"):
		_emit_shadow_state("anchoring")
	var bus: Node = _get_event_bus()
	if bus != null and bus.has_signal("haptic_requested"):
		bus.emit_signal("haptic_requested", "ink_draw")


func set_suppressed(suppressed: bool, obelisk_pos: Vector3 = Vector3.ZERO) -> void:
	if logic.sacrificed:
		return
	if suppressed:
		logic.suppressed_obelisk_pos = obelisk_pos
		logic.anchor_timer = 0.0
		logic.lunge_timer = 0.0
		if logic.set_mode("suppressed"):
			_emit_shadow_state("suppressed")
	else:
		if logic.mode == "suppressed":
			logic.suppressed_obelisk_pos = Vector3.ZERO
			if logic.set_mode("following"):
				_emit_shadow_state("following")


func trigger_shadow_lunge(origin: Vector3, dir: Vector3, targets: Array) -> float:
	if not can_stabilize_ink():
		return 0.0

	var flat_dir := Vector3(dir.x, 0.0, dir.z)
	if flat_dir.length_squared() < 0.001:
		flat_dir = Vector3.FORWARD
	else:
		flat_dir = flat_dir.normalized()

	logic.lunge_origin = origin
	logic.lunge_dir = flat_dir
	logic.lunge_timer = LUNGE_DURATION
	if logic.set_mode("attacking"):
		_emit_shadow_state("attacking")

	var dmg_per_hit: float = BASE_LUNGE_DAMAGE
	var save_mgr: Node = _get_save_manager()
	if save_mgr != null and save_mgr.has_method("has_ability"):
		if bool(save_mgr.call("has_ability", "blade_shadow_union")):
			dmg_per_hit = UNION_LUNGE_DAMAGE

	var bus: Node = _get_event_bus()
	if bus != null:
		if bus.has_signal("sfx_requested"):
			bus.emit_signal("sfx_requested", "ink_solidify", origin)
		if bus.has_signal("haptic_requested"):
			bus.emit_signal("haptic_requested", "shadow_activate")

	var candidates: Array = []
	if not targets.is_empty():
		candidates = targets.duplicate()
	elif is_inside_tree():
		for grp in ["enemies", "bosses"]:
			for node in get_tree().get_nodes_in_group(grp):
				if not candidates.has(node):
					candidates.append(node)

	var total_damage: float = 0.0
	for item in candidates:
		var target_node: Node3D = item as Node3D
		if target_node == null or not is_instance_valid(target_node):
			continue
		if target_node.has_method("is_alive") and not bool(target_node.call("is_alive")):
			continue
		var delta_vec: Vector3 = target_node.global_position - origin
		if absf(delta_vec.y) > 2.4:
			continue
		var planar := Vector3(delta_vec.x, 0.0, delta_vec.z)
		var along: float = planar.dot(flat_dir)
		if along < -0.5 or along > LUNGE_RANGE:
			continue
		var lateral: float = (planar - flat_dir * along).length()
		if lateral > LUNGE_HALF_WIDTH:
			continue

		if target_node.has_method("take_damage"):
			var hit_ok: bool = bool(target_node.call("take_damage", dmg_per_hit, true, flat_dir * 4.5))
			if hit_ok:
				total_damage += dmg_per_hit
				shadow_lunge_hit.emit(target_node, dmg_per_hit)
				if bus != null and bus.has_signal("combat_hit_landed"):
					bus.emit_signal("combat_hit_landed", "shadow", String(target_node.name), dmg_per_hit, true, false)

	return total_damage


func sacrifice_for_final_bridge(start_pos: Vector3, end_pos: Vector3) -> StaticBody3D:
	logic.sacrificed = true
	logic.anchor_timer = 0.0
	logic.lunge_timer = 0.0
	logic.mode = "sacrificed"

	if _shadow_mesh != null:
		_shadow_mesh.visible = false
	if _tether_mesh_inst != null:
		_tether_mesh_inst.visible = false
	if _dash_root != null:
		_dash_root.visible = false
	if _dash_trail_inst != null:
		_dash_trail_inst.visible = false
	if _skeleton != null and _bone_root >= 0:
		_skeleton.set_bone_pose_scale(_bone_root, Vector3.ZERO)

	var save_mgr: Node = _get_save_manager()
	if save_mgr != null:
		if save_mgr.has_method("set_shadow_lost"):
			save_mgr.call("set_shadow_lost", true)
		else:
			var state_var: Variant = save_mgr.get("state")
			if state_var is Dictionary:
				(state_var as Dictionary)["shadow_lost"] = true

	if is_instance_valid(_final_bridge):
		if _final_bridge.get_parent() != null:
			_final_bridge.get_parent().remove_child(_final_bridge)
		_final_bridge.queue_free()
		_final_bridge = null

	var span_vec: Vector3 = end_pos - start_pos
	var span_len: float = maxf(span_vec.length(), 2.0)
	var mid: Vector3 = (start_pos + end_pos) * 0.5
	var yaw_angle: float = atan2(span_vec.x, span_vec.z)

	var bridge := StaticBody3D.new()
	bridge.name = "FinalShadowBridge"
	bridge.collision_layer = 4
	bridge.collision_mask = 0
	bridge.position = mid - Vector3(0.0, 0.12, 0.0)
	bridge.rotation.y = yaw_angle

	var col_shape := CollisionShape3D.new()
	var box_shape := BoxShape3D.new()
	box_shape.size = Vector3(2.2, 0.24, span_len + 0.6)
	col_shape.shape = box_shape
	bridge.add_child(col_shape)

	var bridge_mat: Material = _make_dense_ink_mat(1.2, 0.015)

	var deck := MeshInstance3D.new()
	var deck_mesh := BoxMesh.new()
	deck_mesh.size = Vector3(2.15, 0.22, span_len + 0.55)
	deck_mesh.subdivide_width = 4
	deck_mesh.subdivide_depth = 12
	deck.mesh = deck_mesh
	deck.material_override = bridge_mat
	bridge.add_child(deck)

	for side in [-1.0, 1.0]:
		var rail := MeshInstance3D.new()
		var rail_mesh := BoxMesh.new()
		rail_mesh.size = Vector3(0.14, 0.28, span_len + 0.4)
		rail_mesh.subdivide_depth = 10
		rail.mesh = rail_mesh
		rail.material_override = bridge_mat
		rail.position = Vector3(side * 1.02, 0.12, 0.0)
		bridge.add_child(rail)

	var bridge_parent: Node = self
	if _owner_node != null and _owner_node.get_parent() != null:
		bridge_parent = _owner_node.get_parent()
	bridge_parent.add_child(bridge)
	_final_bridge = bridge

	_emit_shadow_state("sacrificed")
	var bus: Node = _get_event_bus()
	if bus != null:
		if bus.has_signal("ink_construct_stabilized"):
			bus.emit_signal("ink_construct_stabilized", "final_bridge", 9999.0)
		if bus.has_signal("sfx_requested"):
			bus.emit_signal("sfx_requested", "ink_solidify", mid)
		if bus.has_signal("haptic_requested"):
			bus.emit_signal("haptic_requested", "boss_intro")

	return _final_bridge


func restore_shadow() -> void:
	logic.sacrificed = false
	logic.anchor_timer = 0.0
	logic.lunge_timer = 0.0
	logic.suppressed_obelisk_pos = Vector3.ZERO
	logic.mode = "following"

	if _shadow_mesh != null:
		_shadow_mesh.visible = true
	if _skeleton != null and _bone_root >= 0:
		_skeleton.set_bone_pose_scale(_bone_root, Vector3.ONE)
	if is_instance_valid(_final_bridge):
		if _final_bridge.get_parent() != null:
			_final_bridge.get_parent().remove_child(_final_bridge)
		_final_bridge.queue_free()
		_final_bridge = null

	var save_mgr: Node = _get_save_manager()
	if save_mgr != null:
		if save_mgr.has_method("set_shadow_lost"):
			save_mgr.call("set_shadow_lost", false)
		else:
			var state_var: Variant = save_mgr.get("state")
			if state_var is Dictionary:
				(state_var as Dictionary)["shadow_lost"] = false

	_emit_shadow_state("following")


func _get_shadow_anchor_world_pos() -> Vector3:
	if _skeleton != null and _bone_root >= 0:
		return _skeleton.to_global(_skeleton.get_bone_global_pose(_bone_root).origin)
	if _owner_node != null:
		return _owner_node.global_position + Vector3(0.75, 1.15, 0.0)
	return global_position + Vector3(0.0, 1.0, 0.0)


func _draw_ink_ribbon(imm: ImmediateMesh, from_pos: Vector3, to_pos: Vector3, sag: float, width_start: float, width_end: float) -> void:
	imm.clear_surfaces()
	var span: Vector3 = to_pos - from_pos
	if span.length_squared() < 0.01:
		return
	var side_vec: Vector3 = span.cross(Vector3.UP)
	if side_vec.length_squared() < 0.001:
		side_vec = Vector3.RIGHT
	else:
		side_vec = side_vec.normalized()

	const SEGMENTS := 10
	imm.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in range(SEGMENTS + 1):
		var frac: float = float(i) / float(SEGMENTS)
		var p: Vector3 = from_pos.lerp(to_pos, frac)
		var arc: float = sin(frac * PI)
		p.y += sag * arc
		p += side_vec * (sin(logic.autonomous_clock * 9.0 + frac * 6.0) * 0.05 * arc)
		var half_w: float = lerpf(width_start, width_end, frac) * 0.5
		imm.surface_set_normal(Vector3.UP)
		imm.surface_add_vertex(p - side_vec * half_w)
		imm.surface_set_normal(Vector3.UP)
		imm.surface_add_vertex(p + side_vec * half_w)
	imm.surface_end()


func _process(delta: float) -> void:
	var transitioned: String = logic.step(delta)
	if transitioned != "":
		_emit_shadow_state(transitioned)

	_update_bone_dynamics(delta)
	_update_detached_visuals()


func _update_bone_dynamics(delta: float) -> void:
	if _skeleton == null or _bone_root < 0:
		return

	if logic.sacrificed or logic.mode == "sacrificed":
		_skeleton.set_bone_pose_scale(_bone_root, Vector3.ZERO)
		if _shadow_mesh != null:
			_shadow_mesh.visible = false
		return

	var hide_attached: bool = (logic.mode == "attacking" and logic.lunge_timer > 0.08)
	if _shadow_mesh != null:
		_shadow_mesh.visible = not hide_attached
	_skeleton.set_bone_pose_scale(_bone_root, Vector3.ZERO if hide_attached else Vector3.ONE)

	var t: float = logic.autonomous_clock
	var desired_offset := Vector3(
		sin(t * 2.1) * 0.14,
		sin(t * 3.3) * 0.07,
		cos(t * 1.4) * 0.10
	)
	var body_rot := Quaternion.IDENTITY
	var head_rot := Quaternion.from_euler(Vector3(0.0, sin(t * 1.3) * 0.18, sin(t * 1.9) * 0.08))
	var arm_l_rot := Quaternion.from_euler(Vector3(sin(t * 2.6) * 0.14, 0.0, 0.0))
	var arm_r_rot := Quaternion.from_euler(Vector3(-sin(t * 2.6) * 0.14, 0.0, 0.0))

	match logic.mode:
		"following":
			if logic.warrior_state in ["light_attack", "heavy_attack", "parry_counter"]:
				var side_sign: float = -1.0 if logic.warrior_attack_index == 2 else 1.0
				desired_offset += Vector3(side_sign * 0.18, 0.05, 0.24)
				body_rot = Quaternion.from_euler(Vector3(0.22, side_sign * 0.25, 0.0))
			elif logic.warrior_state == "guard":
				desired_offset += Vector3(-0.18, -0.06, 0.15)
				body_rot = Quaternion.from_euler(Vector3(0.14, -0.2, 0.0))
		"anchoring":
			desired_offset += Vector3(0.0, 0.14, 0.32)
			body_rot = Quaternion.from_euler(Vector3(0.28, 0.0, 0.0))
			arm_l_rot = Quaternion.from_euler(Vector3(-0.65, 0.18, 0.0))
			arm_r_rot = Quaternion.from_euler(Vector3(-0.65, -0.18, 0.0))
		"suppressed":
			desired_offset = Vector3(sin(t * 12.0) * 0.03, -0.24, -0.12)
			body_rot = Quaternion.from_euler(Vector3(0.45, 0.0, sin(t * 9.0) * 0.08))
			head_rot = Quaternion.from_euler(Vector3(0.55, 0.0, 0.0))
			arm_l_rot = Quaternion.from_euler(Vector3(0.42, 0.0, 0.25))
			arm_r_rot = Quaternion.from_euler(Vector3(0.42, 0.0, -0.25))

	var smooth: float = 1.0 - exp(-9.0 * maxf(delta, 0.001))
	_cur_root_offset = _cur_root_offset.lerp(desired_offset, smooth)
	_skeleton.set_bone_pose_position(_bone_root, _shadow_root_base + _cur_root_offset)

	if _bone_body >= 0:
		var base_b: Quaternion = _skeleton.get_bone_pose_rotation(_bone_body)
		_skeleton.set_bone_pose_rotation(_bone_body, (base_b * body_rot).normalized())
	if _bone_head >= 0:
		var base_h: Quaternion = _skeleton.get_bone_pose_rotation(_bone_head)
		_skeleton.set_bone_pose_rotation(_bone_head, (base_h * head_rot).normalized())
	if _bone_arm_l >= 0:
		var base_al: Quaternion = _skeleton.get_bone_pose_rotation(_bone_arm_l)
		_skeleton.set_bone_pose_rotation(_bone_arm_l, (base_al * arm_l_rot).normalized())
	if _bone_arm_r >= 0:
		var base_ar: Quaternion = _skeleton.get_bone_pose_rotation(_bone_arm_r)
		_skeleton.set_bone_pose_rotation(_bone_arm_r, (base_ar * arm_r_rot).normalized())


func _update_detached_visuals() -> void:
	if _tether_mesh_inst == null or _dash_root == null:
		return

	if logic.mode == "anchoring":
		var origin: Vector3 = _get_shadow_anchor_world_pos()
		_tether_mesh_inst.material_override = _tether_mat
		_draw_ink_ribbon(_tether_imm, origin, logic.anchor_target + Vector3(0.0, 0.12, 0.0), 0.35, 0.18, 0.08)
		_tether_mesh_inst.visible = true
	elif logic.mode == "suppressed":
		var origin: Vector3 = _get_shadow_anchor_world_pos()
		_tether_mesh_inst.material_override = _suppress_mat
		_draw_ink_ribbon(_tether_imm, origin, logic.suppressed_obelisk_pos + Vector3(0.0, 1.2, 0.0), -0.15, 0.12, 0.14)
		_tether_mesh_inst.visible = true
	else:
		_tether_mesh_inst.visible = false

	if logic.mode == "attacking" and logic.lunge_timer > 0.0:
		var progress: float = 1.0 - (logic.lunge_timer / LUNGE_DURATION)
		var eased: float = 1.0 - pow(1.0 - clampf(progress, 0.0, 1.0), 2.0)
		var dash_pos: Vector3 = logic.lunge_origin + logic.lunge_dir * (LUNGE_RANGE * eased)
		_dash_root.global_position = dash_pos
		_dash_root.rotation.y = atan2(-logic.lunge_dir.x, -logic.lunge_dir.z)
		_dash_root.visible = true
		_draw_ink_ribbon(_dash_trail_imm, logic.lunge_origin, dash_pos, 0.12, 0.10, 0.34)
		_dash_trail_inst.visible = true
	else:
		_dash_root.visible = false
		_dash_trail_inst.visible = false
