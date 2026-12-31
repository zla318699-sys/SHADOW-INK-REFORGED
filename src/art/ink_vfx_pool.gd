class_name InkVfxPool
extends Node3D

## Bounded pre-allocated Sumi-e VFX pool (zero runtime allocations in combat).
## Uses brush_slash_vfx.gdshader + dry_brush_atlas.png (Q0 crescent, Q1 bristles, Q2 droplets).

const SLASH_POOL_SIZE := 16
const DROP_POOL_SIZE := 32
const PARRY_POOL_SIZE := 8
const HEAL_POOL_SIZE := 4

var _built: bool = false
var _rng := RandomNumberGenerator.new()

var _slash_mesh: ArrayMesh = null
var _drop_mesh: ArrayMesh = null
var _ring_mesh: ArrayMesh = null
var _drop_ink_mat: ShaderMaterial = null
var _drop_crimson_mat: StandardMaterial3D = null

var _slash_nodes: Array[MeshInstance3D] = []
var _slash_mats: Array[ShaderMaterial] = []
var _slash_active: Array[bool] = []
var _slash_life: PackedFloat32Array = PackedFloat32Array()
var _slash_max_life: PackedFloat32Array = PackedFloat32Array()
var _slash_heavy: Array[bool] = []
var _slash_cursor: int = 0

var _drop_nodes: Array[MeshInstance3D] = []
var _drop_active: Array[bool] = []
var _drop_vel: Array[Vector3] = []
var _drop_life: PackedFloat32Array = PackedFloat32Array()
var _drop_max_life: PackedFloat32Array = PackedFloat32Array()
var _drop_base_scale: PackedFloat32Array = PackedFloat32Array()
var _drop_cursor: int = 0

var _parry_nodes: Array[MeshInstance3D] = []
var _parry_mats: Array[ShaderMaterial] = []
var _parry_active: Array[bool] = []
var _parry_life: PackedFloat32Array = PackedFloat32Array()
var _parry_max_life: PackedFloat32Array = PackedFloat32Array()
var _parry_cursor: int = 0

var _heal_nodes: Array[MeshInstance3D] = []
var _heal_mats: Array[ShaderMaterial] = []
var _heal_active: Array[bool] = []
var _heal_life: PackedFloat32Array = PackedFloat32Array()
var _heal_max_life: PackedFloat32Array = PackedFloat32Array()
var _heal_cursor: int = 0


func _init() -> void:
	name = "InkVfxPool"
	_rng.seed = 9021077
	_ensure_pools()


func _ready() -> void:
	_ensure_pools()


func _ensure_pools() -> void:
	if _built:
		return
	_built = true

	_slash_mesh = _build_slash_quad_mesh()
	_drop_mesh = _build_ink_drop_mesh()
	_ring_mesh = InkMeshBuilder.build_brush_ground_arc_mesh(0.76, 1.0, 24)
	_drop_ink_mat = InkMeshBuilder.make_dense_ink_material(0.02, 0.25)
	_drop_crimson_mat = InkMeshBuilder.make_seal_material(Color("#b8332a"))

	_slash_life.resize(SLASH_POOL_SIZE)
	_slash_max_life.resize(SLASH_POOL_SIZE)
	for i in range(SLASH_POOL_SIZE):
		var mat: ShaderMaterial = InkMeshBuilder.make_brush_slash_material(0, Color(0.0510, 0.0510, 0.0588, 1.0), 0.94, 0.0, 0.0)
		var mi := MeshInstance3D.new()
		mi.name = "SlashArc_%d" % i
		mi.mesh = _slash_mesh
		mi.material_override = mat
		mi.visible = false
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		_slash_nodes.append(mi)
		_slash_mats.append(mat)
		_slash_active.append(false)
		_slash_heavy.append(false)
		_slash_life[i] = 0.0
		_slash_max_life[i] = 0.25

	_drop_life.resize(DROP_POOL_SIZE)
	_drop_max_life.resize(DROP_POOL_SIZE)
	_drop_base_scale.resize(DROP_POOL_SIZE)
	for i in range(DROP_POOL_SIZE):
		var mi := MeshInstance3D.new()
		mi.name = "InkDrop_%d" % i
		mi.mesh = _drop_mesh
		mi.material_override = _drop_ink_mat
		mi.visible = false
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		_drop_nodes.append(mi)
		_drop_active.append(false)
		_drop_vel.append(Vector3.ZERO)
		_drop_life[i] = 0.0
		_drop_max_life[i] = 0.5
		_drop_base_scale[i] = 1.0

	_parry_life.resize(PARRY_POOL_SIZE)
	_parry_max_life.resize(PARRY_POOL_SIZE)
	for i in range(PARRY_POOL_SIZE):
		var pmat: ShaderMaterial = InkMeshBuilder.make_brush_slash_material(1, Color("#b8332a"), 0.88, 1.0, 0.0, 0.6)
		var mi := MeshInstance3D.new()
		mi.name = "ParryRing_%d" % i
		mi.mesh = _ring_mesh
		mi.material_override = pmat
		mi.visible = false
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		_parry_nodes.append(mi)
		_parry_mats.append(pmat)
		_parry_active.append(false)
		_parry_life[i] = 0.0
		_parry_max_life[i] = 0.36

	_heal_life.resize(HEAL_POOL_SIZE)
	_heal_max_life.resize(HEAL_POOL_SIZE)
	for i in range(HEAL_POOL_SIZE):
		var hmat: ShaderMaterial = InkMeshBuilder.make_brush_slash_material(1, Color("#5e7a6b"), 0.78, 1.0, 0.0, 0.25)
		var mi := MeshInstance3D.new()
		mi.name = "HealWave_%d" % i
		mi.mesh = _ring_mesh
		mi.material_override = hmat
		mi.visible = false
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		_heal_nodes.append(mi)
		_heal_mats.append(hmat)
		_heal_active.append(false)
		_heal_life[i] = 0.0
		_heal_max_life[i] = 1.65


func _build_slash_quad_mesh() -> ArrayMesh:
	# Slightly arched calligraphic horizontal crescent quad mapped 0..1 to Q0 dry_brush_atlas.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var segs: int = 8
	var span: float = 2.6
	for i in range(segs):
		var t0: float = float(i) / float(segs)
		var t1: float = float(i + 1) / float(segs)
		var x0: float = (t0 - 0.5) * span
		var x1: float = (t1 - 0.5) * span
		var z0: float = -sin(t0 * PI) * 0.65 - 0.55
		var z1: float = -sin(t1 * PI) * 0.65 - 0.55
		var p00 := Vector3(x0, -0.35, z0 + 0.55)
		var p10 := Vector3(x0, 0.35, z0 - 0.25)
		var p11 := Vector3(x1, 0.35, z1 - 0.25)
		var p01 := Vector3(x1, -0.35, z1 + 0.55)
		st.set_uv(Vector2(t0, 0.0)); st.add_vertex(p00)
		st.set_uv(Vector2(t0, 1.0)); st.add_vertex(p10)
		st.set_uv(Vector2(t1, 1.0)); st.add_vertex(p11)
		st.set_uv(Vector2(t0, 0.0)); st.add_vertex(p00)
		st.set_uv(Vector2(t1, 1.0)); st.add_vertex(p11)
		st.set_uv(Vector2(t1, 0.0)); st.add_vertex(p01)
	st.generate_normals()
	return st.commit()


func _build_ink_drop_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sides: int = 5
	var top := Vector3(0.0, 0.16, 0.0)
	var bot := Vector3(0.0, -0.09, 0.0)
	var r: float = 0.072
	for s in range(sides):
		var a0: float = (float(s) / float(sides)) * TAU
		var a1: float = (float(s + 1) / float(sides)) * TAU
		var p0 := Vector3(cos(a0) * r, 0.0, sin(a0) * r)
		var p1 := Vector3(cos(a1) * r, 0.0, sin(a1) * r)
		st.set_uv(Vector2(0.5, 1.0)); st.add_vertex(top)
		st.set_uv(Vector2(1.0, 0.5)); st.add_vertex(p0)
		st.set_uv(Vector2(0.0, 0.5)); st.add_vertex(p1)
		st.set_uv(Vector2(0.5, 0.0)); st.add_vertex(bot)
		st.set_uv(Vector2(0.0, 0.5)); st.add_vertex(p1)
		st.set_uv(Vector2(1.0, 0.5)); st.add_vertex(p0)
	st.generate_normals()
	return st.commit()


func _set_node_world_pos(node: Node3D, pos: Vector3) -> void:
	if node.is_inside_tree():
		node.global_position = pos
	else:
		node.position = pos


func spawn_slash_arc(pos: Vector3, facing: Vector3, is_heavy: bool) -> void:
	_ensure_pools()
	var idx: int = _slash_cursor
	_slash_cursor = (_slash_cursor + 1) % SLASH_POOL_SIZE

	var mi: MeshInstance3D = _slash_nodes[idx]
	var mat: ShaderMaterial = _slash_mats[idx]
	_slash_active[idx] = true
	_slash_heavy[idx] = is_heavy
	_slash_life[idx] = 0.0
	_slash_max_life[idx] = 0.34 if is_heavy else 0.22

	var flat_dir := Vector3(facing.x, 0.0, facing.z)
	flat_dir = Vector3.FORWARD if flat_dir.length_squared() < 1e-5 else flat_dir.normalized()

	var yaw: float = atan2(-flat_dir.x, -flat_dir.z)
	var roll: float = _rng.randf_range(-0.34, 0.34) if not is_heavy else 0.14
	_set_node_world_pos(mi, pos)
	mi.rotation = Vector3(0.0, yaw, roll)
	var base_s: float = 1.42 if is_heavy else 1.0
	mi.scale = Vector3(base_s * 0.85, base_s * 0.9, base_s * 0.85)
	mat.set_shader_parameter("tint_color", Color("#b8332a").lerp(Color(0.051, 0.051, 0.059), 0.72) if is_heavy else Color(0.051, 0.051, 0.059))
	mat.set_shader_parameter("progress", 0.25)
	mat.set_shader_parameter("fade_out", 0.0)
	mat.set_shader_parameter("opacity", 0.95)
	mat.set_shader_parameter("flip_u", _rng.randf() > 0.5)
	mi.visible = true


func spawn_ink_burst(pos: Vector3, count: int = 8, is_crimson: bool = false) -> void:
	_ensure_pools()
	var spawn_n: int = clampi(count, 1, DROP_POOL_SIZE)
	if is_inside_tree():
		var qm: Node = get_node_or_null("/root/QualityManager")
		if qm != null and qm.has_method("get_preset_config"):
			var cfg_var: Variant = qm.call("get_preset_config")
			if cfg_var is Dictionary and (cfg_var as Dictionary).has("particle_mult"):
				spawn_n = clampi(roundi(float(spawn_n) * float((cfg_var as Dictionary)["particle_mult"])), 2, DROP_POOL_SIZE)

	var mat: Material = _drop_crimson_mat if is_crimson else _drop_ink_mat
	for _k in range(spawn_n):
		var idx: int = _drop_cursor
		_drop_cursor = (_drop_cursor + 1) % DROP_POOL_SIZE
		var mi: MeshInstance3D = _drop_nodes[idx]
		_drop_active[idx] = true
		_drop_life[idx] = 0.0
		_drop_max_life[idx] = _rng.randf_range(0.32, 0.65)
		_drop_base_scale[idx] = _rng.randf_range(0.75, 1.45)

		var ang: float = _rng.randf_range(0.0, TAU)
		var spd: float = _rng.randf_range(2.2, 5.6)
		_drop_vel[idx] = Vector3(cos(ang) * spd, _rng.randf_range(2.0, 4.9), sin(ang) * spd)
		mi.material_override = mat
		_set_node_world_pos(mi, pos + Vector3(cos(ang) * 0.14, 0.05, sin(ang) * 0.14))
		mi.scale = Vector3.ONE * _drop_base_scale[idx]
		mi.visible = true


func spawn_parry_ring(pos: Vector3) -> void:
	_ensure_pools()
	var idx: int = _parry_cursor
	_parry_cursor = (_parry_cursor + 1) % PARRY_POOL_SIZE

	var mi: MeshInstance3D = _parry_nodes[idx]
	var mat: ShaderMaterial = _parry_mats[idx]
	_parry_active[idx] = true
	_parry_life[idx] = 0.0
	_parry_max_life[idx] = 0.36
	_set_node_world_pos(mi, pos)
	mi.rotation = Vector3(_rng.randf_range(-0.14, 0.14), _rng.randf_range(0.0, TAU), 0.0)
	mi.scale = Vector3(0.45, 1.0, 0.45)
	mat.set_shader_parameter("fade_out", 0.0)
	mat.set_shader_parameter("opacity", 0.90)
	mi.visible = true


func spawn_heal_wave(pos: Vector3) -> void:
	_ensure_pools()
	var idx: int = _heal_cursor
	_heal_cursor = (_heal_cursor + 1) % HEAL_POOL_SIZE

	var mi: MeshInstance3D = _heal_nodes[idx]
	var mat: ShaderMaterial = _heal_mats[idx]
	_heal_active[idx] = true
	_heal_life[idx] = 0.0
	_heal_max_life[idx] = 1.65
	_set_node_world_pos(mi, pos + Vector3(0.0, 0.14, 0.0))
	mi.rotation = Vector3.ZERO
	mi.scale = Vector3(0.85, 1.0, 0.85)
	mat.set_shader_parameter("fade_out", 0.0)
	mat.set_shader_parameter("opacity", 0.78)
	mi.visible = true


func _process(delta: float) -> void:
	var dt: float = clampf(delta, 0.0, 0.1)

	for i in range(SLASH_POOL_SIZE):
		if not _slash_active[i]:
			continue
		_slash_life[i] += dt
		var t: float = _slash_life[i] / maxf(_slash_max_life[i], 0.05)
		var mi: MeshInstance3D = _slash_nodes[i]
		if t >= 1.0:
			_slash_active[i] = false
			mi.visible = false
			continue
		var is_h: bool = _slash_heavy[i]
		var s: float = lerpf(1.12 if is_h else 0.85, 1.85 if is_h else 1.32, 1.0 - pow(1.0 - t, 2.0))
		mi.scale = Vector3(s, s * 0.9, s)
		mi.rotate_y(dt * (3.6 if is_h else 5.2))
		_slash_mats[i].set_shader_parameter("progress", clampf(t * 2.6, 0.0, 1.0))
		_slash_mats[i].set_shader_parameter("fade_out", clampf((t - 0.35) * 1.55, 0.0, 1.0))

	for i in range(DROP_POOL_SIZE):
		if not _drop_active[i]:
			continue
		_drop_life[i] += dt
		var t: float = _drop_life[i] / maxf(_drop_max_life[i], 0.05)
		var mi: MeshInstance3D = _drop_nodes[i]
		if t >= 1.0:
			_drop_active[i] = false
			mi.visible = false
			continue
		_drop_vel[i] += Vector3(0.0, -13.5 * dt, 0.0)
		var step: Vector3 = _drop_vel[i] * dt
		if mi.is_inside_tree():
			mi.global_position += step
		else:
			mi.position += step
		var s: float = _drop_base_scale[i] * maxf(1.0 - t, 0.06)
		mi.scale = Vector3(s, s * 1.4, s)

	for i in range(PARRY_POOL_SIZE):
		if not _parry_active[i]:
			continue
		_parry_life[i] += dt
		var t: float = _parry_life[i] / maxf(_parry_max_life[i], 0.05)
		var mi: MeshInstance3D = _parry_nodes[i]
		if t >= 1.0:
			_parry_active[i] = false
			mi.visible = false
			continue
		var radius: float = lerpf(0.45, 2.95, 1.0 - pow(1.0 - t, 3.0))
		mi.scale = Vector3(radius, 1.0, radius)
		_parry_mats[i].set_shader_parameter("fade_out", clampf(t, 0.0, 1.0))

	for i in range(HEAL_POOL_SIZE):
		if not _heal_active[i]:
			continue
		_heal_life[i] += dt
		var t: float = _heal_life[i] / maxf(_heal_max_life[i], 0.05)
		var mi: MeshInstance3D = _heal_nodes[i]
		if t >= 1.0:
			_heal_active[i] = false
			mi.visible = false
			continue
		var radius: float = lerpf(0.85, 15.0, 1.0 - pow(1.0 - t, 2.2))
		mi.scale = Vector3(radius, 1.0, radius)
		_heal_mats[i].set_shader_parameter("fade_out", clampf(t * 0.95, 0.0, 1.0))


func get_pool_stats() -> Dictionary:
	return {
		"slash_capacity": SLASH_POOL_SIZE,
		"drop_capacity": DROP_POOL_SIZE,
		"parry_capacity": PARRY_POOL_SIZE,
		"heal_capacity": HEAL_POOL_SIZE,
	}


func clear_all() -> void:
	for i in range(_slash_nodes.size()):
		_slash_active[i] = false
		_slash_nodes[i].visible = false
	for i in range(_drop_nodes.size()):
		_drop_active[i] = false
		_drop_nodes[i].visible = false
	for i in range(_parry_nodes.size()):
		_parry_active[i] = false
		_parry_nodes[i].visible = false
	for i in range(_heal_nodes.size()):
		_heal_active[i] = false
		_heal_nodes[i].visible = false
