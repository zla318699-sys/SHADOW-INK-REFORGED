class_name InkVfxPool
extends Node3D

const SLASH_POOL_SIZE := 16
const DROP_POOL_SIZE := 32
const PARRY_POOL_SIZE := 8
const HEAL_POOL_SIZE := 4

var _built: bool = false
var _rng := RandomNumberGenerator.new()

# Shared pre-allocated meshes & materials (zero combat allocations).
var _slash_mesh: ArrayMesh = null
var _drop_mesh: ArrayMesh = null
var _ring_mesh: ArrayMesh = null
var _drop_ink_mat: ShaderMaterial = null
var _drop_crimson_mat: StandardMaterial3D = null

# Slash Arc Pool (16).
var _slash_nodes: Array[MeshInstance3D] = []
var _slash_mats: Array[ShaderMaterial] = []
var _slash_active: Array[bool] = []
var _slash_life: PackedFloat32Array = PackedFloat32Array()
var _slash_max_life: PackedFloat32Array = PackedFloat32Array()
var _slash_heavy: Array[bool] = []
var _slash_cursor: int = 0

# Ink Splash Drop Pool (32).
var _drop_nodes: Array[MeshInstance3D] = []
var _drop_active: Array[bool] = []
var _drop_vel: Array[Vector3] = []
var _drop_life: PackedFloat32Array = PackedFloat32Array()
var _drop_max_life: PackedFloat32Array = PackedFloat32Array()
var _drop_base_scale: PackedFloat32Array = PackedFloat32Array()
var _drop_cursor: int = 0

# Parry Ring Burst Pool (8).
var _parry_nodes: Array[MeshInstance3D] = []
var _parry_mats: Array[StandardMaterial3D] = []
var _parry_active: Array[bool] = []
var _parry_life: PackedFloat32Array = PackedFloat32Array()
var _parry_max_life: PackedFloat32Array = PackedFloat32Array()
var _parry_cursor: int = 0

# Healing Wash Expanding Ring Pool (4).
var _heal_nodes: Array[MeshInstance3D] = []
var _heal_mats: Array[StandardMaterial3D] = []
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

	_slash_mesh = _build_slash_crescent_mesh()
	_drop_mesh = _build_ink_drop_mesh()
	_ring_mesh = _build_expanding_ring_mesh()
	_drop_ink_mat = InkMeshBuilder.make_dense_ink_material()
	_drop_crimson_mat = InkMeshBuilder.make_seal_material(Color("#b73e29"))

	# 1. Pre-allocate 16 slash arcs.
	_slash_life.resize(SLASH_POOL_SIZE)
	_slash_max_life.resize(SLASH_POOL_SIZE)
	for i in range(SLASH_POOL_SIZE):
		var mat: ShaderMaterial = InkMeshBuilder.make_construct_material()
		mat.set_shader_parameter("wetness", 0.72)
		mat.set_shader_parameter("fade_ratio", 1.0)
		mat.set_shader_parameter("seal_glow", 0.0)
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

	# 2. Pre-allocate 32 ink splash drops.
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

	# 3. Pre-allocate 8 parry ring bursts.
	_parry_life.resize(PARRY_POOL_SIZE)
	_parry_max_life.resize(PARRY_POOL_SIZE)
	for i in range(PARRY_POOL_SIZE):
		var pmat := StandardMaterial3D.new()
		pmat.albedo_color = Color(0.82, 0.28, 0.18, 0.92)
		pmat.emission_enabled = true
		pmat.emission = Color(0.95, 0.34, 0.22, 1.0)
		pmat.emission_energy_multiplier = 2.1
		pmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		pmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		pmat.cull_mode = BaseMaterial3D.CULL_DISABLED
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

	# 4. Pre-allocate 4 healing wash expanding rings.
	_heal_life.resize(HEAL_POOL_SIZE)
	_heal_max_life.resize(HEAL_POOL_SIZE)
	for i in range(HEAL_POOL_SIZE):
		var hmat := StandardMaterial3D.new()
		hmat.albedo_color = Color(0.76, 0.86, 0.80, 0.78)
		hmat.emission_enabled = true
		hmat.emission = Color(0.86, 0.92, 0.84, 1.0)
		hmat.emission_energy_multiplier = 1.25
		hmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		hmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		hmat.cull_mode = BaseMaterial3D.CULL_DISABLED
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


func _build_slash_crescent_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var segs: int = 16
	var arc_span: float = deg_to_rad(132.0)
	for i in range(segs):
		var t0: float = float(i) / float(segs)
		var t1: float = float(i + 1) / float(segs)
		var a0: float = lerpf(-arc_span * 0.5, arc_span * 0.5, t0)
		var a1: float = lerpf(-arc_span * 0.5, arc_span * 0.5, t1)

		var w0: float = sin(t0 * PI) * 0.46
		var w1: float = sin(t1 * PI) * 0.46
		var outer_r: float = 1.35
		var in0: float = outer_r - w0
		var in1: float = outer_r - w1

		var p00 := Vector3(sin(a0) * in0, 0.0, -cos(a0) * in0)
		var p10 := Vector3(sin(a0) * outer_r, 0.02, -cos(a0) * outer_r)
		var p11 := Vector3(sin(a1) * outer_r, 0.02, -cos(a1) * outer_r)
		var p01 := Vector3(sin(a1) * in1, 0.0, -cos(a1) * in1)

		st.set_uv(Vector2(t0, 0.0))
		st.add_vertex(p00)
		st.set_uv(Vector2(t0, 1.0))
		st.add_vertex(p10)
		st.set_uv(Vector2(t1, 1.0))
		st.add_vertex(p11)

		st.set_uv(Vector2(t0, 0.0))
		st.add_vertex(p00)
		st.set_uv(Vector2(t1, 1.0))
		st.add_vertex(p11)
		st.set_uv(Vector2(t1, 0.0))
		st.add_vertex(p01)

	st.generate_normals()
	return st.commit()


func _build_ink_drop_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sides: int = 6
	var top := Vector3(0.0, 0.16, 0.0)
	var bot := Vector3(0.0, -0.09, 0.0)
	var r: float = 0.075
	for s in range(sides):
		var a0: float = (float(s) / float(sides)) * TAU
		var a1: float = (float(s + 1) / float(sides)) * TAU
		var p0 := Vector3(cos(a0) * r, 0.0, sin(a0) * r)
		var p1 := Vector3(cos(a1) * r, 0.0, sin(a1) * r)
		st.set_uv(Vector2(0.5, 1.0))
		st.add_vertex(top)
		st.set_uv(Vector2(1.0, 0.5))
		st.add_vertex(p0)
		st.set_uv(Vector2(0.0, 0.5))
		st.add_vertex(p1)

		st.set_uv(Vector2(0.5, 0.0))
		st.add_vertex(bot)
		st.set_uv(Vector2(0.0, 0.5))
		st.add_vertex(p1)
		st.set_uv(Vector2(1.0, 0.5))
		st.add_vertex(p0)

	st.generate_normals()
	return st.commit()


func _build_expanding_ring_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var segs: int = 24
	var inner_r: float = 0.78
	var outer_r: float = 1.0
	for i in range(segs):
		var a0: float = (float(i) / float(segs)) * TAU
		var a1: float = (float(i + 1) / float(segs)) * TAU
		var p00 := Vector3(cos(a0) * inner_r, 0.0, sin(a0) * inner_r)
		var p10 := Vector3(cos(a0) * outer_r, 0.03, sin(a0) * outer_r)
		var p11 := Vector3(cos(a1) * outer_r, 0.03, sin(a1) * outer_r)
		var p01 := Vector3(cos(a1) * inner_r, 0.0, sin(a1) * inner_r)

		st.set_uv(Vector2(float(i) / float(segs), 0.0))
		st.add_vertex(p00)
		st.set_uv(Vector2(float(i) / float(segs), 1.0))
		st.add_vertex(p10)
		st.set_uv(Vector2(float(i + 1) / float(segs), 1.0))
		st.add_vertex(p11)

		st.set_uv(Vector2(float(i) / float(segs), 0.0))
		st.add_vertex(p00)
		st.set_uv(Vector2(float(i + 1) / float(segs), 1.0))
		st.add_vertex(p11)
		st.set_uv(Vector2(float(i + 1) / float(segs), 0.0))
		st.add_vertex(p01)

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
	if flat_dir.length_squared() < 1e-5:
		flat_dir = Vector3.FORWARD
	flat_dir = flat_dir.normalized()

	var yaw: float = atan2(-flat_dir.x, -flat_dir.z)
	var roll: float = _rng.randf_range(-0.28, 0.28) if not is_heavy else 0.08
	_set_node_world_pos(mi, pos)
	mi.rotation = Vector3(0.0, yaw, roll)
	var base_s: float = 1.45 if is_heavy else 1.0
	mi.scale = Vector3(base_s * 0.8, 1.0, base_s * 0.8)
	mat.set_shader_parameter("wetness", 0.88 if is_heavy else 0.65)
	mat.set_shader_parameter("fade_ratio", 1.0)
	mat.set_shader_parameter("seal_glow", 1.05 if is_heavy else 0.18)
	mi.visible = true


func spawn_ink_burst(pos: Vector3, count: int = 8, is_crimson: bool = false) -> void:
	_ensure_pools()
	var spawn_n: int = clampi(count, 1, DROP_POOL_SIZE)
	if is_inside_tree():
		var qm: Node = get_node_or_null("/root/QualityManager")
		if qm != null and qm.has_method("get_preset_config"):
			var cfg_var: Variant = qm.call("get_preset_config")
			if cfg_var is Dictionary:
				var cfg: Dictionary = cfg_var as Dictionary
				if cfg.has("particle_mult"):
					var mult: float = float(cfg["particle_mult"])
					spawn_n = clampi(roundi(float(spawn_n) * mult), 2, DROP_POOL_SIZE)

	var mat: Material = _drop_crimson_mat if is_crimson else _drop_ink_mat
	for _k in range(spawn_n):
		var idx: int = _drop_cursor
		_drop_cursor = (_drop_cursor + 1) % DROP_POOL_SIZE
		var mi: MeshInstance3D = _drop_nodes[idx]
		_drop_active[idx] = true
		_drop_life[idx] = 0.0
		_drop_max_life[idx] = _rng.randf_range(0.32, 0.68)
		_drop_base_scale[idx] = _rng.randf_range(0.75, 1.55)

		var ang: float = _rng.randf_range(0.0, TAU)
		var spd: float = _rng.randf_range(2.2, 5.8)
		_drop_vel[idx] = Vector3(cos(ang) * spd, _rng.randf_range(2.0, 5.2), sin(ang) * spd)
		mi.material_override = mat
		_set_node_world_pos(mi, pos + Vector3(cos(ang) * 0.15, 0.05, sin(ang) * 0.15))
		mi.scale = Vector3.ONE * _drop_base_scale[idx]
		mi.visible = true


func spawn_parry_ring(pos: Vector3) -> void:
	_ensure_pools()
	var idx: int = _parry_cursor
	_parry_cursor = (_parry_cursor + 1) % PARRY_POOL_SIZE

	var mi: MeshInstance3D = _parry_nodes[idx]
	var mat: StandardMaterial3D = _parry_mats[idx]
	_parry_active[idx] = true
	_parry_life[idx] = 0.0
	_parry_max_life[idx] = 0.36
	_set_node_world_pos(mi, pos)
	mi.rotation = Vector3(_rng.randf_range(-0.18, 0.18), _rng.randf_range(0.0, TAU), 0.0)
	mi.scale = Vector3(0.35, 1.0, 0.35)
	mat.albedo_color = Color(0.86, 0.29, 0.18, 0.94)
	mi.visible = true


func spawn_heal_wave(pos: Vector3) -> void:
	_ensure_pools()
	var idx: int = _heal_cursor
	_heal_cursor = (_heal_cursor + 1) % HEAL_POOL_SIZE

	var mi: MeshInstance3D = _heal_nodes[idx]
	var mat: StandardMaterial3D = _heal_mats[idx]
	_heal_active[idx] = true
	_heal_life[idx] = 0.0
	_heal_max_life[idx] = 1.65
	_set_node_world_pos(mi, pos + Vector3(0.0, 0.12, 0.0))
	mi.rotation = Vector3.ZERO
	mi.scale = Vector3(0.75, 1.0, 0.75)
	mat.albedo_color = Color(0.80, 0.89, 0.82, 0.82)
	mi.visible = true


func _process(delta: float) -> void:
	var dt: float = clampf(delta, 0.0, 0.1)

	# Update Slash Arcs.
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
		var s: float = lerpf(1.15 if is_h else 0.82, 2.05 if is_h else 1.38, 1.0 - pow(1.0 - t, 2.0))
		mi.scale = Vector3(s, 1.0, s)
		mi.rotate_y(dt * (4.6 if is_h else 6.8))
		_slash_mats[i].set_shader_parameter("fade_ratio", clampf(1.0 - t, 0.0, 1.0))

	# Update Ink Splash Drops.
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

	# Update Parry Rings.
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
		var ease_out: float = 1.0 - pow(1.0 - t, 3.0)
		var radius: float = lerpf(0.35, 2.85, ease_out)
		mi.scale = Vector3(radius, 1.0, radius)
		var col: Color = _parry_mats[i].albedo_color
		col.a = clampf((1.0 - t) * 0.95, 0.0, 1.0)
		_parry_mats[i].albedo_color = col

	# Update Healing Waves.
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
		var ease_out: float = 1.0 - pow(1.0 - t, 2.2)
		var radius: float = lerpf(0.75, 14.5, ease_out)
		mi.scale = Vector3(radius, 1.0, radius)
		var col: Color = _heal_mats[i].albedo_color
		col.a = clampf((1.0 - t) * 0.82, 0.0, 1.0)
		_heal_mats[i].albedo_color = col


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
