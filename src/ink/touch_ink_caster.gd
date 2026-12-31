class_name TouchInkCaster
extends Node3D

## Organic Brush-Stroke Ink Drawing & Slash-Casting System for SHADOW INK — REFORGED.
## Replaces flat brown BoxMesh slabs with pooled sculptural ArrayMesh calligraphy constructs,
## drives the 6-stage lifecycle (drawing -> spreading -> forming -> shadow_anchoring ->
## active -> cracking_dissolve) via ink_construct.gdshader stage_progress (0..6),
## adds 0.25s bridge expiry grace collision safety, and supports all 7 ink uses while
## keeping 100% backward API compatibility and zero leftover StaticBody3D children on clear_all().

signal construct_created(info: Dictionary)
signal construct_stabilized(kind: String, duration: float)
signal construct_expired(kind: String)
signal stroke_rejected(reason: String)

const INK_CONSTRUCT_SHADER_PATH := "res://assets/shaders/ink_construct.gdshader"
const DRY_BRUSH_ATLAS_PATH := "res://assets/textures/dry_brush_atlas.png"
const BLEED_NOISE_PATH := "res://assets/textures/ink_bleed_noise.png"

const MIN_POINT_SPACING_PX := 12.0
const MAX_STROKE_SAMPLES := 24
const MIN_STROKE_LENGTH_M := 1.0
const BASE_MAX_STROKE_LENGTH_M := 8.5
const EXTENDED_MAX_STROKE_LENGTH_M := 11.0
const MAX_SLOPE_DEG := 35.0
const PLAYER_CLEARANCE_M := 0.92
const INK_ENERGY_COST := 18.0
const CAST_COOLDOWN_SEC := 0.45
const BRIDGE_LIFETIME_SEC := 7.0
const BARRIER_LIFETIME_SEC := 4.2
const SELF_INK_BARRIER_LIFETIME_SEC := 2.6
const PLATFORM_LIFETIME_SEC := 6.0
const TRAP_LIFETIME_SEC := 4.5
const CONDUIT_LIFETIME_SEC := 8.0
const REVEAL_LIFETIME_SEC := 6.5
const COMBAT_WARD_LIFETIME_SEC := 1.6
const DISSOLVE_WARNING_SEC := 1.5
const BRIDGE_GRACE_SEC := 0.25
const BRIDGE_WIDTH_M := 1.85
const BARRIER_HEIGHT_M := 2.05
const BARRIER_THICKNESS_M := 0.26
const MAX_POOL_SLOTS := 8


class InkConstructEntry extends RefCounted:
	var kind: String = ""
	var start: Vector3 = Vector3.ZERO
	var end: Vector3 = Vector3.ZERO
	var dir: Vector3 = Vector3.FORWARD
	var delay_left: float = 0.0
	var delay_total: float = 0.24
	var lifetime_left: float = 0.0
	var max_lifetime: float = 0.0
	var grace_left: float = 0.0
	var stabilized: bool = false
	var expiring_visual_done: bool = false
	var is_self_ink: bool = false
	var stage_name: String = "drawing"
	var trap_tick_timer: float = 0.0
	var body: StaticBody3D = null
	var col_shape: CollisionShape3D = null
	var mesh_inst: MeshInstance3D = null
	var mat: Material = null


var ink_energy: float = 100.0
var max_ink_energy: float = 100.0

var _owner_warrior: Node3D = null
var _owner_shadow: Node3D = null
var _cooldown_left: float = 0.0
var _constructs: Array[InkConstructEntry] = []

# Pre-allocated reusable object pools (detached from tree when idle -> 0 StaticBody3D children after clear_all!).
var _body_pool: Array[StaticBody3D] = []
var _mesh_pool: Array[MeshInstance3D] = []
var _mat_pool: Array[Material] = []

var _drawing_active: bool = false
var _active_cam: Camera3D = null
var _preview_plane_y: float = 0.0
var _screen_points: Array[Vector2] = []
var _preview_world_points: Array[Vector3] = []

var _preview_mesh_inst: MeshInstance3D = null
var _preview_imm: ImmediateMesh = null
var _preview_mat: Material = null

var _atlas_tex: Texture2D = null
var _noise_tex: Texture2D = null
var _cached_barrier_mesh: ArrayMesh = null
var _cached_platform_mesh: ArrayMesh = null
var _cached_trap_mesh: ArrayMesh = null


func _ready() -> void:
	_load_shared_assets()
	_ensure_preview_nodes()


func _exit_tree() -> void:
	# Free detached pooled nodes cleanly to avoid orphan leaks on exit.
	for b: StaticBody3D in _body_pool:
		if is_instance_valid(b):
			b.free()
	_body_pool.clear()
	for m: MeshInstance3D in _mesh_pool:
		if is_instance_valid(m):
			m.free()
	_mesh_pool.clear()
	_mat_pool.clear()


func _load_shared_assets() -> void:
	if _atlas_tex == null and ResourceLoader.exists(DRY_BRUSH_ATLAS_PATH):
		_atlas_tex = load(DRY_BRUSH_ATLAS_PATH) as Texture2D
	if _noise_tex == null and ResourceLoader.exists(BLEED_NOISE_PATH):
		_noise_tex = load(BLEED_NOISE_PATH) as Texture2D
	if _cached_barrier_mesh == null:
		_cached_barrier_mesh = WarriorVisualRig.build_organic_barrier_mesh(2.6, BARRIER_HEIGHT_M)
	if _cached_platform_mesh == null:
		_cached_platform_mesh = WarriorVisualRig.build_organic_platform_mesh(1.45)
	if _cached_trap_mesh == null:
		_cached_trap_mesh = WarriorVisualRig.build_organic_trap_mesh(2.15)


func _get_event_bus() -> Node:
	return get_node_or_null("/root/EventBus")


func _get_save_manager() -> Node:
	return get_node_or_null("/root/SaveManager")


func _has_ability(ability_id: String) -> bool:
	var save_mgr: Node = _get_save_manager()
	if save_mgr != null and save_mgr.has_method("has_ability"):
		return bool(save_mgr.call("has_ability", ability_id))
	return false


func _get_max_stroke_length() -> float:
	if _has_ability("extended_bridge"):
		return EXTENDED_MAX_STROKE_LENGTH_M
	return BASE_MAX_STROKE_LENGTH_M


func _has_dual_construct() -> bool:
	return _has_ability("dual_construct")


func _has_self_ink_mastery() -> bool:
	return _has_ability("barrier_parry") or _has_ability("blade_shadow_union")


func _make_construct_material(wetness: float, fade_ratio: float, seal_glow: float, stage_prog: float = 1.0) -> Material:
	_load_shared_assets()
	if ResourceLoader.exists(INK_CONSTRUCT_SHADER_PATH):
		var shader_res: Resource = load(INK_CONSTRUCT_SHADER_PATH)
		if shader_res is Shader:
			var sm := ShaderMaterial.new()
			sm.shader = shader_res as Shader
			sm.set_shader_parameter("wetness", wetness)
			sm.set_shader_parameter("fade_ratio", fade_ratio)
			sm.set_shader_parameter("seal_glow", seal_glow)
			sm.set_shader_parameter("stage_progress", stage_prog)
			sm.set_shader_parameter("ink_color", Color(0.051, 0.051, 0.059, 1.0))
			sm.set_shader_parameter("edge_scissor", 0.36)
			if _atlas_tex != null:
				sm.set_shader_parameter("dry_brush_atlas", _atlas_tex)
			if _noise_tex != null:
				sm.set_shader_parameter("ink_bleed_noise", _noise_tex)
			return sm
	var fallback := StandardMaterial3D.new()
	fallback.albedo_color = Color(0.051, 0.051, 0.059, clampf(0.45 + wetness * 0.55, 0.20, 1.0) * fade_ratio)
	fallback.roughness = 0.94
	fallback.metallic = 0.0
	fallback.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	fallback.cull_mode = BaseMaterial3D.CULL_DISABLED
	return fallback


func _acquire_material(wetness: float, fade_ratio: float, seal_glow: float, stage_prog: float) -> Material:
	var mat: Material
	if not _mat_pool.is_empty():
		mat = _mat_pool.pop_back()
		_set_mat_params(mat, wetness, fade_ratio, seal_glow, stage_prog)
	else:
		mat = _make_construct_material(wetness, fade_ratio, seal_glow, stage_prog)
	return mat


func _release_material(mat: Material) -> void:
	if mat == null:
		return
	if _mat_pool.size() < MAX_POOL_SLOTS:
		_mat_pool.append(mat)


func _acquire_body() -> StaticBody3D:
	while not _body_pool.is_empty():
		var b: StaticBody3D = _body_pool.pop_back()
		if is_instance_valid(b):
			return b
	var body := StaticBody3D.new()
	body.collision_layer = 4
	body.collision_mask = 0
	body.add_to_group("ink_construct")
	var col := CollisionShape3D.new()
	col.name = "Col"
	col.shape = BoxShape3D.new()
	body.add_child(col)
	var mesh_inst := MeshInstance3D.new()
	mesh_inst.name = "ConstructMesh"
	body.add_child(mesh_inst)
	return body


func _release_body(body: StaticBody3D) -> void:
	if not is_instance_valid(body):
		return
	if body.get_parent() != null:
		body.get_parent().remove_child(body)
	var col: CollisionShape3D = body.get_node_or_null("Col") as CollisionShape3D
	if col != null:
		col.disabled = true
	if body.is_in_group("ink_barrier"):
		body.remove_from_group("ink_barrier")
	if _body_pool.size() < MAX_POOL_SLOTS:
		_body_pool.append(body)
	else:
		body.queue_free()


func _acquire_mesh_inst() -> MeshInstance3D:
	while not _mesh_pool.is_empty():
		var m: MeshInstance3D = _mesh_pool.pop_back()
		if is_instance_valid(m):
			m.visible = true
			return m
	return MeshInstance3D.new()


func _release_mesh_inst(mi: MeshInstance3D) -> void:
	if not is_instance_valid(mi):
		return
	if mi.get_parent() != null:
		mi.get_parent().remove_child(mi)
	mi.visible = false
	if _mesh_pool.size() < MAX_POOL_SLOTS:
		_mesh_pool.append(mi)
	else:
		mi.queue_free()


func _set_mat_params(mat: Material, wetness: float, fade_ratio: float, seal_glow: float, stage_prog: float = 4.5) -> void:
	if mat is ShaderMaterial:
		var sm: ShaderMaterial = mat as ShaderMaterial
		sm.set_shader_parameter("wetness", wetness)
		sm.set_shader_parameter("fade_ratio", fade_ratio)
		sm.set_shader_parameter("seal_glow", seal_glow)
		sm.set_shader_parameter("stage_progress", stage_prog)
	elif mat is StandardMaterial3D:
		var std: StandardMaterial3D = mat as StandardMaterial3D
		std.albedo_color.a = clampf((0.40 + wetness * 0.60) * fade_ratio, 0.08, 1.0)


func _ensure_preview_nodes() -> void:
	if _preview_mesh_inst != null:
		return
	_preview_imm = ImmediateMesh.new()
	_preview_mat = _make_construct_material(0.24, 1.0, 0.45, 0.65)
	_preview_mesh_inst = MeshInstance3D.new()
	_preview_mesh_inst.name = "WetInkStrokePreview"
	_preview_mesh_inst.mesh = _preview_imm
	_preview_mesh_inst.material_override = _preview_mat
	_preview_mesh_inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_preview_mesh_inst.visible = false
	add_child(_preview_mesh_inst)


func bind_owner(warrior: Node3D, shadow: Node3D = null) -> void:
	_owner_warrior = warrior
	if shadow != null:
		_owner_shadow = shadow
	elif warrior != null and warrior.has_method("get_shadow"):
		var sh: Variant = warrior.call("get_shadow")
		if sh is Node3D:
			_owner_shadow = sh as Node3D


func get_cooldown_remaining() -> float:
	return _cooldown_left


func reset_cooldown() -> void:
	_cooldown_left = 0.0


func get_stroke_sample_count() -> int:
	return _screen_points.size()


func get_active_construct_count() -> int:
	return _constructs.size()


func get_active_constructs() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for entry in _constructs:
		out.append({
			"kind": entry.kind,
			"stage": entry.stage_name,
			"start": entry.start,
			"end": entry.end,
			"stabilized": entry.stabilized,
			"delay_left": entry.delay_left,
			"remaining": entry.lifetime_left,
			"max_duration": entry.max_lifetime,
		})
	return out


func get_primary_construct_info() -> Dictionary:
	if _constructs.is_empty():
		return {}
	var e: InkConstructEntry = _constructs[_constructs.size() - 1]
	return {
		"kind": e.kind,
		"stage": e.stage_name,
		"pending": not e.stabilized,
		"delay_left": e.delay_left,
		"remaining": e.lifetime_left,
		"max_duration": e.max_lifetime,
	}


func clear_all() -> void:
	cancel_screen_stroke()
	for i in range(_constructs.size() - 1, -1, -1):
		var entry: InkConstructEntry = _constructs[i]
		_destroy_entry(entry, false)
	_constructs.clear()


func clear_constructs() -> void:
	clear_all()


func cancel_screen_stroke() -> void:
	_drawing_active = false
	_active_cam = null
	_screen_points.clear()
	_preview_world_points.clear()
	if _preview_imm != null:
		_preview_imm.clear_surfaces()
	if _preview_mesh_inst != null:
		_preview_mesh_inst.visible = false


func begin_screen_stroke(screen_pos: Vector2, cam: Camera3D) -> void:
	_ensure_preview_nodes()
	_screen_points.clear()
	_preview_world_points.clear()
	_drawing_active = true
	_active_cam = cam
	_preview_plane_y = _owner_warrior.global_position.y if _owner_warrior != null else global_position.y

	_screen_points.append(screen_pos)
	if cam != null:
		var proj: Dictionary = _project_screen_to_world(screen_pos, cam, _preview_plane_y, false)
		if bool(proj.get("valid", false)):
			var pt_var: Variant = proj.get("point", Vector3.ZERO)
			if pt_var is Vector3:
				_preview_world_points.append(pt_var)

	var bus: Node = _get_event_bus()
	if bus != null:
		if bus.has_signal("ink_stroke_started"):
			bus.emit_signal("ink_stroke_started", screen_pos)
		if bus.has_signal("sfx_requested"):
			var sfx_pos: Vector3 = _owner_warrior.global_position if _owner_warrior != null else global_position
			bus.emit_signal("sfx_requested", "brush_draw", sfx_pos)
		if bus.has_signal("haptic_requested"):
			bus.emit_signal("haptic_requested", "ink_draw")


func append_screen_stroke(screen_pos: Vector2) -> void:
	if not _drawing_active:
		return
	if not _screen_points.is_empty():
		var last_pt: Vector2 = _screen_points[_screen_points.size() - 1]
		if screen_pos.distance_to(last_pt) < MIN_POINT_SPACING_PX:
			return

	if _screen_points.size() < MAX_STROKE_SAMPLES:
		_screen_points.append(screen_pos)
	else:
		_screen_points[MAX_STROKE_SAMPLES - 1] = screen_pos

	if _active_cam != null:
		var proj: Dictionary = _project_screen_to_world(screen_pos, _active_cam, _preview_plane_y, false)
		if bool(proj.get("valid", false)):
			var wp_var: Variant = proj.get("point", Vector3.ZERO)
			var wp: Vector3 = wp_var if wp_var is Vector3 else Vector3.ZERO
			if _preview_world_points.size() < MAX_STROKE_SAMPLES:
				_preview_world_points.append(wp)
			else:
				_preview_world_points[MAX_STROKE_SAMPLES - 1] = wp
		_rebuild_preview_ribbon()


func end_screen_stroke(
	cam: Camera3D,
	player_pos: Vector3,
	player_facing: Vector3,
	anchors: Array,
	forbidden_zones: Array
) -> Dictionary:
	var samples: Array[Vector2] = _screen_points.duplicate()
	cancel_screen_stroke()

	var use_cam: Camera3D = cam
	if use_cam == null:
		return _reject("no_camera")
	if samples.size() < 2:
		return _reject("too_short")

	var plane_y: float = player_pos.y
	var anchor_pairs: Array = _extract_anchor_pairs(anchors)
	var world_pts: Array[Vector3] = []
	for pt in samples:
		var proj: Dictionary = _project_screen_to_world(pt, use_cam, plane_y, true)
		if bool(proj.get("valid", false)):
			var pt_var: Variant = proj.get("point", Vector3.ZERO)
			if pt_var is Vector3:
				world_pts.append(pt_var)

	if world_pts.size() < 2:
		return _reject("invalid_projection")

	var raw_start: Vector3 = world_pts[0]
	var raw_end: Vector3 = world_pts[world_pts.size() - 1]
	var raw_span: float = raw_start.distance_to(raw_end)
	var max_len: float = _get_max_stroke_length()

	if raw_span < MIN_STROKE_LENGTH_M:
		return _reject("too_short")

	var snapped_bridge: Dictionary = _find_matching_anchor_pair(raw_start, raw_end, player_pos, anchor_pairs, max_len)
	var kind: String = "barrier"
	var final_start: Vector3 = raw_start
	var final_end: Vector3 = raw_end

	if bool(snapped_bridge.get("matched", false)):
		kind = "bridge"
		final_start = snapped_bridge.get("start", raw_start) as Vector3
		final_end = snapped_bridge.get("end", raw_end) as Vector3
	else:
		if raw_span > max_len:
			return _reject("too_long")

	var final_span: float = final_start.distance_to(final_end)
	if final_span < MIN_STROKE_LENGTH_M:
		return _reject("too_short")
	if final_span > max_len:
		return _reject("too_long")

	var horiz_len: float = Vector2(final_end.x - final_start.x, final_end.z - final_start.z).length()
	var slope_deg: float = rad_to_deg(atan2(absf(final_end.y - final_start.y), maxf(horiz_len, 0.001)))
	if slope_deg >= MAX_SLOPE_DEG:
		return _reject("steep_slope")

	if _hits_forbidden_zone(final_start, final_end, forbidden_zones):
		return _reject("forbidden_zone")

	if _cooldown_left > 0.0:
		return _reject("cooldown")
	if not _has_energy(INK_ENERGY_COST):
		return _reject("no_energy")

	var shadow_ok: bool = _can_shadow_stabilize()
	var is_self_ink: bool = false
	if not shadow_ok:
		if kind == "bridge":
			return _reject("shadow_unavailable")
		if not _has_self_ink_mastery():
			return _reject("shadow_unavailable")
		is_self_ink = true
		if final_span > 2.2:
			var mid_self: Vector3 = (final_start + final_end) * 0.5
			var half_dir: Vector3 = (final_end - final_start).normalized() * 1.1
			final_start = mid_self - half_dir
			final_end = mid_self + half_dir

	if kind == "barrier":
		var adjusted: Dictionary = _push_barrier_clear_of_player(final_start, final_end, player_pos, player_facing)
		final_start = adjusted.get("start", final_start) as Vector3
		final_end = adjusted.get("end", final_end) as Vector3
		if _hits_forbidden_zone(final_start, final_end, forbidden_zones):
			return _reject("forbidden_zone")

	_spend_energy(INK_ENERGY_COST)
	_cooldown_left = CAST_COOLDOWN_SEC

	var delay: float = 0.08 if is_self_ink else 0.24
	_spawn_construct(kind, final_start, final_end, player_facing, delay, is_self_ink)

	return {
		"accepted": true,
		"kind": kind,
		"reason": "",
		"start": final_start,
		"end": final_end,
	}


func cast_from_slash(from: Vector3, dir: Vector3, anchors: Array, index: int) -> Dictionary:
	if _cooldown_left > 0.0:
		return _reject("cooldown")
	if not _has_energy(INK_ENERGY_COST):
		return _reject("no_energy")

	var flat_dir := Vector3(dir.x, 0.0, dir.z)
	if flat_dir.length_squared() < 0.001:
		flat_dir = Vector3.FORWARD
	else:
		flat_dir = flat_dir.normalized()

	var max_len: float = _get_max_stroke_length()
	var anchor_pairs: Array = _extract_anchor_pairs(anchors)
	var kind: String = "barrier"
	var start_pos: Vector3 = Vector3.ZERO
	var end_pos: Vector3 = Vector3.ZERO

	for pair_var in anchor_pairs:
		if not (pair_var is Array):
			continue
		var pair: Array = pair_var as Array
		if not (pair[0] is Vector3 and pair[1] is Vector3):
			continue
		var a: Vector3 = pair[0]
		var b: Vector3 = pair[1]
		if a.distance_to(b) > max_len:
			continue
		var ab: Vector3 = b - a
		var ab_flat := Vector3(ab.x, 0.0, ab.z)
		if ab_flat.length_squared() < 0.25:
			continue
		var ab_dir: Vector3 = ab_flat.normalized()
		if Vector2(from.x - a.x, from.z - a.z).length() <= 3.0 and flat_dir.dot(ab_dir) > 0.55:
			kind = "bridge"
			start_pos = a
			end_pos = b
			break
		if Vector2(from.x - b.x, from.z - b.z).length() <= 3.0 and flat_dir.dot(-ab_dir) > 0.55:
			kind = "bridge"
			start_pos = b
			end_pos = a
			break

	var shadow_ok: bool = _can_shadow_stabilize()
	var is_self_ink: bool = false
	if not shadow_ok:
		if kind == "bridge":
			return _reject("shadow_unavailable")
		if not _has_self_ink_mastery():
			return _reject("shadow_unavailable")
		is_self_ink = true

	if kind == "barrier":
		var right: Vector3 = Vector3.UP.cross(flat_dir).normalized()
		var center: Vector3 = from + flat_dir * 1.55
		var half_w: float = 0.95 if is_self_ink else 1.15
		start_pos = center - right * half_w
		end_pos = center + right * half_w
		var pushed: Dictionary = _push_barrier_clear_of_player(start_pos, end_pos, from, flat_dir)
		start_pos = pushed.get("start", start_pos) as Vector3
		end_pos = pushed.get("end", end_pos) as Vector3

	_spend_energy(INK_ENERGY_COST)
	_cooldown_left = CAST_COOLDOWN_SEC

	var delay: float = 0.08 if is_self_ink else (0.14 if index >= 2 else 0.28)
	_spawn_construct(kind, start_pos, end_pos, flat_dir, delay, is_self_ink)

	return {
		"accepted": true,
		"kind": kind,
		"reason": "",
		"start": start_pos,
		"end": end_pos,
	}


func cast_ink_utility(kind: String, origin: Vector3, dir: Vector3 = Vector3.FORWARD, span_len: float = 3.2) -> Dictionary:
	# Supports all 7 ink uses: bridge, barrier, platform, trap, puzzle_conduit, hidden_path, combat_protection.
	var valid_kinds: PackedStringArray = ["bridge", "barrier", "platform", "trap", "puzzle_conduit", "hidden_path", "combat_protection"]
	if not valid_kinds.has(kind):
		return _reject("invalid_kind")
	if _cooldown_left > 0.0:
		return _reject("cooldown")
	var cost: float = 14.0 if kind in ["puzzle_conduit", "hidden_path"] else INK_ENERGY_COST
	if not _has_energy(cost):
		return _reject("no_energy")
	if not _can_shadow_stabilize() and kind in ["bridge", "platform"]:
		return _reject("shadow_unavailable")

	var flat_dir := Vector3(dir.x, 0.0, dir.z)
	flat_dir = flat_dir.normalized() if flat_dir.length_squared() > 0.001 else Vector3.FORWARD
	var start_pos: Vector3 = origin
	var end_pos: Vector3 = origin + flat_dir * maxf(span_len, MIN_STROKE_LENGTH_M)
	if kind == "barrier" or kind == "combat_protection":
		var right: Vector3 = Vector3.UP.cross(flat_dir).normalized()
		var center: Vector3 = origin + flat_dir * 1.45
		start_pos = center - right * 1.15
		end_pos = center + right * 1.15

	_spend_energy(cost)
	_cooldown_left = CAST_COOLDOWN_SEC
	_spawn_construct(kind, start_pos, end_pos, flat_dir, 0.16, kind == "combat_protection")
	return {
		"accepted": true,
		"kind": kind,
		"reason": "",
		"start": start_pos,
		"end": end_pos,
	}


func _reject(reason: String) -> Dictionary:
	stroke_rejected.emit(reason)
	return {
		"accepted": false,
		"kind": "",
		"reason": reason,
		"start": Vector3.ZERO,
		"end": Vector3.ZERO,
	}


func _can_shadow_stabilize() -> bool:
	if _owner_shadow != null and is_instance_valid(_owner_shadow) and _owner_shadow.has_method("can_stabilize_ink"):
		return bool(_owner_shadow.call("can_stabilize_ink"))
	var save_mgr: Node = _get_save_manager()
	if save_mgr != null:
		if save_mgr.has_method("is_shadow_lost"):
			return not bool(save_mgr.call("is_shadow_lost"))
		var state_var: Variant = save_mgr.get("state")
		if state_var is Dictionary and bool((state_var as Dictionary).get("shadow_lost", false)):
			return false
	return true


func _has_energy(amount: float) -> bool:
	if _owner_warrior != null and is_instance_valid(_owner_warrior) and _owner_warrior.has_method("has_ink_energy"):
		return bool(_owner_warrior.call("has_ink_energy", amount))
	return ink_energy >= amount


func _spend_energy(amount: float) -> void:
	if _owner_warrior != null and is_instance_valid(_owner_warrior) and _owner_warrior.has_method("consume_ink_energy"):
		_owner_warrior.call("consume_ink_energy", amount)
	else:
		ink_energy = maxf(0.0, ink_energy - amount)


func _project_screen_to_world(screen_pos: Vector2, cam: Camera3D, plane_y: float, sample_terrain: bool) -> Dictionary:
	var origin: Vector3 = cam.project_ray_origin(screen_pos)
	var ray_dir: Vector3 = cam.project_ray_normal(screen_pos)

	if sample_terrain and is_inside_tree() and get_world_3d() != null:
		var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
		if space != null:
			var query := PhysicsRayQueryParameters3D.create(origin, origin + ray_dir * 45.0, 1)
			var hit: Dictionary = space.intersect_ray(query)
			if not hit.is_empty():
				var hp_var: Variant = hit.get("position", Vector3.ZERO)
				if hp_var is Vector3:
					var hit_pos: Vector3 = hp_var
					if absf(hit_pos.y - plane_y) <= 3.5:
						return {"valid": true, "point": hit_pos}

	var ground_plane := Plane(Vector3.UP, plane_y)
	var hit_var: Variant = ground_plane.intersects_ray(origin, ray_dir)
	if hit_var is Vector3:
		var p: Vector3 = hit_var
		if (p - origin).dot(ray_dir) > 0.0 and p.distance_to(origin) < 60.0:
			return {"valid": true, "point": p}

	return {"valid": false, "point": Vector3.ZERO}


func _extract_anchor_pairs(anchors: Array) -> Array:
	var pairs: Array = []
	var i: int = 0
	while i < anchors.size():
		var item: Variant = anchors[i]
		if item is Array:
			var arr: Array = item as Array
			if arr.size() >= 2 and arr[0] is Vector3 and arr[1] is Vector3:
				pairs.append([arr[0], arr[1]])
		elif item is Dictionary:
			var d: Dictionary = item as Dictionary
			var va: Variant = d.get("a", d.get("start", null))
			var vb: Variant = d.get("b", d.get("end", null))
			if va is Vector3 and vb is Vector3:
				pairs.append([va, vb])
		elif item is Vector3 and (i + 1) < anchors.size() and anchors[i + 1] is Vector3:
			pairs.append([item, anchors[i + 1]])
			i += 1
		i += 1
	return pairs


func _find_matching_anchor_pair(
	stroke_start: Vector3,
	stroke_end: Vector3,
	player_pos: Vector3,
	anchor_pairs: Array,
	max_len: float
) -> Dictionary:
	var best_score: float = 99999.0
	var best_a: Vector3 = Vector3.ZERO
	var best_b: Vector3 = Vector3.ZERO
	var found: bool = false

	var stroke_vec: Vector3 = stroke_end - stroke_start
	var stroke_flat := Vector3(stroke_vec.x, 0.0, stroke_vec.z)
	if stroke_flat.length_squared() < 0.04:
		return {"matched": false}
	var stroke_dir: Vector3 = stroke_flat.normalized()
	var stroke_mid: Vector3 = (stroke_start + stroke_end) * 0.5

	for pair_var in anchor_pairs:
		if not (pair_var is Array):
			continue
		var pair: Array = pair_var as Array
		if not (pair[0] is Vector3 and pair[1] is Vector3):
			continue
		var a: Vector3 = pair[0]
		var b: Vector3 = pair[1]
		var span: float = a.distance_to(b)
		if span < MIN_STROKE_LENGTH_M or span > max_len:
			continue

		var ab_flat := Vector3(b.x - a.x, 0.0, b.z - a.z)
		if ab_flat.length_squared() < 0.04:
			continue
		var ab_dir: Vector3 = ab_flat.normalized()
		var align: float = absf(stroke_dir.dot(ab_dir))
		if align < 0.50:
			continue

		var mid_ab: Vector3 = (a + b) * 0.5
		if Vector2(player_pos.x - mid_ab.x, player_pos.z - mid_ab.z).length() > (span * 0.5 + 8.5):
			continue

		var d_fwd: float = (
			Vector2(stroke_start.x - a.x, stroke_start.z - a.z).length()
			+ Vector2(stroke_end.x - b.x, stroke_end.z - b.z).length()
		) * 0.5
		var d_rev: float = (
			Vector2(stroke_start.x - b.x, stroke_start.z - b.z).length()
			+ Vector2(stroke_end.x - a.x, stroke_end.z - a.z).length()
		) * 0.5
		var endpoint_err: float = minf(d_fwd, d_rev)
		var mid_err: float = Vector2(stroke_mid.x - mid_ab.x, stroke_mid.z - mid_ab.z).length()

		if endpoint_err <= 3.6 or (mid_err <= 3.2 and align >= 0.62):
			var score: float = minf(endpoint_err, mid_err)
			if score < best_score:
				best_score = score
				found = true
				if d_rev < d_fwd:
					best_a = b
					best_b = a
				else:
					best_a = a
					best_b = b

	if found:
		return {"matched": true, "start": best_a, "end": best_b}
	return {"matched": false}


func _hits_forbidden_zone(start_pos: Vector3, end_pos: Vector3, forbidden_zones: Array) -> bool:
	if forbidden_zones.is_empty():
		return false
	for sample_i in range(5):
		var frac: float = float(sample_i) / 4.0
		var p: Vector3 = start_pos.lerp(end_pos, frac)
		for zone_var in forbidden_zones:
			if zone_var is AABB:
				if (zone_var as AABB).has_point(p):
					return true
			elif zone_var is Vector4:
				var v4: Vector4 = zone_var
				if p.distance_to(Vector3(v4.x, v4.y, v4.z)) <= v4.w:
					return true
			elif zone_var is Dictionary:
				var d: Dictionary = zone_var as Dictionary
				if d.has("center") and d.has("radius"):
					var center: Vector3 = d.get("center", Vector3.ZERO) as Vector3
					var rad: float = float(d.get("radius", 0.0))
					if Vector2(p.x - center.x, p.z - center.z).length() <= rad:
						return true
				elif d.has("min") and d.has("max"):
					if d.get("min") is Vector3 and d.get("max") is Vector3:
						var vmin: Vector3 = d.get("min") as Vector3
						var vmax: Vector3 = d.get("max") as Vector3
						if AABB(vmin, vmax - vmin).has_point(p):
							return true
				elif d.has("position") and d.has("size"):
					if d.get("position") is Vector3 and d.get("size") is Vector3:
						var pos_v: Vector3 = d.get("position") as Vector3
						var size_v: Vector3 = d.get("size") as Vector3
						if AABB(pos_v - size_v * 0.5, size_v).has_point(p):
							return true
	return false


func _push_barrier_clear_of_player(
	start_pos: Vector3,
	end_pos: Vector3,
	player_pos: Vector3,
	player_facing: Vector3
) -> Dictionary:
	var a2 := Vector2(start_pos.x, start_pos.z)
	var b2 := Vector2(end_pos.x, end_pos.z)
	var p2 := Vector2(player_pos.x, player_pos.z)
	var ab: Vector2 = b2 - a2
	var len_sq: float = ab.length_squared()
	var t: float = 0.5
	if len_sq > 0.0001:
		t = clampf((p2 - a2).dot(ab) / len_sq, 0.0, 1.0)
	var closest: Vector2 = a2 + ab * t
	var to_seg: Vector2 = closest - p2
	var dist: float = to_seg.length()

	if dist >= PLAYER_CLEARANCE_M:
		return {"start": start_pos, "end": end_pos}

	var push_dir2: Vector2
	if dist > 0.01:
		push_dir2 = to_seg / dist
	else:
		var f2 := Vector2(player_facing.x, player_facing.z)
		push_dir2 = f2.normalized() if f2.length_squared() > 0.001 else Vector2(0.0, -1.0)

	var shift_amount: float = (PLAYER_CLEARANCE_M + 0.06) - dist
	var shift := Vector3(push_dir2.x * shift_amount, 0.0, push_dir2.y * shift_amount)
	return {"start": start_pos + shift, "end": end_pos + shift}


func _rebuild_preview_ribbon() -> void:
	if _preview_imm == null or _preview_mesh_inst == null:
		return
	_preview_imm.clear_surfaces()
	if _preview_world_points.size() < 2:
		_preview_mesh_inst.visible = false
		return

	_preview_imm.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	var count: int = _preview_world_points.size()
	for i in range(count):
		var p: Vector3 = _preview_world_points[i] + Vector3(0.0, 0.14, 0.0)
		var tangent: Vector3
		if i == 0:
			tangent = _preview_world_points[1] - _preview_world_points[0]
		elif i == count - 1:
			tangent = _preview_world_points[i] - _preview_world_points[i - 1]
		else:
			tangent = _preview_world_points[i + 1] - _preview_world_points[i - 1]
		var side: Vector3 = tangent.cross(Vector3.UP)
		side = side.normalized() if side.length_squared() >= 0.0001 else Vector3.RIGHT
		var frac: float = float(i) / float(max(count - 1, 1))
		var taper: float = sin(clampf(frac, 0.05, 0.95) * PI)
		var half_w: float = 0.08 + 0.18 * taper
		_preview_imm.surface_set_normal(Vector3.UP)
		_preview_imm.surface_add_vertex(p - side * half_w)
		_preview_imm.surface_set_normal(Vector3.UP)
		_preview_imm.surface_add_vertex(p + side * half_w)
	_preview_imm.surface_end()
	_preview_mesh_inst.visible = true


func _enforce_construct_cap(incoming_kind: String) -> void:
	var dual: bool = _has_dual_construct()
	for i in range(_constructs.size() - 1, -1, -1):
		var existing: InkConstructEntry = _constructs[i]
		if (not dual) or (existing.kind == incoming_kind):
			_destroy_entry(existing, true)
			_constructs.remove_at(i)


func _lifetime_for_kind(kind: String, is_self_ink: bool) -> float:
	match kind:
		"bridge": return BRIDGE_LIFETIME_SEC
		"platform": return PLATFORM_LIFETIME_SEC
		"trap": return TRAP_LIFETIME_SEC
		"puzzle_conduit": return CONDUIT_LIFETIME_SEC
		"hidden_path": return REVEAL_LIFETIME_SEC
		"combat_protection": return COMBAT_WARD_LIFETIME_SEC
		_: return SELF_INK_BARRIER_LIFETIME_SEC if is_self_ink else BARRIER_LIFETIME_SEC


func _build_visual_mesh_for_entry(entry: InkConstructEntry, span_len: float) -> ArrayMesh:
	_load_shared_assets()
	match entry.kind:
		"bridge":
			return WarriorVisualRig.build_organic_bridge_mesh(span_len + 0.45, BRIDGE_WIDTH_M)
		"platform":
			return _cached_platform_mesh
		"trap", "puzzle_conduit", "hidden_path":
			return _cached_trap_mesh
		_:
			var wall_h: float = 1.50 if entry.is_self_ink else BARRIER_HEIGHT_M
			if absf(span_len - 2.6) < 0.35 and absf(wall_h - BARRIER_HEIGHT_M) < 0.1:
				return _cached_barrier_mesh
			return WarriorVisualRig.build_organic_barrier_mesh(clampf(span_len, 1.4, _get_max_stroke_length()), wall_h)


func _spawn_construct(
	kind: String,
	start_pos: Vector3,
	end_pos: Vector3,
	facing_dir: Vector3,
	delay: float,
	is_self_ink: bool
) -> void:
	_enforce_construct_cap(kind)

	var entry := InkConstructEntry.new()
	entry.kind = kind
	entry.start = start_pos
	entry.end = end_pos
	entry.dir = facing_dir.normalized() if facing_dir.length_squared() > 0.001 else Vector3.FORWARD
	entry.delay_total = maxf(delay, 0.04)
	entry.delay_left = entry.delay_total
	entry.is_self_ink = is_self_ink
	entry.max_lifetime = _lifetime_for_kind(kind, is_self_ink)
	entry.lifetime_left = entry.max_lifetime
	entry.stabilized = false
	entry.stage_name = "spreading"
	entry.mat = _acquire_material(0.26, 1.0, 0.55, 1.15)

	# Pooled organic pending visual mesh (no collision until Stage 4 Shadow Stabilization).
	var pending_mesh: MeshInstance3D = _acquire_mesh_inst()
	pending_mesh.name = "PendingInk_%s" % kind
	var span_vec: Vector3 = end_pos - start_pos
	var span_len: float = maxf(span_vec.length(), MIN_STROKE_LENGTH_M)
	var mid: Vector3 = (start_pos + end_pos) * 0.5
	pending_mesh.mesh = _build_visual_mesh_for_entry(entry, span_len)
	pending_mesh.material_override = entry.mat
	pending_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if kind == "bridge":
		pending_mesh.position = mid + Vector3(0.0, 0.02, 0.0)
		pending_mesh.rotation = Vector3(0.0, atan2(span_vec.x, span_vec.z), 0.0)
		pending_mesh.scale = Vector3(0.85, 0.45, 0.92)
	elif kind in ["platform", "trap", "puzzle_conduit", "hidden_path"]:
		pending_mesh.position = mid + Vector3(0.0, 0.05, 0.0)
		pending_mesh.rotation = Vector3.ZERO
		pending_mesh.scale = Vector3(0.65, 0.65, 0.65)
	else:
		var seg_dir := Vector3(span_vec.x, 0.0, span_vec.z)
		seg_dir = seg_dir.normalized() if seg_dir.length_squared() > 0.001 else Vector3.RIGHT
		var normal_dir: Vector3 = Vector3.UP.cross(seg_dir).normalized()
		pending_mesh.position = mid + Vector3(0.0, 0.42, 0.0)
		pending_mesh.rotation = Vector3(0.0, atan2(normal_dir.x, normal_dir.z), 0.0)
		pending_mesh.scale = Vector3(0.92, 0.28, 0.92)
	add_child(pending_mesh)
	entry.mesh_inst = pending_mesh

	_constructs.append(entry)

	if not is_self_ink and _owner_shadow != null and is_instance_valid(_owner_shadow) and _owner_shadow.has_method("command_anchor"):
		_owner_shadow.call("command_anchor", mid, entry.delay_left)

	var bus: Node = _get_event_bus()
	if bus != null and bus.has_signal("ink_construct_pending"):
		bus.emit_signal("ink_construct_pending", kind, start_pos, end_pos)

	construct_created.emit({
		"kind": kind,
		"start": start_pos,
		"end": end_pos,
		"delay": entry.delay_left,
	})


func _notify_world_conduits(mid: Vector3, start_p: Vector3, end_p: Vector3) -> void:
	if not is_inside_tree():
		return
	for grp: String in ["ink_conduit", "hidden_path_node"]:
		for node in get_tree().get_nodes_in_group(grp):
			var n3: Node3D = node as Node3D
			if n3 == null or not is_instance_valid(n3):
				continue
			var np: Vector3 = n3.global_position
			if np.distance_to(mid) <= 4.2 or np.distance_to(start_p) <= 3.2 or np.distance_to(end_p) <= 3.2:
				if n3.has_method("on_ink_activated"):
					n3.call("on_ink_activated")
				elif n3.has_method("activate_conduit"):
					n3.call("activate_conduit")


func _stabilize_entry(entry: InkConstructEntry) -> void:
	entry.stabilized = true
	entry.delay_left = 0.0
	entry.lifetime_left = entry.max_lifetime
	entry.grace_left = BRIDGE_GRACE_SEC if entry.kind == "bridge" else 0.0
	entry.stage_name = "active"

	# Release pending visual mesh back to pool before enabling stabilized body.
	if entry.mesh_inst != null:
		_release_mesh_inst(entry.mesh_inst)
		entry.mesh_inst = null

	var span_vec: Vector3 = entry.end - entry.start
	var span_len: float = maxf(span_vec.length(), MIN_STROKE_LENGTH_M)
	var mid: Vector3 = (entry.start + entry.end) * 0.5

	var body: StaticBody3D = _acquire_body()
	body.name = "InkConstruct_%s" % entry.kind
	body.collision_layer = 4 if entry.kind not in ["trap", "puzzle_conduit", "hidden_path"] else 0
	body.collision_mask = 0
	if entry.kind in ["barrier", "combat_protection"] and not body.is_in_group("ink_barrier"):
		body.add_to_group("ink_barrier")

	var col: CollisionShape3D = body.get_node_or_null("Col") as CollisionShape3D
	var box_shape: BoxShape3D = col.shape as BoxShape3D
	var mesh_inst: MeshInstance3D = body.get_node_or_null("ConstructMesh") as MeshInstance3D

	if entry.kind == "bridge":
		var deck_len: float = span_len + 0.45
		box_shape.size = Vector3(BRIDGE_WIDTH_M, 0.22, deck_len)
		body.position = mid - Vector3(0.0, 0.11, 0.0)
		var horiz_len: float = maxf(Vector2(span_vec.x, span_vec.z).length(), 0.001)
		body.rotation = Vector3(-atan2(span_vec.y, horiz_len), atan2(span_vec.x, span_vec.z), 0.0)
		col.disabled = false
	elif entry.kind == "platform":
		box_shape.size = Vector3(2.4, 0.22, 2.4)
		body.position = mid - Vector3(0.0, 0.08, 0.0)
		body.rotation = Vector3.ZERO
		col.disabled = false
	elif entry.kind in ["trap", "puzzle_conduit", "hidden_path"]:
		box_shape.size = Vector3(0.1, 0.1, 0.1)
		body.position = mid + Vector3(0.0, 0.04, 0.0)
		body.rotation = Vector3.ZERO
		col.disabled = true
	else:
		var wall_w: float = clampf(span_len, 1.4, _get_max_stroke_length())
		var wall_h: float = 1.50 if entry.is_self_ink else BARRIER_HEIGHT_M
		box_shape.size = Vector3(wall_w, wall_h, BARRIER_THICKNESS_M)
		body.position = mid + Vector3(0.0, wall_h * 0.5, 0.0)
		var seg_flat := Vector3(span_vec.x, 0.0, span_vec.z)
		var seg_dir: Vector3 = seg_flat.normalized() if seg_flat.length_squared() > 0.001 else Vector3.RIGHT
		var wall_normal: Vector3 = Vector3.UP.cross(seg_dir).normalized()
		body.rotation = Vector3(0.0, atan2(wall_normal.x, wall_normal.z), 0.0)
		col.disabled = false

	_set_mat_params(entry.mat, 1.0, 1.0, 0.22, 4.25)
	mesh_inst.mesh = _build_visual_mesh_for_entry(entry, span_len)
	mesh_inst.material_override = entry.mat
	mesh_inst.scale = Vector3.ONE
	mesh_inst.visible = true

	add_child(body)
	entry.body = body
	entry.col_shape = col
	entry.mesh_inst = mesh_inst

	_notify_world_conduits(mid, entry.start, entry.end)

	construct_stabilized.emit(entry.kind, entry.max_lifetime)
	var bus: Node = _get_event_bus()
	if bus != null:
		if bus.has_signal("ink_construct_stabilized"):
			bus.emit_signal("ink_construct_stabilized", entry.kind, entry.max_lifetime)
		if bus.has_signal("sfx_requested"):
			bus.emit_signal("sfx_requested", "ink_solidify", mid)


func _destroy_entry(entry: InkConstructEntry, emit_expired: bool) -> void:
	if entry.body != null:
		_release_body(entry.body)
		entry.body = null
		entry.col_shape = null
		entry.mesh_inst = null
	elif entry.mesh_inst != null:
		_release_mesh_inst(entry.mesh_inst)
		entry.mesh_inst = null

	if entry.mat != null:
		_release_material(entry.mat)
		entry.mat = null

	if emit_expired:
		construct_expired.emit(entry.kind)
		var bus: Node = _get_event_bus()
		if bus != null and bus.has_signal("ink_construct_expired"):
			bus.emit_signal("ink_construct_expired", entry.kind)


func _tick_trap_effect(entry: InkConstructEntry, delta: float) -> void:
	entry.trap_tick_timer -= delta
	if entry.trap_tick_timer > 0.0 or not is_inside_tree():
		return
	entry.trap_tick_timer = 0.50
	var mid: Vector3 = (entry.start + entry.end) * 0.5
	for node in get_tree().get_nodes_in_group("enemies"):
		var en: Node3D = node as Node3D
		if en == null or not is_instance_valid(en):
			continue
		if en.has_method("is_alive") and not bool(en.call("is_alive")):
			continue
		if Vector2(en.global_position.x - mid.x, en.global_position.z - mid.z).length() <= 2.35:
			if en is CharacterBody3D:
				(en as CharacterBody3D).velocity *= 0.45
			if en.has_method("take_damage"):
				en.call("take_damage", 4.0, false, Vector3.ZERO)


func _physics_process(delta: float) -> void:
	if _cooldown_left > 0.0:
		_cooldown_left = maxf(0.0, _cooldown_left - delta)

	if _owner_warrior == null:
		ink_energy = minf(max_ink_energy, ink_energy + delta * 8.0)

	for i in range(_constructs.size() - 1, -1, -1):
		var entry: InkConstructEntry = _constructs[i]
		if not entry.stabilized:
			entry.delay_left -= delta
			var ratio_p: float = clampf(1.0 - (entry.delay_left / maxf(entry.delay_total, 0.04)), 0.0, 1.0)
			# Stages 1..4: spreading (1..2) -> forming (2..3) -> shadow_anchoring (3..4)
			var stage_p: float = lerpf(1.0, 3.95, ratio_p)
			entry.stage_name = "spreading" if ratio_p < 0.35 else ("forming" if ratio_p < 0.72 else "shadow_anchoring")
			_set_mat_params(entry.mat, lerpf(0.22, 0.92, ratio_p), 1.0, 0.58, stage_p)
			if entry.mesh_inst != null and is_instance_valid(entry.mesh_inst):
				entry.mesh_inst.scale = entry.mesh_inst.scale.lerp(Vector3.ONE, 1.0 - exp(-14.0 * maxf(delta, 0.001)))
			if entry.delay_left <= 0.0:
				_stabilize_entry(entry)
		else:
			if entry.kind == "trap" and not entry.expiring_visual_done:
				_tick_trap_effect(entry, delta)

			entry.lifetime_left -= delta
			if entry.lifetime_left <= 0.0:
				if entry.kind == "bridge" and entry.grace_left > 0.0:
					if not entry.expiring_visual_done:
						entry.expiring_visual_done = true
						entry.stage_name = "cracking_dissolve"
						if entry.mesh_inst != null and is_instance_valid(entry.mesh_inst):
							entry.mesh_inst.visible = false
					entry.grace_left -= delta
					if entry.grace_left <= 0.0:
						_destroy_entry(entry, true)
						_constructs.remove_at(i)
				else:
					_destroy_entry(entry, true)
					_constructs.remove_at(i)
			elif entry.lifetime_left <= DISSOLVE_WARNING_SEC:
				entry.stage_name = "cracking_dissolve"
				var ratio: float = clampf(entry.lifetime_left / DISSOLVE_WARNING_SEC, 0.0, 1.0)
				var pulse: float = 0.5 + 0.5 * sin(entry.lifetime_left * 18.0)
				var fade_val: float = clampf(ratio * (0.62 + 0.38 * pulse), 0.08, 1.0)
				var glow_val: float = (1.0 - ratio) * (0.35 + 0.65 * pulse)
				_set_mat_params(entry.mat, 1.0, fade_val, glow_val, lerpf(5.95, 5.05, ratio))
			else:
				entry.stage_name = "active"
				_set_mat_params(entry.mat, 1.0, 1.0, 0.14, 4.35)
