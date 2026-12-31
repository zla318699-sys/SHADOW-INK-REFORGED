class_name ShadowCompanion
extends Node3D

## Autonomous Living Shadow Companion (dragon fragment bound to the warrior).
## Hides the rejected primitive shark-like Shadow_taper mesh permanently and builds
## a sculpted non-humanoid dragon-fragment spirit emerging from an organic ink pool,
## with 5 phase-lagged calligraphic tendrils & all 8+ canon states:
##   dormant, following (attached), detached, protective, attacking, anchoring,
##   fusion, exhausted (+ suppressed for Noxil & sacrificed for Nihilor Final Bridge).

signal mode_changed(new_mode: String)
signal shadow_lunge_hit(target: Node3D, damage: float)

const DENSE_INK_SHADER_PATH := "res://assets/shaders/dense_black_ink.gdshader"
const BLEED_NOISE_PATH := "res://assets/textures/ink_bleed_noise.png"
const LUNGE_DURATION := 0.42
const LUNGE_RANGE := 6.6
const LUNGE_HALF_WIDTH := 1.65
const BASE_LUNGE_DAMAGE := 36.0
const UNION_LUNGE_DAMAGE := 52.0
const DETACH_MAX_TETHER_M := 14.0
const DEFAULT_EXHAUST_SEC := 5.0


class ShadowLogic extends RefCounted:
	var mode: String = "following"
	var anchor_target: Vector3 = Vector3.ZERO
	var anchor_timer: float = 0.0
	var detach_target: Vector3 = Vector3.ZERO
	var detach_timer: float = 0.0
	var protective_timer: float = 0.0
	var fusion_timer: float = 0.0
	var exhausted_timer: float = 0.0
	var lunge_timer: float = 0.0
	var lunge_origin: Vector3 = Vector3.ZERO
	var lunge_dir: Vector3 = Vector3.FORWARD
	var suppressed_obelisk_pos: Vector3 = Vector3.ZERO
	var sacrificed: bool = false
	var autonomous_clock: float = 0.0
	var warrior_state: String = "idle"
	var warrior_attack_index: int = 0

	func can_stabilize_ink() -> bool:
		return (not sacrificed) and mode != "suppressed" and mode != "sacrificed" and mode != "exhausted"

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
		if mode == "suppressed" or mode == "dormant":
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
		elif mode == "protective":
			protective_timer -= delta
			if protective_timer <= 0.0:
				protective_timer = 0.0
				mode = "following"
				return "following"
		elif mode == "fusion":
			fusion_timer -= delta
			if fusion_timer <= 0.0:
				fusion_timer = 0.0
				exhausted_timer = DEFAULT_EXHAUST_SEC
				mode = "exhausted"
				return "exhausted"
		elif mode == "exhausted":
			exhausted_timer -= delta
			if exhausted_timer <= 0.0:
				exhausted_timer = 0.0
				mode = "following"
				return "following"
		elif mode == "detached" and detach_timer > 0.0:
			detach_timer -= delta
			if detach_timer <= 0.0:
				detach_timer = 0.0
				mode = "following"
				return "following"
		return ""


var logic: ShadowLogic = ShadowLogic.new()

var _skeleton: Skeleton3D = null
var _owner_node: Node3D = null
var _shadow_mesh: MeshInstance3D = null # Rejected shark mesh — kept permanently hidden!
var _shadow_ink_mat: ShaderMaterial = null
var _exhausted_mat: StandardMaterial3D = null

var _bone_root: int = -1
var _shadow_root_base: Vector3 = Vector3(0.83, 0.28, -0.22)

# Sculpted non-humanoid dragon-fragment rig.
var _fragment_root: Node3D = null
var _frag_core_inst: MeshInstance3D = null
var _frag_pool_inst: MeshInstance3D = null
var _frag_arm_l: MeshInstance3D = null
var _frag_arm_r: MeshInstance3D = null
var _frag_tendrils: Array[MeshInstance3D] = []
var _frag_world_pos: Vector3 = Vector3.ZERO
var _frag_initialized: bool = false

var _tether_mesh_inst: MeshInstance3D = null
var _tether_imm: ImmediateMesh = null
var _tether_mat: Material = null
var _suppress_mat: StandardMaterial3D = null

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


func _make_dense_ink_mat(flow: float = 1.9, wobble: float = 0.018, wisp_amp: float = 0.16) -> Material:
	if ResourceLoader.exists(DENSE_INK_SHADER_PATH):
		var shader_res: Resource = load(DENSE_INK_SHADER_PATH)
		if shader_res is Shader:
			var sm := ShaderMaterial.new()
			sm.shader = shader_res as Shader
			sm.set_shader_parameter("ink_core", Color(0.051, 0.051, 0.059, 1.0))
			sm.set_shader_parameter("ink_rim", Color(0.45, 0.47, 0.45, 1.0))
			sm.set_shader_parameter("flow_speed", flow)
			sm.set_shader_parameter("edge_wobble", wobble)
			sm.set_shader_parameter("hit_flash", 0.0)
			sm.set_shader_parameter("dissolve", 0.0)
			sm.set_shader_parameter("wisp_amplitude", wisp_amp)
			if ResourceLoader.exists(BLEED_NOISE_PATH):
				sm.set_shader_parameter("ink_bleed_noise", load(BLEED_NOISE_PATH))
			return sm
	var fallback := StandardMaterial3D.new()
	fallback.albedo_color = Color(0.051, 0.051, 0.059, 1.0)
	fallback.roughness = 0.95
	fallback.metallic = 0.0
	fallback.cull_mode = BaseMaterial3D.CULL_DISABLED
	return fallback


func _ensure_visual_nodes() -> void:
	if _fragment_root != null:
		return

	_tether_mat = _make_dense_ink_mat(2.5, 0.012, 0.12)
	var frag_mat: Material = _make_dense_ink_mat(2.15, 0.020, 0.18)
	if frag_mat is ShaderMaterial:
		_shadow_ink_mat = frag_mat as ShaderMaterial

	_exhausted_mat = StandardMaterial3D.new()
	_exhausted_mat.albedo_color = Color(0.17, 0.18, 0.20, 0.85) # #2B2E31 exhausted fade
	_exhausted_mat.roughness = 0.96
	_exhausted_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_exhausted_mat.cull_mode = BaseMaterial3D.CULL_DISABLED

	_suppress_mat = StandardMaterial3D.new()
	_suppress_mat.albedo_color = Color(0.45, 0.13, 0.10, 0.90)
	_suppress_mat.emission_enabled = true
	_suppress_mat.emission = Color(0.722, 0.200, 0.165, 1.0)
	_suppress_mat.emission_energy_multiplier = 0.55
	_suppress_mat.cull_mode = BaseMaterial3D.CULL_DISABLED

	# Build sculpted non-humanoid dragon-fragment spirit rig.
	_fragment_root = Node3D.new()
	_fragment_root.name = "LivingDragonFragment"
	add_child(_fragment_root)

	_frag_pool_inst = MeshInstance3D.new()
	_frag_pool_inst.name = "InkPuddleBase"
	_frag_pool_inst.mesh = _build_ink_pool_mesh(0.68)
	_frag_pool_inst.material_override = frag_mat
	_frag_pool_inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_fragment_root.add_child(_frag_pool_inst)

	_frag_core_inst = MeshInstance3D.new()
	_frag_core_inst.name = "DragonFragmentCore"
	_frag_core_inst.mesh = _build_dragon_fragment_core()
	_frag_core_inst.material_override = frag_mat
	_frag_core_inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	_fragment_root.add_child(_frag_core_inst)

	var arm_mesh_l: ArrayMesh = _build_claw_arm_mesh(-1.0)
	_frag_arm_l = MeshInstance3D.new()
	_frag_arm_l.name = "FragmentArmL"
	_frag_arm_l.mesh = arm_mesh_l
	_frag_arm_l.material_override = frag_mat
	_frag_arm_l.position = Vector3(-0.22, 0.98, -0.02)
	_fragment_root.add_child(_frag_arm_l)

	var arm_mesh_r: ArrayMesh = _build_claw_arm_mesh(1.0)
	_frag_arm_r = MeshInstance3D.new()
	_frag_arm_r.name = "FragmentArmR"
	_frag_arm_r.mesh = arm_mesh_r
	_frag_arm_r.material_override = frag_mat
	_frag_arm_r.position = Vector3(0.22, 0.98, -0.02)
	_fragment_root.add_child(_frag_arm_r)

	# 5 individually animated sinuous calligraphic ink tendrils!
	_frag_tendrils.clear()
	var origins: Array[Vector3] = [
		Vector3(-0.18, 0.42, 0.14),
		Vector3(0.18, 0.44, 0.14),
		Vector3(-0.24, 0.86, 0.16),
		Vector3(0.24, 0.84, 0.16),
		Vector3(0.0, 1.18, 0.18),
	]
	var dirs: Array[Vector3] = [
		Vector3(-0.62, 0.18, 0.76).normalized(),
		Vector3(0.62, 0.22, 0.75).normalized(),
		Vector3(-0.50, 0.44, 0.74).normalized(),
		Vector3(0.50, 0.40, 0.77).normalized(),
		Vector3(0.04, 0.56, 0.83).normalized(),
	]
	for ti: int in range(5):
		var t_mi := MeshInstance3D.new()
		t_mi.name = "InkTendril_%d" % ti
		t_mi.mesh = _build_tendril_mesh(dirs[ti], 1.18 + float(ti % 3) * 0.28, 0.14, float(ti) * 1.35)
		t_mi.material_override = frag_mat
		t_mi.position = origins[ti]
		t_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_fragment_root.add_child(t_mi)
		_frag_tendrils.append(t_mi)

	_tether_imm = ImmediateMesh.new()
	_tether_mesh_inst = MeshInstance3D.new()
	_tether_mesh_inst.name = "ShadowInkTether"
	_tether_mesh_inst.mesh = _tether_imm
	_tether_mesh_inst.material_override = _tether_mat
	_tether_mesh_inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_tether_mesh_inst.visible = false
	add_child(_tether_mesh_inst)

	_dash_trail_imm = ImmediateMesh.new()
	_dash_trail_inst = MeshInstance3D.new()
	_dash_trail_inst.name = "ShadowDashTrail"
	_dash_trail_inst.mesh = _dash_trail_imm
	_dash_trail_inst.material_override = frag_mat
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
		if _fragment_root != null:
			_fragment_root.visible = false


func bind_skeleton(skel: Skeleton3D, owner_node: Node3D) -> void:
	_skeleton = skel
	_owner_node = owner_node
	_shadow_mesh = null
	_ensure_visual_nodes()

	if _skeleton != null:
		_bone_root = _skeleton.find_bone("ShadowRoot")
		if _bone_root >= 0:
			_shadow_root_base = _skeleton.get_bone_pose_position(_bone_root)
			_skeleton.set_bone_pose_scale(_bone_root, Vector3.ZERO)

	if _owner_node != null:
		var anim_nodes: Array[Node] = _owner_node.find_children("*", "AnimationPlayer", true, false)
		if not anim_nodes.is_empty():
			var anim_player: AnimationPlayer = anim_nodes[0] as AnimationPlayer
			if anim_player != null:
				process_priority = anim_player.process_priority + 2
		else:
			process_priority = 2

		# Permanently hide the rejected shark-like Shadow_taper mesh!
		var mesh_nodes: Array[Node] = _owner_node.find_children("*", "MeshInstance3D", true, false)
		for node in mesh_nodes:
			var mi: MeshInstance3D = node as MeshInstance3D
			if mi != null and mi.name.contains("Shadow"):
				_shadow_mesh = mi
				_shadow_mesh.visible = false
				break

		_frag_world_pos = _owner_node.global_position + Vector3(-1.05, 0.0, 0.55)
		_frag_initialized = true

	_sync_saved_loss_state()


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


func set_dormant(dormant: bool) -> void:
	if logic.sacrificed or logic.mode == "suppressed":
		return
	if dormant:
		if logic.set_mode("dormant"):
			_emit_shadow_state("dormant")
	elif logic.mode == "dormant":
		if logic.set_mode("following"):
			_emit_shadow_state("following")


func command_detach(target_pos: Vector3, duration: float = 0.0) -> void:
	if not can_stabilize_ink():
		return
	var anchor_p: Vector3 = _owner_node.global_position if _owner_node != null else global_position
	var delta_v: Vector3 = target_pos - anchor_p
	if delta_v.length() > DETACH_MAX_TETHER_M:
		target_pos = anchor_p + delta_v.normalized() * DETACH_MAX_TETHER_M
	logic.detach_target = target_pos
	logic.detach_timer = maxf(duration, 0.0)
	if logic.set_mode("detached"):
		_emit_shadow_state("detached")
	_trigger_nearby_shadow_seals(target_pos)


func recall_shadow() -> void:
	if logic.sacrificed or logic.mode == "suppressed":
		return
	logic.detach_timer = 0.0
	if logic.set_mode("following"):
		_emit_shadow_state("following")


func command_protective(duration: float = 1.4) -> void:
	if not can_stabilize_ink():
		return
	logic.protective_timer = maxf(duration, 0.4)
	if logic.set_mode("protective"):
		_emit_shadow_state("protective")


func intercept_lethal_hit(hero_pos: Vector3) -> bool:
	if not can_stabilize_ink():
		return false
	logic.protective_timer = 0.0
	logic.exhausted_timer = DEFAULT_EXHAUST_SEC
	_frag_world_pos = hero_pos + Vector3(0.0, 0.0, 0.25)
	if logic.set_mode("exhausted"):
		_emit_shadow_state("exhausted")
	return true


func set_fusion_mode(duration: float = 6.5) -> void:
	if not can_stabilize_ink():
		return
	logic.fusion_timer = maxf(duration, 1.0)
	if logic.set_mode("fusion"):
		_emit_shadow_state("fusion")


func set_exhausted(duration: float = DEFAULT_EXHAUST_SEC) -> void:
	if logic.sacrificed or logic.mode == "suppressed":
		return
	logic.exhausted_timer = maxf(duration, 0.5)
	logic.fusion_timer = 0.0
	if logic.set_mode("exhausted"):
		_emit_shadow_state("exhausted")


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
		logic.fusion_timer = 0.0
		if logic.set_mode("suppressed"):
			_emit_shadow_state("suppressed")
	else:
		if logic.mode == "suppressed":
			logic.suppressed_obelisk_pos = Vector3.ZERO
			if logic.set_mode("following"):
				_emit_shadow_state("following")


func _trigger_nearby_shadow_seals(world_pos: Vector3) -> void:
	if not is_inside_tree():
		return
	for grp: String in ["shadow_seal", "ink_conduit"]:
		for node in get_tree().get_nodes_in_group(grp):
			var n3: Node3D = node as Node3D
			if n3 != null and is_instance_valid(n3) and n3.global_position.distance_to(world_pos) <= 3.8:
				if n3.has_method("on_shadow_activated"):
					n3.call("on_shadow_activated")
				elif n3.has_method("on_ink_activated"):
					n3.call("on_ink_activated")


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

	_trigger_nearby_shadow_seals(origin + flat_dir * 3.0)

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
	if _fragment_root != null:
		_fragment_root.visible = false
	if _tether_mesh_inst != null:
		_tether_mesh_inst.visible = false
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
	box_shape.size = Vector3(2.3, 0.24, span_len + 0.6)
	col_shape.shape = box_shape
	bridge.add_child(col_shape)

	# Sculptural organic calligraphy arched bridge (replaces BoxMesh + box rails!).
	var deck := MeshInstance3D.new()
	deck.name = "FinalOrganicBridgeMesh"
	deck.mesh = WarriorVisualRig.build_organic_bridge_mesh(span_len + 0.6, 2.35)
	deck.material_override = _make_dense_ink_mat(1.15, 0.014, 0.12)
	bridge.add_child(deck)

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
	logic.exhausted_timer = 0.0
	logic.fusion_timer = 0.0
	logic.protective_timer = 0.0
	logic.detach_timer = 0.0
	logic.suppressed_obelisk_pos = Vector3.ZERO
	logic.mode = "following"

	# Keep rejected shark mesh hidden! Only reveal our sculpted dragon fragment.
	if _shadow_mesh != null:
		_shadow_mesh.visible = false
	if _fragment_root != null:
		_fragment_root.visible = true
	if _skeleton != null and _bone_root >= 0:
		_skeleton.set_bone_pose_scale(_bone_root, Vector3.ZERO)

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
	if _fragment_root != null and _fragment_root.visible:
		return _fragment_root.global_position + Vector3(0.0, 0.95, 0.0)
	if _owner_node != null:
		return _owner_node.global_position + Vector3(-0.95, 1.0, 0.4)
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

	if _shadow_mesh != null and _shadow_mesh.visible:
		_shadow_mesh.visible = false
	if _skeleton != null and _bone_root >= 0:
		_skeleton.set_bone_pose_scale(_bone_root, Vector3.ZERO)

	_update_dragon_fragment(delta)
	_update_detached_visuals()


func _update_dragon_fragment(delta: float) -> void:
	if _fragment_root == null:
		return

	if logic.sacrificed or logic.mode == "sacrificed" or logic.mode == "fusion":
		_fragment_root.visible = false
		return

	_fragment_root.visible = true
	var t: float = logic.autonomous_clock
	var owner_pos: Vector3 = _owner_node.global_position if _owner_node != null else global_position
	var owner_fwd := Vector3.FORWARD
	if _owner_node != null and _owner_node.has_method("get_facing"):
		var f_var: Variant = _owner_node.call("get_facing")
		if f_var is Vector3:
			owner_fwd = f_var
	var owner_right: Vector3 = owner_fwd.cross(Vector3.UP).normalized()
	if owner_right.length_squared() < 0.001:
		owner_right = Vector3.RIGHT

	# Autonomous target position based on Living Shadow state (never overlapping hero's arm!).
	var drift := Vector3(sin(t * 1.8) * 0.16, 0.0, cos(t * 1.3) * 0.14)
	var target_pos: Vector3 = owner_pos - owner_right * 1.15 - owner_fwd * 0.65 + drift
	var target_scale := Vector3.ONE
	var look_dir: Vector3 = owner_fwd
	var use_mat: Material = _shadow_ink_mat if _shadow_ink_mat != null else _tether_mat

	match logic.mode:
		"dormant":
			target_pos = owner_pos - owner_right * 0.72 - owner_fwd * 0.25
			target_scale = Vector3(1.15, 0.08, 1.15)
		"following":
			# Subtle independent personality: occasionally glides slightly ahead during calm exploration!
			if logic.warrior_state == "idle" and sin(t * 0.55) > 0.65:
				target_pos += owner_fwd * 0.55
			elif logic.warrior_state in ["light_attack", "heavy_attack", "parry_counter"]:
				var side_s: float = -1.0 if logic.warrior_attack_index == 2 else 1.0
				target_pos = owner_pos + owner_right * (side_s * 1.25) - owner_fwd * 0.35
		"detached":
			if owner_pos.distance_to(logic.detach_target) > DETACH_MAX_TETHER_M:
				recall_shadow()
			else:
				target_pos = logic.detach_target
				look_dir = (logic.detach_target - owner_pos)
				if look_dir.length_squared() < 0.01:
					look_dir = owner_fwd
		"protective":
			target_pos = owner_pos + owner_fwd * 1.05
			target_scale = Vector3(1.25, 1.15, 1.05)
		"attacking":
			var prog: float = 1.0 - (logic.lunge_timer / LUNGE_DURATION)
			var eased: float = 1.0 - pow(1.0 - clampf(prog, 0.0, 1.0), 2.0)
			target_pos = logic.lunge_origin + logic.lunge_dir * (LUNGE_RANGE * eased)
			target_pos.y = owner_pos.y
			look_dir = logic.lunge_dir
			target_scale = Vector3(1.1, 1.05, 1.35)
		"anchoring":
			target_pos = logic.anchor_target - owner_fwd * 0.45
			target_pos.y = owner_pos.y
			look_dir = logic.anchor_target - target_pos
			target_scale = Vector3(1.05, 0.88, 1.12)
		"exhausted":
			target_pos = owner_pos - owner_right * 0.82 - owner_fwd * 0.45
			target_scale = Vector3(0.88, 0.28, 0.88)
			use_mat = _exhausted_mat
		"suppressed":
			target_pos = owner_pos - owner_right * 1.05 - owner_fwd * 0.25
			target_scale = Vector3(0.85, 0.62, 0.85)

	if not _frag_initialized:
		_frag_world_pos = target_pos
		_frag_initialized = true
	var follow_rate: float = 18.0 if logic.mode == "attacking" else (11.0 if logic.mode == "protective" else 6.5)
	_frag_world_pos = _frag_world_pos.lerp(target_pos, 1.0 - exp(-follow_rate * maxf(delta, 0.001)))
	_fragment_root.global_position = _frag_world_pos
	_fragment_root.scale = _fragment_root.scale.lerp(target_scale, 1.0 - exp(-9.0 * maxf(delta, 0.001)))

	var flat_look := Vector3(look_dir.x, 0.0, look_dir.z)
	if flat_look.length_squared() > 0.001:
		var target_yaw: float = atan2(-flat_look.x, -flat_look.z)
		_fragment_root.rotation.y = lerp_angle(_fragment_root.rotation.y, target_yaw, 1.0 - exp(-8.0 * maxf(delta, 0.001)))

	# Apply material smoothly (exhausted pale charcoal vs matte #0D0D0F carbon ink).
	if _frag_core_inst != null and _frag_core_inst.material_override != use_mat:
		_frag_core_inst.material_override = use_mat
		_frag_pool_inst.material_override = use_mat
		_frag_arm_l.material_override = use_mat
		_frag_arm_r.material_override = use_mat
		for tm: MeshInstance3D in _frag_tendrils:
			tm.material_override = use_mat

	# Fluid serpentine non-human motion across body, clawed arms & 5 phase-lagged tendrils!
	if _frag_core_inst != null:
		_frag_core_inst.rotation = Vector3(sin(t * 2.2) * 0.08 + (0.28 if logic.mode == "anchoring" else 0.0), sin(t * 1.4) * 0.14, cos(t * 1.7) * 0.06)
		_frag_core_inst.position.y = sin(t * 2.9) * 0.06
	if _frag_arm_l != null and _frag_arm_r != null:
		var claw_reach: float = -0.55 if logic.mode in ["anchoring", "attacking", "protective"] else 0.0
		_frag_arm_l.rotation = Vector3(claw_reach + sin(t * 2.6) * 0.16, 0.0, -0.18 + cos(t * 2.1) * 0.10)
		_frag_arm_r.rotation = Vector3(claw_reach - sin(t * 2.6) * 0.16, 0.0, 0.18 - cos(t * 2.1) * 0.10)
	for ti: int in range(_frag_tendrils.size()):
		var tm: MeshInstance3D = _frag_tendrils[ti]
		var ph: float = float(ti) * 1.25
		tm.rotation = Vector3(sin(t * 2.8 + ph) * 0.18, cos(t * 2.1 + ph) * 0.24, sin(t * 3.4 + ph * 0.7) * 0.14)


func _update_detached_visuals() -> void:
	if _tether_mesh_inst == null or _dash_trail_inst == null:
		return

	if logic.mode == "anchoring":
		var origin: Vector3 = _get_shadow_anchor_world_pos()
		_tether_mesh_inst.material_override = _tether_mat
		_draw_ink_ribbon(_tether_imm, origin, logic.anchor_target + Vector3(0.0, 0.12, 0.0), 0.32, 0.18, 0.08)
		_tether_mesh_inst.visible = true
	elif logic.mode == "suppressed":
		var origin: Vector3 = _get_shadow_anchor_world_pos()
		_tether_mesh_inst.material_override = _suppress_mat
		_draw_ink_ribbon(_tether_imm, origin, logic.suppressed_obelisk_pos + Vector3(0.0, 1.2, 0.0), -0.15, 0.12, 0.14)
		_tether_mesh_inst.visible = true
	elif logic.mode == "detached" and _owner_node != null:
		_tether_mesh_inst.material_override = _tether_mat
		_draw_ink_ribbon(_tether_imm, _owner_node.global_position + Vector3(0.0, 0.06, 0.0), _frag_world_pos + Vector3(0.0, 0.06, 0.0), 0.04, 0.09, 0.05)
		_tether_mesh_inst.visible = true
	else:
		_tether_mesh_inst.visible = false

	if logic.mode == "attacking" and logic.lunge_timer > 0.0:
		_draw_ink_ribbon(_dash_trail_imm, logic.lunge_origin, _frag_world_pos + Vector3(0.0, 0.85, 0.0), 0.10, 0.10, 0.36)
		_dash_trail_inst.visible = true
	else:
		_dash_trail_inst.visible = false


# ==============================================================================
# PROCEDURAL DRAGON-FRAGMENT GEOMETRY (Zero shark resemblance!)
# ==============================================================================

static func _build_ink_pool_mesh(radius: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var segs: int = 16
	var center := Vector3(0.0, 0.02, 0.04)
	for k: int in range(segs):
		var a0: float = float(k) * TAU / float(segs)
		var a1: float = float(k + 1) * TAU / float(segs)
		var r0: float = radius * (0.68 + 0.26 * sin(a0 * 3.0 + 0.4) + 0.14 * cos(a0 * 5.0 - 0.8))
		var r1: float = radius * (0.68 + 0.26 * sin(a1 * 3.0 + 0.4) + 0.14 * cos(a1 * 5.0 - 0.8))
		var p0 := center + Vector3(cos(a0) * r0, 0.0, sin(a0) * r0)
		var p1 := center + Vector3(cos(a1) * r1, 0.0, sin(a1) * r1)
		WarriorVisualRig._emit_tri_out(st, p0, p1, center, Vector2(0.0, 0.0), Vector2(1.0, 0.0), Vector2(0.5, 0.5),
			Color(0.25, 0.95, 0.45, 1.0), Color(0.25, 0.95, 0.45, 1.0), Color(0.0, 0.05, 0.32, 1.0), Vector3.UP, 1)
	st.generate_normals()
	st.index()
	return st.commit()


static func _build_dragon_fragment_core() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var spine: Array[Vector3] = [
		Vector3(0.0, 0.02, 0.12),
		Vector3(0.05, 0.45, 0.20),
		Vector3(-0.04, 0.90, 0.02),
		Vector3(0.0, 1.28, -0.16),
		Vector3(0.0, 1.50, -0.24),
	]
	var radii: Array[Vector2] = [
		Vector2(0.28, 0.24), Vector2(0.17, 0.14), Vector2(0.25, 0.18),
		Vector2(0.16, 0.14), Vector2(0.10, 0.13),
	]
	WarriorVisualRig._emit_loft_elliptic(st, spine, radii, 8, 0.12, 0.40, 0.35, 0.96, 1)
	# Miniature sculpted dragon snout & swept twin curved horns (forward = -Z!).
	var hp: Vector3 = spine[4]
	WarriorVisualRig._emit_tube(st, [hp, hp + Vector3(0.0, 0.03, -0.18), hp + Vector3(0.0, -0.02, -0.32)], [0.095, 0.068, 0.026], 6, [0.12, 0.22, 0.35], [0.05, 0.2, 0.45], [0.7, 0.88, 1.0], 2)
	for side: float in [-1.0, 1.0]:
		WarriorVisualRig._emit_tube(st, [hp + Vector3(side * 0.07, 0.07, -0.02), hp + Vector3(side * 0.15, 0.25, 0.16), hp + Vector3(side * 0.12, 0.39, 0.38)], [0.030, 0.017, 0.005], 5, [0.18, 0.45, 0.78], [0.1, 0.45, 0.95], [0.75, 0.92, 1.0], 3 + int(side > 0.0))
	st.generate_normals()
	st.index()
	return st.commit()


static func _build_claw_arm_mesh(side: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var el := Vector3(side * 0.18, -0.18, -0.22)
	var wr := Vector3(side * 0.12, -0.26, -0.52)
	WarriorVisualRig._emit_tube(st, [Vector3.ZERO, el, wr], [0.068, 0.048, 0.032], 6, [0.1, 0.25, 0.4], [0.05, 0.2, 0.45], [0.55, 0.78, 0.94], 1)
	for ci: int in range(-1, 2):
		var tip := wr + Vector3(float(ci) * 0.065 + side * 0.03, -0.05, -0.19)
		WarriorVisualRig._emit_tube(st, [wr, wr.lerp(tip, 0.55), tip], [0.019, 0.011, 0.003], 4, [0.35, 0.55, 0.85], [0.3, 0.65, 1.0], [0.78, 0.92, 1.0], 2)
	st.generate_normals()
	st.index()
	return st.commit()


static func _build_tendril_mesh(dir: Vector3, length: float, w_start: float, phase: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	WarriorVisualRig._emit_ink_ribbon(st, Vector3.ZERO, dir, Vector3.UP, length, w_start, 0.018, 9, 0.24, phase, 0.18, 1.0, 1)
	st.generate_normals()
	st.index()
	return st.commit()
