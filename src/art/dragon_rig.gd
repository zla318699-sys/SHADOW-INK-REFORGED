class_name DragonRig
extends Node3D

const SPINE_BONE_COUNT := 12
const TOTAL_BONE_COUNT := 14
const SEG_LEN := 0.92
const TRAIL_MAX_POINTS := 28
const DROP_POOL_SIZE := 24

var _built: bool = false
var _skeleton: Skeleton3D = null
var _mesh_instance: MeshInstance3D = null
var _eye_attachment: BoneAttachment3D = null
var _ink_material: ShaderMaterial = null
var _trail_material: ShaderMaterial = null
var _trail_mesh: ImmediateMesh = null
var _trail_instance: MeshInstance3D = null

var _head_bone_idx: int = -1
var _jaw_bone_idx: int = -1
var _bone_rest_origins: Array[Vector3] = []
var _bone_rest_rots: Array[Quaternion] = []

var _phase: float = 0.0
var _orbit_angle: float = 0.0
var _dissolve_val: float = 0.0
var _hit_flash_val: float = 0.0
var _trail_timer: float = 0.0
var _drop_timer: float = 0.0
var _last_mode: String = "circle_sky"

var _trail_points: PackedVector3Array = PackedVector3Array()
var _drop_nodes: Array[MeshInstance3D] = []
var _drop_vel: Array[Vector3] = []
var _drop_life: PackedFloat32Array = PackedFloat32Array()
var _drop_max_life: PackedFloat32Array = PackedFloat32Array()
var _drop_active: Array[bool] = []
var _drop_cursor: int = 0
var _rng := RandomNumberGenerator.new()


func _init() -> void:
	name = "DragonRig"
	_rng.seed = 48151623
	_ensure_built()


func _ready() -> void:
	_ensure_built()


func _ensure_built() -> void:
	if _built:
		return
	_built = true

	_ink_material = InkMeshBuilder.make_dense_ink_material()
	_ink_material.set_shader_parameter("flow_speed", 1.85)
	_ink_material.set_shader_parameter("edge_wobble", 0.022)

	_trail_material = InkMeshBuilder.make_construct_material()
	_trail_material.set_shader_parameter("wetness", 0.35)
	_trail_material.set_shader_parameter("fade_ratio", 0.88)
	_trail_material.set_shader_parameter("seal_glow", 0.12)

	_build_skeleton()
	_build_skinned_dragon_mesh()
	_build_head_eyes()
	_build_trail_and_splatter_pool()


func _build_skeleton() -> void:
	_skeleton = Skeleton3D.new()
	_skeleton.name = "DragonSkeleton"
	add_child(_skeleton)

	_bone_rest_origins.clear()
	_bone_rest_rots.clear()

	# 12 spine bones: Spine0 (neck/chest root) -> Spine11 (tail brush tip) along +Z.
	for i in range(SPINE_BONE_COUNT):
		var bname := "Spine%d" % i
		_skeleton.add_bone(bname)
		var idx: int = _skeleton.get_bone_count() - 1
		var parent_idx: int = -1 if i == 0 else i - 1
		_skeleton.set_bone_parent(idx, parent_idx)
		var rest_origin := Vector3.ZERO if i == 0 else Vector3(0.0, 0.0, SEG_LEN)
		_skeleton.set_bone_rest(idx, Transform3D(Basis.IDENTITY, rest_origin))
		_bone_rest_origins.append(rest_origin)
		_bone_rest_rots.append(Quaternion.IDENTITY)

	# Bone 12: Head extending forward (-Z) from Spine0.
	_skeleton.add_bone("Head")
	_head_bone_idx = _skeleton.get_bone_count() - 1
	_skeleton.set_bone_parent(_head_bone_idx, 0)
	var head_origin := Vector3(0.0, 0.10, -0.92)
	_skeleton.set_bone_rest(_head_bone_idx, Transform3D(Basis.IDENTITY, head_origin))
	_bone_rest_origins.append(head_origin)
	_bone_rest_rots.append(Quaternion.IDENTITY)

	# Bone 13: Articulated lower Jaw child of Head.
	_skeleton.add_bone("Jaw")
	_jaw_bone_idx = _skeleton.get_bone_count() - 1
	_skeleton.set_bone_parent(_jaw_bone_idx, _head_bone_idx)
	var jaw_origin := Vector3(0.0, -0.22, -0.34)
	_skeleton.set_bone_rest(_jaw_bone_idx, Transform3D(Basis.IDENTITY, jaw_origin))
	_bone_rest_origins.append(jaw_origin)
	_bone_rest_rots.append(Quaternion.IDENTITY)

	_skeleton.reset_bone_poses()


func _add_skinned_tri(
	st: SurfaceTool,
	v0: Vector3,
	v1: Vector3,
	v2: Vector3,
	uv0: Vector2,
	uv1: Vector2,
	uv2: Vector2,
	b0: PackedInt32Array,
	w0: PackedFloat32Array,
	b1: PackedInt32Array,
	w1: PackedFloat32Array,
	b2: PackedInt32Array,
	w2: PackedFloat32Array,
	outward_hint: Vector3
) -> void:
	var n: Vector3 = (v2 - v0).cross(v1 - v0)
	if n.length_squared() < 1e-10:
		return
	if n.dot(outward_hint) < 0.0:
		st.set_uv(uv0)
		st.set_bones(b0)
		st.set_weights(w0)
		st.add_vertex(v0)
		st.set_uv(uv2)
		st.set_bones(b2)
		st.set_weights(w2)
		st.add_vertex(v2)
		st.set_uv(uv1)
		st.set_bones(b1)
		st.set_weights(w1)
		st.add_vertex(v1)
	else:
		st.set_uv(uv0)
		st.set_bones(b0)
		st.set_weights(w0)
		st.add_vertex(v0)
		st.set_uv(uv1)
		st.set_bones(b1)
		st.set_weights(w1)
		st.add_vertex(v1)
		st.set_uv(uv2)
		st.set_bones(b2)
		st.set_weights(w2)
		st.add_vertex(v2)


func _spine_weights_for_z(z_pos: float) -> Dictionary:
	var clamped_z: float = clampf(z_pos, 0.0, float(SPINE_BONE_COUNT - 1) * SEG_LEN)
	var f_idx: float = clamped_z / SEG_LEN
	var i0: int = clampi(int(floor(f_idx)), 0, SPINE_BONE_COUNT - 1)
	var i1: int = clampi(i0 + 1, 0, SPINE_BONE_COUNT - 1)
	var blend: float = clampf(f_idx - float(i0), 0.0, 1.0)
	var w0: float = 1.0 - blend
	var w1: float = blend
	if i0 == i1:
		w0 = 1.0
		w1 = 0.0
	return {
		"bones": PackedInt32Array([i0, i1, 0, 0]),
		"weights": PackedFloat32Array([w0, w1, 0.0, 0.0]),
	}


func _add_skinned_tube(
	st: SurfaceTool,
	points: PackedVector3Array,
	radii: PackedFloat32Array,
	sides: int,
	bones: PackedInt32Array,
	weights: PackedFloat32Array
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
		var fwd: Vector3 = tangent.cross(ref_vec).normalized()
		var right: Vector3 = fwd.cross(tangent).normalized()
		prev_right = right
		var ring := PackedVector3Array()
		ring.resize(sides)
		var r: float = maxf(radii[i], 0.006)
		for s in range(sides):
			var a: float = (float(s) / float(sides)) * TAU
			ring[s] = points[i] + (right * cos(a) + fwd * sin(a)) * r
		rings.append(ring)

	for i in range(count - 1):
		var r0: PackedVector3Array = rings[i]
		var r1: PackedVector3Array = rings[i + 1]
		var seg_c: Vector3 = (points[i] + points[i + 1]) * 0.5
		for s in range(sides):
			var sn: int = (s + 1) % sides
			var p00: Vector3 = r0[s]
			var p10: Vector3 = r0[sn]
			var p11: Vector3 = r1[sn]
			var p01: Vector3 = r1[s]
			var mid: Vector3 = (p00 + p10 + p11 + p01) * 0.25
			var out_n: Vector3 = (mid - seg_c).normalized()
			_add_skinned_tri(st, p00, p10, p11, Vector2(0.0, 0.0), Vector2(1.0, 0.0), Vector2(1.0, 1.0), bones, weights, bones, weights, bones, weights, out_n)
			_add_skinned_tri(st, p00, p11, p01, Vector2(0.0, 0.0), Vector2(1.0, 1.0), Vector2(0.0, 1.0), bones, weights, bones, weights, bones, weights, out_n)


func _build_skinned_dragon_mesh() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	# 1. Serpentine tapered torso + brush-tip tail across Spine0..Spine11.
	var body_rings: int = 24
	var body_sides: int = 10
	var body_len: float = float(SPINE_BONE_COUNT - 1) * SEG_LEN + 0.85
	var rings: Array[PackedVector3Array] = []
	var ring_bones: Array[PackedInt32Array] = []
	var ring_weights: Array[PackedFloat32Array] = []
	var ring_centers: Array[Vector3] = []

	for r in range(body_rings + 1):
		var t: float = float(r) / float(body_rings)
		var z_pos: float = lerpf(-0.45, body_len, t)
		var rad_x: float
		var rad_y: float
		if t < 0.14:
			var k: float = t / 0.14
			rad_x = lerpf(0.36, 0.56, k)
			rad_y = lerpf(0.34, 0.60, k)
		elif t < 0.86:
			var k2: float = (t - 0.14) / 0.72
			rad_x = lerpf(0.56, 0.14, pow(k2, 0.85))
			rad_y = lerpf(0.60, 0.16, pow(k2, 0.85))
		else:
			# Calligraphic brush-tip tail swell then sharp point.
			var k3: float = (t - 0.86) / 0.14
			var brush_bulge: float = sin(k3 * PI) * 0.16
			rad_x = maxf(lerpf(0.14, 0.015, k3) + brush_bulge, 0.012)
			rad_y = maxf(lerpf(0.16, 0.015, k3) + brush_bulge * 1.15, 0.012)

		var center := Vector3(0.0, sin(t * PI) * 0.08, z_pos)
		ring_centers.append(center)
		var bw: Dictionary = _spine_weights_for_z(z_pos)
		ring_bones.append(bw["bones"] as PackedInt32Array)
		ring_weights.append(bw["weights"] as PackedFloat32Array)

		var ring := PackedVector3Array()
		ring.resize(body_sides)
		for s in range(body_sides):
			var ang: float = (float(s) / float(body_sides)) * TAU
			var ridge_lift: float = 0.10 * rad_y if absf(sin(ang) - 1.0) < 0.18 else 0.0
			ring[s] = center + Vector3(cos(ang) * rad_x, sin(ang) * rad_y + ridge_lift, 0.0)
		rings.append(ring)

	for r in range(body_rings):
		var r0: PackedVector3Array = rings[r]
		var r1: PackedVector3Array = rings[r + 1]
		var b0: PackedInt32Array = ring_bones[r]
		var w0: PackedFloat32Array = ring_weights[r]
		var b1: PackedInt32Array = ring_bones[r + 1]
		var w1: PackedFloat32Array = ring_weights[r + 1]
		var seg_c: Vector3 = (ring_centers[r] + ring_centers[r + 1]) * 0.5
		var v0: float = float(r) / float(body_rings)
		var v1: float = float(r + 1) / float(body_rings)
		for s in range(body_sides):
			var sn: int = (s + 1) % body_sides
			var u0: float = float(s) / float(body_sides)
			var u1: float = float(s + 1) / float(body_sides)
			var p00: Vector3 = r0[s]
			var p10: Vector3 = r0[sn]
			var p11: Vector3 = r1[sn]
			var p01: Vector3 = r1[s]
			var mid: Vector3 = (p00 + p10 + p11 + p01) * 0.25
			var out_n: Vector3 = (mid - seg_c).normalized()
			_add_skinned_tri(st, p00, p10, p11, Vector2(u0, v0), Vector2(u1, v0), Vector2(u1, v1), b0, w0, b0, w0, b1, w1, out_n)
			_add_skinned_tri(st, p00, p11, p01, Vector2(u0, v0), Vector2(u1, v1), Vector2(u0, v1), b0, w0, b1, w1, b1, w1, out_n)

	# Cap tail brush tip.
	var tip_c: Vector3 = ring_centers[body_rings] + Vector3(0.0, 0.0, 0.16)
	var tail_ring: PackedVector3Array = rings[body_rings]
	var tail_b: PackedInt32Array = ring_bones[body_rings]
	var tail_w: PackedFloat32Array = ring_weights[body_rings]
	for s in range(body_sides):
		var sn: int = (s + 1) % body_sides
		_add_skinned_tri(st, tip_c, tail_ring[sn], tail_ring[s], Vector2(0.5, 1.0), Vector2(1.0, 1.0), Vector2(0.0, 1.0), tail_b, tail_w, tail_b, tail_w, tail_b, tail_w, Vector3.BACK)

	# 2. Swept calligraphic dorsal ink ridges along Spine0..Spine9.
	for sp_i in range(10):
		var z_base: float = float(sp_i) * SEG_LEN + 0.15
		var fin_scale: float = lerpf(0.88, 0.30, float(sp_i) / 9.0)
		var bw_fin: Dictionary = _spine_weights_for_z(z_base)
		var fb: PackedInt32Array = bw_fin["bones"] as PackedInt32Array
		var fw: PackedFloat32Array = bw_fin["weights"] as PackedFloat32Array
		var f_front := Vector3(0.0, 0.42 * fin_scale + 0.14, z_base - 0.18)
		var f_back := Vector3(0.0, 0.30 * fin_scale + 0.10, z_base + 0.56)
		var f_peak := Vector3(0.0, 0.96 * fin_scale + 0.25, z_base + 0.48)
		var f_left := Vector3(-0.10 * fin_scale, 0.40 * fin_scale + 0.12, z_base + 0.16)
		var f_right := Vector3(0.10 * fin_scale, 0.40 * fin_scale + 0.12, z_base + 0.16)
		_add_skinned_tri(st, f_front, f_left, f_peak, Vector2(0.0, 0.0), Vector2(0.5, 0.5), Vector2(1.0, 1.0), fb, fw, fb, fw, fb, fw, Vector3(-1.0, 0.4, 0.0))
		_add_skinned_tri(st, f_left, f_back, f_peak, Vector2(0.5, 0.5), Vector2(0.0, 1.0), Vector2(1.0, 1.0), fb, fw, fb, fw, fb, fw, Vector3(-1.0, 0.4, 0.2))
		_add_skinned_tri(st, f_front, f_peak, f_right, Vector2(0.0, 0.0), Vector2(1.0, 1.0), Vector2(0.5, 0.5), fb, fw, fb, fw, fb, fw, Vector3(1.0, 0.4, 0.0))
		_add_skinned_tri(st, f_right, f_peak, f_back, Vector2(0.5, 0.5), Vector2(1.0, 1.0), Vector2(0.0, 1.0), fb, fw, fb, fw, fb, fw, Vector3(1.0, 0.4, 0.2))

	# 3. Sculpted Horned Dragon Head & Upper Snout (weighted to Head bone).
	var head_b := PackedInt32Array([_head_bone_idx, 0, 0, 0])
	var head_w := PackedFloat32Array([1.0, 0.0, 0.0, 0.0])
	var head_base: Vector3 = _bone_rest_origins[_head_bone_idx]

	var snout_pts := PackedVector3Array([
		head_base + Vector3(0.0, 0.04, 0.44),
		head_base + Vector3(0.0, 0.12, -0.05),
		head_base + Vector3(0.0, 0.06, -0.68),
		head_base + Vector3(0.0, 0.02, -1.24),
	])
	var snout_rads := PackedFloat32Array([0.46, 0.52, 0.34, 0.18])
	_add_skinned_tube(st, snout_pts, snout_rads, 8, head_b, head_w)

	# Swept calligraphic dragon antlers / twin horns & ink mane fins.
	for side_idx in range(2):
		var sf: float = -1.0 if side_idx == 0 else 1.0
		var horn_pts := PackedVector3Array([
			head_base + Vector3(sf * 0.26, 0.32, 0.02),
			head_base + Vector3(sf * 0.58, 0.68, 0.55),
			head_base + Vector3(sf * 0.78, 0.94, 1.28),
			head_base + Vector3(sf * 0.88, 1.22, 1.82),
		])
		_add_skinned_tube(st, horn_pts, PackedFloat32Array([0.11, 0.08, 0.05, 0.016]), 6, head_b, head_w)

		# Flowing calligraphic whiskers/barbels trailing back from the snout.
		var whisk_pts := PackedVector3Array([
			head_base + Vector3(sf * 0.24, -0.02, -0.96),
			head_base + Vector3(sf * 0.72, -0.18, -0.45),
			head_base + Vector3(sf * 1.05, 0.08, 0.35),
			head_base + Vector3(sf * 0.86, 0.22, 1.15),
		])
		_add_skinned_tube(st, whisk_pts, PackedFloat32Array([0.042, 0.032, 0.022, 0.008]), 5, head_b, head_w)

		# Lateral ink collar fins framing the dragon's neck.
		var mane_pts := PackedVector3Array([
			head_base + Vector3(sf * 0.34, 0.02, 0.26),
			head_base + Vector3(sf * 0.82, 0.14, 0.84),
			head_base + Vector3(sf * 0.64, -0.06, 1.56),
		])
		_add_skinned_tube(st, mane_pts, PackedFloat32Array([0.12, 0.075, 0.018]), 5, head_b, head_w)

	# 4. Articulated Lower Jaw (weighted to Jaw bone).
	var jaw_b := PackedInt32Array([_jaw_bone_idx, _head_bone_idx, 0, 0])
	var jaw_w := PackedFloat32Array([0.92, 0.08, 0.0, 0.0])
	var jaw_origin_world: Vector3 = head_base + _bone_rest_origins[_jaw_bone_idx]
	var jaw_pts := PackedVector3Array([
		jaw_origin_world + Vector3(0.0, 0.02, 0.24),
		jaw_origin_world + Vector3(0.0, -0.04, -0.32),
		jaw_origin_world + Vector3(0.0, -0.02, -0.82),
	])
	_add_skinned_tube(st, jaw_pts, PackedFloat32Array([0.28, 0.20, 0.09]), 6, jaw_b, jaw_w)

	st.index()
	st.generate_normals()
	var array_mesh: ArrayMesh = st.commit()

	# Build explicit Skin inverse-bind poses from exact bone rest global transforms.
	var skin := Skin.new()
	var rest_globals: Array[Transform3D] = []
	rest_globals.resize(TOTAL_BONE_COUNT)
	for i in range(TOTAL_BONE_COUNT):
		var parent_idx: int = _skeleton.get_bone_parent(i)
		var local_rest: Transform3D = _skeleton.get_bone_rest(i)
		var global_rest: Transform3D = local_rest if parent_idx < 0 else rest_globals[parent_idx] * local_rest
		rest_globals[i] = global_rest
		skin.add_bind(i, global_rest.affine_inverse())

	_mesh_instance = MeshInstance3D.new()
	_mesh_instance.name = "DragonBodyMesh"
	_mesh_instance.mesh = array_mesh
	_mesh_instance.skin = skin
	_mesh_instance.material_override = _ink_material
	_mesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	_skeleton.add_child(_mesh_instance)
	_mesh_instance.skeleton = NodePath("..")


func _build_head_eyes() -> void:
	_eye_attachment = BoneAttachment3D.new()
	_eye_attachment.name = "HeadEyeAttachment"
	_eye_attachment.bone_name = "Head"
	_skeleton.add_child(_eye_attachment)

	var eye_mat: StandardMaterial3D = InkMeshBuilder.make_seal_material(Color("#d9442b"))
	var eye_mesh := SphereMesh.new()
	eye_mesh.radius = 0.085
	eye_mesh.height = 0.12
	eye_mesh.radial_segments = 8
	eye_mesh.rings = 4

	for side_idx in range(2):
		var side: float = -1.0 if side_idx == 0 else 1.0
		var eye := MeshInstance3D.new()
		eye.name = "EyeL" if side < 0.0 else "EyeR"
		eye.mesh = eye_mesh
		eye.material_override = eye_mat
		eye.position = Vector3(side * 0.30, 0.15, -0.44)
		eye.scale = Vector3(0.75, 0.55, 1.45)
		_eye_attachment.add_child(eye)


func _build_trail_and_splatter_pool() -> void:
	_trail_mesh = ImmediateMesh.new()
	_trail_instance = MeshInstance3D.new()
	_trail_instance.name = "DragonInkRibbon"
	_trail_instance.mesh = _trail_mesh
	_trail_instance.material_override = _trail_material
	_trail_instance.top_level = true
	_trail_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_trail_instance)

	# Pre-allocate bounded 24-drop ink splatter pool (ZERO runtime allocations).
	var drop_mesh := SphereMesh.new()
	drop_mesh.radius = 0.14
	drop_mesh.height = 0.34
	drop_mesh.radial_segments = 6
	drop_mesh.rings = 4

	_drop_nodes.clear()
	_drop_vel.clear()
	_drop_life.resize(DROP_POOL_SIZE)
	_drop_max_life.resize(DROP_POOL_SIZE)
	_drop_active.clear()

	for i in range(DROP_POOL_SIZE):
		var drop := MeshInstance3D.new()
		drop.name = "DragonInkDrop_%d" % i
		drop.mesh = drop_mesh
		drop.material_override = _ink_material
		drop.top_level = true
		drop.visible = false
		drop.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(drop)
		_drop_nodes.append(drop)
		_drop_vel.append(Vector3.ZERO)
		_drop_life[i] = 0.0
		_drop_max_life[i] = 1.0
		_drop_active.append(false)


func _spawn_pooled_drop(origin: Vector3, base_vel: Vector3) -> void:
	var idx: int = _drop_cursor
	_drop_cursor = (_drop_cursor + 1) % DROP_POOL_SIZE
	var drop: MeshInstance3D = _drop_nodes[idx]
	_drop_active[idx] = true
	_drop_life[idx] = 0.0
	_drop_max_life[idx] = _rng.randf_range(0.55, 1.15)
	_drop_vel[idx] = base_vel + Vector3(
		_rng.randf_range(-2.4, 2.4),
		_rng.randf_range(-0.6, 1.8),
		_rng.randf_range(-2.4, 2.4)
	)
	if drop.is_inside_tree():
		drop.global_position = origin
	else:
		drop.position = origin
	drop.scale = Vector3.ONE * _rng.randf_range(0.75, 1.35)
	drop.visible = true


func _update_drops(dt: float) -> void:
	for i in range(DROP_POOL_SIZE):
		if not _drop_active[i]:
			continue
		_drop_life[i] += dt
		var t: float = _drop_life[i] / maxf(_drop_max_life[i], 0.05)
		var drop: MeshInstance3D = _drop_nodes[i]
		if t >= 1.0:
			_drop_active[i] = false
			drop.visible = false
			continue
		_drop_vel[i] += Vector3(0.0, -9.8 * dt, 0.0)
		var step: Vector3 = _drop_vel[i] * dt
		if drop.is_inside_tree():
			drop.global_position += step
		else:
			drop.position += step
		var s: float = maxf(1.0 - t, 0.05)
		drop.scale = Vector3(s, s * 1.35, s)


func _update_trail(dt: float, head_pos: Vector3, emit_trail: bool) -> void:
	_trail_timer += dt
	if emit_trail and _trail_timer >= 0.045:
		_trail_timer = 0.0
		_trail_points.append(head_pos)
		if _trail_points.size() > TRAIL_MAX_POINTS:
			_trail_points.remove_at(0)

	_trail_mesh.clear_surfaces()
	var n_pts: int = _trail_points.size()
	if n_pts < 2 or _dissolve_val > 0.92:
		return

	if _trail_instance.is_inside_tree():
		_trail_instance.global_transform = Transform3D.IDENTITY

	_trail_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP, _trail_material)
	for i in range(n_pts):
		var frac: float = float(i) / float(n_pts - 1)
		var p: Vector3 = _trail_points[i]
		var tangent: Vector3
		if i == 0:
			tangent = (_trail_points[1] - p).normalized()
		else:
			tangent = (p - _trail_points[i - 1]).normalized()
		if tangent.length_squared() < 1e-6:
			tangent = Vector3.FORWARD
		var side: Vector3 = tangent.cross(Vector3.UP).normalized()
		if side.length_squared() < 1e-6:
			side = Vector3.RIGHT
		var half_w: float = sin(frac * PI) * 0.42 * (1.0 - _dissolve_val)
		_trail_mesh.surface_set_normal(Vector3.UP)
		_trail_mesh.surface_set_uv(Vector2(0.0, frac))
		_trail_mesh.surface_add_vertex(p - side * half_w)
		_trail_mesh.surface_set_normal(Vector3.UP)
		_trail_mesh.surface_set_uv(Vector2(1.0, frac))
		_trail_mesh.surface_add_vertex(p + side * half_w)
	_trail_mesh.surface_end()


func set_behavior_pose(mode: String, dt: float, target_pos: Vector3) -> void:
	_ensure_built()
	var step_dt: float = clampf(dt, 0.0, 0.1)
	_last_mode = mode

	var speed_mult: float = 1.0
	var yaw_amp: float = 0.20
	var pitch_amp: float = 0.10
	var jaw_angle: float = 0.14
	var desired_pos: Vector3 = global_position if is_inside_tree() else position
	var look_target: Vector3 = target_pos
	var drop_interval: float = 0.35

	match mode:
		"circle_sky":
			_orbit_angle += step_dt * 0.58
			var orbit_r: float = 12.5
			var alt: float = 7.4 + sin(_orbit_angle * 2.0) * 1.6
			desired_pos = target_pos + Vector3(cos(_orbit_angle) * orbit_r, alt, sin(_orbit_angle) * orbit_r)
			look_target = target_pos + Vector3(
				cos(_orbit_angle + 0.35) * orbit_r,
				alt + cos(_orbit_angle * 2.0) * 0.8,
				sin(_orbit_angle + 0.35) * orbit_r
			)
			speed_mult = 1.25
			yaw_amp = 0.22
			pitch_amp = 0.11
			jaw_angle = 0.16 + sin(_phase * 1.4) * 0.06
			_dissolve_val = maxf(_dissolve_val - step_dt * 0.8, 0.0)
			drop_interval = 0.30
		"swoop_attack":
			var cur: Vector3 = global_position if is_inside_tree() else position
			var dive_goal: Vector3 = target_pos + Vector3(0.0, 1.55, 0.0)
			desired_pos = cur.lerp(dive_goal, clampf(step_dt * 3.2, 0.0, 1.0))
			look_target = dive_goal
			speed_mult = 2.45
			yaw_amp = 0.16
			pitch_amp = 0.14
			jaw_angle = 0.62
			_dissolve_val = maxf(_dissolve_val - step_dt * 1.0, 0.0)
			drop_interval = 0.09
		"erase_sweep":
			_orbit_angle += step_dt * 1.35
			var sweep_r: float = 8.4
			var sweep_alt: float = 2.45 + sin(_orbit_angle * 3.0) * 0.65
			desired_pos = target_pos + Vector3(cos(_orbit_angle) * sweep_r, sweep_alt, sin(_orbit_angle) * sweep_r)
			look_target = target_pos + Vector3(
				cos(_orbit_angle + 0.45) * sweep_r,
				1.8,
				sin(_orbit_angle + 0.45) * sweep_r
			)
			speed_mult = 2.10
			yaw_amp = 0.27
			pitch_amp = 0.12
			jaw_angle = 0.56
			drop_interval = 0.07
		"staggered":
			var cur_s: Vector3 = global_position if is_inside_tree() else position
			var low_goal := Vector3(cur_s.x, maxf(target_pos.y + 1.8, 1.8), cur_s.z)
			desired_pos = cur_s.lerp(low_goal, clampf(step_dt * 4.0, 0.0, 1.0))
			look_target = target_pos + Vector3(0.0, 0.6, 0.0)
			speed_mult = 0.75
			yaw_amp = 0.30
			pitch_amp = 0.20
			jaw_angle = 0.44
			_hit_flash_val = maxf(_hit_flash_val, 0.35 + 0.25 * sin(_phase * 14.0))
			drop_interval = 0.14
		"dissolving":
			var cur_d: Vector3 = global_position if is_inside_tree() else position
			desired_pos = cur_d + Vector3(0.0, step_dt * 1.25, 0.0)
			look_target = target_pos + Vector3(0.0, 2.5, 0.0)
			speed_mult = 0.45
			yaw_amp = 0.14
			pitch_amp = 0.09
			jaw_angle = 0.48
			_dissolve_val = clampf(_dissolve_val + step_dt * 0.36, 0.0, 1.0)
			drop_interval = 0.10
		_:
			speed_mult = 1.0

	_phase += step_dt * 3.6 * speed_mult
	_hit_flash_val = maxf(_hit_flash_val - step_dt * 2.6, 0.0)

	# Smooth root movement and heading alignment (-Z forward toward look_target).
	var cur_pos: Vector3 = global_position if is_inside_tree() else position
	var new_pos: Vector3 = cur_pos.lerp(desired_pos, clampf(step_dt * 5.2, 0.0, 1.0))
	var to_look: Vector3 = look_target - new_pos
	var slerp_t: float = clampf(step_dt * 4.5, 0.0, 1.0)
	if is_inside_tree():
		global_position = new_pos
		if to_look.length_squared() > 0.01:
			var dir_norm: Vector3 = to_look.normalized()
			var up_vec: Vector3 = Vector3.UP if absf(dir_norm.dot(Vector3.UP)) < 0.98 else Vector3.FORWARD
			var target_xf: Transform3D = global_transform.looking_at(look_target, up_vec)
			global_transform = Transform3D(
				global_transform.basis.orthonormalized().slerp(target_xf.basis.orthonormalized(), slerp_t),
				new_pos
			)
	else:
		position = new_pos
		if to_look.length_squared() > 0.01:
			var dir_norm_l: Vector3 = to_look.normalized()
			var up_vec_l: Vector3 = Vector3.UP if absf(dir_norm_l.dot(Vector3.UP)) < 0.98 else Vector3.FORWARD
			var fallback_xf: Transform3D = transform.looking_at(look_target, up_vec_l)
			transform = Transform3D(
				transform.basis.orthonormalized().slerp(fallback_xf.basis.orthonormalized(), slerp_t),
				new_pos
			)

	# Animate all 14 Skeleton3D bones (travelling serpentine wave + head sway + jaw roar).
	for i in range(SPINE_BONE_COUNT):
		var wave_phase: float = _phase - float(i) * 0.52
		var tail_gain: float = 0.55 + (float(i) / float(SPINE_BONE_COUNT)) * 0.85
		var yaw_i: float = sin(wave_phase) * yaw_amp * tail_gain
		var pitch_i: float = cos(wave_phase * 0.85) * pitch_amp * tail_gain
		var roll_i: float = sin(wave_phase + 0.6) * 0.08 * tail_gain
		if mode == "staggered":
			yaw_i += sin(_phase * 4.2 + float(i) * 1.1) * 0.14
		var q: Quaternion = Quaternion.from_euler(Vector3(pitch_i, yaw_i, roll_i))
		_skeleton.set_bone_pose_position(i, _bone_rest_origins[i])
		_skeleton.set_bone_pose_rotation(i, _bone_rest_rots[i] * q)

	if _head_bone_idx >= 0:
		var h_pitch: float = sin(_phase * 0.9) * 0.10 + (-0.18 if mode == "swoop_attack" else 0.0)
		var h_yaw: float = cos(_phase * 0.7) * 0.12
		var h_roll: float = 0.28 if mode == "erase_sweep" else sin(_phase * 0.5) * 0.06
		_skeleton.set_bone_pose_position(_head_bone_idx, _bone_rest_origins[_head_bone_idx])
		_skeleton.set_bone_pose_rotation(_head_bone_idx, _bone_rest_rots[_head_bone_idx] * Quaternion.from_euler(Vector3(h_pitch, h_yaw, h_roll)))

	if _jaw_bone_idx >= 0:
		# Rotate lower jaw downward around +X to open mouth dramatically.
		var jaw_q: Quaternion = Quaternion.from_euler(Vector3(-jaw_angle, 0.0, 0.0))
		_skeleton.set_bone_pose_position(_jaw_bone_idx, _bone_rest_origins[_jaw_bone_idx])
		_skeleton.set_bone_pose_rotation(_jaw_bone_idx, _bone_rest_rots[_jaw_bone_idx] * jaw_q)

	# Update dense black ink shader uniforms & eyes visibility.
	_ink_material.set_shader_parameter("dissolve", _dissolve_val)
	_ink_material.set_shader_parameter("hit_flash", _hit_flash_val)
	_ink_material.set_shader_parameter("flow_speed", 1.85 * speed_mult)
	if _eye_attachment != null:
		_eye_attachment.visible = _dissolve_val < 0.72

	var head_pos: Vector3 = get_head_global_position()
	_drop_timer += step_dt
	if _drop_timer >= drop_interval and _dissolve_val < 0.95:
		_drop_timer = 0.0
		_spawn_pooled_drop(head_pos + Vector3(0.0, -0.25, 0.0), Vector3(0.0, -1.2, 0.0))

	_update_drops(step_dt)
	_update_trail(step_dt, head_pos, _dissolve_val < 0.85)


func set_hit_flash(amount: float) -> void:
	_ensure_built()
	_hit_flash_val = clampf(amount, 0.0, 1.0)
	_ink_material.set_shader_parameter("hit_flash", _hit_flash_val)


func get_behavior_mode() -> String:
	return _last_mode


func get_dissolve() -> float:
	return _dissolve_val


func get_bone_count() -> int:
	_ensure_built()
	if _skeleton == null:
		return 0
	return _skeleton.get_bone_count()


func get_head_global_position() -> Vector3:
	_ensure_built()
	if _skeleton == null or _head_bone_idx < 0:
		return global_position if is_inside_tree() else position
	var head_pose: Transform3D = _skeleton.get_bone_global_pose(_head_bone_idx)
	if _skeleton.is_inside_tree():
		return _skeleton.to_global(head_pose.origin)
	return transform * head_pose.origin


func cleanup() -> void:
	_dissolve_val = 0.0
	_hit_flash_val = 0.0
	_trail_points.clear()
	if _trail_mesh != null:
		_trail_mesh.clear_surfaces()
	for i in range(_drop_nodes.size()):
		_drop_active[i] = false
		_drop_life[i] = 0.0
		_drop_nodes[i].visible = false
	if _ink_material != null:
		_ink_material.set_shader_parameter("dissolve", 0.0)
		_ink_material.set_shader_parameter("hit_flash", 0.0)
	if _eye_attachment != null:
		_eye_attachment.visible = true
	if _skeleton != null:
		_skeleton.reset_bone_poses()
