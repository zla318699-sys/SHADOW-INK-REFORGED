class_name InkMeshBuilder
extends RefCounted

## Sculptural Sumi-e mesh & material factory for SHADOW INK — REFORGED.
## Preserves all existing public signatures while connecting precomputed textures,
## mobile-friendly shader uniforms, MultiMesh foliage parts, and brush VFX meshes.
## COLOR rule: Carbon Black (#0D0D0F) is EXCLUSIVE to Hero, Living Shadow, Dragon, and their ink.

const SHADER_ENV_PATH := "res://assets/shaders/ink_wash_environment.gdshader"
const SHADER_DENSE_INK_PATH := "res://assets/shaders/dense_black_ink.gdshader"
const SHADER_CONSTRUCT_PATH := "res://assets/shaders/ink_construct.gdshader"
const SHADER_WATER_PATH := "res://assets/shaders/stylized_water.gdshader"
const SHADER_FOG_PATH := "res://assets/shaders/stylized_ink_fog.gdshader"
const SHADER_SLASH_VFX_PATH := "res://assets/shaders/brush_slash_vfx.gdshader"

const TEX_LUT_PATH := "res://assets/textures/ink_wash_lut.png"
const TEX_PAPER_PATH := "res://assets/textures/parchment_grain_tile.png"
const TEX_BRUSH_PATH := "res://assets/textures/dry_brush_atlas.png"
const TEX_NOISE_PATH := "res://assets/textures/ink_bleed_noise.png"

const MAX_MESH_CACHE := 160

static var _shader_cache: Dictionary = {}
static var _tex_cache: Dictionary = {}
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


static func _get_tex(path: String) -> Texture2D:
	if _tex_cache.has(path):
		var cached: Texture2D = _tex_cache[path] as Texture2D
		if cached != null:
			return cached
	if ResourceLoader.exists(path):
		var loaded: Texture2D = load(path) as Texture2D
		if loaded != null:
			_tex_cache[path] = loaded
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


# --- Material Factories (backwards-compatible signatures + atlas wiring) ---

static func make_env_material(
	wash: Color,
	accent: Color,
	paper: Color = Color("#efe6d5"),
	fog_end: float = 78.0,
	lut_row: float = 0.0,
	wind_sway: float = 0.0,
	use_weights: bool = false
) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	var sh: Shader = _get_shader(SHADER_ENV_PATH)
	if sh != null:
		mat.shader = sh
	var t_lut: Texture2D = _get_tex(TEX_LUT_PATH)
	var t_paper: Texture2D = _get_tex(TEX_PAPER_PATH)
	var t_noise: Texture2D = _get_tex(TEX_NOISE_PATH)
	if t_lut != null:
		mat.set_shader_parameter("ink_wash_lut", t_lut)
	if t_paper != null:
		mat.set_shader_parameter("parchment_grain_tile", t_paper)
	if t_noise != null:
		mat.set_shader_parameter("ink_bleed_noise", t_noise)
	mat.set_shader_parameter("paper_color", paper)
	mat.set_shader_parameter("wash_color", wash)
	mat.set_shader_parameter("accent_color", accent)
	mat.set_shader_parameter("fog_color", paper)
	mat.set_shader_parameter("fog_start", clampf(fog_end * 0.25, 10.0, 30.0))
	mat.set_shader_parameter("fog_end", maxf(fog_end, 26.0))
	mat.set_shader_parameter("brush_scale", 2.2)
	mat.set_shader_parameter("heal_blend", 0.0)
	mat.set_shader_parameter("lut_row", clampf(lut_row, 0.0, 3.0))
	mat.set_shader_parameter("lut_strength", 0.36)
	mat.set_shader_parameter("grain_strength", 0.24)
	mat.set_shader_parameter("wind_sway", wind_sway)
	mat.set_shader_parameter("wind_speed", 1.65)
	mat.set_shader_parameter("use_vertex_color_as_weights", 1.0 if use_weights else 0.0)
	return mat


static func make_dense_ink_material(wisp_amp: float = 0.055, edge_fray: float = 0.42) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	var sh: Shader = _get_shader(SHADER_DENSE_INK_PATH)
	if sh != null:
		mat.shader = sh
	var t_noise: Texture2D = _get_tex(TEX_NOISE_PATH)
	if t_noise != null:
		mat.set_shader_parameter("ink_bleed_noise", t_noise)
	mat.set_shader_parameter("ink_core", Color(0.0510, 0.0510, 0.0588, 1.0)) # #0D0D0F EXCLUSIVE
	mat.set_shader_parameter("ink_rim", Color(0.9686, 0.9490, 0.9059, 1.0))  # #F7F2E7 Ivory
	mat.set_shader_parameter("flow_speed", 1.6)
	mat.set_shader_parameter("edge_wobble", 0.014)
	mat.set_shader_parameter("hit_flash", 0.0)
	mat.set_shader_parameter("dissolve", 0.0)
	mat.set_shader_parameter("wisp_amplitude", wisp_amp)
	mat.set_shader_parameter("edge_fray", edge_fray)
	return mat


static func make_construct_material(stage_progress: float = 4.4) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	var sh: Shader = _get_shader(SHADER_CONSTRUCT_PATH)
	if sh != null:
		mat.shader = sh
	var t_brush: Texture2D = _get_tex(TEX_BRUSH_PATH)
	var t_noise: Texture2D = _get_tex(TEX_NOISE_PATH)
	if t_brush != null:
		mat.set_shader_parameter("dry_brush_atlas", t_brush)
	if t_noise != null:
		mat.set_shader_parameter("ink_bleed_noise", t_noise)
	mat.set_shader_parameter("wetness", 0.0)
	mat.set_shader_parameter("fade_ratio", 1.0)
	mat.set_shader_parameter("seal_glow", 0.0)
	mat.set_shader_parameter("ink_color", Color(0.0510, 0.0510, 0.0588, 1.0))
	mat.set_shader_parameter("stage_progress", clampf(stage_progress, 0.0, 6.0))
	mat.set_shader_parameter("edge_scissor", 0.36)
	mat.set_shader_parameter("ribbon_tile_x", 2.6)
	return mat


static func make_water_material(tint: Color = Color("#b9beb8")) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	var sh: Shader = _get_shader(SHADER_WATER_PATH)
	if sh != null:
		mat.shader = sh
	var t_noise: Texture2D = _get_tex(TEX_NOISE_PATH)
	if t_noise != null:
		mat.set_shader_parameter("ink_bleed_noise", t_noise)
	var paper_col: Color = tint.lerp(Color("#efe6d5"), 0.48)
	var ripple_col: Color = Color("#688284").lerp(tint.darkened(0.32), 0.45)
	mat.set_shader_parameter("water_paper", paper_col)
	mat.set_shader_parameter("ripple_ink", ripple_col)
	mat.set_shader_parameter("flow_speed", 0.55)
	mat.set_shader_parameter("fog_start", 24.0)
	mat.set_shader_parameter("fog_end", 84.0)
	return mat


static func make_fog_material(
	opacity: float = 0.34,
	drift_speed: float = 0.020,
	noise_scale: float = 1.65,
	fog_tint: Color = Color(0.9373, 0.9020, 0.8353, 1.0)
) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	var sh: Shader = _get_shader(SHADER_FOG_PATH)
	if sh != null:
		mat.shader = sh
	var t_noise: Texture2D = _get_tex(TEX_NOISE_PATH)
	if t_noise != null:
		mat.set_shader_parameter("ink_bleed_noise", t_noise)
	mat.set_shader_parameter("fog_tint", fog_tint)
	mat.set_shader_parameter("mist_shadow_tint", Color(0.7255, 0.7451, 0.7216, 1.0))
	mat.set_shader_parameter("opacity", opacity)
	mat.set_shader_parameter("drift_speed", drift_speed)
	mat.set_shader_parameter("noise_scale", noise_scale)
	mat.set_shader_parameter("edge_softness", 0.34)
	return mat


static func make_brush_slash_material(
	quadrant: int = 0,
	tint: Color = Color(0.0510, 0.0510, 0.0588, 1.0),
	opacity: float = 0.92,
	progress: float = 1.0,
	fade_out: float = 0.0,
	scroll_speed: float = 0.0,
	flip_u: bool = false
) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	var sh: Shader = _get_shader(SHADER_SLASH_VFX_PATH)
	if sh != null:
		mat.shader = sh
	var t_brush: Texture2D = _get_tex(TEX_BRUSH_PATH)
	if t_brush != null:
		mat.set_shader_parameter("dry_brush_atlas", t_brush)
	mat.set_shader_parameter("tint_color", tint)
	mat.set_shader_parameter("atlas_quadrant", clampi(quadrant, 0, 3))
	mat.set_shader_parameter("progress", clampf(progress, 0.0, 1.0))
	mat.set_shader_parameter("fade_out", clampf(fade_out, 0.0, 1.0))
	mat.set_shader_parameter("opacity", clampf(opacity, 0.0, 1.0))
	mat.set_shader_parameter("edge_softness", 0.14)
	mat.set_shader_parameter("flip_u", flip_u)
	mat.set_shader_parameter("scroll_speed", scroll_speed)
	return mat


static func make_seal_material(color: Color = Color("#b8332a")) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = 0.95
	mat.roughness = 0.72
	mat.metallic = 0.0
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
				st, p00, p10, p11, p01,
				Vector2(u0, v0_uv), Vector2(u1, v0_uv), Vector2(u1, v1_uv), Vector2(u0, v1_uv),
				c0, c0, c1, c1, out_dir
			)

	if cap_start:
		var start_dir: Vector3 = (points[0] - points[1]).normalized()
		var r_start: PackedVector3Array = rings[0]
		var c_start: Color = colors[0]
		for s in range(sides):
			var sn: int = (s + 1) % sides
			_add_tri_oriented(st, points[0], r_start[s], r_start[sn], Vector2(0.5, 0.5), Vector2(0.0, 0.0), Vector2(1.0, 0.0), c_start, c_start, c_start, start_dir)

	if cap_end:
		var end_dir: Vector3 = (points[count - 1] - points[count - 2]).normalized()
		var r_end: PackedVector3Array = rings[count - 1]
		var c_end: Color = colors[count - 1]
		for s in range(sides):
			var sn: int = (s + 1) % sides
			_add_tri_oriented(st, points[count - 1], r_end[sn], r_end[s], Vector2(0.5, 0.5), Vector2(1.0, 1.0), Vector2(0.0, 1.0), c_end, c_end, c_end, end_dir)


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
			if flatten_bottom and local.y < -radii.y * 0.20:
				local.y = lerpf(local.y, -radii.y * 0.20, 0.78)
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
			_add_quad_oriented(st, p00, p10, p11, p01, Vector2(u0, v0), Vector2(u1, v0), Vector2(u1, v1), Vector2(u0, v1), c0_row[s], c0_row[sn], c1_row[sn], c1_row[s], (mid - center).normalized())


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
		_add_quad_oriented(st, b_ring[s], b_ring[sn], t_ring[sn], t_ring[s], Vector2(u0, 0.0), Vector2(u1, 0.0), Vector2(u1, 1.0), Vector2(u0, 1.0), col_bottom, col_bottom, col_top, col_top, (mid - center_mid).normalized())

	if cap_bottom:
		for s in range(sides):
			var sn: int = (s + 1) % sides
			_add_tri_oriented(st, bottom_center, b_ring[s], b_ring[sn], Vector2(0.5, 0.5), Vector2(0.0, 0.0), Vector2(1.0, 0.0), col_bottom, col_bottom, col_bottom, Vector3.DOWN)
	if cap_top:
		for s in range(sides):
			var sn: int = (s + 1) % sides
			_add_tri_oriented(st, top_center, t_ring[sn], t_ring[s], Vector2(0.5, 0.5), Vector2(1.0, 1.0), Vector2(0.0, 1.0), col_top, col_top, col_top, Vector3.UP)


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
		var fd: Array = f_item as Array
		_add_quad_oriented(
			st, corners[int(fd[0])], corners[int(fd[1])], corners[int(fd[2])], corners[int(fd[3])],
			Vector2(0.0, 0.0), Vector2(1.0, 0.0), Vector2(1.0, 1.0), Vector2(0.0, 1.0),
			fd[5] as Color, fd[6] as Color, fd[7] as Color, fd[8] as Color, fd[4] as Vector3
		)


static func _add_wind_bell(st: SurfaceTool, hang_pos: Vector3, bell_scale: float) -> void:
	var bell_dark := Color("#3a4a44")
	var bell_rim := Color("#5e7a6b")
	_add_prism_segment(st, hang_pos + Vector3(0.0, -0.05 * bell_scale, 0.0), hang_pos + Vector3(0.0, 0.14 * bell_scale, 0.0), 0.025 * bell_scale, 0.025 * bell_scale, 0.02 * bell_scale, 0.02 * bell_scale, 4, bell_dark, bell_rim)
	_add_prism_segment(st, hang_pos + Vector3(0.0, -0.40 * bell_scale, 0.0), hang_pos + Vector3(0.0, -0.05 * bell_scale, 0.0), 0.18 * bell_scale, 0.18 * bell_scale, 0.10 * bell_scale, 0.10 * bell_scale, 6, bell_rim, bell_dark)
	_add_prism_segment(st, hang_pos + Vector3(0.0, -0.58 * bell_scale, 0.0), hang_pos + Vector3(0.0, -0.40 * bell_scale, 0.0), 0.04 * bell_scale, 0.015 * bell_scale, 0.04 * bell_scale, 0.015 * bell_scale, 4, Color("#b8332a"), Color("#b8332a"))


static func _sample_catmull_rom(ctrl: Array[Vector3], samples: int) -> PackedVector3Array:
	var out := PackedVector3Array()
	var n: int = ctrl.size()
	if n < 2:
		return out
	for i in range(samples):
		var u: float = (float(i) / float(maxi(1, samples - 1))) * float(n - 1)
		var seg: int = clampi(int(floor(u)), 0, n - 2)
		var t: float = u - float(seg)
		var p0: Vector3 = ctrl[maxi(0, seg - 1)]
		var p1: Vector3 = ctrl[seg]
		var p2: Vector3 = ctrl[mini(n - 1, seg + 1)]
		var p3: Vector3 = ctrl[mini(n - 1, seg + 2)]
		var t2: float = t * t
		var t3: float = t2 * t
		out.append(0.5 * (
			(2.0 * p1)
			+ (-p0 + p2) * t
			+ (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2
			+ (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t3
		))
	return out


# --- Public Sculpted Sumi-e Mesh Builders ---

static func build_mountain_ridge(
	width: float,
	depth: float,
	height: float,
	seed_val: int,
	wash_color: Color,
	paper_color: Color = Color("#efe6d5")
) -> ArrayMesh:
	var key := "mtn_%.1f_%.1f_%.1f_%d_%s_%s" % [width, depth, height, seed_val, wash_color.to_html(false), paper_color.to_html(false)]
	var cached: ArrayMesh = _get_cached_mesh(key)
	if cached != null:
		return cached

	var rng := RandomNumberGenerator.new()
	rng.seed = int(seed_val) * 7919 + 131
	var cols: int = 18
	var rows: int = 7
	var ph_a: float = rng.randf_range(0.0, TAU)
	var ph_b: float = rng.randf_range(0.0, TAU)
	var peak_x_a: float = rng.randf_range(-0.28, 0.05)
	var peak_x_b: float = rng.randf_range(0.14, 0.34)
	var peak_x_c: float = rng.randf_range(-0.38, -0.22)

	var crest_ink: Color = wash_color.darkened(0.42)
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
			var p_a: float = exp(-pow((nx * 0.5 - peak_x_a) * 2.8, 2.0))
			var p_b: float = exp(-pow((nx * 0.5 - peak_x_b) * 3.1, 2.0)) * 0.84
			var p_c: float = exp(-pow((nx * 0.5 - peak_x_c) * 3.4, 2.0)) * 0.72
			var macro_ridge: float = maxf(p_a, maxf(p_b, p_c))
			var crag: float = absf(sin(nx * 4.8 + nz * 2.0 + ph_a)) * 0.24 + sin(nx * 9.6 - nz * 4.2 + ph_b) * 0.10
			var h_norm: float = clampf((macro_ridge * 0.76 + crag * 0.30) * x_edge * z_falloff, 0.0, 0.92)
			if iz == 0 or iz == rows or ix == 0 or ix == cols:
				h_norm = 0.0
			var z_shift: float = sin(nx * 3.2 + ph_a) * depth * 0.08 * (1.0 - absf(nz))
			row_v[ix] = Vector3(nx * width * 0.5, h_norm * height, nz * depth * 0.5 + z_shift)
			if h_norm < 0.32:
				row_c[ix] = paper_color.lerp(mid_wash, smoothstep(0.02, 0.32, h_norm))
			else:
				row_c[ix] = mid_wash.lerp(crest_ink, smoothstep(0.32, 0.92, h_norm))
		verts.append(row_v)
		vcols.append(row_c)

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for iz in range(rows):
		for ix in range(cols):
			_add_quad_oriented(
				st, verts[iz][ix], verts[iz][ix + 1], verts[iz + 1][ix + 1], verts[iz + 1][ix],
				Vector2(float(ix) / float(cols), float(iz) / float(rows)),
				Vector2(float(ix + 1) / float(cols), float(iz) / float(rows)),
				Vector2(float(ix + 1) / float(cols), float(iz + 1) / float(rows)),
				Vector2(float(ix) / float(cols), float(iz + 1) / float(rows)),
				vcols[iz][ix], vcols[iz][ix + 1], vcols[iz + 1][ix + 1], vcols[iz + 1][ix],
				Vector3.UP
			)
	st.index()
	st.generate_normals()
	return _store_cached_mesh(key, st.commit())


static func _emit_pine_pad(st: SurfaceTool, center: Vector3, rx: float, rz: float, h: float, rng: RandomNumberGenerator, c_bot: Color, c_top: Color) -> void:
	# Sculpted organic 3-tier domed Sumi-e pine foliage cluster (eliminates flat UFO pancakes!).
	var a0: float = rng.randf_range(0.0, PI)
	_add_sculpted_blob(st, center + Vector3(0.0, h * 0.30, 0.0), Vector3(rx * 0.96, h * 1.15, rz * 0.90), 3, 7, 0.22, rng, c_top, c_bot, true)
	_add_sculpted_blob(st, center + Vector3(rx * 0.42 * cos(a0), h * 0.08, rz * 0.36 * sin(a0)), Vector3(rx * 0.62, h * 0.88, rz * 0.58), 3, 6, 0.20, rng, c_top, c_bot, true)
	_add_sculpted_blob(st, center + Vector3(-rx * 0.34 * cos(a0), h * 0.52, -rz * 0.30 * sin(a0)), Vector3(rx * 0.54, h * 0.78, rz * 0.48), 3, 6, 0.18, rng, c_top.lightened(0.06), c_bot, true)


static func build_pine_variant_parts(seed_val: int, height: float = 5.4, gnarl: float = 1.0) -> Dictionary:
	var k_t := "pine_v_trunk_%d_%.1f" % [seed_val, height]
	var k_n := "pine_v_needles_%d_%.1f" % [seed_val, height]
	var ct: ArrayMesh = _get_cached_mesh(k_t)
	var cn: ArrayMesh = _get_cached_mesh(k_n)
	if ct != null and cn != null:
		return {"trunk": ct, "needles": cn}

	var rng := RandomNumberGenerator.new()
	rng.seed = int(seed_val) * 4093 + 17

	var st_t := SurfaceTool.new()
	st_t.begin(Mesh.PRIMITIVE_TRIANGLES)
	var st_n := SurfaceTool.new()
	st_n.begin(Mesh.PRIMITIVE_TRIANGLES)

	# Weight encoding for wind-sway materials (COLOR.r=wind, COLOR.g=0, COLOR.b=AO)
	var bark_lo := Color(0.0, 0.0, 0.26, 1.0)
	var bark_hi := Color(0.18, 0.0, 0.68, 1.0)
	var leaf_lo := Color(0.55, 0.0, 0.30, 1.0)
	var leaf_hi := Color(1.0, 0.0, 0.68, 1.0)

	var lean_x: float = rng.randf_range(-0.85, 0.85) * gnarl
	var lean_z: float = rng.randf_range(-0.65, 0.65) * gnarl
	var ctrl: Array[Vector3] = [
		Vector3(0.0, -0.18, 0.0),
		Vector3(lean_x * 0.42, height * 0.28, -lean_z * 0.35),
		Vector3(-lean_x * 0.28, height * 0.62, lean_z * 0.45),
		Vector3(lean_x * 0.55, height * 0.96, lean_z * 0.15),
	]
	var spine: PackedVector3Array = _sample_catmull_rom(ctrl, 9)
	var radii := PackedFloat32Array()
	var cols := PackedColorArray()
	for i in range(spine.size()):
		var t: float = float(i) / float(spine.size() - 1)
		var r: float = lerpf(0.32, 0.065, pow(t, 0.78))
		if i == 0:
			r *= 1.38
		radii.append(r)
		cols.append(bark_lo.lerp(bark_hi, t))
	_add_tapered_tube(st_t, spine, radii, cols, 6, true, true)

	# 3 buttress surface roots
	for rt_i in range(3):
		var ra: float = float(rt_i) * 2.1 + rng.randf_range(-0.3, 0.3)
		var rdir := Vector3(cos(ra), 0.0, sin(ra))
		var r_pts := PackedVector3Array([Vector3(0.0, 0.34, 0.0) + rdir * 0.14, rdir * 0.55 + Vector3(0.0, 0.08, 0.0), rdir * 0.95 + Vector3(0.0, -0.12, 0.0)])
		_add_tapered_tube(st_t, r_pts, PackedFloat32Array([0.14, 0.09, 0.03]), PackedColorArray([bark_lo, bark_lo, bark_lo]), 4, false, true)

	# 4 bent calligraphic boughs + layered Sumi-e faceted needle pads
	var bh: Array[float] = [0.46, 0.64, 0.80, 0.95]
	for b_idx in range(bh.size()):
		var idx_f: float = bh[b_idx] * float(spine.size() - 1)
		var i0: int = clampi(int(floor(idx_f)), 0, spine.size() - 2)
		var orig: Vector3 = spine[i0].lerp(spine[i0 + 1], idx_f - float(i0))
		var ang: float = float(b_idx) * 1.78 + rng.randf_range(-0.35, 0.35)
		var reach: float = lerpf(2.2, 1.15, float(b_idx) / 3.0) * rng.randf_range(0.88, 1.15)
		var dir := Vector3(cos(ang), 0.0, sin(ang))
		var b_pts := PackedVector3Array([orig, orig + dir * (reach * 0.52) + Vector3(0.0, 0.22, 0.0), orig + dir * reach + Vector3(0.0, 0.12, 0.0)])
		_add_tapered_tube(st_t, b_pts, PackedFloat32Array([0.10, 0.06, 0.025]), PackedColorArray([bark_lo, bark_hi, bark_hi]), 4, false, true)
		var ps: float = lerpf(1.18, 0.82, float(b_idx) / 3.0)
		_emit_pine_pad(st_n, b_pts[2] + Vector3(0.0, 0.10, 0.0), 1.18 * ps, 0.96 * ps, 0.42 * ps, rng, leaf_lo, leaf_hi)

	_emit_pine_pad(st_n, spine[spine.size() - 1] + Vector3(0.0, 0.16, 0.0), 1.28, 1.08, 0.46, rng, leaf_lo, leaf_hi)

	st_t.index()
	st_t.generate_normals()
	st_n.index()
	st_n.generate_normals()
	return {
		"trunk": _store_cached_mesh(k_t, st_t.commit()),
		"needles": _store_cached_mesh(k_n, st_n.commit()),
	}


static func build_gnarled_pine_mesh(seed_val: int) -> ArrayMesh:
	var key := "pine_%d" % seed_val
	var cached: ArrayMesh = _get_cached_mesh(key)
	if cached != null:
		return cached

	var rng := RandomNumberGenerator.new()
	rng.seed = int(seed_val) * 4093 + 17
	var bark_base := Color("#3a3f45")
	var bark_upper := Color("#54524c")
	var needle_dark := Color("#3b4d44")
	var needle_light := Color("#5e7a6b")

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var total_h: float = rng.randf_range(4.4, 5.6)
	var lean_x: float = rng.randf_range(-0.68, 0.68)
	var lean_z: float = rng.randf_range(-0.55, 0.55)
	var ctrl: Array[Vector3] = [
		Vector3(0.0, -0.18, 0.0),
		Vector3(lean_x * 0.45, total_h * 0.30, -lean_z * 0.35),
		Vector3(-lean_x * 0.25, total_h * 0.64, lean_z * 0.42),
		Vector3(lean_x * 0.50, total_h * 0.96, lean_z * 0.14),
	]
	var spine: PackedVector3Array = _sample_catmull_rom(ctrl, 8)
	var rads := PackedFloat32Array()
	var cols := PackedColorArray()
	for i in range(spine.size()):
		var t: float = float(i) / float(spine.size() - 1)
		var r: float = lerpf(0.32, 0.07, pow(t, 0.78))
		if i == 0:
			r *= 1.35
		rads.append(r)
		cols.append(bark_base.lerp(bark_upper, t))
	_add_tapered_tube(st, spine, rads, cols, 6, true, true)

	var branch_heights: Array[float] = [0.46, 0.64, 0.80, 0.95]
	for b_idx in range(branch_heights.size()):
		var idx_f: float = branch_heights[b_idx] * float(spine.size() - 1)
		var i0: int = clampi(int(floor(idx_f)), 0, spine.size() - 2)
		var origin: Vector3 = spine[i0].lerp(spine[i0 + 1], idx_f - float(i0))
		var ang: float = float(b_idx) * 1.74 + rng.randf_range(-0.35, 0.35)
		var reach: float = lerpf(2.1, 1.1, float(b_idx) / 3.0) * rng.randf_range(0.88, 1.14)
		var dir := Vector3(cos(ang), 0.0, sin(ang))
		var b_pts := PackedVector3Array([origin, origin + dir * (reach * 0.52) + Vector3(0.0, 0.18, 0.0), origin + dir * reach + Vector3(0.0, 0.12, 0.0)])
		_add_tapered_tube(st, b_pts, PackedFloat32Array([0.10, 0.06, 0.025]), PackedColorArray([bark_base, bark_upper, bark_upper]), 4, false, true)
		var ps: float = lerpf(1.12, 0.80, float(b_idx) / 3.0)
		_emit_pine_pad(st, b_pts[2] + Vector3(0.0, 0.12, 0.0), 1.12 * ps, 0.92 * ps, 0.40 * ps, rng, needle_dark, needle_light)

	_emit_pine_pad(st, spine[spine.size() - 1] + Vector3(0.0, 0.16, 0.0), 1.24, 1.05, 0.44, rng, needle_dark, needle_light.lightened(0.06))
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
	var stalk_dark := Color("#36453f")
	var stalk_mid := Color("#53695f")
	var leaf_dark := Color("#31443c")
	var leaf_tip := Color("#5e7a6b")

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in range(5):
		var ring_ang: float = (float(k) / 5.0) * TAU + rng.randf_range(-0.22, 0.22)
		var ring_r: float = rng.randf_range(0.14, 0.44)
		var base := Vector3(cos(ring_ang) * ring_r, -0.08, sin(ring_ang) * ring_r)
		var total_h: float = rng.randf_range(3.8, 5.6)
		var bend_dir := Vector3(cos(ring_ang + 0.35), 0.0, sin(ring_ang + 0.35)).normalized()
		var bend_amt: float = rng.randf_range(0.32, 0.72)
		var base_rad: float = rng.randf_range(0.052, 0.075)
		var pts := PackedVector3Array()
		var rads := PackedFloat32Array()
		var cols := PackedColorArray()
		for j in range(6):
			var t: float = float(j) / 5.0
			var p: Vector3 = Vector3(base.x, lerpf(base.y, total_h, t), base.z) + bend_dir * (t * t * bend_amt)
			pts.append(p)
			rads.append(lerpf(base_rad, base_rad * 0.44, t))
			cols.append(stalk_dark.lerp(stalk_mid, t))
			if j >= 3:
				for lf in range(3):
					var l_ang: float = ring_ang + float(lf) * 2.08 + rng.randf_range(-0.4, 0.4)
					var l_dir := Vector3(cos(l_ang), rng.randf_range(-0.16, 0.24), sin(l_ang)).normalized()
					var l_right: Vector3 = l_dir.cross(Vector3.UP).normalized()
					if l_right.length_squared() < 1e-4:
						l_right = Vector3.RIGHT
					_add_leaf_blade(st, p + Vector3(0.0, 0.04, 0.0), l_dir, l_right, rng.randf_range(0.55, 0.90), rng.randf_range(0.11, 0.16), leaf_dark, leaf_tip)
		_add_tapered_tube(st, pts, rads, cols, 5, true, true)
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
	var rock_dark := Color("#465054")
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_add_sculpted_blob(st, Vector3(0.0, 0.36 * scale_vec.y, 0.0), Vector3(0.95 * scale_vec.x, 0.68 * scale_vec.y, 0.84 * scale_vec.z), 4, 7, 0.24, rng, rock_dark, rock_base, true)
	var sub_offset := Vector3(rng.randf_range(0.32, 0.56) * scale_vec.x * (1.0 if rng.randf() > 0.5 else -1.0), 0.24 * scale_vec.y, rng.randf_range(-0.32, 0.32) * scale_vec.z)
	_add_sculpted_blob(st, sub_offset, Vector3(0.54 * scale_vec.x, 0.42 * scale_vec.y, 0.48 * scale_vec.z), 3, 6, 0.22, rng, rock_dark.darkened(0.10), rock_base, true)
	st.generate_normals()
	return _store_cached_mesh(key, st.commit())


static func build_wind_gate_parts(width: float = 5.4, height: float = 5.0) -> Dictionary:
	var ks := "wgate_s_%.1f_%.1f" % [width, height]
	var kb := "wgate_b_%.1f_%.1f" % [width, height]
	var kl := "wgate_l_%.1f_%.1f" % [width, height]
	var cs: ArrayMesh = _get_cached_mesh(ks)
	var cb: ArrayMesh = _get_cached_mesh(kb)
	var cl: ArrayMesh = _get_cached_mesh(kl)
	if cs != null and cb != null and cl != null:
		return {"stone": cs, "banners": cb, "bells": cl}

	var st_s := SurfaceTool.new()
	st_s.begin(Mesh.PRIMITIVE_TRIANGLES)
	var st_b := SurfaceTool.new()
	st_b.begin(Mesh.PRIMITIVE_TRIANGLES)
	var st_l := SurfaceTool.new()
	st_l.begin(Mesh.PRIMITIVE_TRIANGLES)

	var half_span: float = width * 0.42
	var col_r: float = clampf(width * 0.046, 0.16, 0.26)
	var w_lo := Color(0.0, 0.0, 0.38, 1.0)
	var w_hi := Color(0.0, 0.0, 0.94, 1.0)

	for side_idx in range(2):
		var sgn: float = -1.0 if side_idx == 0 else 1.0
		var sx: float = sgn * half_span
		_add_prism_segment(st_s, Vector3(sx, -0.08, 0.0), Vector3(sx, 0.52, 0.0), col_r * 1.7, col_r * 1.7, col_r * 1.25, col_r * 1.25, 8, w_lo, w_hi, PI * 0.125)
		var p_pts := PackedVector3Array([Vector3(sx, 0.44, 0.0), Vector3(sx - sgn * 0.10, height * 0.54, 0.0), Vector3(sx - sgn * 0.20, height * 0.95, 0.0)])
		_add_tapered_tube(st_s, p_pts, PackedFloat32Array([col_r * 1.06, col_r * 0.96, col_r * 0.88]), PackedColorArray([w_lo, w_hi, w_hi]), 8, false, true)

	var nuki_y: float = height * 0.76
	_add_oriented_box(st_s, Vector3(0.0, nuki_y, 0.0), Vector3(width * 0.58, 0.14, 0.12), Basis.IDENTITY, w_lo, w_hi)
	_add_oriented_box(st_s, Vector3(0.0, height * 0.86, 0.0), Vector3(0.28, height * 0.10, 0.14), Basis.IDENTITY, w_lo, w_hi)

	var segs: int = 12
	var span_half: float = width * 0.70
	var k_pts := PackedVector3Array()
	var k_rads := PackedFloat32Array()
	var k_cols := PackedColorArray()
	for i in range(segs + 1):
		var u: float = (float(i) / float(segs)) * 2.0 - 1.0
		k_pts.append(Vector3(u * span_half, height * 0.95 + pow(absf(u), 2.3) * (height * 0.12), 0.0))
		k_rads.append(lerpf(0.24, 0.16, absf(u)))
		k_cols.append(w_hi)
	_add_tapered_tube(st_s, k_pts, k_rads, k_cols, 6, true, true)

	# 4 tattered vermilion wind banners hanging from the lower beam (COLOR.r=1 at bottom!)
	var bx_list: Array[float] = [-half_span * 0.76, -half_span * 0.34, half_span * 0.34, half_span * 0.76]
	for bi in range(bx_list.size()):
		var bx: float = bx_list[bi]
		var blen: float = 1.65 + float(bi % 2) * 0.32
		var hw: float = 0.18
		for r in range(4):
			var t0: float = float(r) / 4.0
			var t1: float = float(r + 1) / 4.0
			var y0: float = nuki_y - 0.12 - t0 * blen
			var y1: float = nuki_y - 0.12 - t1 * blen
			var c0 := Color(t0, 0.0, 0.85, 1.0)
			var c1 := Color(t1, 0.0, 0.72, 1.0)
			var tip_cut: float = (0.08 if r == 3 else 0.0)
			var p00 := Vector3(bx - hw, y0, 0.14)
			var p10 := Vector3(bx + hw, y0, 0.14)
			var p11 := Vector3(bx + hw * (0.85 if r == 3 else 1.0), y1 + tip_cut, 0.14)
			var p01 := Vector3(bx - hw, y1 - tip_cut, 0.14)
			_add_quad_oriented(st_b, p00, p10, p11, p01, Vector2(0.0, t0), Vector2(1.0, t0), Vector2(1.0, t1), Vector2(0.0, t1), c0, c0, c1, c1, Vector3.BACK)
			_add_quad_oriented(st_b, p10, p00, p01, p11, Vector2(1.0, t0), Vector2(0.0, t0), Vector2(0.0, t1), Vector2(1.0, t1), c0, c0, c1, c1, Vector3.FORWARD)

	# 3 jade wind bells beneath lower beam
	for lx: float in [-half_span * 0.54, 0.0, half_span * 0.54]:
		_add_wind_bell(st_l, Vector3(lx, nuki_y - 0.16, 0.0), 1.08)

	st_s.generate_normals()
	st_b.generate_normals()
	st_l.generate_normals()
	return {
		"stone": _store_cached_mesh(ks, st_s.commit()),
		"banners": _store_cached_mesh(kb, st_b.commit()),
		"bells": _store_cached_mesh(kl, st_l.commit()),
	}


static func build_torii_arch_mesh(width: float = 4.4, height: float = 4.2) -> ArrayMesh:
	var key := "torii_%.2f_%.2f" % [width, height]
	var cached: ArrayMesh = _get_cached_mesh(key)
	if cached != null:
		return cached

	var stone_col := Color("#434b4d")
	var pillar_col := Color("#3a3f45")
	var cinnabar_dark := Color("#8a3126")
	var cinnabar_wash := Color("#a83b2e")
	var cap_ink := Color("#2f343a")

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var half_span: float = width * 0.42
	var col_r: float = clampf(width * 0.045, 0.14, 0.24)
	var top_inward: float = width * 0.032

	for side_idx in range(2):
		var side_sign: float = -1.0 if side_idx == 0 else 1.0
		var sx: float = side_sign * half_span
		_add_prism_segment(st, Vector3(sx, -0.05, 0.0), Vector3(sx, 0.46, 0.0), col_r * 1.65, col_r * 1.65, col_r * 1.25, col_r * 1.25, 8, stone_col.darkened(0.16), stone_col, PI * 0.125)
		_add_tapered_tube(st, PackedVector3Array([Vector3(sx, 0.40, 0.0), Vector3(sx - side_sign * top_inward * 0.5, height * 0.55, 0.0), Vector3(sx - side_sign * top_inward, height * 0.94, 0.0)]), PackedFloat32Array([col_r * 1.06, col_r * 0.96, col_r * 0.88]), PackedColorArray([pillar_col, cinnabar_dark, cinnabar_wash]), 8, false, true)

	_add_oriented_box(st, Vector3(0.0, height * 0.77, 0.0), Vector3(width * 0.56, 0.13, 0.11), Basis.IDENTITY, cinnabar_dark, cinnabar_wash)
	_add_oriented_box(st, Vector3(0.0, height * 0.86, 0.0), Vector3(0.24, height * 0.09, 0.13), Basis.IDENTITY, cap_ink, cinnabar_dark)

	var segs: int = 12
	var span_half: float = width * 0.68
	var k_pts := PackedVector3Array()
	var k_rads := PackedFloat32Array()
	var k_cols := PackedColorArray()
	for i in range(segs + 1):
		var u: float = (float(i) / float(segs)) * 2.0 - 1.0
		k_pts.append(Vector3(u * span_half, height * 0.95 + pow(absf(u), 2.4) * (height * 0.11), 0.0))
		k_rads.append(lerpf(0.22, 0.15, absf(u)))
		k_cols.append(cap_ink if absf(u) > 0.68 else cinnabar_wash)
	_add_tapered_tube(st, k_pts, k_rads, k_cols, 6, true, true)

	st.generate_normals()
	return _store_cached_mesh(key, st.commit())


static func build_lantern_mesh() -> ArrayMesh:
	var key := "lantern_default"
	var cached: ArrayMesh = _get_cached_mesh(key)
	if cached != null:
		return cached

	var stone_dark := Color("#42494d")
	var stone_light := Color("#8d8e84")
	var ember_core := Color("#c6985e")
	var ember_top := Color("#e7d39c")

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_add_prism_segment(st, Vector3(0.0, -0.04, 0.0), Vector3(0.0, 0.22, 0.0), 0.44, 0.44, 0.36, 0.36, 6, stone_dark, stone_light)
	_add_prism_segment(st, Vector3(0.0, 0.22, 0.0), Vector3(0.0, 0.88, 0.0), 0.17, 0.17, 0.15, 0.15, 6, stone_dark, stone_light)
	_add_prism_segment(st, Vector3(0.0, 0.88, 0.0), Vector3(0.0, 1.04, 0.0), 0.19, 0.19, 0.38, 0.38, 6, stone_dark, stone_light)
	_add_prism_segment(st, Vector3(0.0, 1.04, 0.0), Vector3(0.0, 1.38, 0.0), 0.15, 0.15, 0.15, 0.15, 6, ember_core, ember_top)
	for c in range(4):
		var ang: float = float(c) * (PI * 0.5) + PI * 0.25
		_add_prism_segment(st, Vector3(cos(ang) * 0.26, 1.04, sin(ang) * 0.26), Vector3(cos(ang) * 0.26, 1.40, sin(ang) * 0.26), 0.045, 0.045, 0.045, 0.045, 4, stone_dark, stone_light)
	_add_prism_segment(st, Vector3(0.0, 1.38, 0.0), Vector3(0.0, 1.56, 0.0), 0.56, 0.56, 0.24, 0.24, 6, stone_dark, stone_light)
	_add_prism_segment(st, Vector3(0.0, 1.56, 0.0), Vector3(0.0, 1.66, 0.0), 0.24, 0.24, 0.11, 0.11, 6, stone_dark, stone_light)
	_add_prism_segment(st, Vector3(0.0, 1.66, 0.0), Vector3(0.0, 1.82, 0.0), 0.10, 0.10, 0.015, 0.015, 6, stone_dark, stone_light)
	st.generate_normals()
	return _store_cached_mesh(key, st.commit())


static func build_mural_stele_mesh() -> ArrayMesh:
	var key := "mural_stele_v1"
	var cached: ArrayMesh = _get_cached_mesh(key)
	if cached != null:
		return cached

	var stone_dark := Color("#464b4d")
	var stone_mid := Color("#767a75")
	var jade_relief := Color("#5e7a6b")
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Stepped plinth + incense ledge
	_add_oriented_box(st, Vector3(0.0, 0.18, 0.0), Vector3(1.55, 0.22, 0.72), Basis.IDENTITY, stone_dark, stone_mid)
	_add_oriented_box(st, Vector3(0.0, 0.52, 0.0), Vector3(1.28, 0.16, 0.54), Basis.IDENTITY, stone_dark, stone_mid)
	# Main tall monolith with fractured diagonal crest
	_add_oriented_box(st, Vector3(-0.06, 1.98, 0.0), Vector3(1.06, 1.38, 0.28), Basis(Vector3.FORWARD, 0.02), stone_dark, stone_mid)
	_add_oriented_box(st, Vector3(0.32, 3.36, 0.02), Vector3(0.56, 0.28, 0.26), Basis(Vector3.FORWARD, -0.18), stone_mid, stone_dark)
	# Wind-arc relief & carved dragon-scar curve facing +Z
	var arc_pts := PackedVector3Array()
	for i in range(9):
		var a: float = lerpf(-0.95, 0.95, float(i) / 8.0)
		arc_pts.append(Vector3(sin(a) * 0.62, 2.05 + cos(a) * 0.58, 0.29))
	_add_tapered_tube(st, arc_pts, PackedFloat32Array([0.04, 0.055, 0.065, 0.07, 0.07, 0.065, 0.06, 0.05, 0.03]), PackedColorArray([jade_relief, jade_relief, jade_relief, jade_relief, jade_relief, jade_relief, jade_relief, jade_relief, jade_relief]), 4, true, true)
	st.generate_normals()
	return _store_cached_mesh(key, st.commit())


static func build_shrine_circular_arena_mesh(radius: float = 15.0) -> ArrayMesh:
	var key := "circ_arena_%.1f" % radius
	var cached: ArrayMesh = _get_cached_mesh(key)
	if cached != null:
		return cached

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var segs: int = 24
	var top_col := Color("#8a877d")
	var rim_col := Color("#5b6160")
	var cliff_col := Color("#3f4548")
	var center := Vector3(0.0, 0.0, 0.0)
	var outer_pts := PackedVector3Array()
	var skirt_pts := PackedVector3Array()
	var rng := RandomNumberGenerator.new()
	rng.seed = 4421
	for i in range(segs):
		var ang: float = (float(i) / float(segs)) * TAU
		var jag: float = 1.0 + sin(ang * 5.0) * 0.04 + cos(ang * 9.0) * 0.025
		var r_top: float = radius * jag
		outer_pts.append(Vector3(cos(ang) * r_top, 0.0, sin(ang) * r_top))
		skirt_pts.append(Vector3(cos(ang) * (r_top * 0.78), -6.5 + rng.randf_range(-0.6, 0.5), sin(ang) * (r_top * 0.78)))

	for i in range(segs):
		var ni: int = (i + 1) % segs
		_add_tri_oriented(st, center, outer_pts[ni], outer_pts[i], Vector2(0.5, 0.5), Vector2(cos(float(ni) / float(segs) * TAU) * 0.5 + 0.5, sin(float(ni) / float(segs) * TAU) * 0.5 + 0.5), Vector2(cos(float(i) / float(segs) * TAU) * 0.5 + 0.5, sin(float(i) / float(segs) * TAU) * 0.5 + 0.5), top_col, rim_col, rim_col, Vector3.UP)
		_add_quad_oriented(st, outer_pts[i], outer_pts[ni], skirt_pts[ni], skirt_pts[i], Vector2(0.0, 0.0), Vector2(1.0, 0.0), Vector2(1.0, 1.0), Vector2(0.0, 1.0), rim_col, rim_col, cliff_col, cliff_col, Vector3(outer_pts[i].x, -0.35, outer_pts[i].z).normalized())
	st.generate_normals()
	return _store_cached_mesh(key, st.commit())


static func build_wind_grass_blade_mesh() -> ArrayMesh:
	var key := "wind_grass_tuft"
	var cached: ArrayMesh = _get_cached_mesh(key)
	if cached != null:
		return cached

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var c_bot := Color(0.0, 0.0, 0.35, 1.0)
	var c_top := Color(1.0, 0.0, 0.92, 1.0)
	for i in range(3):
		var ang: float = float(i) * (TAU / 3.0)
		var r := Vector3(cos(ang), 0.0, sin(ang)) * 0.14
		var lean := Vector3(-sin(ang), 0.0, cos(ang)) * 0.12
		var h: float = 0.42 + float(i % 2) * 0.14
		_add_tri_oriented(st, -r, r, lean + Vector3(0.0, h, 0.0), Vector2(0.0, 1.0), Vector2(1.0, 1.0), Vector2(0.5, 0.0), c_bot, c_bot, c_top, Vector3(0.0, 0.2, 1.0))
		_add_tri_oriented(st, r, -r, lean + Vector3(0.0, h, 0.0), Vector2(1.0, 1.0), Vector2(0.0, 1.0), Vector2(0.5, 0.0), c_bot, c_bot, c_top, Vector3(0.0, 0.2, -1.0))
	st.generate_normals()
	return _store_cached_mesh(key, st.commit())


static func build_falling_leaf_mesh() -> ArrayMesh:
	var key := "falling_leaf_sliver"
	var cached: ArrayMesh = _get_cached_mesh(key)
	if cached != null:
		return cached

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var c := Color(0.7, 0.0, 0.85, 1.0)
	_emit_tri(st, Vector3(-0.08, 0.0, 0.0), Vector3(0.08, 0.0, -0.025), Vector3(0.06, 0.01, 0.035), Vector2(0.0, 0.0), Vector2(1.0, 0.0), Vector2(0.5, 1.0), c, c, c)
	_emit_tri(st, Vector3(0.08, 0.0, -0.025), Vector3(-0.08, 0.0, 0.0), Vector3(0.06, 0.01, 0.035), Vector2(1.0, 0.0), Vector2(0.0, 0.0), Vector2(0.5, 1.0), c, c, c)
	st.generate_normals()
	return _store_cached_mesh(key, st.commit())


static func build_brush_ground_arc_mesh(inner_r: float = 0.82, outer_r: float = 1.12, segs: int = 20) -> ArrayMesh:
	var key := "brush_arc_%.2f_%.2f_%d" % [inner_r, outer_r, segs]
	var cached: ArrayMesh = _get_cached_mesh(key)
	if cached != null:
		return cached

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var c := Color(1.0, 1.0, 1.0, 1.0)
	for i in range(segs):
		var a0: float = (float(i) / float(segs)) * TAU
		var a1: float = (float(i + 1) / float(segs)) * TAU
		var w0: float = 0.85 + 0.15 * sin(a0 * 3.0)
		var w1: float = 0.85 + 0.15 * sin(a1 * 3.0)
		var p00 := Vector3(cos(a0) * inner_r, 0.0, sin(a0) * inner_r)
		var p10 := Vector3(cos(a0) * lerpf(inner_r, outer_r, w0), 0.02, sin(a0) * lerpf(inner_r, outer_r, w0))
		var p11 := Vector3(cos(a1) * lerpf(inner_r, outer_r, w1), 0.02, sin(a1) * lerpf(inner_r, outer_r, w1))
		var p01 := Vector3(cos(a1) * inner_r, 0.0, sin(a1) * inner_r)
		_add_quad_oriented(st, p00, p10, p11, p01, Vector2(float(i) / float(segs), 0.0), Vector2(float(i) / float(segs), 1.0), Vector2(float(i + 1) / float(segs), 1.0), Vector2(float(i + 1) / float(segs), 0.0), c, c, c, c, Vector3.UP)
	st.generate_normals()
	return _store_cached_mesh(key, st.commit())


static func build_calligraphic_blade_mesh(length: float = 1.25, width: float = 0.42) -> ArrayMesh:
	var key := "cal_blade_%.2f_%.2f" % [length, width]
	var cached: ArrayMesh = _get_cached_mesh(key)
	if cached != null:
		return cached

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var segs: int = 8
	var c := Color(1.0, 1.0, 1.0, 1.0)
	for i in range(segs):
		var t0: float = float(i) / float(segs)
		var t1: float = float(i + 1) / float(segs)
		var x0: float = (t0 - 0.5) * length
		var x1: float = (t1 - 0.5) * length
		var z0: float = -sin(t0 * PI) * width
		var z1: float = -sin(t1 * PI) * width
		var w0: float = sin(t0 * PI) * width * 0.65
		var w1: float = sin(t1 * PI) * width * 0.65
		_add_quad_oriented(st, Vector3(x0, 0.0, z0 + w0), Vector3(x0, 0.02, z0), Vector3(x1, 0.02, z1), Vector3(x1, 0.0, z1 + w1), Vector2(t0, 0.0), Vector2(t0, 1.0), Vector2(t1, 1.0), Vector2(t1, 0.0), c, c, c, c, Vector3.UP)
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
	var stone_crack := Color("#31383c")
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var total_h: float = 3.9 * clamped_ratio
	_add_prism_segment(st, Vector3(0.0, -0.06, 0.0), Vector3(0.0, 0.34, 0.0), 0.76, 0.76, 0.62, 0.62, 8, stone_base, stone_mid, PI * 0.125)
	var sides: int = 8
	var base_y: float = 0.34
	var b_ring := PackedVector3Array()
	var t_ring := PackedVector3Array()
	b_ring.resize(sides)
	t_ring.resize(sides)
	var avg_top_y: float = 0.0
	for s in range(sides):
		var ang: float = (float(s) / float(sides)) * TAU
		var flute: float = 0.50 if (s % 2 == 0) else 0.44
		var ty: float = maxf(base_y + 0.45, total_h + sin(ang + 0.65) * 0.48 * (1.15 - clamped_ratio * 0.45) + rng.randf_range(-0.14, 0.14))
		b_ring[s] = Vector3(cos(ang) * flute, base_y, sin(ang) * flute)
		t_ring[s] = Vector3(cos(ang) * (flute * 0.90), ty, sin(ang) * (flute * 0.90))
		avg_top_y += ty
	var top_center := Vector3(0.0, avg_top_y / float(sides) - 0.12, 0.0)
	var shaft_mid := Vector3(0.0, (base_y + total_h) * 0.5, 0.0)
	for s in range(sides):
		var sn: int = (s + 1) % sides
		var mid: Vector3 = (b_ring[s] + b_ring[sn] + t_ring[sn] + t_ring[s]) * 0.25
		_add_quad_oriented(st, b_ring[s], b_ring[sn], t_ring[sn], t_ring[s], Vector2(float(s) / float(sides), 0.0), Vector2(float(s + 1) / float(sides), 0.0), Vector2(float(s + 1) / float(sides), 1.0), Vector2(float(s) / float(sides), 1.0), stone_base, stone_base, stone_crack, stone_crack, (mid - shaft_mid).normalized())
		_add_tri_oriented(st, top_center, t_ring[sn], t_ring[s], Vector2(0.5, 0.5), Vector2(1.0, 1.0), Vector2(0.0, 1.0), stone_crack, stone_mid, stone_mid, Vector3.UP)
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
	for i in range(segs):
		var a0: float = (float(i) / float(segs)) * TAU
		var a1: float = (float(i + 1) / float(segs)) * TAU
		var rad_dir := Vector3(cos((a0 + a1) * 0.5), 0.0, sin((a0 + a1) * 0.5))
		var ib0 := Vector3(cos(a0) * inner_r, -half_h, sin(a0) * inner_r)
		var ib1 := Vector3(cos(a1) * inner_r, -half_h, sin(a1) * inner_r)
		var it0 := Vector3(cos(a0) * inner_r, half_h, sin(a0) * inner_r)
		var it1 := Vector3(cos(a1) * inner_r, half_h, sin(a1) * inner_r)
		var ob0 := Vector3(cos(a0) * outer_r, -half_h, sin(a0) * outer_r)
		var ob1 := Vector3(cos(a1) * outer_r, -half_h, sin(a1) * outer_r)
		var ot0 := Vector3(cos(a0) * outer_r, half_h, sin(a0) * outer_r)
		var ot1 := Vector3(cos(a1) * outer_r, half_h, sin(a1) * outer_r)
		_add_quad_oriented(st, it0, ot0, ot1, it1, Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN, bronze_mid, bronze_mid, bronze_mid, bronze_mid, Vector3.UP)
		_add_quad_oriented(st, ib0, ib1, ob1, ob0, Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN, bronze_dark, bronze_dark, bronze_dark, bronze_dark, Vector3.DOWN)
		_add_quad_oriented(st, ob0, ob1, ot1, ot0, Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN, bronze_dark, bronze_dark, bronze_mid, bronze_mid, rad_dir)
		_add_quad_oriented(st, ib0, it0, it1, ib1, Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN, bronze_dark, bronze_mid, bronze_mid, bronze_dark, -rad_dir)
	var tooth_len: float = radius * 0.16
	var tooth_w: float = (TAU * outer_r / float(safe_teeth)) * 0.24
	for t_idx in range(safe_teeth):
		var ang: float = (float(t_idx) / float(safe_teeth)) * TAU
		_add_oriented_box(st, Vector3(cos(ang), 0.0, sin(ang)) * (outer_r + tooth_len * 0.46), Vector3(tooth_len * 0.52, half_h * 0.86, tooth_w), Basis(Vector3.UP, -ang), bronze_dark, seal_red if (t_idx % 3 == 0) else bronze_mid)
	for sp in range(4):
		var sp_ang: float = float(sp) * (PI * 0.5)
		_add_oriented_box(st, Vector3(cos(sp_ang), 0.0, sin(sp_ang)) * (inner_r * 0.52), Vector3(inner_r * 0.50, half_h * 0.55, radius * 0.045), Basis(Vector3.UP, -sp_ang), bronze_dark, bronze_mid)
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
	var key := "fighter_%.2f_%.2f_%s_%s_%s" % [height, shoulder_width, str(horned), str(has_shield), str(has_staff)]
	var cached: ArrayMesh = _get_cached_mesh(key)
	if cached != null:
		return cached

	var rng := RandomNumberGenerator.new()
	rng.seed = key.hash()
	# Strictly diluted ink/slate/ash palette (NO #0D0D0F!)
	var cloak_dark := Color("#3a3f45")
	var cloak_mid := Color("#4e565b")
	var cloth_pale := Color("#c6c0b2")
	var crimson_sash := Color("#b8332a")
	var metal_ash := Color("#6b7475")

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var h: float = maxf(height, 1.1)
	var sw: float = maxf(shoulder_width, 0.42)
	var leg_h: float = h * 0.44
	var waist_y: float = h * 0.46
	var chest_y: float = h * 0.74
	var neck_y: float = h * 0.80
	var head_y: float = h * 0.88

	for side_idx in range(2):
		var side: float = -1.0 if side_idx == 0 else 1.0
		var sx: float = side * sw * 0.24
		var stride_z: float = -0.10 if side > 0.0 else 0.12
		_add_tapered_tube(st, PackedVector3Array([Vector3(sx * 1.12, 0.0, stride_z), Vector3(sx * 1.05, leg_h * 0.52, stride_z * 0.5), Vector3(sx * 0.72, waist_y, 0.0)]), PackedFloat32Array([sw * 0.14, sw * 0.18, sw * 0.20]), PackedColorArray([cloak_dark, cloak_mid, cloak_dark]), 6, true, false)

	_add_prism_segment(st, Vector3(0.0, h * 0.22, 0.03), Vector3(0.0, waist_y + 0.04, 0.0), sw * 0.58, sw * 0.46, sw * 0.34, sw * 0.28, 7, cloak_dark, cloak_mid, PI * 0.125)
	_add_prism_segment(st, Vector3(0.0, waist_y - 0.02, 0.0), Vector3(0.0, waist_y + h * 0.075, 0.0), sw * 0.37, sw * 0.30, sw * 0.39, sw * 0.31, 7, crimson_sash.darkened(0.18), crimson_sash, PI * 0.125)
	_add_prism_segment(st, Vector3(0.0, waist_y + h * 0.06, 0.0), Vector3(0.0, chest_y + h * 0.05, 0.0), sw * 0.35, sw * 0.28, sw * 0.54, sw * 0.36, 7, cloak_mid, cloth_pale.lerp(cloak_mid, 0.45), PI * 0.125)
	_add_tapered_tube(st, PackedVector3Array([Vector3(0.0, chest_y + 0.04, sw * 0.16), Vector3(0.0, waist_y + 0.04, sw * 0.34), Vector3(0.0, h * 0.14, sw * 0.52)]), PackedFloat32Array([sw * 0.38, sw * 0.44, sw * 0.28]), PackedColorArray([cloak_mid, cloak_dark, cloak_dark]), 5, false, true)
	_add_prism_segment(st, Vector3(0.0, chest_y + h * 0.03, 0.0), Vector3(0.0, neck_y + h * 0.02, -0.01), sw * 0.28, sw * 0.24, sw * 0.20, sw * 0.18, 6, cloak_dark, crimson_sash.darkened(0.18))
	for side_idx in range(2):
		var side: float = -1.0 if side_idx == 0 else 1.0
		_add_sculpted_blob(st, Vector3(side * sw * 0.52, chest_y + 0.02, 0.0), Vector3(sw * 0.26, h * 0.075, sw * 0.24), 3, 6, 0.12, rng, metal_ash, cloak_dark, true)
	_add_sculpted_blob(st, Vector3(0.0, head_y, -0.02), Vector3(sw * 0.22, h * 0.09, sw * 0.24), 3, 6, 0.08, rng, cloth_pale, cloak_mid, false)

	if horned:
		_add_prism_segment(st, Vector3(0.0, head_y + h * 0.04, -0.02), Vector3(0.0, head_y + h * 0.14, 0.0), sw * 0.26, sw * 0.26, sw * 0.16, sw * 0.18, 6, cloak_dark, crimson_sash)
		for side_idx in range(2):
			var sf: float = -1.0 if side_idx == 0 else 1.0
			_add_tapered_tube(st, PackedVector3Array([Vector3(sf * sw * 0.16, head_y + h * 0.07, -0.04), Vector3(sf * sw * 0.44, head_y + h * 0.16, -0.10), Vector3(sf * sw * 0.58, head_y + h * 0.30, 0.04)]), PackedFloat32Array([sw * 0.07, sw * 0.045, 0.014]), PackedColorArray([cloak_dark, metal_ash, crimson_sash]), 5, false, true)
	else:
		_add_prism_segment(st, Vector3(0.0, head_y + h * 0.03, -0.01), Vector3(0.0, head_y + h * 0.15, -0.01), sw * 0.68, sw * 0.68, sw * 0.10, sw * 0.10, 8, cloak_dark, cloth_pale.lerp(cloak_mid, 0.35))

	var r_hand := Vector3(sw * 0.56, waist_y + h * 0.12, -sw * 0.44)
	_add_tapered_tube(st, PackedVector3Array([Vector3(sw * 0.50, chest_y, 0.0), Vector3(sw * 0.62, chest_y - h * 0.12, -sw * 0.18), r_hand]), PackedFloat32Array([sw * 0.13, sw * 0.11, sw * 0.09]), PackedColorArray([cloak_mid, cloak_dark, cloth_pale]), 5, false, true)

	if has_staff:
		var tip_pos: Vector3 = r_hand + Vector3(-0.04, h * 0.52, -0.46)
		_add_tapered_tube(st, PackedVector3Array([r_hand + Vector3(0.02, -h * 0.42, 0.32), r_hand, tip_pos]), PackedFloat32Array([0.032, 0.040, 0.030]), PackedColorArray([cloak_dark, metal_ash, crimson_sash]), 5, true, true)
		_add_tapered_tube(st, PackedVector3Array([tip_pos, tip_pos + Vector3(-0.02, h * 0.18, -0.20), tip_pos + Vector3(-0.03, h * 0.34, -0.28)]), PackedFloat32Array([0.058, 0.078, 0.012]), PackedColorArray([crimson_sash, cloth_pale, metal_ash]), 4, false, true)
	else:
		_add_tapered_tube(st, PackedVector3Array([r_hand + Vector3(0.0, 0.02, 0.14), r_hand + Vector3(-0.04, -0.02, -0.42), r_hand + Vector3(-0.10, 0.05, -0.96)]), PackedFloat32Array([0.036, 0.042, 0.008]), PackedColorArray([crimson_sash, metal_ash, cloth_pale]), 4, true, true)

	var l_hand := Vector3(-sw * 0.56, waist_y + h * 0.14, -sw * 0.42)
	_add_tapered_tube(st, PackedVector3Array([Vector3(-sw * 0.50, chest_y, 0.0), Vector3(-sw * 0.62, chest_y - h * 0.11, -sw * 0.16), l_hand]), PackedFloat32Array([sw * 0.13, sw * 0.11, sw * 0.09]), PackedColorArray([cloak_mid, cloak_dark, cloth_pale]), 5, false, true)

	if has_shield:
		var sh_rot := Basis(Vector3.RIGHT, PI * 0.5) * Basis(Vector3.UP, 0.18)
		_add_oriented_box(st, l_hand + Vector3(-0.08, 0.04, -0.14), Vector3(sw * 0.44, 0.06, h * 0.24), sh_rot, cloak_dark, metal_ash)
		_add_sculpted_blob(st, l_hand + Vector3(-0.08, 0.04, -0.22), Vector3(sw * 0.18, sw * 0.18, 0.08), 3, 6, 0.06, rng, crimson_sash, crimson_sash.darkened(0.22), false)

	st.generate_normals()
	return _store_cached_mesh(key, st.commit())
