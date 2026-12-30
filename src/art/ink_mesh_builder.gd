class_name InkMeshBuilder
extends RefCounted

const SHADER_ENV_PATH := "res://assets/shaders/ink_wash_environment.gdshader"
const SHADER_DENSE_INK_PATH := "res://assets/shaders/dense_black_ink.gdshader"
const SHADER_CONSTRUCT_PATH := "res://assets/shaders/ink_construct.gdshader"
const SHADER_WATER_PATH := "res://assets/shaders/stylized_water.gdshader"
const MAX_MESH_CACHE := 128

static var _shader_cache: Dictionary = {}
static var _mesh_cache: Dictionary = {}


static func _get_shader(path: String) -> Shader:
	if _shader_cache.has(path):
		var cached: Shader = _shader_cache[path] as Shader
		if cached != null:
			return cached
	if ResourceLoader.exists(path):
		var loaded: Shader = load(path) as Shader
		if loaded != null:
			_shader_cache[path] = loaded
			return loaded
	return null


static func _get_cached_mesh(key: String) -> ArrayMesh:
	if _mesh_cache.has(key):
		var cached: ArrayMesh = _mesh_cache[key] as ArrayMesh
		if cached != null:
			return cached
	return null


static func _store_cached_mesh(key: String, mesh: ArrayMesh) -> ArrayMesh:
	if _mesh_cache.size() >= MAX_MESH_CACHE:
		_mesh_cache.clear()
	_mesh_cache[key] = mesh
	return mesh


static func clear_cache() -> void:
	_mesh_cache.clear()


static func make_env_material(
	wash: Color,
	accent: Color,
	paper: Color = Color("#eee7d6"),
	fog_end: float = 78.0
) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	var sh: Shader = _get_shader(SHADER_ENV_PATH)
	if sh != null:
		mat.shader = sh
	mat.set_shader_parameter("paper_color", paper)
	mat.set_shader_parameter("wash_color", wash)
	mat.set_shader_parameter("accent_color", accent)
	mat.set_shader_parameter("fog_color", paper)
	mat.set_shader_parameter("fog_start", clampf(fog_end * 0.23, 8.0, 28.0))
	mat.set_shader_parameter("fog_end", maxf(fog_end, 24.0))
	mat.set_shader_parameter("brush_scale", 2.4)
	mat.set_shader_parameter("heal_blend", 0.0)
	return mat


static func make_dense_ink_material() -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	var sh: Shader = _get_shader(SHADER_DENSE_INK_PATH)
	if sh != null:
		mat.shader = sh
	mat.set_shader_parameter("ink_core", Color(0.05, 0.07, 0.09, 1.0))
	mat.set_shader_parameter("ink_rim", Color(0.18, 0.22, 0.26, 1.0))
	mat.set_shader_parameter("flow_speed", 1.6)
	mat.set_shader_parameter("edge_wobble", 0.015)
	mat.set_shader_parameter("hit_flash", 0.0)
	mat.set_shader_parameter("dissolve", 0.0)
	return mat


static func make_construct_material() -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	var sh: Shader = _get_shader(SHADER_CONSTRUCT_PATH)
	if sh != null:
		mat.shader = sh
	mat.set_shader_parameter("wetness", 0.0)
	mat.set_shader_parameter("fade_ratio", 1.0)
	mat.set_shader_parameter("seal_glow", 0.0)
	mat.set_shader_parameter("ink_color", Color(0.04, 0.05, 0.07, 1.0))
	return mat


static func make_water_material(tint: Color = Color("#bac4bf")) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	var sh: Shader = _get_shader(SHADER_WATER_PATH)
	if sh != null:
		mat.shader = sh
	var paper_col: Color = tint.lerp(Color("#eee7d6"), 0.45)
	var ripple_col: Color = tint.darkened(0.42)
	mat.set_shader_parameter("water_paper", paper_col)
	mat.set_shader_parameter("ripple_ink", ripple_col)
	mat.set_shader_parameter("flow_speed", 0.6)
	return mat


static func make_seal_material(color: Color = Color("#b73e29")) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = 1.35
	mat.roughness = 0.38
	mat.metallic = 0.08
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	return mat


# --- Internal SurfaceTool geometry builders (clockwise outward winding) ---

static func _emit_tri(
	st: SurfaceTool,
	v0: Vector3,
	v1: Vector3,
	v2: Vector3,
	uv0: Vector2,
	uv1: Vector2,
	uv2: Vector2,
	c0: Color,
	c1: Color,
	c2: Color
) -> void:
	st.set_color(c0)
	st.set_uv(uv0)
	st.add_vertex(v0)
	st.set_color(c1)
	st.set_uv(uv1)
	st.add_vertex(v1)
	st.set_color(c2)
	st.set_uv(uv2)
	st.add_vertex(v2)


static func _add_tri_oriented(
	st: SurfaceTool,
	v0: Vector3,
	v1: Vector3,
	v2: Vector3,
	uv0: Vector2,
	uv1: Vector2,
	uv2: Vector2,
	c0: Color,
	c1: Color,
	c2: Color,
	outward_hint: Vector3
) -> void:
	var normal: Vector3 = (v2 - v0).cross(v1 - v0)
	if normal.length_squared() < 1e-10:
		return
	if normal.dot(outward_hint) < 0.0:
		_emit_tri(st, v0, v2, v1, uv0, uv2, uv1, c0, c2, c1)
	else:
		_emit_tri(st, v0, v1, v2, uv0, uv1, uv2, c0, c1, c2)


static func _add_quad_oriented(
	st: SurfaceTool,
	p00: Vector3,
	p10: Vector3,
	p11: Vector3,
	p01: Vector3,
	uv00: Vector2,
	uv10: Vector2,
	uv11: Vector2,
	uv01: Vector2,
	c00: Color,
	c10: Color,
	c11: Color,
	c01: Color,
	outward_hint: Vector3
) -> void:
	_add_tri_oriented(st, p00, p10, p11, uv00, uv10, uv11, c00, c10, c11, outward_hint)
	_add_tri_oriented(st, p00, p11, p01, uv00, uv11, uv01, c00, c11, c01, outward_hint)


static func _add_tapered_tube(
	st: SurfaceTool,
	points: PackedVector3Array,
	radii: PackedFloat32Array,
	colors: PackedColorArray,
	sides: int,
	cap_start: bool = true,
	cap_end: bool = true
) -> void:
	var count: int = points.size()
	if count < 2 or sides < 3:
		return

	var rings: Array[PackedVector3Array] = []
	var prev_right := Vector3.RIGHT
	for i in range(count):
		var tangent: Vector3
		if i == 0:
			tangent = (points[1] - points[0]).normalized()
		elif i == count - 1:
			tangent = (points[i] - points[i - 1]).normalized()
		else:
			tangent = (points[i + 1] - points[i - 1]).normalized()
		if tangent.length_squared() < 1e-6:
			tangent = Vector3.UP

		var ref_vec: Vector3 = prev_right
		if absf(tangent.dot(ref_vec)) > 0.92:
			ref_vec = Vector3.FORWARD if absf(tangent.dot(Vector3.FORWARD)) < 0.9 else Vector3.UP
		var forward: Vector3 = tangent.cross(ref_vec).normalized()
		var right: Vector3 = forward.cross(tangent).normalized()
		prev_right = right

		var r: float = maxf(radii[i], 0.004)
		var ring := PackedVector3Array()
		ring.resize(sides)
		for s in range(sides):
			var angle: float = (float(s) / float(sides)) * TAU
			var offset: Vector3 = (right * cos(angle) + forward * sin(angle)) * r
			ring[s] = points[i] + offset
		rings.append(ring)

	for i in range(count - 1):
		var r0: PackedVector3Array = rings[i]
		var r1: PackedVector3Array = rings[i + 1]
		var c0: Color = colors[i]
		var c1: Color = colors[i + 1]
		var v0_uv: float = float(i) / float(count - 1)
		var v1_uv: float = float(i + 1) / float(count - 1)
		var seg_center: Vector3 = (points[i] + points[i + 1]) * 0.5
		for s in range(sides):
			var sn: int = (s + 1) % sides
			var u0: float = float(s) / float(sides)
			var u1: float = float(s + 1) / float(sides)
			var p00: Vector3 = r0[s]
			var p10: Vector3 = r0[sn]
			var p11: Vector3 = r1[sn]
			var p01: Vector3 = r1[s]
			var mid: Vector3 = (p00 + p10 + p11 + p01) * 0.25
			var out_dir: Vector3 = (mid - seg_center).normalized()
			_add_quad_oriented(
				st,
				p00, p10, p11, p01,
				Vector2(u0, v0_uv), Vector2(u1, v0_uv), Vector2(u1, v1_uv), Vector2(u0, v1_uv),
				c0, c0, c1, c1,
				out_dir
			)

	if cap_start:
		var start_dir: Vector3 = (points[0] - points[1]).normalized()
		var r_start: PackedVector3Array = rings[0]
		var c_start: Color = colors[0]
		for s in range(sides):
			var sn: int = (s + 1) % sides
			_add_tri_oriented(
				st,
				points[0], r_start[s], r_start[sn],
				Vector2(0.5, 0.5), Vector2(0.0, 0.0), Vector2(1.0, 0.0),
				c_start, c_start, c_start,
				start_dir
			)

	if cap_end:
		var end_dir: Vector3 = (points[count - 1] - points[count - 2]).normalized()
		var r_end: PackedVector3Array = rings[count - 1]
		var c_end: Color = colors[count - 1]
		for s in range(sides):
			var sn: int = (s + 1) % sides
			_add_tri_oriented(
				st,
				points[count - 1], r_end[sn], r_end[s],
				Vector2(0.5, 0.5), Vector2(1.0, 1.0), Vector2(0.0, 1.0),
				c_end, c_end, c_end,
				end_dir
			)


static func _add_sculpted_blob(
	st: SurfaceTool,
	center: Vector3,
	radii: Vector3,
	rings: int,
	segs: int,
	noise_amp: float,
	rng: RandomNumberGenerator,
	color_top: Color,
	color_bottom: Color,
	flatten_bottom: bool = false,
	basis_rot: Basis = Basis.IDENTITY
) -> void:
	var grid: Array[PackedVector3Array] = []
	var col_grid: Array[PackedColorArray] = []
	var ph1: float = rng.randf_range(0.0, TAU)
	var ph2: float = rng.randf_range(0.0, TAU)
	var ph3: float = rng.randf_range(0.0, TAU)

	for r in range(rings + 1):
		var v_frac: float = float(r) / float(rings)
		var theta: float = v_frac * PI
		var sin_t: float = sin(theta)
		var cos_t: float = cos(theta)
		var row := PackedVector3Array()
		var crow := PackedColorArray()
		row.resize(segs)
		crow.resize(segs)
		for s in range(segs):
			var u_frac: float = float(s) / float(segs)
			var phi: float = u_frac * TAU
			var nx: float = sin_t * cos(phi)
			var ny: float = cos_t
			var nz: float = sin_t * sin(phi)
			var n_val: float = (
				sin(phi * 3.0 + theta * 2.0 + ph1) * 0.45
				+ cos(phi * 5.0 - theta * 3.0 + ph2) * 0.35
				+ sin(theta * 4.0 + phi * 2.0 + ph3) * 0.20
			)
			var disp: float = 1.0 + n_val * noise_amp
			var local := Vector3(nx * radii.x * disp, ny * radii.y * disp, nz * radii.z * disp)
			if flatten_bottom and local.y < -radii.y * 0.22:
				local.y = lerpf(local.y, -radii.y * 0.22, 0.72)
			row[s] = center + basis_rot * local
			var t_col: float = clampf(ny * 0.5 + 0.5 + n_val * 0.12, 0.0, 1.0)
			crow[s] = color_bottom.lerp(color_top, t_col)
		grid.append(row)
		col_grid.append(crow)

	for r in range(rings):
		var row0: PackedVector3Array = grid[r]
		var row1: PackedVector3Array = grid[r + 1]
		var c0_row: PackedColorArray = col_grid[r]
		var c1_row: PackedColorArray = col_grid[r + 1]
		var v0: float = float(r) / float(rings)
		var v1: float = float(r + 1) / float(rings)
		for s in range(segs):
			var sn: int = (s + 1) % segs
			var u0: float = float(s) / float(segs)
			var u1: float = float(s + 1) / float(segs)
			var p00: Vector3 = row0[s]
			var p10: Vector3 = row0[sn]
			var p11: Vector3 = row1[sn]
			var p01: Vector3 = row1[s]
			var mid: Vector3 = (p00 + p10 + p11 + p01) * 0.25
			var out_dir: Vector3 = (mid - center).normalized()
			_add_quad_oriented(
				st,
				p00, p10, p11, p01,
				Vector2(u0, v0), Vector2(u1, v0), Vector2(u1, v1), Vector2(u0, v1),
				c0_row[s], c0_row[sn], c1_row[sn], c1_row[s],
				out_dir
			)


static func _add_leaf_blade(
	st: SurfaceTool,
	base: Vector3,
	dir: Vector3,
	right: Vector3,
	length: float,
	width: float,
	col_base: Color,
	col_tip: Color
) -> void:
	var d: Vector3 = dir.normalized()
	var r: Vector3 = right.normalized()
	var up_n: Vector3 = r.cross(d).normalized()
	if up_n.length_squared() < 1e-6:
		up_n = Vector3.UP
	var p_mid: Vector3 = base + d * (length * 0.48) + up_n * (length * 0.08)
	var p_left: Vector3 = p_mid - r * (width * 0.5)
	var p_right: Vector3 = p_mid + r * (width * 0.5)
	var p_tip: Vector3 = base + d * length - up_n * (length * 0.14)
	var c_mid: Color = col_base.lerp(col_tip, 0.48)

	# Double-sided thin calligraphic blade so bamboo leaves read crisply from all angles.
	_add_tri_oriented(st, base, p_left, p_right, Vector2(0.5, 0.0), Vector2(0.0, 0.5), Vector2(1.0, 0.5), col_base, c_mid, c_mid, up_n)
	_add_tri_oriented(st, p_left, p_tip, p_right, Vector2(0.0, 0.5), Vector2(0.5, 1.0), Vector2(1.0, 0.5), c_mid, col_tip, c_mid, up_n)
	_add_tri_oriented(st, base, p_right, p_left, Vector2(0.5, 0.0), Vector2(1.0, 0.5), Vector2(0.0, 0.5), col_base, c_mid, c_mid, -up_n)
	_add_tri_oriented(st, p_right, p_tip, p_left, Vector2(1.0, 0.5), Vector2(0.5, 1.0), Vector2(0.0, 0.5), c_mid, col_tip, c_mid, -up_n)


static func _add_prism_segment(
	st: SurfaceTool,
	bottom_center: Vector3,
	top_center: Vector3,
	bottom_rx: float,
	bottom_rz: float,
	top_rx: float,
	top_rz: float,
	sides: int,
	col_bottom: Color,
	col_top: Color,
	angle_offset: float = 0.0,
	cap_bottom: bool = true,
	cap_top: bool = true
) -> void:
	var b_ring := PackedVector3Array()
	var t_ring := PackedVector3Array()
	b_ring.resize(sides)
	t_ring.resize(sides)
	for s in range(sides):
		var ang: float = (float(s) / float(sides)) * TAU + angle_offset
		var ca: float = cos(ang)
		var sa: float = sin(ang)
		b_ring[s] = bottom_center + Vector3(ca * bottom_rx, 0.0, sa * bottom_rz)
		t_ring[s] = top_center + Vector3(ca * top_rx, 0.0, sa * top_rz)

	var center_mid: Vector3 = (bottom_center + top_center) * 0.5
	for s in range(sides):
		var sn: int = (s + 1) % sides
		var u0: float = float(s) / float(sides)
		var u1: float = float(s + 1) / float(sides)
		var mid: Vector3 = (b_ring[s] + b_ring[sn] + t_ring[sn] + t_ring[s]) * 0.25
		var out_dir: Vector3 = (mid - center_mid).normalized()
		_add_quad_oriented(
			st,
			b_ring[s], b_ring[sn], t_ring[sn], t_ring[s],
			Vector2(u0, 0.0), Vector2(u1, 0.0), Vector2(u1, 1.0), Vector2(u0, 1.0),
			col_bottom, col_bottom, col_top, col_top,
			out_dir
		)

	if cap_bottom:
		for s in range(sides):
			var sn: int = (s + 1) % sides
			_add_tri_oriented(
				st,
				bottom_center, b_ring[s], b_ring[sn],
				Vector2(0.5, 0.5), Vector2(0.0, 0.0), Vector2(1.0, 0.0),
				col_bottom, col_bottom, col_bottom,
				Vector3.DOWN
			)
	if cap_top:
		for s in range(sides):
			var sn: int = (s + 1) % sides
			_add_tri_oriented(
				st,
				top_center, t_ring[sn], t_ring[s],
				Vector2(0.5, 0.5), Vector2(1.0, 1.0), Vector2(0.0, 1.0),
				col_top, col_top, col_top,
				Vector3.UP
			)


static func _add_oriented_box(
	st: SurfaceTool,
	center: Vector3,
	half_size: Vector3,
	rot: Basis,
	col_bottom: Color,
	col_top: Color
) -> void:
	var corners: Array[Vector3] = [
		center + rot * Vector3(-half_size.x, -half_size.y, -half_size.z),
		center + rot * Vector3(half_size.x, -half_size.y, -half_size.z),
		center + rot * Vector3(half_size.x, -half_size.y, half_size.z),
		center + rot * Vector3(-half_size.x, -half_size.y, half_size.z),
		center + rot * Vector3(-half_size.x, half_size.y, -half_size.z),
		center + rot * Vector3(half_size.x, half_size.y, -half_size.z),
		center + rot * Vector3(half_size.x, half_size.y, half_size.z),
		center + rot * Vector3(-half_size.x, half_size.y, half_size.z),
	]
	var faces: Array = [
		[0, 1, 5, 4, rot * Vector3.FORWARD, col_bottom, col_bottom, col_top, col_top],
		[1, 2, 6, 5, rot * Vector3.RIGHT, col_bottom, col_bottom, col_top, col_top],
		[2, 3, 7, 6, rot * Vector3.BACK, col_bottom, col_bottom, col_top, col_top],
		[3, 0, 4, 7, rot * Vector3.LEFT, col_bottom, col_bottom, col_top, col_top],
		[4, 5, 6, 7, rot * Vector3.UP, col_top, col_top, col_top, col_top],
		[3, 2, 1, 0, rot * Vector3.DOWN, col_bottom, col_bottom, col_bottom, col_bottom],
	]
	for f_item: Variant in faces:
		var face_data: Array = f_item as Array
		var i0: int = int(face_data[0])
		var i1: int = int(face_data[1])
		var i2: int = int(face_data[2])
		var i3: int = int(face_data[3])
		var hint: Vector3 = face_data[4] as Vector3
		var fc0: Color = face_data[5] as Color
		var fc1: Color = face_data[6] as Color
		var fc2: Color = face_data[7] as Color
		var fc3: Color = face_data[8] as Color
		_add_quad_oriented(
			st,
			corners[i0], corners[i1], corners[i2], corners[i3],
			Vector2(0.0, 0.0), Vector2(1.0, 0.0), Vector2(1.0, 1.0), Vector2(0.0, 1.0),
			fc0, fc1, fc2, fc3,
			hint
		)


# --- Public Sculpted Sumi-e Mesh Builders ---

static func build_mountain_ridge(
	width: float,
	depth: float,
	height: float,
	seed_val: int,
	wash_color: Color,
	paper_color: Color = Color("#eee7d6")
) -> ArrayMesh:
	var key := "mtn_%.1f_%.1f_%.1f_%d_%s_%s" % [
		width, depth, height, seed_val, wash_color.to_html(false), paper_color.to_html(false)
	]
	var cached: ArrayMesh = _get_cached_mesh(key)
	if cached != null:
		return cached

	var rng := RandomNumberGenerator.new()
	rng.seed = int(seed_val) * 7919 + 131
	var cols: int = 24
	var rows: int = 12
	var ph_a: float = rng.randf_range(0.0, TAU)
	var ph_b: float = rng.randf_range(0.0, TAU)
	var peak_x_a: float = rng.randf_range(-0.28, 0.05)
	var peak_x_b: float = rng.randf_range(0.14, 0.34)
	var peak_x_c: float = rng.randf_range(-0.38, -0.22)

	var crest_ink: Color = wash_color.darkened(0.45)
	var mid_wash: Color = wash_color.lerp(paper_color, 0.25)

	var verts: Array[PackedVector3Array] = []
	var vcols: Array[PackedColorArray] = []
	for iz in range(rows + 1):
		var vz: float = float(iz) / float(rows)
		var nz: float = (vz - 0.5) * 2.0
		var z_falloff: float = pow(maxf(1.0 - nz * nz, 0.0), 1.35)
		var row_v := PackedVector3Array()
		var row_c := PackedColorArray()
		row_v.resize(cols + 1)
		row_c.resize(cols + 1)
		for ix in range(cols + 1):
			var vx: float = float(ix) / float(cols)
			var nx: float = (vx - 0.5) * 2.0
			var x_edge: float = pow(maxf(1.0 - nx * nx, 0.0), 0.72)

			# Layered Sumi-e jagged karsts and ridgelines.
			var p_a: float = exp(-pow((nx * 0.5 - peak_x_a) * 4.2, 2.0))
			var p_b: float = exp(-pow((nx * 0.5 - peak_x_b) * 5.0, 2.0)) * 0.78
			var p_c: float = exp(-pow((nx * 0.5 - peak_x_c) * 5.8, 2.0)) * 0.62
			var macro_ridge: float = maxf(p_a, maxf(p_b, p_c))

			var crag: float = (
				absf(sin(nx * 5.4 + nz * 2.1 + ph_a)) * 0.22
				+ sin(nx * 11.2 - nz * 4.8 + ph_b) * 0.08
			)
			var h_norm: float = clampf((macro_ridge * 0.85 + crag * 0.35) * x_edge * z_falloff, 0.0, 1.0)
			if iz == 0 or iz == rows or ix == 0 or ix == cols:
				h_norm = 0.0

			var y_pos: float = h_norm * height
			var z_shift: float = sin(nx * 3.2 + ph_a) * depth * 0.08 * (1.0 - absf(nz))
			row_v[ix] = Vector3(nx * width * 0.5, y_pos, nz * depth * 0.5 + z_shift)

			# Classic Sumi-e mountain value inversion: pale misty base -> wash slope -> dark ink crest.
			var col: Color
			if h_norm < 0.32:
				col = paper_color.lerp(mid_wash, smoothstep(0.02, 0.32, h_norm))
			else:
				col = mid_wash.lerp(crest_ink, smoothstep(0.32, 0.92, h_norm))
			row_c[ix] = col
		verts.append(row_v)
		vcols.append(row_c)

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for iz in range(rows):
		var r0: PackedVector3Array = verts[iz]
		var r1: PackedVector3Array = verts[iz + 1]
		var c0: PackedColorArray = vcols[iz]
		var c1: PackedColorArray = vcols[iz + 1]
		var v0: float = float(iz) / float(rows)
		var v1: float = float(iz + 1) / float(rows)
		for ix in range(cols):
			var u0: float = float(ix) / float(cols)
			var u1: float = float(ix + 1) / float(cols)
			_add_quad_oriented(
				st,
				r0[ix], r0[ix + 1], r1[ix + 1], r1[ix],
				Vector2(u0, v0), Vector2(u1, v0), Vector2(u1, v1), Vector2(u0, v1),
				c0[ix], c0[ix + 1], c1[ix + 1], c1[ix],
				Vector3.UP
			)

	st.index()
	st.generate_normals()
	return _store_cached_mesh(key, st.commit())


static func build_gnarled_pine_mesh(seed_val: int) -> ArrayMesh:
	var key := "pine_%d" % seed_val
	var cached: ArrayMesh = _get_cached_mesh(key)
	if cached != null:
		return cached

	var rng := RandomNumberGenerator.new()
	rng.seed = int(seed_val) * 4093 + 17

	var bark_base := Color("#23292b")
	var bark_upper := Color("#363e40")
	var needle_dark := Color("#243632")
	var needle_light := Color("#465d54")

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	# Curved, wind-sculpted calligraphic trunk.
	var total_h: float = rng.randf_range(4.1, 5.2)
	var lean_x: float = rng.randf_range(-0.65, 0.65)
	var lean_z: float = rng.randf_range(-0.55, 0.55)
	var trunk_pts := PackedVector3Array()
	var trunk_rad := PackedFloat32Array()
	var trunk_col := PackedColorArray()
	var segs: int = 8
	for i in range(segs):
		var t: float = float(i) / float(segs - 1)
		var y: float = lerpf(-0.18, total_h, t)
		var sway: float = sin(t * PI * 1.15) * 0.52
		var px: float = lean_x * t + sway * (1.0 if lean_x >= 0.0 else -1.0)
		var pz: float = lean_z * t + cos(t * PI) * 0.16 - 0.16
		trunk_pts.append(Vector3(px, y, pz))
		var r: float = lerpf(0.32, 0.075, pow(t, 0.78))
		if i == 0:
			r *= 1.38
		trunk_rad.append(r)
		trunk_col.append(bark_base.lerp(bark_upper, t))
	_add_tapered_tube(st, trunk_pts, trunk_rad, trunk_col, 7, true, true)

	# 4 bent calligraphic boughs + flat-bottomed tiered Sumi-e needle pads.
	var branch_heights: Array[float] = [0.46, 0.62, 0.78, 0.94]
	for b_idx in range(branch_heights.size()):
		var bt: float = branch_heights[b_idx]
		var idx_f: float = bt * float(segs - 1)
		var i0: int = clampi(int(floor(idx_f)), 0, segs - 2)
		var frac: float = idx_f - float(i0)
		var origin: Vector3 = trunk_pts[i0].lerp(trunk_pts[i0 + 1], frac)
		var ang: float = float(b_idx) * 1.72 + rng.randf_range(-0.35, 0.35)
		var reach: float = lerpf(2.05, 1.05, float(b_idx) / 3.0) * rng.randf_range(0.88, 1.14)
		var dir := Vector3(cos(ang), 0.0, sin(ang))

		var b_pts := PackedVector3Array([
			origin,
			origin + dir * (reach * 0.42) + Vector3(0.0, 0.18, 0.0),
			origin + dir * (reach * 0.82) + Vector3(0.0, 0.04, 0.0),
			origin + dir * reach + Vector3(0.0, 0.16, 0.0),
		])
		var b_rad := PackedFloat32Array([0.11, 0.075, 0.05, 0.025])
		var b_col := PackedColorArray([bark_base, bark_upper, bark_upper, bark_base])
		_add_tapered_tube(st, b_pts, b_rad, b_col, 5, false, true)

		# Tiered Sumi-e flat-bottom pine needle cloud at branch tip and elbow.
		var pad_center: Vector3 = b_pts[3] + Vector3(0.0, 0.14, 0.0)
		var pad_scale: float = lerpf(1.15, 0.82, float(b_idx) / 3.0)
		_add_sculpted_blob(
			st,
			pad_center,
			Vector3(1.12 * pad_scale, 0.38 * pad_scale, 0.96 * pad_scale),
			4,
			8,
			0.18,
			rng,
			needle_light,
			needle_dark,
			true
		)
		var sub_pad: Vector3 = b_pts[2] + Vector3(0.0, 0.20, 0.0)
		_add_sculpted_blob(
			st,
			sub_pad,
			Vector3(0.74 * pad_scale, 0.28 * pad_scale, 0.68 * pad_scale),
			4,
			7,
			0.16,
			rng,
			needle_light.lightened(0.08),
			needle_dark,
			true
		)

	# Crown canopy pad resting atop the gnarled summit.
	var crown_pos: Vector3 = trunk_pts[segs - 1] + Vector3(0.0, 0.18, 0.0)
	_add_sculpted_blob(
		st,
		crown_pos,
		Vector3(1.22, 0.42, 1.08),
		4,
		8,
		0.16,
		rng,
		needle_light.lightened(0.10),
		needle_dark,
		true
	)

	st.index()
	st.generate_normals()
	return _store_cached_mesh(key, st.commit())


static func build_bamboo_cluster_mesh(seed_val: int) -> ArrayMesh:
	var key := "bamboo_%d" % seed_val
	var cached: ArrayMesh = _get_cached_mesh(key)
	if cached != null:
		return cached

	var rng := RandomNumberGenerator.new()
	rng.seed = int(seed_val) * 3571 + 43

	var stalk_dark := Color("#2a3a34")
	var stalk_mid := Color("#465b51")
	var node_ring := Color("#23302b")
	var leaf_dark := Color("#23352f")
	var leaf_tip := Color("#546b5f")

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var stalk_count: int = 6
	for k in range(stalk_count):
		var ring_ang: float = (float(k) / float(stalk_count)) * TAU + rng.randf_range(-0.22, 0.22)
		var ring_r: float = rng.randf_range(0.14, 0.46)
		var base := Vector3(cos(ring_ang) * ring_r, -0.08, sin(ring_ang) * ring_r)
		var total_h: float = rng.randf_range(3.8, 5.8)
		var bend_dir := Vector3(cos(ring_ang + 0.35), 0.0, sin(ring_ang + 0.35)).normalized()
		var bend_amt: float = rng.randf_range(0.32, 0.78)
		var base_rad: float = rng.randf_range(0.052, 0.078)

		var pts := PackedVector3Array()
		var rads := PackedFloat32Array()
		var cols := PackedColorArray()
		var joints: int = 6
		for j in range(joints + 1):
			var t: float = float(j) / float(joints)
			var y: float = lerpf(base.y, total_h, t)
			var curve: float = t * t * bend_amt
			var p: Vector3 = Vector3(base.x, y, base.z) + bend_dir * curve
			var r: float = lerpf(base_rad, base_rad * 0.44, t)
			pts.append(p)
			rads.append(r)
			cols.append(stalk_dark.lerp(stalk_mid, t))
			# Subtle bamboo culm internode bulge.
			if j > 0 and j < joints:
				pts.append(p + Vector3(0.0, 0.035, 0.0))
				rads.append(r * 1.24)
				cols.append(node_ring)
				pts.append(p + Vector3(0.0, 0.075, 0.0))
				rads.append(r * 0.98)
				cols.append(stalk_dark.lerp(stalk_mid, t))

			# Calligraphic leaf blades sprouting from upper nodes.
			if j >= 3:
				var leaf_num: int = 3 if j < joints else 4
				for lf in range(leaf_num):
					var l_ang: float = ring_ang + float(lf) * 2.05 + rng.randf_range(-0.4, 0.4)
					var l_dir := Vector3(cos(l_ang), rng.randf_range(-0.18, 0.25), sin(l_ang)).normalized()
					var l_right: Vector3 = l_dir.cross(Vector3.UP).normalized()
					if l_right.length_squared() < 1e-4:
						l_right = Vector3.RIGHT
					_add_leaf_blade(
						st,
						p + Vector3(0.0, 0.04, 0.0),
						l_dir,
						l_right,
						rng.randf_range(0.55, 0.92),
						rng.randf_range(0.11, 0.17),
						leaf_dark,
						leaf_tip
					)

		_add_tapered_tube(st, pts, rads, cols, 6, true, true)

	st.index()
	st.generate_normals()
	return _store_cached_mesh(key, st.commit())


static func build_organic_rock_mesh(seed_val: int, scale_vec: Vector3 = Vector3.ONE) -> ArrayMesh:
	var key := "rock_%d_%.2f_%.2f_%.2f" % [seed_val, scale_vec.x, scale_vec.y, scale_vec.z]
	var cached: ArrayMesh = _get_cached_mesh(key)
	if cached != null:
		return cached

	var rng := RandomNumberGenerator.new()
	rng.seed = int(seed_val) * 6131 + 29

	var rock_base := Color("#b7b6ac")
	var rock_dark := Color("#394448")
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	# Primary chiseled angular boulder seated slightly below y=0.
	var main_radii := Vector3(0.95 * scale_vec.x, 0.68 * scale_vec.y, 0.84 * scale_vec.z)
	_add_sculpted_blob(
		st,
		Vector3(0.0, 0.36 * scale_vec.y, 0.0),
		main_radii,
		5,
		8,
		0.24,
		rng,
		rock_dark,
		rock_base,
		true
	)

	# Secondary nested shoulder crag for authentic asymmetric Sumi-e rock grouping.
	var sub_offset := Vector3(
		rng.randf_range(0.32, 0.56) * scale_vec.x * (1.0 if rng.randf() > 0.5 else -1.0),
		0.24 * scale_vec.y,
		rng.randf_range(-0.32, 0.32) * scale_vec.z
	)
	_add_sculpted_blob(
		st,
		sub_offset,
		Vector3(0.54 * scale_vec.x, 0.42 * scale_vec.y, 0.48 * scale_vec.z),
		4,
		7,
		0.22,
		rng,
		rock_dark.darkened(0.12),
		rock_base,
		true
	)

	# Crisp chiseled brush facets (no st.index() smoothing so rock planes look brush-stroked).
	st.generate_normals()
	return _store_cached_mesh(key, st.commit())


static func build_torii_arch_mesh(width: float = 4.4, height: float = 4.2) -> ArrayMesh:
	var key := "torii_%.2f_%.2f" % [width, height]
	var cached: ArrayMesh = _get_cached_mesh(key)
	if cached != null:
		return cached

	var stone_col := Color("#434b4d")
	var pillar_col := Color("#2c3235")
	var cinnabar_dark := Color("#7d2e21")
	var cinnabar_wash := Color("#9e3c2a")
	var cap_ink := Color("#1e2326")

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var half_span: float = width * 0.42
	var col_r: float = clampf(width * 0.045, 0.14, 0.24)
	var top_inward: float = width * 0.032

	# Left & Right tapered inward-leaning pillars (Hashira) + stone bases (Kamebara).
	for side_idx in range(2):
		var side_sign: float = -1.0 if side_idx == 0 else 1.0
		var sx: float = side_sign * half_span
		_add_prism_segment(
			st,
			Vector3(sx, -0.05, 0.0),
			Vector3(sx, 0.46, 0.0),
			col_r * 1.65, col_r * 1.65,
			col_r * 1.25, col_r * 1.25,
			8,
			stone_col.darkened(0.18),
			stone_col,
			PI * 0.125
		)
		var p_pts := PackedVector3Array([
			Vector3(sx, 0.40, 0.0),
			Vector3(sx - side_sign * top_inward * 0.5, height * 0.55, 0.0),
			Vector3(sx - side_sign * top_inward, height * 0.94, 0.0),
		])
		var p_rads := PackedFloat32Array([col_r * 1.06, col_r * 0.96, col_r * 0.88])
		var p_cols := PackedColorArray([pillar_col, cinnabar_dark, cinnabar_wash])
		_add_tapered_tube(st, p_pts, p_rads, p_cols, 10, false, true)

	# Lower tie beam (Nuki) piercing both pillars with calligraphic wedges.
	var nuki_y: float = height * 0.77
	_add_oriented_box(
		st,
		Vector3(0.0, nuki_y, 0.0),
		Vector3(width * 0.56, 0.13, 0.11),
		Basis.IDENTITY,
		cinnabar_dark,
		cinnabar_wash
	)
	# Central plaque strut (Gakuzuka).
	_add_oriented_box(
		st,
		Vector3(0.0, height * 0.86, 0.0),
		Vector3(0.24, height * 0.09, 0.13),
		Basis.IDENTITY,
		cap_ink,
		cinnabar_dark
	)

	# Swept upturned double top lintel (Kasagi + Shimaki) sculpted via curved arc.
	var segs: int = 14
	var span_half: float = width * 0.68
	var kasagi_pts := PackedVector3Array()
	var kasagi_rads := PackedFloat32Array()
	var kasagi_cols := PackedColorArray()
	for i in range(segs + 1):
		var u: float = (float(i) / float(segs)) * 2.0 - 1.0
		var x: float = u * span_half
		var curve_y: float = height * 0.95 + pow(absf(u), 2.4) * (height * 0.11)
		kasagi_pts.append(Vector3(x, curve_y, 0.0))
		kasagi_rads.append(lerpf(0.22, 0.15, absf(u)))
		kasagi_cols.append(cap_ink if absf(u) > 0.68 else cinnabar_wash)
	_add_tapered_tube(st, kasagi_pts, kasagi_rads, kasagi_cols, 6, true, true)

	# Dark ink roof crest bar resting along the kasagi ridge.
	var crest_pts := PackedVector3Array()
	var crest_rads := PackedFloat32Array()
	var crest_cols := PackedColorArray()
	for i in range(segs + 1):
		var u: float = (float(i) / float(segs)) * 2.0 - 1.0
		var x: float = u * (span_half * 1.03)
		var curve_y: float = height * 0.95 + 0.15 + pow(absf(u), 2.4) * (height * 0.125)
		crest_pts.append(Vector3(x, curve_y, 0.0))
		crest_rads.append(lerpf(0.14, 0.10, absf(u)))
		crest_cols.append(cap_ink)
	_add_tapered_tube(st, crest_pts, crest_rads, crest_cols, 4, true, true)

	st.generate_normals()
	return _store_cached_mesh(key, st.commit())


static func build_lantern_mesh() -> ArrayMesh:
	var key := "lantern_default"
	var cached: ArrayMesh = _get_cached_mesh(key)
	if cached != null:
		return cached

	var stone_dark := Color("#3d4547")
	var stone_light := Color("#8d8f86")
	var ember_core := Color("#c6482d")
	var ember_top := Color("#e79a55")

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	# Hexagonal stepped stone base (Kiso).
	_add_prism_segment(st, Vector3(0.0, -0.04, 0.0), Vector3(0.0, 0.22, 0.0), 0.44, 0.44, 0.36, 0.36, 6, stone_dark, stone_light)
	# Waisted shaft (Sao).
	_add_prism_segment(st, Vector3(0.0, 0.22, 0.0), Vector3(0.0, 0.88, 0.0), 0.17, 0.17, 0.15, 0.15, 6, stone_dark, stone_light)
	# Middle lotus platform (Chudai).
	_add_prism_segment(st, Vector3(0.0, 0.88, 0.0), Vector3(0.0, 1.04, 0.0), 0.19, 0.19, 0.38, 0.38, 6, stone_dark, stone_light)

	# Glowing crimson-amber firebox core + 4 corner stone mullions.
	_add_prism_segment(st, Vector3(0.0, 1.04, 0.0), Vector3(0.0, 1.38, 0.0), 0.18, 0.18, 0.18, 0.18, 6, ember_core, ember_top)
	for c in range(4):
		var ang: float = float(c) * (PI * 0.5) + PI * 0.25
		var mx: float = cos(ang) * 0.26
		var mz: float = sin(ang) * 0.26
		_add_prism_segment(st, Vector3(mx, 1.04, mz), Vector3(mx, 1.40, mz), 0.045, 0.045, 0.045, 0.045, 4, stone_dark, stone_light)

	# Curved hexagonal pagoda roof (Kasa).
	_add_prism_segment(st, Vector3(0.0, 1.38, 0.0), Vector3(0.0, 1.56, 0.0), 0.54, 0.54, 0.24, 0.24, 6, stone_dark.darkened(0.15), stone_light)
	_add_prism_segment(st, Vector3(0.0, 1.56, 0.0), Vector3(0.0, 1.66, 0.0), 0.24, 0.24, 0.11, 0.11, 6, stone_dark, stone_light)
	# Lotus jewel finial (Hoju).
	_add_prism_segment(st, Vector3(0.0, 1.66, 0.0), Vector3(0.0, 1.82, 0.0), 0.10, 0.10, 0.015, 0.015, 6, ember_core.darkened(0.25), stone_light)

	st.generate_normals()
	return _store_cached_mesh(key, st.commit())


static func build_ruined_pillar_mesh(broken_ratio: float = 0.7) -> ArrayMesh:
	var clamped_ratio: float = clampf(broken_ratio, 0.28, 1.0)
	var key := "pillar_%.2f" % clamped_ratio
	var cached: ArrayMesh = _get_cached_mesh(key)
	if cached != null:
		return cached

	var rng := RandomNumberGenerator.new()
	rng.seed = roundi(clamped_ratio * 1000.0) * 911 + 7

	var stone_base := Color("#8c8e85")
	var stone_mid := Color("#4e585a")
	var stone_crack := Color("#2a3134")

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var total_h: float = 3.9 * clamped_ratio
	# Stepped weathered plinth.
	_add_prism_segment(st, Vector3(0.0, -0.06, 0.0), Vector3(0.0, 0.34, 0.0), 0.76, 0.76, 0.62, 0.62, 8, stone_base, stone_mid, PI * 0.125)

	# Fluted octagonal shaft with jagged diagonal fractured top.
	var sides: int = 8
	var base_y: float = 0.34
	var b_ring := PackedVector3Array()
	var t_ring := PackedVector3Array()
	b_ring.resize(sides)
	t_ring.resize(sides)
	var top_center := Vector3(0.0, total_h, 0.0)
	var avg_top_y: float = 0.0
	for s in range(sides):
		var ang: float = (float(s) / float(sides)) * TAU
		var flute: float = 0.50 if (s % 2 == 0) else 0.44
		var diag_cut: float = sin(ang + 0.65) * 0.48 * (1.15 - clamped_ratio * 0.45)
		var chip: float = rng.randf_range(-0.14, 0.14)
		var ty: float = maxf(base_y + 0.45, total_h + diag_cut + chip)
		b_ring[s] = Vector3(cos(ang) * flute, base_y, sin(ang) * flute)
		t_ring[s] = Vector3(cos(ang) * (flute * 0.90), ty, sin(ang) * (flute * 0.90))
		avg_top_y += ty
	top_center.y = avg_top_y / float(sides) - 0.12

	var shaft_mid := Vector3(0.0, (base_y + total_h) * 0.5, 0.0)
	for s in range(sides):
		var sn: int = (s + 1) % sides
		var mid: Vector3 = (b_ring[s] + b_ring[sn] + t_ring[sn] + t_ring[s]) * 0.25
		_add_quad_oriented(
			st,
			b_ring[s], b_ring[sn], t_ring[sn], t_ring[s],
			Vector2(float(s) / float(sides), 0.0), Vector2(float(s + 1) / float(sides), 0.0),
			Vector2(float(s + 1) / float(sides), 1.0), Vector2(float(s) / float(sides), 1.0),
			stone_base, stone_base, stone_crack, stone_crack,
			(mid - shaft_mid).normalized()
		)
		_add_tri_oriented(
			st,
			top_center, t_ring[sn], t_ring[s],
			Vector2(0.5, 0.5), Vector2(1.0, 1.0), Vector2(0.0, 1.0),
			stone_crack, stone_mid, stone_mid,
			Vector3.UP
		)

	# Fallen rubble chunks resting around the base.
	for r_idx in range(3):
		var r_ang: float = float(r_idx) * 2.1 + 0.4
		var r_pos := Vector3(cos(r_ang) * 0.72, 0.16, sin(r_ang) * 0.72)
		_add_sculpted_blob(
			st,
			r_pos,
			Vector3(0.28, 0.19, 0.24),
			3,
			6,
			0.22,
			rng,
			stone_crack,
			stone_base,
			true
		)

	st.generate_normals()
	return _store_cached_mesh(key, st.commit())


static func build_clockwork_ring_mesh(radius: float = 3.2, teeth: int = 12) -> ArrayMesh:
	var safe_teeth: int = maxi(teeth, 6)
	var key := "clockwork_%.2f_%d" % [radius, safe_teeth]
	var cached: ArrayMesh = _get_cached_mesh(key)
	if cached != null:
		return cached

	var bronze_dark := Color("#35393b")
	var bronze_mid := Color("#6b6355")
	var seal_red := Color("#a83b28")

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var inner_r: float = radius * 0.76
	var outer_r: float = radius
	var half_h: float = clampf(radius * 0.065, 0.12, 0.30)
	var segs: int = safe_teeth * 2

	# Outer beveled gear ring built segment by segment.
	for i in range(segs):
		var a0: float = (float(i) / float(segs)) * TAU
		var a1: float = (float(i + 1) / float(segs)) * TAU
		var ca0: float = cos(a0)
		var sa0: float = sin(a0)
		var ca1: float = cos(a1)
		var sa1: float = sin(a1)
		var amid: float = (a0 + a1) * 0.5
		var rad_dir := Vector3(cos(amid), 0.0, sin(amid))

		var ib0 := Vector3(ca0 * inner_r, -half_h, sa0 * inner_r)
		var ib1 := Vector3(ca1 * inner_r, -half_h, sa1 * inner_r)
		var it0 := Vector3(ca0 * inner_r, half_h, sa0 * inner_r)
		var it1 := Vector3(ca1 * inner_r, half_h, sa1 * inner_r)
		var ob0 := Vector3(ca0 * outer_r, -half_h, sa0 * outer_r)
		var ob1 := Vector3(ca1 * outer_r, -half_h, sa1 * outer_r)
		var ot0 := Vector3(ca0 * outer_r, half_h, sa0 * outer_r)
		var ot1 := Vector3(ca1 * outer_r, half_h, sa1 * outer_r)

		# Top, bottom, outer, inner faces.
		_add_quad_oriented(st, it0, ot0, ot1, it1, Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN, bronze_mid, bronze_mid, bronze_mid, bronze_mid, Vector3.UP)
		_add_quad_oriented(st, ib0, ib1, ob1, ob0, Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN, bronze_dark, bronze_dark, bronze_dark, bronze_dark, Vector3.DOWN)
		_add_quad_oriented(st, ob0, ob1, ot1, ot0, Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN, bronze_dark, bronze_dark, bronze_mid, bronze_mid, rad_dir)
		_add_quad_oriented(st, ib0, it0, it1, ib1, Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN, bronze_dark, bronze_mid, bronze_mid, bronze_dark, -rad_dir)

	# Protruding trapezoidal gear teeth around the perimeter.
	var tooth_len: float = radius * 0.16
	var tooth_w: float = (TAU * outer_r / float(safe_teeth)) * 0.24
	for t_idx in range(safe_teeth):
		var ang: float = (float(t_idx) / float(safe_teeth)) * TAU
		var rot := Basis(Vector3.UP, -ang)
		var t_center := Vector3(cos(ang), 0.0, sin(ang)) * (outer_r + tooth_len * 0.46)
		var col_t: Color = seal_red if (t_idx % 3 == 0) else bronze_mid
		_add_oriented_box(
			st,
			t_center,
			Vector3(tooth_len * 0.52, half_h * 0.86, tooth_w),
			rot,
			bronze_dark,
			col_t
		)

	# 4 inner calligraphic clockwork spokes + central seal hub.
	for sp in range(4):
		var sp_ang: float = float(sp) * (PI * 0.5)
		var rot_sp := Basis(Vector3.UP, -sp_ang)
		var sp_center := Vector3(cos(sp_ang), 0.0, sin(sp_ang)) * (inner_r * 0.52)
		_add_oriented_box(
			st,
			sp_center,
			Vector3(inner_r * 0.50, half_h * 0.55, radius * 0.045),
			rot_sp,
			bronze_dark,
			bronze_mid
		)
	_add_prism_segment(st, Vector3(0.0, -half_h * 1.15, 0.0), Vector3(0.0, half_h * 1.15, 0.0), radius * 0.16, radius * 0.16, radius * 0.13, radius * 0.13, 8, bronze_dark, seal_red)

	st.generate_normals()
	return _store_cached_mesh(key, st.commit())


static func build_sculpted_fighter_mesh(
	height: float = 1.9,
	shoulder_width: float = 0.65,
	horned: bool = false,
	has_shield: bool = false,
	has_staff: bool = true
) -> ArrayMesh:
	var key := "fighter_%.2f_%.2f_%s_%s_%s" % [
		height, shoulder_width, str(horned), str(has_shield), str(has_staff)
	]
	var cached: ArrayMesh = _get_cached_mesh(key)
	if cached != null:
		return cached

	var rng := RandomNumberGenerator.new()
	rng.seed = key.hash()

	# Non-black-ink slate/ash wash + warm parchment wraps + subtle crimson seal accents.
	var cloak_dark := Color("#2e373c")
	var cloak_mid := Color("#465258")
	var cloth_pale := Color("#b8b3a4")
	var crimson_sash := Color("#a83a28")
	var metal_ash := Color("#5f6a6d")

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var h: float = maxf(height, 1.1)
	var sw: float = maxf(shoulder_width, 0.42)
	var leg_h: float = h * 0.44
	var waist_y: float = h * 0.46
	var chest_y: float = h * 0.74
	var neck_y: float = h * 0.80
	var head_y: float = h * 0.88

	# Sculpted wide hakama/cloak skirt + planted martial stance legs (facing -Z).
	for side_idx in range(2):
		var side: float = -1.0 if side_idx == 0 else 1.0
		var sx: float = side * sw * 0.24
		var stride_z: float = -0.10 if side > 0.0 else 0.12
		var leg_pts := PackedVector3Array([
			Vector3(sx * 1.12, 0.0, stride_z),
			Vector3(sx * 1.05, leg_h * 0.52, stride_z * 0.5),
			Vector3(sx * 0.72, waist_y, 0.0),
		])
		var leg_rads := PackedFloat32Array([sw * 0.15, sw * 0.18, sw * 0.20])
		var leg_cols := PackedColorArray([cloak_dark, cloak_mid, cloak_dark])
		_add_tapered_tube(st, leg_pts, leg_rads, leg_cols, 7, true, false)

	# Draped asymmetrical martial haori / cloak skirt flaring from waist.
	_add_prism_segment(
		st,
		Vector3(0.0, h * 0.24, 0.03),
		Vector3(0.0, waist_y + 0.04, 0.0),
		sw * 0.56, sw * 0.44,
		sw * 0.34, sw * 0.28,
		8,
		cloak_dark,
		cloak_mid,
		PI * 0.125
	)
	# Crimson waist obi sash.
	_add_prism_segment(
		st,
		Vector3(0.0, waist_y - 0.02, 0.0),
		Vector3(0.0, waist_y + h * 0.075, 0.0),
		sw * 0.37, sw * 0.30,
		sw * 0.39, sw * 0.31,
		8,
		crimson_sash.darkened(0.18),
		crimson_sash,
		PI * 0.125
	)
	# Broad sculpted armored/draped torso.
	_add_prism_segment(
		st,
		Vector3(0.0, waist_y + h * 0.06, 0.0),
		Vector3(0.0, chest_y + h * 0.05, 0.0),
		sw * 0.35, sw * 0.28,
		sw * 0.52, sw * 0.36,
		8,
		cloak_mid,
		cloth_pale.lerp(cloak_mid, 0.45),
		PI * 0.125
	)
	# Flowing back mantle / cape trailing gently toward +Z.
	var cape_pts := PackedVector3Array([
		Vector3(0.0, chest_y + 0.04, sw * 0.16),
		Vector3(0.0, waist_y + 0.04, sw * 0.32),
		Vector3(0.0, h * 0.16, sw * 0.48),
	])
	var cape_rads := PackedFloat32Array([sw * 0.38, sw * 0.44, sw * 0.30])
	var cape_cols := PackedColorArray([cloak_mid, cloak_dark, cloak_dark.darkened(0.12)])
	_add_tapered_tube(st, cape_pts, cape_rads, cape_cols, 6, false, true)

	# Sculpted layered shoulder pauldrons + high martial collar.
	_add_prism_segment(
		st,
		Vector3(0.0, chest_y + h * 0.03, 0.0),
		Vector3(0.0, neck_y + h * 0.02, -0.01),
		sw * 0.28, sw * 0.24,
		sw * 0.20, sw * 0.18,
		8,
		cloak_dark,
		crimson_sash.darkened(0.20)
	)
	for side_idx in range(2):
		var side: float = -1.0 if side_idx == 0 else 1.0
		var sh_pos := Vector3(side * sw * 0.52, chest_y + 0.02, 0.0)
		_add_sculpted_blob(
			st,
			sh_pos,
			Vector3(sw * 0.26, h * 0.075, sw * 0.24),
			4,
			7,
			0.12,
			rng,
			metal_ash,
			cloak_dark,
			true
		)

	# Sculpted Head + masked visage facing -Z.
	_add_sculpted_blob(
		st,
		Vector3(0.0, head_y, -0.02),
		Vector3(sw * 0.22, h * 0.09, sw * 0.24),
		4,
		8,
		0.08,
		rng,
		cloth_pale,
		cloak_mid,
		false
	)

	if horned:
		# Guardian ceremonial crest crown + twin sweeping carved horns.
		_add_prism_segment(
			st,
			Vector3(0.0, head_y + h * 0.04, -0.02),
			Vector3(0.0, head_y + h * 0.14, 0.0),
			sw * 0.26, sw * 0.26,
			sw * 0.16, sw * 0.18,
			6,
			cloak_dark,
			crimson_sash
		)
		for side_idx in range(2):
			var s_f: float = -1.0 if side_idx == 0 else 1.0
			var horn_pts := PackedVector3Array([
				Vector3(s_f * sw * 0.16, head_y + h * 0.07, -0.04),
				Vector3(s_f * sw * 0.42, head_y + h * 0.15, -0.10),
				Vector3(s_f * sw * 0.56, head_y + h * 0.28, 0.04),
			])
			var horn_rads := PackedFloat32Array([sw * 0.07, sw * 0.045, 0.014])
			var horn_cols := PackedColorArray([cloak_dark, metal_ash, crimson_sash])
			_add_tapered_tube(st, horn_pts, horn_rads, horn_cols, 6, false, true)
	else:
		# Sculpted traditional wide conical ronin bamboo hat (Kasa).
		_add_prism_segment(
			st,
			Vector3(0.0, head_y + h * 0.03, -0.01),
			Vector3(0.0, head_y + h * 0.15, -0.01),
			sw * 0.68, sw * 0.68,
			sw * 0.10, sw * 0.10,
			10,
			cloak_dark,
			cloth_pale.lerp(cloak_mid, 0.35)
		)

	# Posed Right Arm (+X) wielding staff/halberd or curved blade toward -Z.
	var r_hand := Vector3(sw * 0.56, waist_y + h * 0.12, -sw * 0.44)
	var r_arm_pts := PackedVector3Array([
		Vector3(sw * 0.50, chest_y, 0.0),
		Vector3(sw * 0.62, chest_y - h * 0.12, -sw * 0.18),
		r_hand,
	])
	_add_tapered_tube(st, r_arm_pts, PackedFloat32Array([sw * 0.13, sw * 0.11, sw * 0.09]), PackedColorArray([cloak_mid, cloak_dark, cloth_pale]), 6, false, true)

	if has_staff:
		# Long martial ink-polearm / halberd with crimson tassel & crescent spear blade.
		var staff_pts := PackedVector3Array([
			r_hand + Vector3(0.02, -h * 0.42, 0.32),
			r_hand,
			r_hand + Vector3(-0.04, h * 0.48, -0.44),
		])
		_add_tapered_tube(st, staff_pts, PackedFloat32Array([0.032, 0.038, 0.030]), PackedColorArray([cloak_dark, metal_ash, crimson_sash]), 6, true, true)
		var tip_pos: Vector3 = staff_pts[2]
		var blade_pts := PackedVector3Array([
			tip_pos,
			tip_pos + Vector3(-0.02, h * 0.16, -0.18),
			tip_pos + Vector3(-0.03, h * 0.30, -0.26),
		])
		_add_tapered_tube(st, blade_pts, PackedFloat32Array([0.055, 0.072, 0.010]), PackedColorArray([crimson_sash, cloth_pale, metal_ash]), 4, false, true)
	else:
		# Curved martial tachi sword extending forward-down.
		var blade_pts := PackedVector3Array([
			r_hand + Vector3(0.0, 0.02, 0.14),
			r_hand + Vector3(-0.04, -0.02, -0.42),
			r_hand + Vector3(-0.10, 0.05, -0.96),
		])
		_add_tapered_tube(st, blade_pts, PackedFloat32Array([0.036, 0.042, 0.008]), PackedColorArray([crimson_sash, metal_ash, cloth_pale]), 4, true, true)

	# Posed Left Arm (-X) holding Seal Shield or martial guard pose.
	var l_hand := Vector3(-sw * 0.56, waist_y + h * 0.14, -sw * 0.42)
	var l_arm_pts := PackedVector3Array([
		Vector3(-sw * 0.50, chest_y, 0.0),
		Vector3(-sw * 0.62, chest_y - h * 0.11, -sw * 0.16),
		l_hand,
	])
	_add_tapered_tube(st, l_arm_pts, PackedFloat32Array([sw * 0.13, sw * 0.11, sw * 0.09]), PackedColorArray([cloak_mid, cloak_dark, cloth_pale]), 6, false, true)

	if has_shield:
		# Sculpted octagonal calligraphic war shield with crimson seal boss facing -Z.
		var sh_rot := Basis(Vector3.RIGHT, PI * 0.5) * Basis(Vector3.UP, 0.18)
		_add_oriented_box(
			st,
			l_hand + Vector3(-0.08, 0.04, -0.14),
			Vector3(sw * 0.44, 0.06, h * 0.24),
			sh_rot,
			cloak_dark,
			metal_ash
		)
		_add_sculpted_blob(
			st,
			l_hand + Vector3(-0.08, 0.04, -0.22),
			Vector3(sw * 0.18, sw * 0.18, 0.08),
			3,
			6,
			0.06,
			rng,
			crimson_sash,
			crimson_sash.darkened(0.22),
			false
		)

	st.generate_normals()
	return _store_cached_mesh(key, st.commit())
