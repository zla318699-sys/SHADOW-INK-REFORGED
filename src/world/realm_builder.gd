class_name RealmBuilder
extends RefCounted

const LAYER_TERRAIN: int = 1
const LAYER_INTERACTABLE: int = 16


class RealmDynamics extends Node3D:
	var realm_id: String = ""
	var is_healed: bool = false
	var rotating_nodes: Array[Node3D] = []
	var pulse_meshes: Array[MeshInstance3D] = []
	var gale_ribbons: Array[Node3D] = []
	var tremor_timer: float = 4.5
	var gale_phase: float = 0.0
	var _elapsed: float = 0.0

	func _process(delta: float) -> void:
		_elapsed += delta
		for i: int in range(rotating_nodes.size()):
			var n: Node3D = rotating_nodes[i]
			if is_instance_valid(n):
				var speed: float = 0.42 if (i % 2 == 0) else -0.34
				if is_healed:
					speed *= 0.45
				n.rotate_y(speed * delta)

		if not gale_ribbons.is_empty():
			gale_phase += delta * (0.55 if is_healed else 1.25)
			var sweep_z: float = sin(gale_phase) * 14.0
			for j: int in range(gale_ribbons.size()):
				var r: Node3D = gale_ribbons[j]
				if is_instance_valid(r):
					r.position.z = -34.0 + sweep_z + float(j) * 3.8
					r.visible = not is_healed

		if not pulse_meshes.is_empty():
			var pulse_s: float = 1.0 + sin(_elapsed * 2.6) * 0.06
			for m: MeshInstance3D in pulse_meshes:
				if is_instance_valid(m):
					m.scale = Vector3(pulse_s, 1.0, pulse_s)

		if realm_id == "blovin" and not is_healed:
			tremor_timer -= delta
			if tremor_timer <= 0.0:
				tremor_timer = 6.5
				var eb: Node = get_node_or_null("/root/EventBus")
				if eb != null and eb.has_signal("haptic_requested"):
					eb.emit_signal("haptic_requested", "blovin_tremor")
				if eb != null and eb.has_signal("sfx_requested"):
					eb.emit_signal("sfx_requested", "blovin_tremor", Vector3.ZERO)


static func build_realm(realm_id: String, is_healed: bool, player_ref: Node3D, ink_caster_ref: Node3D) -> Dictionary:
	var meta: Dictionary = RealmRegistry.get_realm_meta(realm_id)
	var canonical_id: String = String(meta.get("id", "teravin"))
	var realm_idx: int = int(meta.get("index", 0))

	var root := Node3D.new()
	root.name = "Realm_%s" % canonical_id

	var paper_col: Color = meta.get("paper_color", Color("#eee7d6")) as Color
	var base_wash: Color = meta.get("wash_color", Color(0.32, 0.39, 0.41, 1.0)) as Color
	var healed_wash: Color = meta.get("healed_wash_color", Color(0.42, 0.50, 0.48, 1.0)) as Color
	var accent_col: Color = meta.get("accent_color", Color(0.45, 0.50, 0.48, 1.0)) as Color
	var active_wash: Color = healed_wash if is_healed else base_wash
	var fog_end: float = float(meta.get("fog_end", 78.0))

	var env_mat: ShaderMaterial = InkMeshBuilder.make_env_material(active_wash, accent_col, paper_col, fog_end)
	env_mat.set_shader_parameter("heal_blend", 1.0 if is_healed else 0.0)

	var stone_mat: ShaderMaterial = InkMeshBuilder.make_env_material(
		active_wash.darkened(0.14),
		accent_col,
		paper_col,
		fog_end
	)
	stone_mat.set_shader_parameter("heal_blend", 1.0 if is_healed else 0.0)

	var accent_mat: ShaderMaterial = InkMeshBuilder.make_env_material(
		accent_col,
		active_wash,
		paper_col,
		fog_end
	)
	accent_mat.set_shader_parameter("heal_blend", 1.0 if is_healed else 0.0)

	var seal_mat: StandardMaterial3D = InkMeshBuilder.make_seal_material(Color("#b73e29"))
	var healed_seal_mat: StandardMaterial3D = InkMeshBuilder.make_seal_material(Color("#4d7c70"))

	_build_atmosphere(root, paper_col, active_wash, accent_col, fog_end, is_healed, canonical_id)

	var dynamics := RealmDynamics.new()
	dynamics.name = "RealmDynamics"
	dynamics.realm_id = canonical_id
	dynamics.is_healed = is_healed
	root.add_child(dynamics)

	var terrain_root := Node3D.new()
	terrain_root.name = "Terrain"
	root.add_child(terrain_root)

	var props_root := Node3D.new()
	props_root.name = "Props"
	root.add_child(props_root)

	var interact_root := Node3D.new()
	interact_root.name = "Interactables"
	root.add_child(interact_root)

	var enemies_root := Node3D.new()
	enemies_root.name = "Enemies"
	root.add_child(enemies_root)

	var boss_root := Node3D.new()
	boss_root.name = "Bosses"
	root.add_child(boss_root)

	var spawn_point: Vector3 = Vector3(0.0, 0.25, 10.0)
	var boss_center: Vector3 = Vector3(0.0, 0.2, -46.0)
	var anchors: Array = []
	var forbidden_zones: Array = []
	var enemies: Array = []
	var checkpoints: Array = []
	var interactables: Array = []
	var portals: Array = []
	var side_quest_nodes: Array = []
	var cover_pillars: Array = []
	var final_bridge_start: Vector3 = Vector3.ZERO
	var final_bridge_end: Vector3 = Vector3.ZERO
	var final_shrine_center: Vector3 = Vector3.ZERO
	var final_bridge_trigger: Area3D = null

	if canonical_id != "nihilor":
		_build_surrounding_mountains(props_root, realm_idx, active_wash, paper_col, fog_end, is_healed)
		_build_water_basin(terrain_root, canonical_id, active_wash, paper_col, is_healed)
	else:
		_build_nihilor_floating_fragments(props_root, paper_col)

	match canonical_id:
		"teravin":
			_build_teravin(
				terrain_root, props_root, interact_root, enemies_root,
				env_mat, stone_mat, accent_mat, seal_mat, healed_seal_mat,
				is_healed, player_ref, meta,
				anchors, forbidden_zones, enemies, checkpoints, interactables, portals, side_quest_nodes, cover_pillars
			)
		"drazora":
			boss_center = Vector3(0.0, 1.0, -56.0)
			_build_drazora(
				terrain_root, props_root, interact_root, enemies_root,
				env_mat, stone_mat, accent_mat, seal_mat, healed_seal_mat,
				is_healed, player_ref, meta,
				anchors, forbidden_zones, enemies, checkpoints, interactables, portals, side_quest_nodes
			)
		"noxil":
			boss_center = Vector3(0.0, 0.0, -48.0)
			_build_noxil(
				terrain_root, props_root, interact_root, enemies_root, dynamics,
				env_mat, stone_mat, accent_mat, seal_mat, healed_seal_mat,
				is_healed, player_ref, meta,
				anchors, forbidden_zones, enemies, checkpoints, interactables, portals, side_quest_nodes
			)
		"silora":
			boss_center = Vector3(0.0, 0.4, -48.0)
			_build_silora(
				terrain_root, props_root, interact_root, enemies_root, dynamics,
				env_mat, stone_mat, accent_mat, seal_mat, healed_seal_mat,
				is_healed, player_ref, meta,
				anchors, forbidden_zones, enemies, checkpoints, interactables, portals, side_quest_nodes, cover_pillars
			)
		"ignar":
			boss_center = Vector3(0.0, 0.8, -50.0)
			_build_ignar(
				terrain_root, props_root, interact_root, enemies_root, dynamics,
				env_mat, stone_mat, accent_mat, seal_mat, healed_seal_mat,
				is_healed, player_ref, meta,
				anchors, forbidden_zones, enemies, checkpoints, interactables, portals, side_quest_nodes
			)
		"blovin":
			boss_center = Vector3(0.0, 1.2, -52.0)
			_build_blovin(
				terrain_root, props_root, interact_root, enemies_root,
				env_mat, stone_mat, accent_mat, seal_mat, healed_seal_mat,
				is_healed, player_ref, meta,
				anchors, forbidden_zones, enemies, checkpoints, interactables, portals, side_quest_nodes
			)
		"anivora":
			boss_center = Vector3(0.0, 0.2, -50.0)
			_build_anivora(
				terrain_root, props_root, interact_root, enemies_root,
				env_mat, stone_mat, accent_mat, seal_mat, healed_seal_mat,
				is_healed, player_ref, meta,
				anchors, forbidden_zones, enemies, checkpoints, interactables, portals, side_quest_nodes, cover_pillars
			)
		"mekavor":
			boss_center = Vector3(0.0, 0.8, -52.0)
			_build_mekavor(
				terrain_root, props_root, interact_root, enemies_root, dynamics,
				env_mat, stone_mat, accent_mat, seal_mat, healed_seal_mat,
				is_healed, player_ref, meta,
				anchors, forbidden_zones, enemies, checkpoints, interactables, portals, side_quest_nodes, cover_pillars
			)
		"nihilor":
			spawn_point = Vector3(0.0, 0.3, 12.0)
			boss_center = Vector3(0.0, 0.2, -32.0)
			final_bridge_start = Vector3(0.0, 0.2, -47.0)
			final_bridge_end = Vector3(0.0, 0.2, -62.0)
			final_shrine_center = Vector3(0.0, 0.2, -78.0)
			final_bridge_trigger = _build_nihilor(
				terrain_root, props_root, interact_root, enemies_root,
				env_mat, stone_mat, accent_mat, seal_mat, healed_seal_mat,
				is_healed, player_ref, meta,
				anchors, forbidden_zones, enemies, checkpoints, interactables, portals, side_quest_nodes,
				final_bridge_start, final_bridge_end, final_shrine_center
			)

	var boss_id: String = String(meta.get("boss_id", "arvan"))
	var boss: Node3D = _spawn_realm_boss(canonical_id, boss_id, boss_root, boss_center, player_ref, ink_caster_ref, is_healed)

	return {
		"root": root,
		"realm_id": canonical_id,
		"meta": meta,
		"is_healed": is_healed,
		"spawn_point": spawn_point,
		"boss_arena_center": boss_center,
		"anchors": anchors,
		"forbidden_zones": forbidden_zones,
		"enemies": enemies,
		"boss": boss,
		"checkpoints": checkpoints,
		"interactables": interactables,
		"portals": portals,
		"side_quest_nodes": side_quest_nodes,
		"cover_pillars": cover_pillars,
		"final_bridge_start": final_bridge_start,
		"final_bridge_end": final_bridge_end,
		"final_shrine_center": final_shrine_center,
		"final_bridge_trigger": final_bridge_trigger,
	}


static func spawn_unmasked_teacher(parent: Node3D, arena_center: Vector3, player_ref: Node3D, ink_caster_ref: Node3D) -> Node3D:
	return EndgameBosses.spawn_endgame_boss("unmasked_teacher", parent, arena_center, player_ref, ink_caster_ref)


static func _spawn_realm_boss(
	realm_id: String,
	boss_id: String,
	parent: Node3D,
	boss_center: Vector3,
	player_ref: Node3D,
	ink_caster_ref: Node3D,
	is_healed: bool
) -> Node3D:
	var boss: Node3D = null
	if realm_id in ["teravin", "drazora", "noxil", "silora"]:
		boss = GuardiansPart1.spawn_guardian(boss_id, parent, boss_center, player_ref, ink_caster_ref)
	elif realm_id in ["ignar", "blovin", "anivora", "mekavor"]:
		boss = GuardiansPart2.spawn_guardian(boss_id, parent, boss_center, player_ref, ink_caster_ref)
	else:
		boss = EndgameBosses.spawn_endgame_boss(boss_id, parent, boss_center, player_ref, ink_caster_ref)

	if boss != null and is_healed and boss.has_method("set_already_healed"):
		boss.call("set_already_healed")
	return boss


static func _build_atmosphere(
	root: Node3D,
	paper_col: Color,
	wash_col: Color,
	accent_col: Color,
	fog_end: float,
	is_healed: bool,
	realm_id: String
) -> void:
	var sky_mat := ProceduralSkyMaterial.new()
	var top_tint: Color = paper_col.lerp(wash_col, 0.22 if is_healed else 0.34)
	if realm_id == "nihilor":
		top_tint = Color(0.96, 0.95, 0.92, 1.0)
	sky_mat.sky_top_color = top_tint
	sky_mat.sky_horizon_color = paper_col
	sky_mat.ground_horizon_color = paper_col.darkened(0.05)
	sky_mat.ground_bottom_color = paper_col.lerp(wash_col, 0.28)
	sky_mat.sun_angle_max = 18.0

	var sky := Sky.new()
	sky.sky_material = sky_mat

	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.46 if is_healed else 0.38
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_light_color = paper_col.lerp(accent_col, 0.05)
	env.fog_depth_begin = 24.0
	env.fog_depth_end = fog_end * 1.15
	env.glow_enabled = false

	var world_env := WorldEnvironment.new()
	world_env.name = "WorldEnvironment"
	world_env.environment = env
	root.add_child(world_env)

	var sun := DirectionalLight3D.new()
	sun.name = "SunLight"
	sun.light_color = paper_col.lerp(Color.WHITE, 0.48)
	sun.light_energy = 0.72 if is_healed else 0.62
	sun.shadow_enabled = true
	sun.shadow_bias = 0.05
	sun.directional_shadow_max_distance = 56.0
	sun.shadow_opacity = 0.42
	sun.rotation_degrees = Vector3(-42.0, -32.0, 0.0)
	root.add_child(sun)


static func _build_surrounding_mountains(
	parent: Node3D,
	realm_idx: int,
	wash_col: Color,
	paper_col: Color,
	fog_end: float,
	is_healed: bool = false
) -> void:
	var m_root := Node3D.new()
	m_root.name = "MountainHorizon"
	parent.add_child(m_root)

	var mat_mid: ShaderMaterial = InkMeshBuilder.make_env_material(wash_col.lightened(0.08), wash_col, paper_col, fog_end * 1.45, 3.0)
	mat_mid.set_shader_parameter("heal_blend", 1.0 if is_healed else 0.0)
	var mat_far: ShaderMaterial = InkMeshBuilder.make_env_material(wash_col.lightened(0.28), paper_col, paper_col, fog_end * 1.80, 3.0)
	mat_far.set_shader_parameter("heal_blend", 1.0 if is_healed else 0.0)

	# 6 mid + 4 far ridges (full 360-degree depth with ~30% fewer draw calls).
	var ring_count: int = 6
	for i: int in range(ring_count):
		var angle: float = (TAU / float(ring_count)) * float(i) + float(realm_idx) * 0.25
		var dist_mid: float = 72.0 + float((i * 13 + realm_idx * 7) % 14)
		var ridge_mid: ArrayMesh = InkMeshBuilder.build_mountain_ridge(68.0, 24.0, 21.0 + float((i + realm_idx) % 4) * 4.5, realm_idx * 100 + i * 17 + 3, wash_col, paper_col)
		var mi := MeshInstance3D.new()
		mi.mesh = ridge_mid
		mi.material_override = mat_mid
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.position = Vector3(sin(angle) * dist_mid, -4.5, cos(angle) * dist_mid - 20.0)
		mi.rotation.y = angle + PI * 0.5
		m_root.add_child(mi)

	for j: int in range(4):
		var angle_f: float = (TAU / 4.0) * float(j) + 0.48
		var dist_far: float = 112.0
		var ridge_far: ArrayMesh = InkMeshBuilder.build_mountain_ridge(104.0, 28.0, 32.0 + float((j + realm_idx) % 3) * 6.0, realm_idx * 211 + j * 31 + 11, wash_col.lightened(0.24), paper_col)
		var mi_f := MeshInstance3D.new()
		mi_f.mesh = ridge_far
		mi_f.material_override = mat_far
		mi_f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi_f.position = Vector3(sin(angle_f) * dist_far, -6.0, cos(angle_f) * dist_far - 24.0)
		mi_f.rotation.y = angle_f + PI * 0.5
		m_root.add_child(mi_f)


static func _build_water_basin(
	parent: Node3D,
	realm_id: String,
	wash_col: Color,
	paper_col: Color,
	is_healed: bool
) -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2(220.0, 220.0)
	plane.subdivide_width = 8
	plane.subdivide_depth = 8

	var tint: Color = paper_col.lerp(wash_col, 0.28 if is_healed else 0.42)
	if realm_id == "ignar":
		tint = Color(0.56, 0.34, 0.28, 1.0) if not is_healed else Color(0.68, 0.58, 0.50, 1.0)
	elif realm_id == "blovin":
		tint = Color(0.80, 0.85, 0.88, 1.0)

	var water := MeshInstance3D.new()
	water.name = "InkWaterBasin"
	water.mesh = plane
	water.material_override = InkMeshBuilder.make_water_material(tint)
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var water_y: float = -3.4
	if realm_id == "silora":
		water_y = -0.32
	elif realm_id == "drazora":
		water_y = -6.8
	elif realm_id == "mekavor":
		water_y = -5.5
	water.position = Vector3(0.0, water_y, -24.0)
	parent.add_child(water)


static func _add_terrace(
	parent: Node3D,
	node_name: String,
	center: Vector3,
	size: Vector3,
	mat: Material
) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = node_name
	body.collision_layer = LAYER_TERRAIN
	body.collision_mask = 0
	body.position = center

	var mesh_inst := MeshInstance3D.new()
	mesh_inst.mesh = _build_chamfered_terrace_mesh(size)
	mesh_inst.material_override = mat
	body.add_child(mesh_inst)

	var shape := BoxShape3D.new()
	shape.size = size
	var col := CollisionShape3D.new()
	col.shape = shape
	body.add_child(col)

	parent.add_child(body)
	return body


static func _add_ramp(
	parent: Node3D,
	node_name: String,
	from_pos: Vector3,
	to_pos: Vector3,
	width: float,
	thickness: float,
	mat: Material
) -> StaticBody3D:
	var diff: Vector3 = to_pos - from_pos
	var length: float = diff.length()
	var mid: Vector3 = (from_pos + to_pos) * 0.5 - Vector3(0.0, thickness * 0.5, 0.0)
	var body := StaticBody3D.new()
	body.name = node_name
	body.collision_layer = LAYER_TERRAIN
	body.collision_mask = 0
	body.position = mid

	var horiz: float = Vector2(diff.x, diff.z).length()
	var pitch: float = atan2(diff.y, maxf(horiz, 0.001))
	var yaw: float = atan2(diff.x, diff.z)
	body.rotation = Vector3(-pitch, yaw, 0.0)

	var box_size := Vector3(width, thickness, length + 0.5)
	var mesh_inst := MeshInstance3D.new()
	mesh_inst.mesh = _build_chamfered_terrace_mesh(box_size)
	mesh_inst.material_override = mat
	body.add_child(mesh_inst)

	var shape := BoxShape3D.new()
	shape.size = box_size
	var col := CollisionShape3D.new()
	col.shape = shape
	body.add_child(col)

	parent.add_child(body)
	return body


static func _build_chamfered_terrace_mesh(size: Vector3) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var hx: float = size.x * 0.5
	var hy: float = size.y * 0.5
	var hz: float = size.z * 0.5
	var bevel: float = minf(0.32, minf(hx, hz) * 0.25)

	var top_col := Color("#b5b0a2")
	var edge_col := Color("#948f82")
	var skirt_col := Color("#595e60")

	var tx: float = hx - bevel
	var tz: float = hz - bevel

	var t0 := Vector3(-tx, hy, -tz)
	var t1 := Vector3(tx, hy, -tz)
	var t2 := Vector3(tx, hy, tz)
	var t3 := Vector3(-tx, hy, tz)

	var m0 := Vector3(-hx, hy - bevel * 0.45, -hz)
	var m1 := Vector3(hx, hy - bevel * 0.45, -hz)
	var m2 := Vector3(hx, hy - bevel * 0.45, hz)
	var m3 := Vector3(-hx, hy - bevel * 0.45, hz)

	var b0 := Vector3(-hx * 1.04, -hy, -hz * 1.04)
	var b1 := Vector3(hx * 1.04, -hy, -hz * 1.04)
	var b2 := Vector3(hx * 1.04, -hy, hz * 1.04)
	var b3 := Vector3(-hx * 1.04, -hy, hz * 1.04)

	_add_quad(st, t0, t1, t2, t3, top_col, top_col)
	_add_quad(st, m0, m1, t1, t0, edge_col, top_col)
	_add_quad(st, m1, m2, t2, t1, edge_col, top_col)
	_add_quad(st, m2, m3, t3, t2, edge_col, top_col)
	_add_quad(st, m3, m0, t0, t3, edge_col, top_col)

	_add_quad(st, b0, b1, m1, m0, skirt_col, edge_col)
	_add_quad(st, b1, b2, m2, m1, skirt_col, edge_col)
	_add_quad(st, b2, b3, m3, m2, skirt_col, edge_col)
	_add_quad(st, b3, b0, m0, m3, skirt_col, edge_col)

	st.generate_normals()
	return st.commit()


static func _add_quad(
	st: SurfaceTool,
	p0: Vector3,
	p1: Vector3,
	p2: Vector3,
	p3: Vector3,
	c01: Color,
	c23: Color
) -> void:
	st.set_color(c01)
	st.add_vertex(p0)
	st.set_color(c01)
	st.add_vertex(p1)
	st.set_color(c23)
	st.add_vertex(p2)

	st.set_color(c01)
	st.add_vertex(p0)
	st.set_color(c23)
	st.add_vertex(p2)
	st.set_color(c23)
	st.add_vertex(p3)


static func _add_anchor_pair(
	props_root: Node3D,
	anchors: Array,
	pos_a: Vector3,
	pos_b: Vector3,
	stone_mat: Material,
	seal_mat: Material
) -> void:
	anchors.append([pos_a, pos_b])
	var lantern_mesh: ArrayMesh = InkMeshBuilder.build_lantern_mesh()
	for idx: int in range(2):
		var p: Vector3 = pos_a if idx == 0 else pos_b
		var marker := Node3D.new()
		marker.name = "BridgeAnchor_%d_%d" % [anchors.size(), idx]
		marker.position = p

		var pillar := MeshInstance3D.new()
		pillar.mesh = lantern_mesh
		pillar.material_override = stone_mat
		pillar.scale = Vector3(0.85, 0.85, 0.85)
		marker.add_child(pillar)

		var ring := MeshInstance3D.new()
		ring.mesh = InkMeshBuilder.build_brush_ground_arc_mesh(0.42, 0.47, 18)
		ring.material_override = seal_mat
		ring.position = Vector3(0.0, 0.04, 0.0)
		marker.add_child(ring)

		props_root.add_child(marker)


static func _add_checkpoint(
	interact_root: Node3D,
	checkpoints: Array,
	interactables: Array,
	realm_id: String,
	checkpoint_id: String,
	pos: Vector3,
	stone_mat: Material,
	seal_mat: Material
) -> Area3D:
	var area := Area3D.new()
	area.name = "Checkpoint_%s" % checkpoint_id
	area.collision_layer = LAYER_INTERACTABLE
	area.collision_mask = 2
	area.position = pos
	area.set_meta("interact_kind", "checkpoint")
	area.set_meta("realm_id", realm_id)
	area.set_meta("checkpoint_id", checkpoint_id)
	area.set_meta("prompt_ar", "تثبيت نقطة العبور")
	area.set_meta("prompt_en", "Rest at Ink Lantern")

	var col := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 2.4
	col.shape = sphere
	area.add_child(col)

	var lantern := MeshInstance3D.new()
	lantern.mesh = InkMeshBuilder.build_lantern_mesh()
	lantern.material_override = stone_mat
	area.add_child(lantern)

	var seal := MeshInstance3D.new()
	var orb := SphereMesh.new()
	orb.radius = 0.11
	orb.height = 0.22
	seal.mesh = orb
	seal.material_override = seal_mat
	seal.position = Vector3(0.0, 1.24, 0.0)
	area.add_child(seal)

	interact_root.add_child(area)
	checkpoints.append(area)
	interactables.append(area)
	return area


static func _add_travel_portal(
	interact_root: Node3D,
	portals: Array,
	interactables: Array,
	realm_id: String,
	pos: Vector3,
	stone_mat: Material,
	seal_mat: Material
) -> Area3D:
	var area := Area3D.new()
	area.name = "TravelPortal_%s" % realm_id
	area.collision_layer = LAYER_INTERACTABLE
	area.collision_mask = 2
	area.position = pos
	area.set_meta("interact_kind", "portal")
	area.set_meta("realm_id", realm_id)
	area.set_meta("prompt_ar", "خريطة العوالم")
	area.set_meta("prompt_en", "Open World Map")

	var col := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 2.8
	col.shape = sphere
	area.add_child(col)

	var arch := MeshInstance3D.new()
	arch.mesh = InkMeshBuilder.build_torii_arch_mesh(3.4, 3.6)
	arch.material_override = stone_mat
	area.add_child(arch)

	var plaque := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.48
	cyl.bottom_radius = 0.48
	cyl.height = 0.10
	plaque.mesh = cyl
	plaque.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	plaque.position = Vector3(0.0, 2.75, 0.0)
	plaque.material_override = seal_mat
	area.add_child(plaque)

	interact_root.add_child(area)
	portals.append(area)
	interactables.append(area)
	return area


static func _add_side_quest_node(
	interact_root: Node3D,
	side_quest_nodes: Array,
	interactables: Array,
	meta: Dictionary,
	node_index: int,
	pos: Vector3,
	mesh: ArrayMesh,
	stone_mat: Material,
	seal_mat: Material,
	healed_seal_mat: Material,
	is_healed: bool
) -> Area3D:
	var quest_id: String = String(meta.get("side_quest_id", "sq_default"))
	var target_count: int = int(meta.get("side_quest_target", 3))
	var area := Area3D.new()
	area.name = "SideQuest_%s_%d" % [quest_id, node_index]
	area.collision_layer = LAYER_INTERACTABLE
	area.collision_mask = 2
	area.position = pos
	area.set_meta("interact_kind", "side_quest")
	area.set_meta("quest_id", quest_id)
	area.set_meta("quest_target", target_count)
	area.set_meta("node_index", node_index)
	area.set_meta("memory_id", String(meta.get("memory_id", "")))
	area.set_meta("activated", false)
	area.set_meta("prompt_ar", String(meta.get("side_quest_name_ar", "مزار المهمة")))
	area.set_meta("prompt_en", String(meta.get("side_quest_name_en", "Shrine Landmark")))

	var col := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 2.6
	col.shape = sphere
	area.add_child(col)

	var base_mesh := MeshInstance3D.new()
	base_mesh.mesh = mesh
	base_mesh.material_override = stone_mat
	area.add_child(base_mesh)

	var beacon := MeshInstance3D.new()
	beacon.name = "Beacon"
	var diamond := SphereMesh.new()
	diamond.radius = 0.11
	diamond.height = 0.22
	diamond.radial_segments = 6
	diamond.rings = 3
	beacon.mesh = diamond
	beacon.material_override = healed_seal_mat if is_healed else seal_mat
	beacon.position = Vector3(0.0, 1.24, 0.0)
	area.add_child(beacon)
	area.set_meta("beacon_node", beacon)

	interact_root.add_child(area)
	side_quest_nodes.append(area)
	interactables.append(area)
	return area


static func _add_cover_pillar(
	terrain_root: Node3D,
	cover_pillars: Array,
	pos: Vector3,
	broken_ratio: float,
	mat: Material
) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = "CoverPillar_%d" % cover_pillars.size()
	body.collision_layer = LAYER_TERRAIN
	body.collision_mask = 0
	body.position = pos

	var mi := MeshInstance3D.new()
	mi.mesh = InkMeshBuilder.build_ruined_pillar_mesh(broken_ratio)
	mi.material_override = mat
	body.add_child(mi)

	var cyl := CylinderShape3D.new()
	cyl.radius = 0.72
	cyl.height = 3.4 * broken_ratio
	var col := CollisionShape3D.new()
	col.shape = cyl
	col.position = Vector3(0.0, cyl.height * 0.5, 0.0)
	body.add_child(col)

	terrain_root.add_child(body)
	cover_pillars.append(body)
	return body


static func _scatter_multimesh(
	parent: Node3D,
	node_name: String,
	mesh: ArrayMesh,
	mat: Material,
	transforms: Array[Transform3D],
	vis_range_end: float = 68.0
) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = transforms.size()
	for i: int in range(transforms.size()):
		mm.set_instance_transform(i, transforms[i])

	var mmi := MultiMeshInstance3D.new()
	mmi.name = node_name
	mmi.multimesh = mm
	mmi.material_override = mat
	mmi.visibility_range_end = vis_range_end
	mmi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mmi)
	return mmi


static func _spawn_roadside_enemy(
	archetype_id: String,
	enemies_root: Node3D,
	pos: Vector3,
	player_ref: Node3D,
	is_healed: bool,
	enemies: Array
) -> void:
	if is_healed:
		return
	var enemy: Node3D = EnemyArchetypes.spawn_enemy(archetype_id, enemies_root, pos, player_ref)
	if enemy != null:
		enemies.append(enemy)


static func _build_teravin(
	terrain_root: Node3D,
	props_root: Node3D,
	interact_root: Node3D,
	enemies_root: Node3D,
	env_mat: Material,
	stone_mat: Material,
	accent_mat: Material,
	seal_mat: Material,
	healed_seal_mat: Material,
	is_healed: bool,
	player_ref: Node3D,
	meta: Dictionary,
	anchors: Array,
	_forbidden_zones: Array,
	enemies: Array,
	checkpoints: Array,
	interactables: Array,
	portals: Array,
	side_quest_nodes: Array,
	cover_pillars: Array
) -> void:
	var paper_col: Color = meta.get("paper_color", Color("#efe6d5")) as Color

	# --- Zone 1: Entry Sanctuary Vista (z: 18..4) ---
	_add_terrace(terrain_root, "Zone1_EntrySanctuary", Vector3(0.0, -0.5, 10.5), Vector3(20.0, 1.0, 16.0), env_mat)

	# Full sculpted Wind Gate (stone + wind-swaying vermilion banners + jade wind bells!)
	var gate_parts: Dictionary = InkMeshBuilder.build_wind_gate_parts(5.4, 5.0)
	var gate_node := Node3D.new()
	gate_node.name = "PineSanctuaryGate"
	gate_node.position = Vector3(0.0, 0.0, 2.8)
	props_root.add_child(gate_node)
	var g_stone_mat: ShaderMaterial = InkMeshBuilder.make_env_material(Color("#54524c"), Color("#3a3f45"), paper_col, 92.0, 2.0, 0.0, true)
	var g_banner_mat: ShaderMaterial = InkMeshBuilder.make_env_material(Color("#b8332a"), Color("#efe6d5"), paper_col, 92.0, 2.0, 0.34, true)
	var g_bell_mat: ShaderMaterial = InkMeshBuilder.make_env_material(Color("#5e7a6b"), Color("#3a3f45"), paper_col, 92.0, 1.0, 0.14, true)
	var gs := MeshInstance3D.new(); gs.mesh = gate_parts["stone"]; gs.material_override = g_stone_mat; gate_node.add_child(gs)
	var gb := MeshInstance3D.new(); gb.mesh = gate_parts["banners"]; gb.material_override = g_banner_mat; gb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; gate_node.add_child(gb)
	var gl := MeshInstance3D.new(); gl.mesh = gate_parts["bells"]; gl.material_override = g_bell_mat; gl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; gate_node.add_child(gl)

	# --- Zone 2: Ink Pine Forest & Branching Cliff Overlook + Brook/Waterfall (z: 4..-12) ---
	_add_terrace(terrain_root, "Zone2_PineRoad", Vector3(0.0, -0.5, -5.8), Vector3(13.0, 1.0, 13.5), env_mat)
	_add_terrace(terrain_root, "Zone2_EastOverlook", Vector3(10.0, -0.2, -5.5), Vector3(7.5, 1.0, 9.0), stone_mat)
	_add_ramp(terrain_root, "Zone2_EastStep", Vector3(5.8, 0.0, -5.5), Vector3(7.2, 0.3, -5.5), 3.6, 0.7, stone_mat)

	# Delicate brook waterfall cascade tucked beneath the west cliff flank into the basin
	var wf_plane := PlaneMesh.new()
	wf_plane.size = Vector2(3.2, 5.8)
	var wf := MeshInstance3D.new()
	wf.name = "TeravinWaterfall"
	wf.mesh = wf_plane
	wf.position = Vector3(-9.6, -3.5, -16.8)
	wf.rotation_degrees = Vector3(16.0, 24.0, 0.0)
	wf.material_override = InkMeshBuilder.make_water_material(Color("#688284"))
	wf.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	props_root.add_child(wf)

	# --- Zone 3: Rocky Chasm & Ink Conduit Puzzle (anchors[0]) ---
	_add_anchor_pair(props_root, anchors, Vector3(0.0, 0.0, -13.2), Vector3(0.0, 0.0, -19.2), stone_mat, seal_mat)
	var conduit := StaticBody3D.new()
	conduit.name = "InkConduitSeal"
	conduit.collision_layer = LAYER_INTERACTABLE
	conduit.collision_mask = 0
	conduit.position = Vector3(3.6, 0.0, -12.0)
	conduit.add_to_group("ink_conduit")
	var c_col := CollisionShape3D.new(); var c_cyl := CylinderShape3D.new(); c_cyl.radius = 0.65; c_cyl.height = 1.8; c_col.shape = c_cyl; c_col.position = Vector3(0.0, 0.9, 0.0); conduit.add_child(c_col)
	var c_mesh := MeshInstance3D.new(); c_mesh.mesh = InkMeshBuilder.build_lantern_mesh(); c_mesh.material_override = stone_mat; c_mesh.scale = Vector3(0.9, 0.9, 0.9); conduit.add_child(c_mesh)
	var c_seal := MeshInstance3D.new(); c_seal.mesh = InkMeshBuilder.build_brush_ground_arc_mesh(0.46, 0.51, 20); c_seal.position = Vector3(0.0, 0.05, 0.0); c_seal.material_override = seal_mat; conduit.add_child(c_seal)
	interact_root.add_child(conduit)

	# --- Zone 4: Echo Passage & Detached Shadow Resonance Stele (anchors[1]) ---
	_add_anchor_pair(props_root, anchors, Vector3(-4.2, 0.0, -13.2), Vector3(-4.2, 0.0, -19.2), stone_mat, seal_mat)
	_add_terrace(terrain_root, "Zone4_EchoShortcut", Vector3(-8.2, -0.5, -9.8), Vector3(4.5, 1.0, 9.0), stone_mat)
	var echo_stele := StaticBody3D.new()
	echo_stele.name = "ShadowResonanceStele"
	echo_stele.collision_layer = LAYER_INTERACTABLE | 8
	echo_stele.collision_mask = 0
	echo_stele.position = Vector3(-7.6, 0.0, -11.4)
	echo_stele.add_to_group("shadow_puzzle")
	var e_col := CollisionShape3D.new(); var e_box := BoxShape3D.new(); e_box.size = Vector3(1.4, 2.8, 0.6); e_col.shape = e_box; e_col.position = Vector3(0.0, 1.4, 0.0); echo_stele.add_child(e_col)
	var e_mi := MeshInstance3D.new(); e_mi.mesh = InkMeshBuilder.build_mural_stele_mesh(); e_mi.material_override = stone_mat; e_mi.scale = Vector3(0.65, 0.72, 0.65); echo_stele.add_child(e_mi)
	interact_root.add_child(echo_stele)

	# --- Zone 5: Secret Sanctuary behind Waterfall (optional memory alcove) ---
	_add_terrace(terrain_root, "Zone5_WaterfallAlcove", Vector3(-11.2, -0.2, -19.8), Vector3(6.8, 1.0, 6.8), stone_mat)
	_add_ramp(terrain_root, "Zone5_AlcoveBridge", Vector3(-7.2, 0.0, -21.0), Vector3(-8.8, 0.3, -20.2), 2.8, 0.6, stone_mat)

	# --- Zone 6: Courtyard of the Silent Mural ---
	_add_terrace(terrain_root, "Zone6_MuralCourtyard", Vector3(0.0, -0.5, -25.2), Vector3(15.5, 1.0, 12.0), env_mat)
	var mural := MeshInstance3D.new()
	mural.name = "SilentDragonMuralStele"
	mural.mesh = InkMeshBuilder.build_mural_stele_mesh()
	mural.material_override = stone_mat
	mural.position = Vector3(-5.8, 0.0, -26.5)
	mural.rotation_degrees = Vector3(0.0, 28.0, 0.0)
	props_root.add_child(mural)
	_add_ramp(terrain_root, "CourtyardBridgeStep", Vector3(0.0, 0.0, -30.5), Vector3(0.0, 0.2, -33.2), 7.8, 0.9, stone_mat)

	# --- Zone 7: Arvan Circular Cliff Shrine Arena (radius 15.0m, 6 Ink Anchor Pillars!) ---
	var arena_body := StaticBody3D.new()
	arena_body.name = "Zone7_ArvanCircularArena"
	arena_body.collision_layer = LAYER_TERRAIN
	arena_body.collision_mask = 0
	arena_body.position = Vector3(0.0, 0.0, -46.0)
	var a_mi := MeshInstance3D.new()
	a_mi.mesh = InkMeshBuilder.build_shrine_circular_arena_mesh(15.0)
	a_mi.material_override = stone_mat
	arena_body.add_child(a_mi)
	var a_col := CollisionShape3D.new()
	var a_cyl := CylinderShape3D.new()
	a_cyl.radius = 15.0
	a_cyl.height = 1.0
	a_col.shape = a_cyl
	a_col.position = Vector3(0.0, -0.5, 0.0)
	arena_body.add_child(a_col)
	terrain_root.add_child(arena_body)

	var p_angles: Array[float] = [-155.0, -115.0, -65.0, -25.0, 30.0, 150.0]
	for pi: int in range(p_angles.size()):
		var ang: float = deg_to_rad(p_angles[pi])
		var p_pos := Vector3(cos(ang) * 12.2, 0.0, -46.0 + sin(ang) * 12.2)
		_add_cover_pillar(terrain_root, cover_pillars, p_pos, 0.72 + float(pi % 2) * 0.24, stone_mat)

	# --- Checkpoints, Travel Portal, Side Quests (100% legacy coordinates preserved) ---
	_add_checkpoint(interact_root, checkpoints, interactables, "teravin", "entry", Vector3(5.0, 0.0, 10.5), stone_mat, seal_mat)
	_add_checkpoint(interact_root, checkpoints, interactables, "teravin", "boss_gate", Vector3(4.8, 0.0, -28.0), stone_mat, seal_mat)
	_add_travel_portal(interact_root, portals, interactables, "teravin", Vector3(-6.2, 0.0, 12.0), stone_mat, seal_mat)

	var lantern_mesh: ArrayMesh = InkMeshBuilder.build_lantern_mesh()
	_add_side_quest_node(interact_root, side_quest_nodes, interactables, meta, 0, Vector3(-6.8, 0.0, 5.5), lantern_mesh, stone_mat, seal_mat, healed_seal_mat, is_healed)
	_add_side_quest_node(interact_root, side_quest_nodes, interactables, meta, 1, Vector3(9.8, 0.3, -5.5), lantern_mesh, stone_mat, seal_mat, healed_seal_mat, is_healed)
	_add_side_quest_node(interact_root, side_quest_nodes, interactables, meta, 2, Vector3(-11.2, 0.3, -19.8), lantern_mesh, stone_mat, seal_mat, healed_seal_mat, is_healed)

	# --- Tactical Mixed Enemies using the 6 canonical REFORGED families ---
	_spawn_roadside_enemy("hollow_warrior", enemies_root, Vector3(-2.6, 0.2, -6.5), player_ref, is_healed, enemies)
	_spawn_roadside_enemy("ink_hunter", enemies_root, Vector3(2.8, 0.2, -8.5), player_ref, is_healed, enemies)
	_spawn_roadside_enemy("wind_sentinel", enemies_root, Vector3(3.0, 0.2, -22.5), player_ref, is_healed, enemies)
	_spawn_roadside_enemy("broken_guardian", enemies_root, Vector3(-1.2, 0.2, -26.0), player_ref, is_healed, enemies)
	_spawn_roadside_enemy("corrupted_spirit", enemies_root, Vector3(4.2, 0.8, -26.8), player_ref, is_healed, enemies)

	# --- Ultra-Low Draw-Call MultiMesh Vegetation, Rocks, Wind Grass & Leaves ---
	var pine_parts: Dictionary = InkMeshBuilder.build_pine_variant_parts(101, 5.6, 1.15)
	var pine_trunk_mat: ShaderMaterial = InkMeshBuilder.make_env_material(Color("#3a3631"), Color("#2f343a"), paper_col, 88.0, 2.0, 0.05, true)
	var pine_leaf_mat: ShaderMaterial = InkMeshBuilder.make_env_material(Color("#2d4036"), Color("#496354"), paper_col, 88.0, 1.0, 0.24, true)
	var rock_xforms: Array[Transform3D] = []
	var pine_xforms: Array[Transform3D] = []
	var pine_spots: Array[Vector3] = [
		Vector3(-9.5, 0.0, 12.2), Vector3(9.5, 0.0, 11.4), Vector3(-8.4, 0.0, 2.6),
		Vector3(8.6, 0.0, 1.8), Vector3(-7.4, 0.0, -4.0), Vector3(13.2, 0.3, -4.5),
		Vector3(-12.4, 0.2, -16.5), Vector3(8.2, 0.0, -22.5), Vector3(-8.4, 0.0, -26.5),
		Vector3(-13.8, -0.4, -39.5), Vector3(13.8, -0.4, -40.5), Vector3(-13.2, -0.5, -54.5),
		Vector3(13.2, -0.5, -54.5),
	]
	for i: int in range(pine_spots.size()):
		var sc: float = 0.92 + float(i % 3) * 0.16
		pine_xforms.append(Transform3D(Basis(Vector3.UP, float(i) * 1.32).scaled(Vector3(sc, sc, sc)), pine_spots[i]))
		rock_xforms.append(Transform3D(Basis(Vector3.UP, float(i) * 0.85).scaled(Vector3(1.25, 0.90, 1.15)), pine_spots[i] + Vector3(1.5 * (1.0 if i % 2 == 0 else -1.0), -0.15, 1.2)))
	_scatter_multimesh(props_root, "TeravinPineTrunks", pine_parts["trunk"], pine_trunk_mat, pine_xforms, 86.0)
	_scatter_multimesh(props_root, "TeravinPineCanopies", pine_parts["needles"], pine_leaf_mat, pine_xforms, 86.0)
	_scatter_multimesh(props_root, "TeravinRocks", InkMeshBuilder.build_organic_rock_mesh(102), stone_mat, rock_xforms, 72.0)

	# Swaying calligraphic grass tufts + drifting pine needle leaves (2 Draw Calls total!)
	var rng := RandomNumberGenerator.new()
	rng.seed = 202607
	var grass_xf: Array[Transform3D] = []
	for gi: int in range(36):
		var gz: float = rng.randf_range(-30.0, 15.0)
		if gz < -12.8 and gz > -19.8:
			continue
		var gx: float = rng.randf_range(-6.8, 6.8)
		if absf(gx) < 2.2:
			gx += 2.6 if gx >= 0.0 else -2.6
		grass_xf.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.8, 1.35)), Vector3(gx, 0.0, gz)))
	_scatter_multimesh(props_root, "TeravinWindGrass", InkMeshBuilder.build_wind_grass_blade_mesh(), pine_leaf_mat, grass_xf, 48.0)

	var leaf_xf: Array[Transform3D] = []
	for li: int in range(32):
		leaf_xf.append(Transform3D(Basis.from_euler(Vector3(rng.randf() * TAU, rng.randf() * TAU, rng.randf() * TAU)), Vector3(rng.randf_range(-11.0, 11.0), rng.randf_range(1.2, 6.2), rng.randf_range(-42.0, 14.0))))
	_scatter_multimesh(props_root, "TeravinFloatingLeaves", InkMeshBuilder.build_falling_leaf_mesh(), pine_leaf_mat, leaf_xf, 56.0)

	# Layered valley fog cards (stylized_ink_fog.gdshader — lightweight quad mist cards!)
	var fog_q := QuadMesh.new()
	fog_q.size = Vector2(1.0, 1.0)
	var fog_mat: ShaderMaterial = InkMeshBuilder.make_fog_material(0.32, 0.018, 1.5, paper_col)
	var fog_specs: Array = [
		[Vector3(0.0, -2.2, -16.2), Vector3(-22.0, 0.0, 0.0), Vector3(38.0, 12.0, 1.0)],
		[Vector3(0.0, -1.8, -62.0), Vector3(0.0, 0.0, 0.0), Vector3(68.0, 18.0, 1.0)],
		[Vector3(-18.0, 1.5, -36.0), Vector3(0.0, 18.0, 0.0), Vector3(52.0, 16.0, 1.0)],
		[Vector3(18.0, 1.5, -38.0), Vector3(0.0, -18.0, 0.0), Vector3(52.0, 16.0, 1.0)],
	]
	for fi: int in range(fog_specs.size()):
		var fm := MeshInstance3D.new()
		fm.name = "TeravinFogBand_%d" % fi
		fm.mesh = fog_q
		fm.material_override = fog_mat
		fm.position = fog_specs[fi][0] as Vector3
		fm.rotation_degrees = fog_specs[fi][1] as Vector3
		fm.scale = fog_specs[fi][2] as Vector3
		fm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		props_root.add_child(fm)


static func _build_drazora(
	terrain_root: Node3D,
	props_root: Node3D,
	interact_root: Node3D,
	enemies_root: Node3D,
	env_mat: Material,
	stone_mat: Material,
	accent_mat: Material,
	seal_mat: Material,
	healed_seal_mat: Material,
	is_healed: bool,
	player_ref: Node3D,
	meta: Dictionary,
	anchors: Array,
	_forbidden_zones: Array,
	enemies: Array,
	checkpoints: Array,
	interactables: Array,
	portals: Array,
	side_quest_nodes: Array
) -> void:
	_add_terrace(terrain_root, "CliffEntry", Vector3(0.0, -0.5, 9.0), Vector3(16.0, 1.4, 14.0), env_mat)
	_add_terrace(terrain_root, "IslandA", Vector3(0.0, -0.2, -9.0), Vector3(13.0, 1.4, 10.0), env_mat)
	_add_terrace(terrain_root, "HermitOverlook", Vector3(-16.0, 0.4, -10.0), Vector3(10.0, 1.4, 10.0), stone_mat)
	_add_terrace(terrain_root, "IslandB", Vector3(0.0, 0.2, -26.5), Vector3(13.0, 1.4, 11.0), env_mat)
	_add_terrace(terrain_root, "ValzarFrontCliff", Vector3(0.0, 0.5, -42.5), Vector3(16.0, 1.6, 10.0), stone_mat)
	_add_terrace(terrain_root, "ValzarBossCliff", Vector3(0.0, 0.5, -58.5), Vector3(22.0, 1.6, 16.0), stone_mat)

	_add_anchor_pair(props_root, anchors, Vector3(0.0, 0.2, 2.2), Vector3(0.0, 0.4, -4.0), stone_mat, seal_mat)
	_add_anchor_pair(props_root, anchors, Vector3(-6.2, 0.4, -9.5), Vector3(-11.2, 0.9, -9.5), stone_mat, seal_mat)
	_add_anchor_pair(props_root, anchors, Vector3(0.0, 0.5, -14.0), Vector3(0.0, 0.8, -21.0), stone_mat, seal_mat)
	_add_anchor_pair(props_root, anchors, Vector3(0.0, 1.2, -47.2), Vector3(0.0, 1.2, -51.0), stone_mat, seal_mat)
	_add_anchor_pair(props_root, anchors, Vector3(0.0, 0.9, -31.8), Vector3(0.0, 1.2, -37.5), stone_mat, seal_mat)

	var pavilion_arch := MeshInstance3D.new()
	pavilion_arch.name = "HermitPavilionArch"
	pavilion_arch.mesh = InkMeshBuilder.build_torii_arch_mesh(4.2, 3.8)
	pavilion_arch.material_override = accent_mat
	pavilion_arch.position = Vector3(-16.0, 1.1, -12.5)
	props_root.add_child(pavilion_arch)

	_add_checkpoint(interact_root, checkpoints, interactables, "drazora", "entry", Vector3(4.5, 0.2, 10.5), stone_mat, seal_mat)
	_add_checkpoint(interact_root, checkpoints, interactables, "drazora", "boss_gate", Vector3(5.2, 1.3, -41.5), stone_mat, seal_mat)
	_add_travel_portal(interact_root, portals, interactables, "drazora", Vector3(-5.8, 0.2, 12.2), stone_mat, seal_mat)

	var lantern_mesh: ArrayMesh = InkMeshBuilder.build_lantern_mesh()
	_add_side_quest_node(interact_root, side_quest_nodes, interactables, meta, 0, Vector3(-16.0, 1.1, -10.0), lantern_mesh, stone_mat, seal_mat, healed_seal_mat, is_healed)
	_add_side_quest_node(interact_root, side_quest_nodes, interactables, meta, 1, Vector3(-13.5, 1.1, -7.0), lantern_mesh, stone_mat, seal_mat, healed_seal_mat, is_healed)
	_add_side_quest_node(interact_root, side_quest_nodes, interactables, meta, 2, Vector3(-18.2, 1.1, -7.2), lantern_mesh, stone_mat, seal_mat, healed_seal_mat, is_healed)

	_spawn_roadside_enemy("gale_archer", enemies_root, Vector3(3.0, 0.8, -8.5), player_ref, is_healed, enemies)
	_spawn_roadside_enemy("seal_guard", enemies_root, Vector3(-1.5, 1.1, -26.0), player_ref, is_healed, enemies)

	var rock_xforms: Array[Transform3D] = []
	var pine_xforms: Array[Transform3D] = []
	var spots: Array[Vector3] = [
		Vector3(-7.5, 0.2, 13.0), Vector3(7.5, 0.2, 6.0), Vector3(5.8, 0.5, -11.5),
		Vector3(-5.5, 0.9, -28.0), Vector3(6.8, 1.3, -44.0), Vector3(-9.5, 1.3, -62.0),
		Vector3(9.5, 1.3, -62.0), Vector3(-19.5, 1.1, -13.5),
	]
	for i: int in range(spots.size()):
		rock_xforms.append(Transform3D(Basis(Vector3.UP, float(i) * 0.9).scaled(Vector3(1.5, 1.2, 1.4)), spots[i]))
		if i % 2 == 0:
			pine_xforms.append(Transform3D(Basis(Vector3.UP, float(i) * 1.4), spots[i] + Vector3(0.0, 0.2, -1.8)))
	_scatter_multimesh(props_root, "DrazoraRocks", InkMeshBuilder.build_organic_rock_mesh(201), stone_mat, rock_xforms, 72.0)
	_scatter_multimesh(props_root, "DrazoraPines", InkMeshBuilder.build_gnarled_pine_mesh(202), accent_mat, pine_xforms, 74.0)


static func _build_noxil(
	terrain_root: Node3D,
	props_root: Node3D,
	interact_root: Node3D,
	enemies_root: Node3D,
	dynamics: RealmDynamics,
	env_mat: Material,
	stone_mat: Material,
	accent_mat: Material,
	seal_mat: Material,
	healed_seal_mat: Material,
	is_healed: bool,
	player_ref: Node3D,
	meta: Dictionary,
	anchors: Array,
	forbidden_zones: Array,
	enemies: Array,
	checkpoints: Array,
	interactables: Array,
	portals: Array,
	side_quest_nodes: Array
) -> void:
	_add_terrace(terrain_root, "NoxilEntry", Vector3(0.0, -0.5, 9.0), Vector3(18.0, 1.0, 14.0), env_mat)
	_add_terrace(terrain_root, "BambooHollow", Vector3(0.0, -0.5, -13.0), Vector3(20.0, 1.0, 30.0), env_mat)
	_add_terrace(terrain_root, "NothirEclipseArena", Vector3(0.0, -0.5, -48.0), Vector3(24.0, 1.0, 24.0), stone_mat)
	_add_ramp(terrain_root, "HollowCauseway", Vector3(0.0, 0.0, -28.0), Vector3(0.0, 0.0, -36.0), 8.0, 0.8, stone_mat)

	_add_anchor_pair(props_root, anchors, Vector3(-7.0, 0.0, -18.0), Vector3(-13.0, 0.0, -18.0), stone_mat, seal_mat)
	_add_terrace(terrain_root, "MirrorAlcove", Vector3(-17.0, -0.5, -18.0), Vector3(8.5, 1.0, 8.5), stone_mat)

	if not is_healed:
		forbidden_zones.append({"center": Vector3(0.0, 0.0, -16.0), "radius": 4.2})
		var obelisk := MeshInstance3D.new()
		obelisk.name = "EclipseSuppressionObelisk"
		obelisk.mesh = InkMeshBuilder.build_ruined_pillar_mesh(1.0)
		obelisk.material_override = seal_mat
		obelisk.position = Vector3(0.0, 0.0, -16.0)
		props_root.add_child(obelisk)
		dynamics.pulse_meshes.append(obelisk)

	_add_checkpoint(interact_root, checkpoints, interactables, "noxil", "entry", Vector3(5.2, 0.0, 10.5), stone_mat, seal_mat)
	_add_checkpoint(interact_root, checkpoints, interactables, "noxil", "boss_gate", Vector3(4.5, 0.0, -31.0), stone_mat, seal_mat)
	_add_travel_portal(interact_root, portals, interactables, "noxil", Vector3(-6.0, 0.0, 12.0), stone_mat, seal_mat)

	var mirror_mesh: ArrayMesh = InkMeshBuilder.build_lantern_mesh()
	_add_side_quest_node(interact_root, side_quest_nodes, interactables, meta, 0, Vector3(6.8, 0.0, -6.0), mirror_mesh, stone_mat, seal_mat, healed_seal_mat, is_healed)
	_add_side_quest_node(interact_root, side_quest_nodes, interactables, meta, 1, Vector3(-17.0, 0.0, -18.0), mirror_mesh, stone_mat, seal_mat, healed_seal_mat, is_healed)
	_add_side_quest_node(interact_root, side_quest_nodes, interactables, meta, 2, Vector3(6.4, 0.0, -23.5), mirror_mesh, stone_mat, seal_mat, healed_seal_mat, is_healed)

	_spawn_roadside_enemy("eclipse_wisp", enemies_root, Vector3(3.2, 0.6, -11.0), player_ref, is_healed, enemies)
	_spawn_roadside_enemy("ink_stalker", enemies_root, Vector3(-3.4, 0.2, -21.0), player_ref, is_healed, enemies)

	var bamboo_xforms: Array[Transform3D] = []
	for i: int in range(20):
		var side: float = -1.0 if (i % 2 == 0) else 1.0
		var z_pos: float = 10.0 - float(i) * 3.1
		var x_pos: float = side * (8.6 + float((i * 5) % 4) * 1.1)
		var b := Basis(Vector3.UP, float(i) * 0.72).scaled(Vector3.ONE * (1.0 + float(i % 3) * 0.2))
		bamboo_xforms.append(Transform3D(b, Vector3(x_pos, 0.0, z_pos)))
	_scatter_multimesh(props_root, "NoxilBamboo", InkMeshBuilder.build_bamboo_cluster_mesh(301), accent_mat, bamboo_xforms, 66.0)


static func _build_silora(
	terrain_root: Node3D,
	props_root: Node3D,
	interact_root: Node3D,
	enemies_root: Node3D,
	dynamics: RealmDynamics,
	env_mat: Material,
	stone_mat: Material,
	accent_mat: Material,
	seal_mat: Material,
	healed_seal_mat: Material,
	is_healed: bool,
	player_ref: Node3D,
	meta: Dictionary,
	anchors: Array,
	_forbidden_zones: Array,
	enemies: Array,
	checkpoints: Array,
	interactables: Array,
	portals: Array,
	side_quest_nodes: Array,
	cover_pillars: Array
) -> void:
	_add_terrace(terrain_root, "LotusEntry", Vector3(0.0, -0.5, 9.0), Vector3(18.0, 1.0, 14.0), env_mat)
	_add_terrace(terrain_root, "WaterStep1", Vector3(0.0, -0.35, -7.0), Vector3(18.0, 1.0, 16.0), env_mat)
	_add_terrace(terrain_root, "WaterStep2", Vector3(0.0, -0.2, -25.0), Vector3(18.0, 1.0, 14.0), env_mat)
	_add_terrace(terrain_root, "IlarionTerraceArena", Vector3(0.0, -0.1, -48.0), Vector3(26.0, 1.0, 26.0), stone_mat)
	_add_ramp(terrain_root, "SiloraStepA", Vector3(0.0, 0.0, 2.0), Vector3(0.0, 0.15, 0.5), 8.0, 0.6, stone_mat)
	_add_ramp(terrain_root, "SiloraStepB", Vector3(0.0, 0.15, -15.0), Vector3(0.0, 0.3, -18.0), 8.0, 0.6, stone_mat)
	_add_ramp(terrain_root, "SiloraStepC", Vector3(0.0, 0.3, -32.0), Vector3(0.0, 0.4, -35.0), 8.5, 0.6, stone_mat)

	_add_anchor_pair(props_root, anchors, Vector3(8.4, 0.2, -8.0), Vector3(13.8, 0.3, -8.0), stone_mat, seal_mat)
	_add_terrace(terrain_root, "ReedIslet", Vector3(17.5, -0.2, -8.0), Vector3(8.0, 1.0, 8.0), stone_mat)

	var pillar_spots: Array[Vector3] = [
		Vector3(-4.2, 0.15, -8.0), Vector3(4.2, 0.15, -11.5),
		Vector3(-3.8, 0.3, -24.5), Vector3(3.8, 0.3, -27.5),
		Vector3(-6.2, 0.4, -43.0), Vector3(6.2, 0.4, -43.0),
		Vector3(-5.8, 0.4, -52.5), Vector3(5.8, 0.4, -52.5),
	]
	for i: int in range(pillar_spots.size()):
		_add_cover_pillar(terrain_root, cover_pillars, pillar_spots[i], 0.78 + float(i % 2) * 0.18, stone_mat)

	for g: int in range(3):
		var ribbon := MeshInstance3D.new()
		var plane := PlaneMesh.new()
		plane.size = Vector2(24.0, 0.55)
		ribbon.mesh = plane
		ribbon.material_override = accent_mat
		ribbon.position = Vector3(0.0, 1.45 + float(g) * 0.5, -34.0 + float(g) * 3.8)
		ribbon.rotation_degrees = Vector3(25.0, 0.0, 0.0)
		ribbon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		props_root.add_child(ribbon)
		dynamics.gale_ribbons.append(ribbon)

	_add_checkpoint(interact_root, checkpoints, interactables, "silora", "entry", Vector3(5.0, 0.0, 10.5), stone_mat, seal_mat)
	_add_checkpoint(interact_root, checkpoints, interactables, "silora", "boss_gate", Vector3(5.0, 0.3, -30.5), stone_mat, seal_mat)
	_add_travel_portal(interact_root, portals, interactables, "silora", Vector3(-6.0, 0.0, 12.0), stone_mat, seal_mat)

	var reed_mesh: ArrayMesh = InkMeshBuilder.build_organic_rock_mesh(405, Vector3(0.7, 1.4, 0.7))
	_add_side_quest_node(interact_root, side_quest_nodes, interactables, meta, 0, Vector3(-7.0, 0.15, -5.0), reed_mesh, stone_mat, seal_mat, healed_seal_mat, is_healed)
	_add_side_quest_node(interact_root, side_quest_nodes, interactables, meta, 1, Vector3(17.5, 0.3, -8.0), reed_mesh, stone_mat, seal_mat, healed_seal_mat, is_healed)
	_add_side_quest_node(interact_root, side_quest_nodes, interactables, meta, 2, Vector3(-6.5, 0.3, -26.0), reed_mesh, stone_mat, seal_mat, healed_seal_mat, is_healed)

	_spawn_roadside_enemy("gale_archer", enemies_root, Vector3(0.0, 0.35, -10.5), player_ref, is_healed, enemies)
	_spawn_roadside_enemy("eclipse_wisp", enemies_root, Vector3(1.8, 0.65, -24.0), player_ref, is_healed, enemies)

	var bamboo_xforms: Array[Transform3D] = []
	for i: int in range(14):
		var side: float = -1.0 if (i % 2 == 0) else 1.0
		bamboo_xforms.append(Transform3D(Basis(Vector3.UP, float(i) * 0.9), Vector3(side * 10.5, -0.2, 6.0 - float(i) * 4.5)))
	_scatter_multimesh(props_root, "SiloraReeds", InkMeshBuilder.build_bamboo_cluster_mesh(401), accent_mat, bamboo_xforms, 68.0)


static func _build_ignar(
	terrain_root: Node3D,
	props_root: Node3D,
	interact_root: Node3D,
	enemies_root: Node3D,
	dynamics: RealmDynamics,
	env_mat: Material,
	stone_mat: Material,
	accent_mat: Material,
	seal_mat: Material,
	healed_seal_mat: Material,
	is_healed: bool,
	player_ref: Node3D,
	meta: Dictionary,
	anchors: Array,
	_forbidden_zones: Array,
	enemies: Array,
	checkpoints: Array,
	interactables: Array,
	portals: Array,
	side_quest_nodes: Array
) -> void:
	_add_terrace(terrain_root, "CalderaEntry", Vector3(0.0, -0.5, 9.0), Vector3(18.0, 1.2, 14.0), env_mat)
	_add_terrace(terrain_root, "AshRidge", Vector3(0.0, -0.1, -9.0), Vector3(14.0, 1.2, 18.0), env_mat)
	_add_terrace(terrain_root, "KilnApproach", Vector3(0.0, 0.2, -29.0), Vector3(16.0, 1.2, 12.0), stone_mat)
	_add_terrace(terrain_root, "KalithCalderaArena", Vector3(0.0, 0.3, -50.0), Vector3(26.0, 1.2, 24.0), stone_mat)
	_add_ramp(terrain_root, "AshAscent", Vector3(0.0, 0.1, 2.0), Vector3(0.0, 0.5, 0.0), 8.0, 0.8, stone_mat)
	_add_ramp(terrain_root, "CalderaSpan", Vector3(0.0, 0.8, -35.0), Vector3(0.0, 0.9, -38.0), 8.0, 0.8, stone_mat)

	_add_anchor_pair(props_root, anchors, Vector3(0.0, 0.5, -17.8), Vector3(0.0, 0.8, -23.0), stone_mat, seal_mat)

	for f: int in range(4):
		var fissure := MeshInstance3D.new()
		var plane := PlaneMesh.new()
		plane.size = Vector2(3.8, 0.65)
		fissure.mesh = plane
		fissure.material_override = healed_seal_mat if is_healed else seal_mat
		fissure.position = Vector3((-3.5 if f % 2 == 0 else 3.5), 0.54, -4.0 - float(f) * 9.5)
		fissure.rotation.y = 0.35 if f % 2 == 0 else -0.45
		props_root.add_child(fissure)
		dynamics.pulse_meshes.append(fissure)

	_add_checkpoint(interact_root, checkpoints, interactables, "ignar", "entry", Vector3(5.0, 0.1, 10.5), stone_mat, seal_mat)
	_add_checkpoint(interact_root, checkpoints, interactables, "ignar", "boss_gate", Vector3(5.2, 0.8, -31.5), stone_mat, seal_mat)
	_add_travel_portal(interact_root, portals, interactables, "ignar", Vector3(-6.0, 0.1, 12.0), stone_mat, seal_mat)

	var kiln_mesh: ArrayMesh = InkMeshBuilder.build_lantern_mesh()
	_add_side_quest_node(interact_root, side_quest_nodes, interactables, meta, 0, Vector3(-5.8, 0.5, -5.0), kiln_mesh, stone_mat, seal_mat, healed_seal_mat, is_healed)
	_add_side_quest_node(interact_root, side_quest_nodes, interactables, meta, 1, Vector3(5.6, 0.5, -14.0), kiln_mesh, stone_mat, seal_mat, healed_seal_mat, is_healed)
	_add_side_quest_node(interact_root, side_quest_nodes, interactables, meta, 2, Vector3(-6.0, 0.8, -28.0), kiln_mesh, stone_mat, seal_mat, healed_seal_mat, is_healed)

	_spawn_roadside_enemy("seal_guard", enemies_root, Vector3(0.0, 0.7, -10.5), player_ref, is_healed, enemies)
	_spawn_roadside_enemy("ink_stalker", enemies_root, Vector3(-2.8, 1.0, -27.5), player_ref, is_healed, enemies)

	var rock_xforms: Array[Transform3D] = []
	for i: int in range(14):
		var side: float = -1.0 if (i % 2 == 0) else 1.0
		var b := Basis(Vector3.UP, float(i) * 1.1).scaled(Vector3(1.6, 1.9, 1.5))
		rock_xforms.append(Transform3D(b, Vector3(side * (9.5 + float(i % 3) * 1.4), 0.2, 8.0 - float(i) * 4.8)))
	_scatter_multimesh(props_root, "IgnarBasaltRocks", InkMeshBuilder.build_organic_rock_mesh(501), accent_mat, rock_xforms, 72.0)


static func _build_blovin(
	terrain_root: Node3D,
	props_root: Node3D,
	interact_root: Node3D,
	enemies_root: Node3D,
	env_mat: Material,
	stone_mat: Material,
	accent_mat: Material,
	seal_mat: Material,
	healed_seal_mat: Material,
	is_healed: bool,
	player_ref: Node3D,
	meta: Dictionary,
	anchors: Array,
	_forbidden_zones: Array,
	enemies: Array,
	checkpoints: Array,
	interactables: Array,
	portals: Array,
	side_quest_nodes: Array
) -> void:
	_add_terrace(terrain_root, "FrostEntry", Vector3(0.0, -0.5, 9.0), Vector3(18.0, 1.0, 14.0), env_mat)
	_add_terrace(terrain_root, "IceRidgeA", Vector3(0.0, 0.0, -8.5), Vector3(13.0, 1.0, 17.0), env_mat)
	_add_terrace(terrain_root, "IceRidgeB", Vector3(0.0, 0.5, -28.0), Vector3(14.0, 1.0, 12.0), env_mat)
	_add_terrace(terrain_root, "MorvanFrostArena", Vector3(0.0, 0.7, -52.0), Vector3(26.0, 1.0, 26.0), stone_mat)
	_add_ramp(terrain_root, "SnowRampA", Vector3(0.0, 0.0, 2.0), Vector3(0.0, 0.5, 0.0), 8.0, 0.7, stone_mat)
	_add_ramp(terrain_root, "SnowRampB", Vector3(0.0, 1.0, -34.0), Vector3(0.0, 1.2, -39.0), 8.0, 0.7, stone_mat)

	_add_anchor_pair(props_root, anchors, Vector3(0.0, 0.5, -16.8), Vector3(0.0, 1.0, -22.2), stone_mat, seal_mat)
	_add_anchor_pair(props_root, anchors, Vector3(-4.5, 1.2, -46.0), Vector3(4.5, 1.2, -46.0), stone_mat, seal_mat)

	_add_checkpoint(interact_root, checkpoints, interactables, "blovin", "entry", Vector3(5.0, 0.0, 10.5), stone_mat, seal_mat)
	_add_checkpoint(interact_root, checkpoints, interactables, "blovin", "boss_gate", Vector3(5.0, 1.0, -31.0), stone_mat, seal_mat)
	_add_travel_portal(interact_root, portals, interactables, "blovin", Vector3(-6.0, 0.0, 12.0), stone_mat, seal_mat)

	var cairn_mesh: ArrayMesh = InkMeshBuilder.build_organic_rock_mesh(603, Vector3(0.8, 1.5, 0.8))
	_add_side_quest_node(interact_root, side_quest_nodes, interactables, meta, 0, Vector3(-5.2, 0.5, -4.5), cairn_mesh, stone_mat, seal_mat, healed_seal_mat, is_healed)
	_add_side_quest_node(interact_root, side_quest_nodes, interactables, meta, 1, Vector3(5.2, 0.5, -13.5), cairn_mesh, stone_mat, seal_mat, healed_seal_mat, is_healed)
	_add_side_quest_node(interact_root, side_quest_nodes, interactables, meta, 2, Vector3(-5.5, 1.0, -27.5), cairn_mesh, stone_mat, seal_mat, healed_seal_mat, is_healed)

	_spawn_roadside_enemy("seal_guard", enemies_root, Vector3(1.5, 0.7, -9.5), player_ref, is_healed, enemies)
	_spawn_roadside_enemy("gale_archer", enemies_root, Vector3(-2.4, 1.2, -26.5), player_ref, is_healed, enemies)

	var pine_xforms: Array[Transform3D] = []
	for i: int in range(12):
		var side: float = -1.0 if (i % 2 == 0) else 1.0
		pine_xforms.append(Transform3D(Basis(Vector3.UP, float(i) * 1.3), Vector3(side * 9.8, 0.3, 8.0 - float(i) * 5.2)))
	_scatter_multimesh(props_root, "BlovinSnowPines", InkMeshBuilder.build_gnarled_pine_mesh(601), accent_mat, pine_xforms, 74.0)


static func _build_anivora(
	terrain_root: Node3D,
	props_root: Node3D,
	interact_root: Node3D,
	enemies_root: Node3D,
	env_mat: Material,
	stone_mat: Material,
	accent_mat: Material,
	seal_mat: Material,
	healed_seal_mat: Material,
	is_healed: bool,
	player_ref: Node3D,
	meta: Dictionary,
	anchors: Array,
	_forbidden_zones: Array,
	enemies: Array,
	checkpoints: Array,
	interactables: Array,
	portals: Array,
	side_quest_nodes: Array,
	cover_pillars: Array
) -> void:
	_add_terrace(terrain_root, "VillageGateTerrace", Vector3(0.0, -0.5, 9.0), Vector3(18.0, 1.0, 14.0), env_mat)
	_add_terrace(terrain_root, "RuinedVillageLane", Vector3(0.0, -0.5, -14.0), Vector3(22.0, 1.0, 32.0), env_mat)
	_add_terrace(terrain_root, "AnivoraSquareArena", Vector3(0.0, -0.5, -50.0), Vector3(28.0, 1.0, 26.0), stone_mat)
	_add_ramp(terrain_root, "VillageSquarePath", Vector3(0.0, 0.0, -30.0), Vector3(0.0, 0.0, -37.0), 9.0, 0.8, stone_mat)

	_add_anchor_pair(props_root, anchors, Vector3(-9.5, 0.0, -14.0), Vector3(-15.0, 0.0, -14.0), stone_mat, seal_mat)
	_add_terrace(terrain_root, "ChildhoodHearth", Vector3(-19.5, -0.5, -14.0), Vector3(9.0, 1.0, 9.0), stone_mat)

	for a: int in range(3):
		var ruin_arch := MeshInstance3D.new()
		ruin_arch.name = "RuinedVillageArch_%d" % a
		ruin_arch.mesh = InkMeshBuilder.build_torii_arch_mesh(4.8, 4.1)
		ruin_arch.material_override = stone_mat
		ruin_arch.position = Vector3(0.0, 0.0, 1.0 - float(a) * 14.5)
		ruin_arch.rotation_degrees = Vector3(0.0, 0.0, (-3.0 if a == 1 else 2.0))
		props_root.add_child(ruin_arch)

	_add_cover_pillar(terrain_root, cover_pillars, Vector3(-6.8, 0.0, -8.5), 0.65, stone_mat)
	_add_cover_pillar(terrain_root, cover_pillars, Vector3(6.8, 0.0, -19.5), 0.72, stone_mat)

	var watcher_ridge := _add_terrace(terrain_root, "WatcherRidge", Vector3(16.0, 3.2, -16.0), Vector3(6.0, 1.0, 6.0), stone_mat)
	var watcher := MeshInstance3D.new()
	watcher.name = "MaskedWatcherLandmark"
	watcher.mesh = InkMeshBuilder.build_sculpted_fighter_mesh(2.05, 0.64, false, false, true)
	watcher.material_override = accent_mat
	watcher.position = Vector3(0.0, 0.5, 0.0)
	watcher.rotation_degrees = Vector3(0.0, -90.0, 0.0)
	watcher_ridge.add_child(watcher)

	_add_checkpoint(interact_root, checkpoints, interactables, "anivora", "entry", Vector3(5.0, 0.0, 10.5), stone_mat, seal_mat)
	_add_checkpoint(interact_root, checkpoints, interactables, "anivora", "boss_gate", Vector3(5.5, 0.0, -32.0), stone_mat, seal_mat)
	_add_travel_portal(interact_root, portals, interactables, "anivora", Vector3(-6.0, 0.0, 12.0), stone_mat, seal_mat)

	var shrine_mesh: ArrayMesh = InkMeshBuilder.build_lantern_mesh()
	_add_side_quest_node(interact_root, side_quest_nodes, interactables, meta, 0, Vector3(-7.4, 0.0, -4.0), shrine_mesh, stone_mat, seal_mat, healed_seal_mat, is_healed)
	_add_side_quest_node(interact_root, side_quest_nodes, interactables, meta, 1, Vector3(-19.5, 0.0, -14.0), shrine_mesh, stone_mat, seal_mat, healed_seal_mat, is_healed)
	_add_side_quest_node(interact_root, side_quest_nodes, interactables, meta, 2, Vector3(7.4, 0.0, -24.0), shrine_mesh, stone_mat, seal_mat, healed_seal_mat, is_healed)

	_spawn_roadside_enemy("ink_stalker", enemies_root, Vector3(-3.0, 0.2, -10.5), player_ref, is_healed, enemies)
	_spawn_roadside_enemy("eclipse_wisp", enemies_root, Vector3(3.2, 0.6, -21.5), player_ref, is_healed, enemies)

	var rock_xforms: Array[Transform3D] = []
	for i: int in range(12):
		var side: float = -1.0 if (i % 2 == 0) else 1.0
		rock_xforms.append(Transform3D(Basis(Vector3.UP, float(i) * 0.7), Vector3(side * 10.6, 0.0, 4.0 - float(i) * 5.0)))
	_scatter_multimesh(props_root, "AnivoraRuinStones", InkMeshBuilder.build_organic_rock_mesh(701), stone_mat, rock_xforms, 68.0)


static func _build_mekavor(
	terrain_root: Node3D,
	props_root: Node3D,
	interact_root: Node3D,
	enemies_root: Node3D,
	dynamics: RealmDynamics,
	env_mat: Material,
	stone_mat: Material,
	accent_mat: Material,
	seal_mat: Material,
	healed_seal_mat: Material,
	is_healed: bool,
	player_ref: Node3D,
	meta: Dictionary,
	anchors: Array,
	_forbidden_zones: Array,
	enemies: Array,
	checkpoints: Array,
	interactables: Array,
	portals: Array,
	side_quest_nodes: Array,
	cover_pillars: Array
) -> void:
	_add_terrace(terrain_root, "GearEntry", Vector3(0.0, -0.5, 9.0), Vector3(18.0, 1.2, 14.0), env_mat)
	_add_terrace(terrain_root, "ClockworkDeckA", Vector3(0.0, -0.1, -9.5), Vector3(16.0, 1.2, 12.0), stone_mat)
	_add_terrace(terrain_root, "ClockworkDeckB", Vector3(0.0, 0.2, -28.0), Vector3(16.0, 1.2, 12.0), stone_mat)
	_add_terrace(terrain_root, "ArkosFoundryArena", Vector3(0.0, 0.3, -52.0), Vector3(26.0, 1.2, 26.0), stone_mat)

	_add_anchor_pair(props_root, anchors, Vector3(0.0, 0.1, 2.0), Vector3(0.0, 0.5, -3.5), stone_mat, seal_mat)
	_add_anchor_pair(props_root, anchors, Vector3(0.0, 0.5, -15.5), Vector3(0.0, 0.8, -22.0), stone_mat, seal_mat)
	_add_anchor_pair(props_root, anchors, Vector3(0.0, 0.8, -34.0), Vector3(0.0, 0.9, -39.0), stone_mat, seal_mat)

	_add_cover_pillar(terrain_root, cover_pillars, Vector3(-5.0, 0.5, -9.5), 0.85, stone_mat)
	_add_cover_pillar(terrain_root, cover_pillars, Vector3(5.0, 0.8, -28.0), 0.85, stone_mat)
	_add_cover_pillar(terrain_root, cover_pillars, Vector3(-6.4, 0.9, -48.0), 0.9, stone_mat)
	_add_cover_pillar(terrain_root, cover_pillars, Vector3(6.4, 0.9, -55.0), 0.9, stone_mat)

	var ring_mesh_lg: ArrayMesh = InkMeshBuilder.build_clockwork_ring_mesh(5.5, 16)
	var ring_mesh_md: ArrayMesh = InkMeshBuilder.build_clockwork_ring_mesh(3.6, 12)
	var gear_spots: Array[Vector3] = [
		Vector3(-12.0, 0.2, -9.5), Vector3(12.0, 0.6, -28.0),
		Vector3(0.0, -0.4, -52.0), Vector3(-14.5, 1.4, -52.0), Vector3(14.5, 1.4, -52.0),
	]
	for i: int in range(gear_spots.size()):
		var gear := MeshInstance3D.new()
		gear.name = "ClockworkGear_%d" % i
		gear.mesh = ring_mesh_lg if (i % 2 == 0) else ring_mesh_md
		gear.material_override = accent_mat
		gear.position = gear_spots[i]
		props_root.add_child(gear)
		dynamics.rotating_nodes.append(gear)

	_add_checkpoint(interact_root, checkpoints, interactables, "mekavor", "entry", Vector3(5.0, 0.1, 10.5), stone_mat, seal_mat)
	_add_checkpoint(interact_root, checkpoints, interactables, "mekavor", "boss_gate", Vector3(5.4, 0.8, -31.5), stone_mat, seal_mat)
	_add_travel_portal(interact_root, portals, interactables, "mekavor", Vector3(-6.0, 0.1, 12.0), stone_mat, seal_mat)

	var cel_mesh: ArrayMesh = InkMeshBuilder.build_clockwork_ring_mesh(1.1, 8)
	_add_side_quest_node(interact_root, side_quest_nodes, interactables, meta, 0, Vector3(-6.0, 0.5, -7.0), cel_mesh, stone_mat, seal_mat, healed_seal_mat, is_healed)
	_add_side_quest_node(interact_root, side_quest_nodes, interactables, meta, 1, Vector3(6.0, 0.8, -26.0), cel_mesh, stone_mat, seal_mat, healed_seal_mat, is_healed)
	_add_side_quest_node(interact_root, side_quest_nodes, interactables, meta, 2, Vector3(-6.2, 0.8, -31.0), cel_mesh, stone_mat, seal_mat, healed_seal_mat, is_healed)

	_spawn_roadside_enemy("seal_guard", enemies_root, Vector3(2.2, 0.7, -9.5), player_ref, is_healed, enemies)
	_spawn_roadside_enemy("gale_archer", enemies_root, Vector3(-2.5, 1.0, -28.0), player_ref, is_healed, enemies)


static func _build_nihilor(
	terrain_root: Node3D,
	props_root: Node3D,
	interact_root: Node3D,
	enemies_root: Node3D,
	env_mat: Material,
	stone_mat: Material,
	accent_mat: Material,
	seal_mat: Material,
	healed_seal_mat: Material,
	is_healed: bool,
	player_ref: Node3D,
	meta: Dictionary,
	anchors: Array,
	_forbidden_zones: Array,
	enemies: Array,
	checkpoints: Array,
	interactables: Array,
	portals: Array,
	side_quest_nodes: Array,
	final_bridge_start: Vector3,
	final_bridge_end: Vector3,
	final_shrine_center: Vector3
) -> Area3D:
	_add_terrace(terrain_root, "WhitePageEntry", Vector3(0.0, -0.5, 10.0), Vector3(16.0, 1.0, 14.0), env_mat)
	_add_terrace(terrain_root, "FragmentPath", Vector3(0.0, -0.5, -8.0), Vector3(12.0, 1.0, 12.0), env_mat)
	_add_terrace(terrain_root, "Stage1DragonArena", Vector3(0.0, -0.5, -32.0), Vector3(28.0, 1.0, 28.0), stone_mat)
	_add_terrace(terrain_root, "Stage3TeacherShrine", Vector3(final_shrine_center.x, -0.5, final_shrine_center.z), Vector3(28.0, 1.0, 28.0), env_mat)

	_add_anchor_pair(props_root, anchors, Vector3(0.0, 0.0, 3.0), Vector3(0.0, 0.0, -2.0), stone_mat, seal_mat)
	_add_anchor_pair(props_root, anchors, Vector3(0.0, 0.0, -14.0), Vector3(0.0, 0.0, -18.5), stone_mat, seal_mat)
	_add_anchor_pair(props_root, anchors, final_bridge_start, final_bridge_end, stone_mat, seal_mat)

	var shrine_gate := MeshInstance3D.new()
	shrine_gate.name = "TeacherWhitePageGate"
	shrine_gate.mesh = InkMeshBuilder.build_torii_arch_mesh(6.4, 5.8)
	shrine_gate.material_override = stone_mat
	shrine_gate.position = Vector3(0.0, 0.0, final_shrine_center.z - 12.5)
	props_root.add_child(shrine_gate)

	var bridge_trigger := Area3D.new()
	bridge_trigger.name = "FinalBridgeAbyssTrigger"
	bridge_trigger.collision_layer = LAYER_INTERACTABLE
	bridge_trigger.collision_mask = 2
	bridge_trigger.position = final_bridge_start + Vector3(0.0, 0.0, 1.6)
	bridge_trigger.set_meta("interact_kind", "final_bridge")
	bridge_trigger.set_meta("bridge_start", final_bridge_start)
	bridge_trigger.set_meta("bridge_end", final_bridge_end)
	bridge_trigger.set_meta("prompt_ar", "الجسر الأخير — عبر الهاوية بالظل")
	bridge_trigger.set_meta("prompt_en", "The Final Bridge — Cross the Abyss")

	var trig_col := CollisionShape3D.new()
	var trig_sphere := SphereShape3D.new()
	trig_sphere.radius = 3.2
	trig_col.shape = trig_sphere
	bridge_trigger.add_child(trig_col)

	var seal_pedestal := MeshInstance3D.new()
	seal_pedestal.mesh = InkMeshBuilder.build_lantern_mesh()
	seal_pedestal.material_override = seal_mat
	bridge_trigger.add_child(seal_pedestal)

	interact_root.add_child(bridge_trigger)
	interactables.append(bridge_trigger)

	_add_checkpoint(interact_root, checkpoints, interactables, "nihilor", "entry", Vector3(4.8, 0.0, 11.5), stone_mat, seal_mat)
	_add_checkpoint(interact_root, checkpoints, interactables, "nihilor", "final_shrine", Vector3(6.0, 0.0, final_shrine_center.z + 10.0), stone_mat, seal_mat)
	_add_travel_portal(interact_root, portals, interactables, "nihilor", Vector3(-5.8, 0.0, 12.5), stone_mat, seal_mat)

	var echo_mesh: ArrayMesh = InkMeshBuilder.build_lantern_mesh()
	_add_side_quest_node(interact_root, side_quest_nodes, interactables, meta, 0, Vector3(-4.5, 0.0, -8.0), echo_mesh, stone_mat, seal_mat, healed_seal_mat, is_healed)
	_add_side_quest_node(interact_root, side_quest_nodes, interactables, meta, 1, Vector3(11.0, 0.0, -32.0), echo_mesh, stone_mat, seal_mat, healed_seal_mat, is_healed)
	_add_side_quest_node(interact_root, side_quest_nodes, interactables, meta, 2, Vector3(-10.5, 0.0, final_shrine_center.z + 6.0), echo_mesh, stone_mat, seal_mat, healed_seal_mat, is_healed)

	_spawn_roadside_enemy("eclipse_wisp", enemies_root, Vector3(2.4, 0.6, -8.0), player_ref, is_healed, enemies)

	var _unused_accent: Material = accent_mat
	return bridge_trigger


static func _build_nihilor_floating_fragments(parent: Node3D, paper_col: Color) -> void:
	var frag_root := Node3D.new()
	frag_root.name = "EightRealmFragments"
	parent.add_child(frag_root)

	var pine_mesh: ArrayMesh = InkMeshBuilder.build_gnarled_pine_mesh(901)
	var bamboo_mesh: ArrayMesh = InkMeshBuilder.build_bamboo_cluster_mesh(902)
	var rock_mesh: ArrayMesh = InkMeshBuilder.build_organic_rock_mesh(903)
	var gear_mesh: ArrayMesh = InkMeshBuilder.build_clockwork_ring_mesh(2.6, 10)
	var arch_mesh: ArrayMesh = InkMeshBuilder.build_torii_arch_mesh(3.2, 3.0)

	for i: int in range(8):
		var rid: String = RealmRegistry.REALM_ORDER[i]
		var rmeta: Dictionary = RealmRegistry.get_realm_meta(rid)
		# Calm parchment-blended slate/jade tinting (eliminates harsh pink/blotchy artifact!)
		var raw_w: Color = rmeta.get("wash_color", Color(0.32, 0.35, 0.38, 1.0)) as Color
		var w_col: Color = raw_w.lerp(Color("#4a4e52"), 0.55)
		var a_col: Color = w_col.lerp(paper_col, 0.42)
		var mat: ShaderMaterial = InkMeshBuilder.make_env_material(w_col, a_col, paper_col, 118.0, 3.0)

		var side: float = -1.0 if (i % 2 == 0) else 1.0
		var frag := Node3D.new()
		frag.name = "Fragment_%s" % rid
		frag.position = Vector3(side * (24.0 + float((i * 5) % 8)), 2.5 + float(i % 3) * 3.0, 2.0 - float(i) * 11.5)
		frag.rotation_degrees = Vector3(float((i % 3) - 1) * 4.0, float(i) * 38.0, float(((i + 1) % 3) - 1) * 4.0)

		var slab := MeshInstance3D.new()
		slab.mesh = _build_chamfered_terrace_mesh(Vector3(7.0, 1.2, 7.0))
		slab.material_override = mat
		slab.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		frag.add_child(slab)

		var emblem := MeshInstance3D.new()
		if i == 0 or i == 5:
			emblem.mesh = pine_mesh
		elif i == 2 or i == 3:
			emblem.mesh = bamboo_mesh
		elif i == 7:
			emblem.mesh = gear_mesh
		elif i == 6:
			emblem.mesh = arch_mesh
		else:
			emblem.mesh = rock_mesh
		emblem.material_override = mat
		emblem.position = Vector3(0.0, 0.65, 0.0)
		emblem.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		frag.add_child(emblem)

		frag_root.add_child(frag)

	var fog_q := QuadMesh.new()
	fog_q.size = Vector2(1.0, 1.0)
	var fog_mat: ShaderMaterial = InkMeshBuilder.make_fog_material(0.30, 0.014, 1.35, paper_col)
	for fi: int in range(3):
		var fm := MeshInstance3D.new()
		fm.name = "NihilorMist_%d" % fi
		fm.mesh = fog_q
		fm.material_override = fog_mat
		fm.position = Vector3(0.0, -3.5 + float(fi) * 3.8, -28.0 - float(fi) * 26.0)
		fm.scale = Vector3(72.0, 16.0, 1.0)
		fm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		frag_root.add_child(fm)
