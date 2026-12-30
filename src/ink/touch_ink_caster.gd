class_name TouchInkCaster
extends Node3D

## Touch-first Ink Drawing & Slash-Casting Construct System for SHADOW INK.
## Projects 2D screen strokes to 3D world space, validates length/slope/forbidden
## zones/non-entrapment, snaps chasm strokes to anchor pairs as solid Ink Bridges,
## or forms oriented Ink Barriers on Layer 4 that intercept enemy projectiles & charges.

signal construct_created(info: Dictionary)
signal construct_stabilized(kind: String, duration: float)
signal construct_expired(kind: String)
signal stroke_rejected(reason: String)

const INK_CONSTRUCT_SHADER_PATH := "res://assets/shaders/ink_construct.gdshader"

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
const DISSOLVE_WARNING_SEC := 1.5
const BRIDGE_WIDTH_M := 1.75
const BARRIER_HEIGHT_M := 1.95
const BARRIER_THICKNESS_M := 0.24


class InkConstructEntry extends RefCounted:
	var kind: String = ""
	var start: Vector3 = Vector3.ZERO
	var end: Vector3 = Vector3.ZERO
	var dir: Vector3 = Vector3.FORWARD
	var delay_left: float = 0.0
	var lifetime_left: float = 0.0
	var max_lifetime: float = 0.0
	var stabilized: bool = false
	var is_self_ink: bool = false
	var body: StaticBody3D = null
	var mesh_inst: MeshInstance3D = null
	var mat: Material = null


var ink_energy: float = 100.0
var max_ink_energy: float = 100.0

var _owner_warrior: Node3D = null
var _owner_shadow: Node3D = null
var _cooldown_left: float = 0.0
var _constructs: Array[InkConstructEntry] = []

var _drawing_active: bool = false
var _active_cam: Camera3D = null
var _preview_plane_y: float = 0.0
var _screen_points: Array[Vector2] = []
var _preview_world_points: Array[Vector3] = []

var _preview_mesh_inst: MeshInstance3D = null
var _preview_imm: ImmediateMesh = null
var _preview_mat: Material = null


func _ready() -> void:
	_ensure_preview_nodes()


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


func _make_construct_material(wetness: float, fade_ratio: float, seal_glow: float) -> Material:
	if ResourceLoader.exists(INK_CONSTRUCT_SHADER_PATH):
		var shader_res: Resource = load(INK_CONSTRUCT_SHADER_PATH)
		if shader_res is Shader:
			var sm := ShaderMaterial.new()
			sm.shader = shader_res as Shader
			sm.set_shader_parameter("wetness", wetness)
			sm.set_shader_parameter("fade_ratio", fade_ratio)
			sm.set_shader_parameter("seal_glow", seal_glow)
			sm.set_shader_parameter("ink_color", Color(0.04, 0.05, 0.07, 1.0))
			return sm
	var fallback := StandardMaterial3D.new()
	fallback.albedo_color = Color(0.04, 0.05, 0.07, clampf(0.4 + wetness * 0.6, 0.15, 1.0) * fade_ratio)
	fallback.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	fallback.cull_mode = BaseMaterial3D.CULL_DISABLED
	fallback.roughness = 0.85
	return fallback


func _set_mat_params(mat: Material, wetness: float, fade_ratio: float, seal_glow: float) -> void:
	if mat is ShaderMaterial:
		var sm: ShaderMaterial = mat as ShaderMaterial
		sm.set_shader_parameter("wetness", wetness)
		sm.set_shader_parameter("fade_ratio", fade_ratio)
		sm.set_shader_parameter("seal_glow", seal_glow)
	elif mat is StandardMaterial3D:
		var std: StandardMaterial3D = mat as StandardMaterial3D
		std.albedo_color.a = clampf((0.38 + wetness * 0.62) * fade_ratio, 0.08, 1.0)


func _ensure_preview_nodes() -> void:
	if _preview_mesh_inst != null:
		return
	_preview_imm = ImmediateMesh.new()
	_preview_mat = _make_construct_material(0.18, 1.0, 0.45)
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

	# Check whether stroke matches a chasm bridge anchor pair before rejecting mild overshoot.
	var snapped_bridge: Dictionary = _find_matching_anchor_pair(raw_start, raw_end, player_pos, anchor_pairs, max_len)
	var kind: String = "barrier"
	var final_start: Vector3 = raw_start
	var final_end: Vector3 = raw_end

	if bool(snapped_bridge.get("matched", false)):
		kind = "bridge"
		var bs_var: Variant = snapped_bridge.get("start", raw_start)
		var be_var: Variant = snapped_bridge.get("end", raw_end)
		final_start = bs_var if bs_var is Vector3 else raw_start
		final_end = be_var if be_var is Vector3 else raw_end
	else:
		if raw_span > max_len:
			return _reject("too_long")

	var final_span: float = final_start.distance_to(final_end)
	if final_span < MIN_STROKE_LENGTH_M:
		return _reject("too_short")
	if final_span > max_len:
		return _reject("too_long")

	# Validate slope (< 35 degrees).
	var horiz_len: float = Vector2(final_end.x - final_start.x, final_end.z - final_start.z).length()
	var slope_deg: float = rad_to_deg(atan2(absf(final_end.y - final_start.y), maxf(horiz_len, 0.001)))
	if slope_deg >= MAX_SLOPE_DEG:
		return _reject("steep_slope")

	# Validate forbidden zones along the stroke.
	if _hits_forbidden_zone(final_start, final_end, forbidden_zones):
		return _reject("forbidden_zone")

	# Cooldown & energy checks.
	if _cooldown_left > 0.0:
		return _reject("cooldown")
	if not _has_energy(INK_ENERGY_COST):
		return _reject("no_energy")

	# Shadow availability check (Noxil suppression / Nihilor loss).
	var shadow_ok: bool = _can_shadow_stabilize()
	var is_self_ink: bool = false
	if not shadow_ok:
		if kind == "bridge":
			return _reject("shadow_unavailable")
		if not _has_self_ink_mastery():
			return _reject("shadow_unavailable")
		is_self_ink = true
		# Cap self-ink barrier to compact personal shield width.
		if final_span > 2.2:
			var mid_self: Vector3 = (final_start + final_end) * 0.5
			var half_dir: Vector3 = (final_end - final_start).normalized() * 1.1
			final_start = mid_self - half_dir
			final_end = mid_self + half_dir

	# Player non-entrapment push-out for barriers (guaranteed >= 0.92m clear of player capsule).
	if kind == "barrier":
		var adjusted: Dictionary = _push_barrier_clear_of_player(final_start, final_end, player_pos, player_facing)
		var adj_s: Variant = adjusted.get("start", final_start)
		var adj_e: Variant = adjusted.get("end", final_end)
		final_start = adj_s if adj_s is Vector3 else final_start
		final_end = adj_e if adj_e is Vector3 else final_end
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
		var va: Variant = pair[0]
		var vb: Variant = pair[1]
		if not (va is Vector3 and vb is Vector3):
			continue
		var a: Vector3 = va
		var b: Vector3 = vb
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
		var ps_var: Variant = pushed.get("start", start_pos)
		var pe_var: Variant = pushed.get("end", end_pos)
		start_pos = ps_var if ps_var is Vector3 else start_pos
		end_pos = pe_var if pe_var is Vector3 else end_pos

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
		var va: Variant = pair[0]
		var vb: Variant = pair[1]
		if not (va is Vector3 and vb is Vector3):
			continue
		var a: Vector3 = va
		var b: Vector3 = vb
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
				var c := Vector3(v4.x, v4.y, v4.z)
				if p.distance_to(c) <= v4.w:
					return true
			elif zone_var is Dictionary:
				var d: Dictionary = zone_var as Dictionary
				if d.has("center") and d.has("radius"):
					var c_var: Variant = d.get("center", Vector3.ZERO)
					var center: Vector3 = c_var if c_var is Vector3 else Vector3.ZERO
					var rad: float = float(d.get("radius", 0.0))
					if Vector2(p.x - center.x, p.z - center.z).length() <= rad:
						return true
				elif d.has("min") and d.has("max"):
					var min_var: Variant = d.get("min", Vector3.ZERO)
					var max_var: Variant = d.get("max", Vector3.ZERO)
					if min_var is Vector3 and max_var is Vector3:
						var vmin: Vector3 = min_var
						var vmax: Vector3 = max_var
						var box := AABB(vmin, vmax - vmin)
						if box.has_point(p):
							return true
				elif d.has("position") and d.has("size"):
					var pos_var: Variant = d.get("position", Vector3.ZERO)
					var size_var: Variant = d.get("size", Vector3.ZERO)
					if pos_var is Vector3 and size_var is Vector3:
						var pos_v: Vector3 = pos_var
						var size_v: Vector3 = size_var
						var box2 := AABB(pos_v - size_v * 0.5, size_v)
						if box2.has_point(p):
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
		if f2.length_squared() > 0.001:
			push_dir2 = f2.normalized()
		else:
			push_dir2 = Vector2(0.0, -1.0)

	var shift_amount: float = (PLAYER_CLEARANCE_M + 0.06) - dist
	var shift := Vector3(push_dir2.x * shift_amount, 0.0, push_dir2.y * shift_amount)
	return {
		"start": start_pos + shift,
		"end": end_pos + shift,
	}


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
		if side.length_squared() < 0.0001:
			side = Vector3.RIGHT
		else:
			side = side.normalized()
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
	entry.delay_left = maxf(delay, 0.01)
	entry.is_self_ink = is_self_ink
	if kind == "bridge":
		entry.max_lifetime = BRIDGE_LIFETIME_SEC
	elif is_self_ink:
		entry.max_lifetime = SELF_INK_BARRIER_LIFETIME_SEC
	else:
		entry.max_lifetime = BARRIER_LIFETIME_SEC
	entry.lifetime_left = entry.max_lifetime
	entry.stabilized = false
	entry.mat = _make_construct_material(0.22, 1.0, 0.55)

	# Build wet pending visual mesh (no collision until Shadow stabilizes it).
	var pending_mesh := MeshInstance3D.new()
	pending_mesh.name = "PendingInk_%s" % kind
	var span_vec: Vector3 = end_pos - start_pos
	var span_len: float = maxf(span_vec.length(), MIN_STROKE_LENGTH_M)
	var mid: Vector3 = (start_pos + end_pos) * 0.5
	var ribbon := BoxMesh.new()
	if kind == "bridge":
		ribbon.size = Vector3(BRIDGE_WIDTH_M * 0.55, 0.08, span_len)
		pending_mesh.position = mid + Vector3(0.0, 0.06, 0.0)
		pending_mesh.rotation.y = atan2(span_vec.x, span_vec.z)
	else:
		ribbon.size = Vector3(span_len, 0.35, 0.14)
		pending_mesh.position = mid + Vector3(0.0, 0.25, 0.0)
		var seg_dir := Vector3(span_vec.x, 0.0, span_vec.z).normalized()
		var normal_dir: Vector3 = Vector3.UP.cross(seg_dir).normalized()
		pending_mesh.rotation.y = atan2(normal_dir.x, normal_dir.z)
	pending_mesh.mesh = ribbon
	pending_mesh.material_override = entry.mat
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


func _stabilize_entry(entry: InkConstructEntry) -> void:
	entry.stabilized = true
	entry.delay_left = 0.0
	entry.lifetime_left = entry.max_lifetime

	if is_instance_valid(entry.mesh_inst):
		if entry.mesh_inst.get_parent() != null:
			entry.mesh_inst.get_parent().remove_child(entry.mesh_inst)
		entry.mesh_inst.queue_free()
		entry.mesh_inst = null

	var span_vec: Vector3 = entry.end - entry.start
	var span_len: float = maxf(span_vec.length(), MIN_STROKE_LENGTH_M)
	var mid: Vector3 = (entry.start + entry.end) * 0.5
	var body := StaticBody3D.new()
	body.name = "InkConstruct_%s" % entry.kind
	body.collision_layer = 4
	body.collision_mask = 0

	var col := CollisionShape3D.new()
	var box_shape := BoxShape3D.new()
	var mesh_inst := MeshInstance3D.new()
	var visual_box := BoxMesh.new()
	visual_box.subdivide_width = 4
	visual_box.subdivide_depth = 8

	if entry.kind == "bridge":
		var deck_len: float = span_len + 0.45
		box_shape.size = Vector3(BRIDGE_WIDTH_M, 0.20, deck_len)
		visual_box.size = Vector3(BRIDGE_WIDTH_M, 0.18, deck_len)
		body.position = mid - Vector3(0.0, 0.10, 0.0)
		var horiz_len: float = maxf(Vector2(span_vec.x, span_vec.z).length(), 0.001)
		body.rotation.y = atan2(span_vec.x, span_vec.z)
		body.rotation.x = -atan2(span_vec.y, horiz_len)
	else:
		var wall_w: float = clampf(span_len, 1.4, _get_max_stroke_length())
		var wall_h: float = 1.45 if entry.is_self_ink else BARRIER_HEIGHT_M
		box_shape.size = Vector3(wall_w, wall_h, BARRIER_THICKNESS_M)
		visual_box.size = Vector3(wall_w, wall_h, BARRIER_THICKNESS_M)
		body.position = mid + Vector3(0.0, wall_h * 0.5, 0.0)
		var seg_flat := Vector3(span_vec.x, 0.0, span_vec.z)
		var seg_dir: Vector3 = seg_flat.normalized() if seg_flat.length_squared() > 0.001 else Vector3.RIGHT
		var wall_normal: Vector3 = Vector3.UP.cross(seg_dir).normalized()
		body.rotation.y = atan2(wall_normal.x, wall_normal.z)

	col.shape = box_shape
	body.add_child(col)

	_set_mat_params(entry.mat, 1.0, 1.0, 0.18)
	mesh_inst.mesh = visual_box
	mesh_inst.material_override = entry.mat
	body.add_child(mesh_inst)

	add_child(body)
	entry.body = body
	entry.mesh_inst = mesh_inst

	construct_stabilized.emit(entry.kind, entry.max_lifetime)
	var bus: Node = _get_event_bus()
	if bus != null:
		if bus.has_signal("ink_construct_stabilized"):
			bus.emit_signal("ink_construct_stabilized", entry.kind, entry.max_lifetime)
		if bus.has_signal("sfx_requested"):
			bus.emit_signal("sfx_requested", "ink_solidify", mid)


func _destroy_entry(entry: InkConstructEntry, emit_expired: bool) -> void:
	if is_instance_valid(entry.body):
		# Immediately detach StaticBody3D from the physics world before freeing.
		if entry.body.get_parent() != null:
			entry.body.get_parent().remove_child(entry.body)
		entry.body.queue_free()
		entry.body = null
	if is_instance_valid(entry.mesh_inst):
		if entry.mesh_inst.get_parent() != null:
			entry.mesh_inst.get_parent().remove_child(entry.mesh_inst)
		entry.mesh_inst.queue_free()
		entry.mesh_inst = null

	if emit_expired:
		construct_expired.emit(entry.kind)
		var bus: Node = _get_event_bus()
		if bus != null and bus.has_signal("ink_construct_expired"):
			bus.emit_signal("ink_construct_expired", entry.kind)


func _physics_process(delta: float) -> void:
	if _cooldown_left > 0.0:
		_cooldown_left = maxf(0.0, _cooldown_left - delta)

	if _owner_warrior == null:
		ink_energy = minf(max_ink_energy, ink_energy + delta * 8.0)

	for i in range(_constructs.size() - 1, -1, -1):
		var entry: InkConstructEntry = _constructs[i]
		if not entry.stabilized:
			entry.delay_left -= delta
			var wet_prog: float = clampf(1.0 - (entry.delay_left / 0.28), 0.15, 0.90)
			_set_mat_params(entry.mat, wet_prog, 1.0, 0.60)
			if entry.delay_left <= 0.0:
				_stabilize_entry(entry)
		else:
			entry.lifetime_left -= delta
			if entry.lifetime_left <= 0.0:
				_destroy_entry(entry, true)
				_constructs.remove_at(i)
			elif entry.lifetime_left <= DISSOLVE_WARNING_SEC:
				var ratio: float = clampf(entry.lifetime_left / DISSOLVE_WARNING_SEC, 0.0, 1.0)
				var pulse: float = 0.5 + 0.5 * sin(entry.lifetime_left * 18.0)
				var fade_val: float = clampf(ratio * (0.60 + 0.40 * pulse), 0.06, 1.0)
				var glow_val: float = (1.0 - ratio) * (0.35 + 0.65 * pulse)
				_set_mat_params(entry.mat, 1.0, fade_val, glow_val)
			else:
				_set_mat_params(entry.mat, 1.0, 1.0, 0.12)
