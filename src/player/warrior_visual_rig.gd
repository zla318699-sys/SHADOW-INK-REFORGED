class_name WarriorVisualRig
extends RefCounted
## Sculptural procedural attachments & organic ink ArrayMesh builders for SHADOW INK — REFORGED.
## Zero primitive BoxMesh/SphereMesh placeholders. Attaches cleanly to the 23-bone
## Shadow_Ink_Warrior_Phase0.glb skeleton via BoneAttachment3D (preserves bone count == 23).
## Coordinate convention of Shadow_Ink_Warrior_Phase0.glb:
##   Model forward = +Z (WarriorModel has rotation.y = PI so world forward = -Z).
##   Left = +X, Right = -X, Up = +Y. Limb bones (Forearm, Shin) extend along local +Y.
## Vertex COLOR encoding:
##   COLOR.r = wind sway weight (0.0 rigid -> 1.0 tips)
##   COLOR.g = living ink wisp / fade weight (0.0 solid -> 1.0 tattered ends)
##   COLOR.b = approximate baked AO (0.30 crevices -> 1.0 peaks)
##   COLOR.a = 1.0
## Naming safety: NO attachment node contains "Shadow" so ShadowCompanion only binds Shadow_Skinned.

const SEAL_VERMILION := Color(0.722, 0.200, 0.165, 1.0) # #B8332A restrained cloth seal (<0.5% screen)


static func build_and_attach(skeleton: Skeleton3D, ink_mat: Material) -> Dictionary:
	var result: Dictionary = {
		"attachments": [] as Array[BoneAttachment3D],
		"blade_node": null,
		"cloak_node": null,
		"scarf_node": null,
		"seal_mat": null,
	}
	if skeleton == null:
		return result

	var seal_mat := StandardMaterial3D.new()
	seal_mat.albedo_color = SEAL_VERMILION
	seal_mat.roughness = 0.92
	seal_mat.metallic = 0.0
	seal_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	result["seal_mat"] = seal_mat

	# 1. Head: mythic curved kasa war-hat + twin crescent horn-fins + high neck mask collar.
	var att_head: BoneAttachment3D = _make_attachment(skeleton, "Head", "Att_Head_Gear")
	if att_head != null:
		var hat_mi := _make_mesh_inst("KasaWarHat", _build_kasa_hat_and_collar(), ink_mat)
		hat_mi.position = Vector3(0.0, 0.02, 0.0)
		att_head.add_child(hat_mi)
		(result["attachments"] as Array[BoneAttachment3D]).append(att_head)

	# 2. Chest: layered lamellar armor + asymmetric left pauldron (+X) + multi-strip tattered ink cloak.
	var att_chest: BoneAttachment3D = _make_attachment(skeleton, "Chest", "Att_Chest_Armor")
	if att_chest != null:
		var armor_mi := _make_mesh_inst("LamellarArmor", _build_chest_armor_and_pauldron(), ink_mat)
		att_chest.add_child(armor_mi)
		var cloak_mi := _make_mesh_inst("TatteredInkCloak", _build_warrior_cloak(), ink_mat)
		cloak_mi.position = Vector3(0.0, 0.14, -0.10)
		att_chest.add_child(cloak_mi)
		result["cloak_node"] = cloak_mi
		(result["attachments"] as Array[BoneAttachment3D]).append(att_chest)

	# 3. Spine: sculpted waist sash + trailing hip strips + tiny vermilion memory knot.
	var att_spine: BoneAttachment3D = _make_attachment(skeleton, "Spine", "Att_Spine_Sash")
	if att_spine != null:
		var sash_mi := _make_mesh_inst("WaistSash", _build_waist_sash(), ink_mat)
		att_spine.add_child(sash_mi)
		var knot_mi := _make_mesh_inst("VillageMemoryKnot", _build_seal_knot(), seal_mat)
		knot_mi.position = Vector3(0.18, 0.02, -0.06)
		att_spine.add_child(knot_mi)
		(result["attachments"] as Array[BoneAttachment3D]).append(att_spine)

	# 4. Scarf: long flowing calligraphic ink scarf tails trailing backward (-Z in model space).
	var att_scarf: BoneAttachment3D = _make_attachment(skeleton, "Scarf", "Att_Scarf_Flow")
	if att_scarf != null:
		var scarf_mi := _make_mesh_inst("InkScarfTails", _build_scarf_tails(), ink_mat)
		att_scarf.add_child(scarf_mi)
		result["scarf_node"] = scarf_mi
		(result["attachments"] as Array[BoneAttachment3D]).append(att_scarf)

	# 5. Forearm.L / Forearm.R: tapered wrapped combat bracers along bone local +Y.
	for bone_name: String in ["Forearm.L", "Forearm.R"]:
		var att_fa: BoneAttachment3D = _make_attachment(skeleton, bone_name, "Att_" + bone_name.replace(".", "_"))
		if att_fa != null:
			var is_left: bool = bone_name.ends_with(".L")
			var bracer_mi := _make_mesh_inst("Bracer", _build_limb_guard(0.02, 0.22, 0.066, 0.052, 0.015), ink_mat)
			att_fa.add_child(bracer_mi)
			if is_left:
				var wrist_tie := _make_mesh_inst("WristSealTie", _build_tiny_wrist_tie(), seal_mat)
				wrist_tie.position = Vector3(0.0, 0.19, 0.0)
				att_fa.add_child(wrist_tie)
			(result["attachments"] as Array[BoneAttachment3D]).append(att_fa)

	# 6. Shin.L / Shin.R: tapered wrapped greaves along bone local +Y.
	for shin_name: String in ["Shin.L", "Shin.R"]:
		var att_sh: BoneAttachment3D = _make_attachment(skeleton, shin_name, "Att_" + shin_name.replace(".", "_"))
		if att_sh != null:
			var greave_mi := _make_mesh_inst("Greave", _build_limb_guard(0.03, 0.37, 0.082, 0.062, 0.02), ink_mat)
			att_sh.add_child(greave_mi)
			(result["attachments"] as Array[BoneAttachment3D]).append(att_sh)

	# 7. Hand.R: Original Curved Reed-Nib Ink Blade (نصل القصب الحبري — 1.38m).
	var att_hand: BoneAttachment3D = _make_attachment(skeleton, "Hand.R", "Att_Weapon_Blade")
	if att_hand != null:
		var blade_pivot := Node3D.new()
		blade_pivot.name = "ReedNibBladePivot"
		# Oriented cleanly out of right grip toward model forward (+Z) and slightly down/out.
		blade_pivot.position = Vector3(0.0, 0.03, 0.01)
		blade_pivot.rotation_degrees = Vector3(12.0, 8.0, 0.0)
		var blade_mi := _make_mesh_inst("ReedNibBlade", _build_reed_nib_blade(1.38), ink_mat)
		blade_pivot.add_child(blade_mi)
		var pommel_tie := _make_mesh_inst("PommelSealTie", _build_tiny_wrist_tie(), seal_mat)
		pommel_tie.position = Vector3(0.0, -0.02, -0.26)
		pommel_tie.rotation_degrees = Vector3(70.0, 0.0, 0.0)
		blade_pivot.add_child(pommel_tie)
		att_hand.add_child(blade_pivot)
		result["blade_node"] = blade_pivot
		(result["attachments"] as Array[BoneAttachment3D]).append(att_hand)

	return result


static func _make_attachment(skeleton: Skeleton3D, bone_name: String, node_name: String) -> BoneAttachment3D:
	if skeleton.find_bone(bone_name) < 0:
		return null
	var att := BoneAttachment3D.new()
	att.name = node_name
	att.bone_name = bone_name
	skeleton.add_child(att)
	return att


static func _make_mesh_inst(node_name: String, mesh: ArrayMesh, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = node_name
	mi.mesh = mesh
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	return mi


# ==============================================================================
# WARRIOR SCULPTURAL MESHES
# ==============================================================================

static func _build_kasa_hat_and_collar() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	# High wrapped scarf-collar framing lower chin (negative-space break around neck).
	_emit_loft_elliptic(st,
		[Vector3(0.0, -0.05, -0.01), Vector3(0.0, 0.03, 0.01), Vector3(0.0, 0.08, 0.02)],
		[Vector2(0.155, 0.145), Vector2(0.145, 0.135), Vector2(0.128, 0.125)],
		10, 0.12, 0.22, 0.42, 0.86, 1)

	# Wide tilted notched kasa war-hat (model forward = +Z, tilted slightly forward down).
	var base_c := Vector3(0.0, 0.16, -0.01)
	var b := Basis.from_euler(Vector3(0.18, 0.0, 0.05))
	var segs: int = 14
	var apex: Vector3 = base_c + b * Vector3(0.0, 0.175, -0.01)
	var rim_o: Array[Vector3] = []
	var rim_i: Array[Vector3] = []
	for k: int in range(segs):
		var a: float = float(k) * TAU / float(segs)
		var notch: float = 0.065 if (k == 0 or k == 7) else 0.0
		var r_m: float = 0.36 * (1.0 + 0.14 * cos(a * 2.0) - notch)
		var wave_y: float = -0.025 + 0.028 * cos(a * 2.0)
		rim_o.append(base_c + b * Vector3(cos(a) * r_m, wave_y, sin(a) * r_m))
		rim_i.append(base_c + b * Vector3(cos(a) * (r_m * 0.90), wave_y - 0.016, sin(a) * (r_m * 0.90)))
	var c_top := Color(0.05, 0.0, 1.0, 1.0)
	var c_rim := Color(0.22, 0.12, 0.48, 1.0)
	var c_und := Color(0.10, 0.0, 0.30, 1.0)
	for k: int in range(segs):
		var kn: int = (k + 1) % segs
		_emit_tri_out(st, rim_o[k], rim_o[kn], apex, Vector2(float(k) / float(segs), 0.0), Vector2(float(k + 1) / float(segs), 0.0), Vector2(0.5, 1.0), c_rim, c_rim, c_top, b * Vector3.UP, 2)
		_emit_tri_out(st, rim_i[kn], rim_i[k], base_c, Vector2(0.0, 0.0), Vector2(1.0, 0.0), Vector2(0.5, 0.5), c_und, c_und, c_und, b * Vector3.DOWN, 3)

	# Twin crescent mythic horn-fins rising from hat crest (silhouette hook).
	for side: float in [-1.0, 1.0]:
		var pts: Array[Vector3] = [
			base_c + Vector3(side * 0.13, 0.06, 0.02),
			base_c + Vector3(side * 0.25, 0.18, -0.09),
			base_c + Vector3(side * 0.32, 0.32, -0.22),
		]
		_emit_tube(st, pts, [0.032, 0.022, 0.006], 5, [0.1, 0.28, 0.45], [0.0, 0.15, 0.55], [0.72, 0.90, 1.0], 4 + int(side > 0.0))

	st.generate_normals()
	st.index()
	return st.commit()


static func _build_chest_armor_and_pauldron() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	# Layered curved lamellar chest bands wrapping torso slightly asymmetrically.
	for tier: int in range(3):
		var ty: float = -0.10 + float(tier) * 0.095
		var rx: float = 0.205 + float(tier) * 0.022
		var rz: float = 0.145 + float(tier) * 0.012
		_emit_loft_elliptic(st,
			[Vector3(0.0, ty - 0.04, 0.0), Vector3(0.0, ty + 0.04, 0.0)],
			[Vector2(rx, rz), Vector2(rx * 1.06, rz * 1.04)],
			10, 0.0, 0.0, 0.45 + float(tier) * 0.12, 0.85 + float(tier) * 0.05, 1 + tier)

	# Asymmetric heavy tiered pauldron on LEFT shoulder (+X in model space, shadow flank!).
	for p_tier: int in range(3):
		var px: float = 0.25 + float(p_tier) * 0.035
		var py: float = 0.13 - float(p_tier) * 0.070
		_emit_oriented_box(st, Vector3(px, py, 0.0), Vector3(0.18 + float(p_tier) * 0.02, 0.068, 0.24 - float(p_tier) * 0.02), Vector3(0.0, 0.0, -0.42), 0.10, 0.92 - float(p_tier) * 0.12, 10 + p_tier)

	# Lighter single strapped shoulder guard on RIGHT sword shoulder (-X).
	_emit_oriented_box(st, Vector3(-0.24, 0.11, 0.0), Vector3(0.13, 0.055, 0.18), Vector3(0.0, 0.0, 0.34), 0.08, 0.88, 15)

	st.generate_normals()
	st.index()
	return st.commit()


static func _build_warrior_cloak() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# 4 long calligraphic tattered cloak strips draping back toward -Z (COLOR.g = 0.08 -> 1.0!).
	var offsets_x: Array[float] = [0.22, 0.08, -0.07, -0.20]
	var lengths: Array[float] = [1.22, 1.38, 1.15, 0.96]
	var widths: Array[float] = [0.28, 0.34, 0.28, 0.22]
	var spreads: Array[float] = [0.34, 0.12, -0.14, -0.32]
	for i: int in range(4):
		_emit_ink_ribbon(st, Vector3(offsets_x[i], 0.0, 0.0),
			Vector3(spreads[i] * 0.45, -0.82, -0.52).normalized(),
			Vector3.RIGHT, lengths[i], widths[i], 0.06, 9, 0.14, float(i) * 1.4, 0.08, 1.0, 20 + i)
	st.generate_normals()
	st.index()
	return st.commit()


static func _build_waist_sash() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_emit_loft_elliptic(st,
		[Vector3(0.0, -0.14, 0.0), Vector3(0.0, -0.02, 0.0), Vector3(0.0, 0.06, 0.0)],
		[Vector2(0.24, 0.19), Vector2(0.20, 0.16), Vector2(0.185, 0.145)],
		10, 0.30, 0.05, 0.44, 0.84, 1)
	# 2 trailing side hip cloth strips (back-flanks).
	for side: float in [-1.0, 1.0]:
		_emit_ink_ribbon(st, Vector3(side * 0.18, -0.04, -0.08),
			Vector3(side * 0.28, -0.84, -0.45).normalized(),
			Vector3.RIGHT, 0.72 + (0.14 if side > 0.0 else 0.0), 0.18, 0.05, 7, 0.08, side * 1.1, 0.18, 1.0, 5 + int(side > 0.0))
	st.generate_normals()
	st.index()
	return st.commit()


static func _build_scarf_tails() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i: int in range(2):
		var start := Vector3(0.06 - float(i) * 0.07, 0.0, -0.02)
		_emit_ink_ribbon(st, start,
			Vector3(0.22 + float(i) * 0.18, -0.42, -0.88).normalized(),
			Vector3.UP, 0.96 + float(i) * 0.28, 0.10, 0.02, 8, 0.16, float(i) * 2.0, 0.18, 1.0, 1 + i)
	st.generate_normals()
	st.index()
	return st.commit()


static func _build_limb_guard(y0: float, y1: float, r0: float, r1: float, flare: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_emit_loft_elliptic(st,
		[Vector3(0.0, y0, 0.0), Vector3(0.0, lerpf(y0, y1, 0.45), 0.008), Vector3(0.0, y1, 0.0)],
		[Vector2(r0, r0 + flare), Vector2(lerpf(r0, r1, 0.45) * 1.05, lerpf(r0, r1, 0.45) + flare), Vector2(r1, r1 + flare * 0.5)],
		8, 0.0, 0.0, 0.42, 0.90, 1)
	st.generate_normals()
	st.index()
	return st.commit()


static func _build_seal_knot() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_emit_oriented_box(st, Vector3.ZERO, Vector3(0.06, 0.055, 0.055), Vector3(0.2, 0.4, 0.1), 0.72, 0.98, 1)
	_emit_ink_ribbon(st, Vector3(0.0, -0.02, -0.02), Vector3(0.18, -0.82, -0.54).normalized(), Vector3.RIGHT, 0.34, 0.036, 0.012, 5, 0.04, 0.5, 0.25, 1.0, 2)
	_emit_ink_ribbon(st, Vector3(0.03, -0.02, -0.02), Vector3(0.32, -0.78, -0.52).normalized(), Vector3.RIGHT, 0.26, 0.030, 0.010, 4, 0.03, 1.4, 0.25, 1.0, 3)
	st.generate_normals()
	st.index()
	return st.commit()


static func _build_tiny_wrist_tie() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_emit_loft_elliptic(st, [Vector3(0.0, -0.018, 0.0), Vector3(0.0, 0.018, 0.0)], [Vector2(0.064, 0.064), Vector2(0.062, 0.062)], 8, 0.1, 0.1, 0.80, 0.98, 1)
	_emit_ink_ribbon(st, Vector3(0.04, 0.0, -0.03), Vector3(0.26, -0.72, -0.64).normalized(), Vector3.RIGHT, 0.22, 0.028, 0.008, 4, 0.03, 0.8, 0.35, 1.0, 2)
	st.generate_normals()
	st.index()
	return st.commit()


static func _build_reed_nib_blade(total_len: float) -> ArrayMesh:
	# Curved original reed-nib calligraphy blade pointing along +Z from right grip.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var hilt_start := Vector3(0.0, 0.0, -0.24)
	var guard_p := Vector3(0.0, 0.0, 0.10)
	_emit_tube(st, [hilt_start, guard_p], [0.021, 0.026], 6, [0.0, 0.0], [0.0, 0.0], [0.55, 0.86], 1)
	_emit_oriented_box(st, hilt_start - Vector3(0.0, 0.0, 0.02), Vector3(0.046, 0.056, 0.046), Vector3.ZERO, 0.65, 0.95, 2)
	# Sweeping brush-stroke asymmetric crossguard.
	_emit_tube(st, [guard_p + Vector3(-0.06, -0.08, 0.0), guard_p, guard_p + Vector3(0.04, 0.12, 0.02)], [0.015, 0.032, 0.016], 5, [0.0, 0.0, 0.0], [0.0, 0.0, 0.0], [0.68, 0.95, 0.84], 3)

	var blade_len: float = total_len - 0.34
	var b_segs: int = 12
	var spines: Array[Vector3] = []
	var edges: Array[Vector3] = []
	var mid_l: Array[Vector3] = []
	var mid_r: Array[Vector3] = []
	for i: int in range(b_segs + 1):
		var t: float = float(i) / float(b_segs)
		var curve: float = sin(t * PI * 0.85) * 0.095 + t * t * 0.13
		var p_back := Vector3(0.0, curve, guard_p.z + t * blade_len)
		var width: float = lerpf(0.066, 0.112, sin(t * PI * 0.72)) * (1.0 - pow(maxf(t - 0.72, 0.0) / 0.28, 1.35))
		var thick: float = lerpf(0.018, 0.004, t)
		spines.append(p_back)
		edges.append(p_back - Vector3(0.0, maxf(width, 0.004), 0.0))
		mid_l.append(p_back - Vector3(-thick, width * 0.36, 0.0))
		mid_r.append(p_back - Vector3(thick, width * 0.36, 0.0))

	for i: int in range(b_segs):
		var t0: float = float(i) / float(b_segs)
		var t1: float = float(i + 1) / float(b_segs)
		var c0 := Color(0.0, t0 * 0.35, lerpf(0.68, 0.98, t0), 1.0)
		var c1 := Color(0.0, t1 * 0.35, lerpf(0.68, 0.98, t1), 1.0)
		var ce0 := Color(0.0, t0 * 0.55, 1.0, 1.0)
		var ce1 := Color(0.0, t1 * 0.55, 1.0, 1.0)
		_emit_tri_out(st, spines[i], mid_l[i], mid_l[i + 1], Vector2(0.0, t0), Vector2(0.5, t0), Vector2(0.5, t1), c0, c0, c1, Vector3.RIGHT, 4)
		_emit_tri_out(st, spines[i], mid_l[i + 1], spines[i + 1], Vector2(0.0, t0), Vector2(0.5, t1), Vector2(0.0, t1), c0, c1, c1, Vector3.RIGHT, 4)
		_emit_tri_out(st, mid_l[i], edges[i], edges[i + 1], Vector2(0.5, t0), Vector2(1.0, t0), Vector2(1.0, t1), c0, ce0, ce1, Vector3.RIGHT, 5)
		_emit_tri_out(st, mid_l[i], edges[i + 1], mid_l[i + 1], Vector2(0.5, t0), Vector2(1.0, t1), Vector2(0.5, t1), c0, ce1, c1, Vector3.RIGHT, 5)
		_emit_tri_out(st, mid_r[i], spines[i], spines[i + 1], Vector2(0.5, t0), Vector2(0.0, t0), Vector2(0.0, t1), c0, c0, c1, Vector3.LEFT, 6)
		_emit_tri_out(st, mid_r[i], spines[i + 1], mid_r[i + 1], Vector2(0.5, t0), Vector2(0.0, t1), Vector2(0.5, t1), c0, c1, c1, Vector3.LEFT, 6)
		_emit_tri_out(st, edges[i], mid_r[i], mid_r[i + 1], Vector2(1.0, t0), Vector2(0.5, t0), Vector2(0.5, t1), ce0, c0, c1, Vector3.LEFT, 7)
		_emit_tri_out(st, edges[i], mid_r[i + 1], edges[i + 1], Vector2(1.0, t0), Vector2(0.5, t1), Vector2(1.0, t1), ce0, c1, ce1, Vector3.LEFT, 7)

	st.generate_normals()
	st.index()
	return st.commit()


# ==============================================================================
# ORGANIC CALLIGRAPHIC INK CONSTRUCT MESHES (Shared by TouchInkCaster & ShadowCompanion)
# ==============================================================================

static func build_organic_bridge_mesh(span_len: float, width: float = 1.95) -> ArrayMesh:
	# Local space bridge extending along Z from -span_len/2 to +span_len/2, deck centered near y=0.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var segs: int = 16
	var cross_pts: int = 5
	var arch_h: float = clampf(span_len * 0.055, 0.14, 0.42)
	var rows_top: Array = []
	var rows_bot: Array = []

	for i: int in range(segs + 1):
		var t: float = float(i) / float(segs)
		var z: float = lerpf(-span_len * 0.5, span_len * 0.5, t)
		var y_base: float = sin(t * PI) * arch_h
		var x_sway: float = sin(t * PI * 2.0) * 0.12
		var end_flare: float = pow(absf(t - 0.5) * 2.0, 2.0)
		var half_w: float = width * 0.5 * lerpf(0.92, 1.24, end_flare)
		var thick: float = lerpf(0.14, 0.26, end_flare)
		var top_r: Array[Vector3] = []
		var bot_r: Array[Vector3] = []
		for j: int in range(cross_pts):
			var u: float = lerpf(-1.0, 1.0, float(j) / float(cross_pts - 1))
			var fei_bai: float = sin(t * 17.0 + float(j) * 3.1) * 0.14 if absf(u) > 0.9 else 0.0
			var x: float = x_sway + u * (half_w + fei_bai)
			var edge_drop: float = -0.09 * u * u
			var dip: float = thick * (1.0 - 0.65 * u * u) + (0.09 * absf(sin(t * 13.0)) if absf(u) > 0.9 else 0.0)
			top_r.append(Vector3(x, y_base + edge_drop, z))
			bot_r.append(Vector3(x, y_base + edge_drop - dip, z))
		rows_top.append(top_r)
		rows_bot.append(bot_r)

	for i: int in range(segs):
		var t0: float = float(i) / float(segs)
		var t1: float = float(i + 1) / float(segs)
		for j: int in range(cross_pts - 1):
			var u0: float = float(j) / float(cross_pts - 1)
			var u1: float = float(j + 1) / float(cross_pts - 1)
			var g0: float = pow(absf(u0 * 2.0 - 1.0), 1.6)
			var g1: float = pow(absf(u1 * 2.0 - 1.0), 1.6)
			var ct0 := Color(g0 * 0.2, g0, lerpf(1.0, 0.65, g0), 1.0)
			var ct1 := Color(g1 * 0.2, g1, lerpf(1.0, 0.65, g1), 1.0)
			var cb0 := Color(g0 * 0.35, maxf(g0, 0.55), 0.38, 1.0)
			var cb1 := Color(g1 * 0.35, maxf(g1, 0.55), 0.38, 1.0)
			_emit_tri_out(st, rows_top[i][j], rows_top[i][j + 1], rows_top[i + 1][j + 1], Vector2(u0, t0), Vector2(u1, t0), Vector2(u1, t1), ct0, ct1, ct1, Vector3.UP, 1)
			_emit_tri_out(st, rows_top[i][j], rows_top[i + 1][j + 1], rows_top[i + 1][j], Vector2(u0, t0), Vector2(u1, t1), Vector2(u0, t1), ct0, ct1, ct0, Vector3.UP, 1)
			_emit_tri_out(st, rows_bot[i][j + 1], rows_bot[i][j], rows_bot[i + 1][j], Vector2(u1, t0), Vector2(u0, t0), Vector2(u0, t1), cb1, cb0, cb0, Vector3.DOWN, 2)
			_emit_tri_out(st, rows_bot[i][j + 1], rows_bot[i + 1][j], rows_bot[i + 1][j + 1], Vector2(u1, t0), Vector2(u0, t1), Vector2(u1, t1), cb1, cb0, cb1, Vector3.DOWN, 2)
		var le: int = cross_pts - 1
		_emit_tri_out(st, rows_top[i][0], rows_bot[i][0], rows_bot[i + 1][0], Vector2(0.0, t0), Vector2(0.0, t0), Vector2(0.0, t1), Color(0.2, 0.9, 0.65, 1.0), Color(0.5, 1.0, 0.4, 1.0), Color(0.5, 1.0, 0.4, 1.0), Vector3.LEFT, 3)
		_emit_tri_out(st, rows_top[i][0], rows_bot[i + 1][0], rows_top[i + 1][0], Vector2(0.0, t0), Vector2(0.0, t1), Vector2(0.0, t1), Color(0.2, 0.9, 0.65, 1.0), Color(0.5, 1.0, 0.4, 1.0), Color(0.2, 0.9, 0.65, 1.0), Vector3.LEFT, 3)
		_emit_tri_out(st, rows_bot[i][le], rows_top[i][le], rows_top[i + 1][le], Vector2(1.0, t0), Vector2(1.0, t0), Vector2(1.0, t1), Color(0.5, 1.0, 0.4, 1.0), Color(0.2, 0.9, 0.65, 1.0), Color(0.2, 0.9, 0.65, 1.0), Vector3.RIGHT, 4)
		_emit_tri_out(st, rows_bot[i][le], rows_top[i + 1][le], rows_bot[i + 1][le], Vector2(1.0, t0), Vector2(1.0, t1), Vector2(1.0, t1), Color(0.5, 1.0, 0.4, 1.0), Color(0.2, 0.9, 0.65, 1.0), Color(0.5, 1.0, 0.4, 1.0), Vector3.RIGHT, 4)

	st.generate_normals()
	st.index()
	return st.commit()


static func build_organic_barrier_mesh(width: float = 2.6, height: float = 2.05) -> ArrayMesh:
	# Local space curved crescent shield wall centered at y=0 (grounded base -> height crown), facing +Z.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cols: int = 12
	var rows: int = 7
	var f_grid: Array = []
	var b_grid: Array = []

	for r: int in range(rows + 1):
		var v: float = float(r) / float(rows)
		var fr: Array[Vector3] = []
		var br: Array[Vector3] = []
		for c: int in range(cols + 1):
			var u: float = float(c) / float(cols)
			var uc: float = u * 2.0 - 1.0
			var curve_z: float = -0.45 * (uc * uc) + 0.10 * sin(v * PI)
			var h_peak: float = height * (0.86 + 0.22 * cos(uc * 1.4) + 0.14 * sin(u * 19.0) * v)
			var x_pos: float = uc * width * 0.5 * lerpf(1.10, 0.94 + 0.08 * sin(u * 14.0), v)
			var y_pos: float = (v - 0.5) * h_peak
			var thick: float = lerpf(0.18, 0.022, pow(v, 0.72)) * (1.0 - 0.55 * uc * uc)
			fr.append(Vector3(x_pos, y_pos, curve_z + thick))
			br.append(Vector3(x_pos, y_pos, curve_z - thick))
		f_grid.append(fr)
		b_grid.append(br)

	for r: int in range(rows):
		var v0: float = float(r) / float(rows)
		var v1: float = float(r + 1) / float(rows)
		for c: int in range(cols):
			var u0: float = float(c) / float(cols)
			var u1: float = float(c + 1) / float(cols)
			var e0: float = maxf(v0, absf(u0 * 2.0 - 1.0) * 0.85)
			var e1: float = maxf(v1, absf(u1 * 2.0 - 1.0) * 0.85)
			var c0 := Color(v0 * 0.75, clampf(e0, 0.0, 1.0), lerpf(0.45, 0.98, v0), 1.0)
			var c1 := Color(v1 * 0.75, clampf(e1, 0.0, 1.0), lerpf(0.45, 0.98, v1), 1.0)
			_emit_tri_out(st, f_grid[r][c], f_grid[r][c + 1], f_grid[r + 1][c + 1], Vector2(u0, v0), Vector2(u1, v0), Vector2(u1, v1), c0, c0, c1, Vector3.BACK, 1)
			_emit_tri_out(st, f_grid[r][c], f_grid[r + 1][c + 1], f_grid[r + 1][c], Vector2(u0, v0), Vector2(u1, v1), Vector2(u0, v1), c0, c1, c1, Vector3.BACK, 1)
			_emit_tri_out(st, b_grid[r][c + 1], b_grid[r][c], b_grid[r + 1][c], Vector2(u1, v0), Vector2(u0, v0), Vector2(u0, v1), c0, c0, c1, Vector3.FORWARD, 2)
			_emit_tri_out(st, b_grid[r][c + 1], b_grid[r + 1][c], b_grid[r + 1][c + 1], Vector2(u1, v0), Vector2(u0, v1), Vector2(u1, v1), c0, c1, c1, Vector3.FORWARD, 2)

	st.generate_normals()
	st.index()
	return st.commit()


static func build_organic_platform_mesh(radius: float = 1.45) -> ArrayMesh:
	# Floating irregular ink-blot stepping stone with tapered dripping underside.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var segs: int = 16
	var top_r: Array[Vector3] = []
	var bot_r: Array[Vector3] = []
	for k: int in range(segs):
		var a: float = float(k) * TAU / float(segs)
		var mod: float = 0.84 + 0.16 * sin(a * 3.0 + 0.5) + 0.10 * cos(a * 5.0)
		top_r.append(Vector3(cos(a) * radius * mod, 0.08, sin(a) * radius * mod))
		bot_r.append(Vector3(cos(a) * radius * mod * 0.72, -0.18 - 0.10 * absf(sin(a * 4.0)), sin(a) * radius * mod * 0.72))
	var ct := Vector3(0.0, 0.11, 0.0)
	var cb := Vector3(0.0, -0.34, 0.0)
	for k: int in range(segs):
		var kn: int = (k + 1) % segs
		var uv0 := Vector2(cos(float(k) * TAU / float(segs)) * 0.5 + 0.5, sin(float(k) * TAU / float(segs)) * 0.5 + 0.5)
		var uv1 := Vector2(cos(float(kn) * TAU / float(segs)) * 0.5 + 0.5, sin(float(kn) * TAU / float(segs)) * 0.5 + 0.5)
		_emit_tri_out(st, top_r[k], top_r[kn], ct, uv0, uv1, Vector2(0.5, 0.5), Color(0.2, 0.85, 0.88, 1.0), Color(0.2, 0.85, 0.88, 1.0), Color(0.0, 0.1, 1.0, 1.0), Vector3.UP, 1)
		_emit_tri_out(st, bot_r[kn], bot_r[k], cb, uv1, uv0, Vector2(0.5, 0.5), Color(0.4, 0.9, 0.35, 1.0), Color(0.4, 0.9, 0.35, 1.0), Color(0.5, 1.0, 0.30, 1.0), Vector3.DOWN, 2)
		var out_d: Vector3 = ((top_r[k] + top_r[kn]) * 0.5).normalized()
		_emit_tri_out(st, bot_r[k], bot_r[kn], top_r[kn], uv0, uv1, uv1, Color(0.3, 0.9, 0.45, 1.0), Color(0.3, 0.9, 0.45, 1.0), Color(0.2, 0.8, 0.85, 1.0), out_d, 3)
		_emit_tri_out(st, bot_r[k], top_r[kn], top_r[k], uv0, uv1, uv0, Color(0.3, 0.9, 0.45, 1.0), Color(0.2, 0.8, 0.85, 1.0), Color(0.2, 0.8, 0.85, 1.0), out_d, 3)
	st.generate_normals()
	st.index()
	return st.commit()


static func build_organic_trap_mesh(radius: float = 2.15) -> ArrayMesh:
	# Flat ground calligraphic ink-snare swirl seal (NO garish orange TorusMesh!).
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var segs: int = 22
	for strand: int in range(2):
		var pts: Array[Vector3] = []
		var widths: Array[float] = []
		for i: int in range(segs + 1):
			var t: float = float(i) / float(segs)
			var a: float = float(strand) * PI + t * TAU * 0.92
			var r_v: float = radius * lerpf(0.28, 1.0, t)
			pts.append(Vector3(cos(a) * r_v, 0.04 + 0.02 * sin(t * PI), sin(a) * r_v))
			widths.append(lerpf(0.10, 0.34, sin(t * PI)))
		_emit_flat_ribbon_along(st, pts, widths, Vector3.UP, 0.25, 1.0, 0.55, 0.95, 1 + strand)
	st.generate_normals()
	st.index()
	return st.commit()


static func build_guard_arc_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	return build_organic_barrier_mesh(1.35, 1.25)


# ==============================================================================
# INTERNAL GEOMETRY HELPERS
# ==============================================================================

static func _emit_ink_ribbon(st: SurfaceTool, origin: Vector3, dir: Vector3, width_axis: Vector3,
		length: float, w_start: float, w_end: float, segs: int, wave_amp: float, phase: float,
		wisp_start: float, wisp_end: float, sg_id: int) -> void:
	var f_dir: Vector3 = dir.normalized()
	var w_dir: Vector3 = width_axis.normalized()
	if absf(f_dir.dot(w_dir)) > 0.9:
		w_dir = Vector3.RIGHT if absf(f_dir.dot(Vector3.RIGHT)) < 0.8 else Vector3.UP
	var norm_d: Vector3 = f_dir.cross(w_dir).normalized()
	w_dir = norm_d.cross(f_dir).normalized()
	var pts: Array[Vector3] = []
	var widths: Array[float] = []
	for i: int in range(segs + 1):
		var t: float = float(i) / float(segs)
		var wave: float = sin(t * PI * 2.1 + phase) * wave_amp * t
		pts.append(origin + f_dir * (t * length) + norm_d * wave)
		widths.append(lerpf(w_start, w_end, pow(t, 0.82)))
	_emit_flat_ribbon_along(st, pts, widths, w_dir, wisp_start, wisp_end, 0.48, 0.98, sg_id)


static func _emit_flat_ribbon_along(st: SurfaceTool, pts: Array, widths: Array,
		w_axis: Vector3, wisp_start: float, wisp_end: float, ao_min: float, ao_max: float, sg_id: int) -> void:
	if pts.size() < 2:
		return
	var l_pts: Array[Vector3] = []
	var r_pts: Array[Vector3] = []
	for i: int in range(pts.size()):
		var tang: Vector3 = (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]).normalized()
		var side: Vector3 = w_axis.normalized()
		if absf(tang.dot(side)) > 0.92:
			side = Vector3.RIGHT
		var hw: float = float(widths[mini(i, widths.size() - 1)]) * 0.5
		l_pts.append(pts[i] - side * hw)
		r_pts.append(pts[i] + side * hw)
	for i: int in range(pts.size() - 1):
		var t0: float = float(i) / float(pts.size() - 1)
		var t1: float = float(i + 1) / float(pts.size() - 1)
		var tang: Vector3 = (pts[i + 1] - pts[i]).normalized()
		var out_d: Vector3 = tang.cross(w_axis).normalized()
		if out_d.length_squared() < 0.001:
			out_d = Vector3.UP
		var c0 := Color(t0, lerpf(wisp_start, wisp_end, t0), lerpf(ao_min, ao_max, t0), 1.0)
		var c1 := Color(t1, lerpf(wisp_start, wisp_end, t1), lerpf(ao_min, ao_max, t1), 1.0)
		_emit_tri_out(st, l_pts[i], r_pts[i], r_pts[i + 1], Vector2(0.0, t0), Vector2(1.0, t0), Vector2(1.0, t1), c0, c0, c1, out_d, sg_id)
		_emit_tri_out(st, l_pts[i], r_pts[i + 1], l_pts[i + 1], Vector2(0.0, t0), Vector2(1.0, t1), Vector2(0.0, t1), c0, c1, c1, out_d, sg_id)
		_emit_tri_out(st, r_pts[i], l_pts[i], l_pts[i + 1], Vector2(1.0, t0), Vector2(0.0, t0), Vector2(0.0, t1), c0, c0, c1, -out_d, sg_id + 500)
		_emit_tri_out(st, r_pts[i], l_pts[i + 1], r_pts[i + 1], Vector2(1.0, t0), Vector2(0.0, t1), Vector2(1.0, t1), c0, c1, c1, -out_d, sg_id + 500)


static func _emit_oriented_box(st: SurfaceTool, center: Vector3, size: Vector3, euler: Vector3,
		ao_b: float, ao_t: float, sg_base: int) -> void:
	var basis := Basis.from_euler(euler)
	var h: Vector3 = size * 0.5
	var c: Array[Vector3] = [
		center + basis * Vector3(-h.x, -h.y, -h.z), center + basis * Vector3(h.x, -h.y, -h.z),
		center + basis * Vector3(h.x, -h.y, h.z), center + basis * Vector3(-h.x, -h.y, h.z),
		center + basis * Vector3(-h.x, h.y, -h.z), center + basis * Vector3(h.x, h.y, -h.z),
		center + basis * Vector3(h.x, h.y, h.z), center + basis * Vector3(-h.x, h.y, h.z),
	]
	var cb := Color(0.0, 0.0, ao_b, 1.0)
	var ct := Color(0.0, 0.0, ao_t, 1.0)
	var quads: Array = [
		[0, 1, 5, 4, basis * Vector3.FORWARD, cb, ct],
		[1, 2, 6, 5, basis * Vector3.RIGHT, cb, ct],
		[2, 3, 7, 6, basis * Vector3.BACK, cb, ct],
		[3, 0, 4, 7, basis * Vector3.LEFT, cb, ct],
		[4, 5, 6, 7, basis * Vector3.UP, ct, ct],
		[3, 2, 1, 0, basis * Vector3.DOWN, cb, cb],
	]
	for qi: int in range(quads.size()):
		var q: Array = quads[qi]
		_emit_tri_out(st, c[q[0]], c[q[1]], c[q[2]], Vector2(0.0, 0.0), Vector2(1.0, 0.0), Vector2(1.0, 1.0), q[5], q[5], q[6], q[4], sg_base + qi)
		_emit_tri_out(st, c[q[0]], c[q[2]], c[q[3]], Vector2(0.0, 0.0), Vector2(1.0, 1.0), Vector2(0.0, 1.0), q[5], q[6], q[6], q[4], sg_base + qi)


static func _emit_loft_elliptic(st: SurfaceTool, spine: Array, radii_xy: Array, sides: int,
		wind_bot: float, wind_top: float, ao_bot: float, ao_top: float, sg_id: int) -> void:
	var rings: Array = []
	for i: int in range(spine.size()):
		var tang: Vector3
		if i == 0:
			tang = (spine[1] - spine[0]).normalized()
		elif i == spine.size() - 1:
			tang = (spine[i] - spine[i - 1]).normalized()
		else:
			tang = (spine[i + 1] - spine[i - 1]).normalized()
		var right: Vector3 = Vector3.RIGHT
		if absf(tang.dot(right)) > 0.9:
			right = Vector3.FORWARD
		var fwd: Vector3 = tang.cross(right).normalized()
		right = fwd.cross(tang).normalized()
		var rx: float = radii_xy[i].x
		var rz: float = radii_xy[i].y
		var ring: Array[Vector3] = []
		for k: int in range(sides):
			var a: float = float(k) * TAU / float(sides)
			ring.append(spine[i] + right * (cos(a) * rx) + fwd * (sin(a) * rz))
		rings.append(ring)
	for i: int in range(spine.size() - 1):
		var t0: float = float(i) / maxf(float(spine.size() - 1), 1.0)
		var t1: float = float(i + 1) / maxf(float(spine.size() - 1), 1.0)
		var c0 := Color(lerpf(wind_bot, wind_top, t0), 0.0, lerpf(ao_bot, ao_top, t0), 1.0)
		var c1 := Color(lerpf(wind_bot, wind_top, t1), 0.0, lerpf(ao_bot, ao_top, t1), 1.0)
		for k: int in range(sides):
			var kn: int = (k + 1) % sides
			var out_d: Vector3 = ((rings[i][k] + rings[i][kn]) * 0.5 - spine[i]).normalized()
			_emit_tri_out(st, rings[i][k], rings[i][kn], rings[i + 1][kn], Vector2(float(k) / float(sides), t0), Vector2(float(k + 1) / float(sides), t0), Vector2(float(k + 1) / float(sides), t1), c0, c0, c1, out_d, sg_id)
			_emit_tri_out(st, rings[i][k], rings[i + 1][kn], rings[i + 1][k], Vector2(float(k) / float(sides), t0), Vector2(float(k + 1) / float(sides), t1), Vector2(float(k) / float(sides), t1), c0, c1, c1, out_d, sg_id)
	var last_i: int = spine.size() - 1
	var cb := Color(wind_bot, 0.0, ao_bot, 1.0)
	var ct := Color(wind_top, 0.0, ao_top, 1.0)
	for k: int in range(sides):
		var kn: int = (k + 1) % sides
		_emit_tri_out(st, rings[0][kn], rings[0][k], spine[0], Vector2(0.0, 0.0), Vector2(1.0, 0.0), Vector2(0.5, 0.5), cb, cb, cb, (spine[0] - spine[1]).normalized(), sg_id)
		_emit_tri_out(st, rings[last_i][k], rings[last_i][kn], spine[last_i], Vector2(0.0, 0.0), Vector2(1.0, 0.0), Vector2(0.5, 0.5), ct, ct, ct, (spine[last_i] - spine[last_i - 1]).normalized(), sg_id)


static func _emit_tube(st: SurfaceTool, spine: Array, radii: Array, sides: int,
		winds: Array, wisps: Array, aos: Array, sg_id: int) -> void:
	if spine.size() < 2:
		return
	var rings: Array = []
	var prev_up := Vector3.UP
	for i: int in range(spine.size()):
		var tang: Vector3
		if i == 0:
			tang = (spine[1] - spine[0]).normalized()
		elif i == spine.size() - 1:
			tang = (spine[i] - spine[i - 1]).normalized()
		else:
			tang = (spine[i + 1] - spine[i - 1]).normalized()
		var ref: Vector3 = prev_up
		if absf(tang.dot(ref)) > 0.92:
			ref = Vector3.RIGHT if absf(tang.dot(Vector3.RIGHT)) < 0.85 else Vector3.FORWARD
		var right: Vector3 = ref.cross(tang).normalized()
		var up: Vector3 = tang.cross(right).normalized()
		prev_up = up
		var r: float = float(radii[mini(i, radii.size() - 1)])
		var ring: Array[Vector3] = []
		for k: int in range(sides):
			var a: float = float(k) * TAU / float(sides)
			ring.append(spine[i] + (right * cos(a) + up * sin(a)) * r)
		rings.append(ring)
	for i: int in range(spine.size() - 1):
		var t0: float = float(i) / maxf(float(spine.size() - 1), 1.0)
		var t1: float = float(i + 1) / maxf(float(spine.size() - 1), 1.0)
		var c0 := Color(float(winds[mini(i, winds.size() - 1)]), float(wisps[mini(i, wisps.size() - 1)]), float(aos[mini(i, aos.size() - 1)]), 1.0)
		var c1 := Color(float(winds[mini(i + 1, winds.size() - 1)]), float(wisps[mini(i + 1, wisps.size() - 1)]), float(aos[mini(i + 1, aos.size() - 1)]), 1.0)
		for k: int in range(sides):
			var kn: int = (k + 1) % sides
			var out_d: Vector3 = ((rings[i][k] + rings[i][kn]) * 0.5 - spine[i]).normalized()
			_emit_tri_out(st, rings[i][k], rings[i][kn], rings[i + 1][kn], Vector2(float(k) / float(sides), t0), Vector2(float(k + 1) / float(sides), t0), Vector2(float(k + 1) / float(sides), t1), c0, c0, c1, out_d, sg_id)
			_emit_tri_out(st, rings[i][k], rings[i + 1][kn], rings[i + 1][k], Vector2(float(k) / float(sides), t0), Vector2(float(k + 1) / float(sides), t1), Vector2(float(k) / float(sides), t1), c0, c1, c1, out_d, sg_id)
	var last_i: int = spine.size() - 1
	var cs := Color(float(winds[0]), float(wisps[0]), float(aos[0]), 1.0)
	var ce := Color(float(winds[mini(last_i, winds.size() - 1)]), float(wisps[mini(last_i, wisps.size() - 1)]), float(aos[mini(last_i, aos.size() - 1)]), 1.0)
	for k: int in range(sides):
		var kn: int = (k + 1) % sides
		_emit_tri_out(st, rings[0][kn], rings[0][k], spine[0], Vector2(0.0, 0.0), Vector2(1.0, 0.0), Vector2(0.5, 0.5), cs, cs, cs, (spine[0] - spine[1]).normalized(), sg_id)
		_emit_tri_out(st, rings[last_i][k], rings[last_i][kn], spine[last_i], Vector2(0.0, 0.0), Vector2(1.0, 0.0), Vector2(0.5, 0.5), ce, ce, ce, (spine[last_i] - spine[last_i - 1]).normalized(), sg_id)


static func _emit_tri_out(st: SurfaceTool, p0: Vector3, p1: Vector3, p2: Vector3,
		uv0: Vector2, uv1: Vector2, uv2: Vector2,
		c0: Color, c1: Color, c2: Color, expected_out: Vector3, smooth_group: int) -> void:
	var tri_n: Vector3 = (p2 - p0).cross(p1 - p0)
	st.set_smooth_group(smooth_group)
	if tri_n.dot(expected_out) >= 0.0:
		st.set_uv(uv0)
		st.set_color(c0)
		st.add_vertex(p0)
		st.set_uv(uv1)
		st.set_color(c1)
		st.add_vertex(p1)
		st.set_uv(uv2)
		st.set_color(c2)
		st.add_vertex(p2)
	else:
		st.set_uv(uv0)
		st.set_color(c0)
		st.add_vertex(p0)
		st.set_uv(uv2)
		st.set_color(c2)
		st.add_vertex(p2)
		st.set_uv(uv1)
		st.set_color(c1)
		st.add_vertex(p1)
