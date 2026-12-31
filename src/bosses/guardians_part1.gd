class_name GuardiansPart1
extends RefCounted

## Factory & implementations for the 4 canonical Part I Realm Guardians:
## 1. "arvan"   (تيراڤين — أرفان حارس الريح)       -> unlocks "barrier_parry"
## 2. "valzar"  (درازورا — ڤالزار عملاق الجرف)      -> unlocks "extended_bridge"
## 3. "nothir"  (نوكسيل — نوثير ناسج الكسوف)        -> unlocks "shadow_lunge"
## 4. "ilarion" (سيلورا — إيلاريون عاصفة القصب)     -> unlocks "shadow_step"


static func spawn_guardian(
	boss_id: String,
	parent: Node3D,
	arena_center: Vector3,
	player_ref: Node3D,
	ink_caster_ref: Node3D
) -> BossBase:
	var boss: BossBase = null
	var default_realm: String = "teravin"
	match boss_id:
		"arvan":
			boss = ArvanBoss.new()
			default_realm = "teravin"
		"valzar":
			boss = ValzarBoss.new()
			default_realm = "drazora"
		"nothir":
			boss = NothirBoss.new()
			default_realm = "noxil"
		"ilarion":
			boss = IlarionBoss.new()
			default_realm = "silora"
		_:
			boss = ArvanBoss.new()
			default_realm = "teravin"

	boss.name = "Guardian_%s" % boss_id
	if parent != null:
		parent.add_child(boss)
	boss.setup_boss(player_ref, arena_center, default_realm, ink_caster_ref)
	return boss


## ============================================================================
## 1. ARVAN — Guardian of the Wind (Teravin)
## Teaches: Ink Barrier blocks wind-scroll fans; Timed Parry breaks gale lunges.
## ============================================================================
class ArvanBoss extends BossBase:
	var _fired_phase_shot: bool = false
	var _lunge_hit_done: bool = false
	var _second_beat_done: bool = false
	var _gale_ribbon_node: MeshInstance3D = null
	var _talisman_group: Node3D = null

	func _configure_boss_profile() -> void:
		boss_id = "arvan"
		display_name_ar = "أرفان — حارس الريح"
		display_name_en = "Arvan, Guardian of Wind"
		realm_id = "teravin"
		unlocked_ability = "barrier_parry"
		supports_three_phases = true
		max_hp = 270.0
		move_speed = 5.0
		preferred_range = 6.2
		stagger_max = 82.0
		mesh_height = 2.75
		mesh_shoulder_width = 0.92
		mesh_horned = true
		mesh_has_shield = false
		mesh_has_staff = true
		# Strictly diluted slate/jade/parchment — ZERO #0D0D0F!
		corrupt_wash_color = Color("#3a3f45")
		corrupt_accent_color = Color("#5e7a6b")
		healed_wash_color = Color("#6f9387")
		healed_accent_color = Color("#cfe0d6")

	func _build_custom_boss_meshes(visual_parent: Node3D) -> void:
		# 1. Seven floating tattered vermilion cloth talisman ribbons (replaces crude yellow disc!)
		_talisman_group = Node3D.new()
		_talisman_group.name = "ArvanTalismanHalo"
		_talisman_group.position = Vector3(0.0, mesh_height * 0.78, 0.42)
		visual_parent.add_child(_talisman_group)

		var tal_mat: ShaderMaterial = InkMeshBuilder.make_env_material(Color("#b8332a"), Color("#efe6d5"), Color("#efe6d5"), 110.0, 2.0, 0.36, true)
		var st_t := SurfaceTool.new()
		st_t.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i: int in range(7):
			var frac: float = (float(i) / 6.0) - 0.5
			var ang: float = frac * deg_to_rad(132.0)
			var rx: float = sin(ang) * 1.18
			var ry: float = cos(ang) * 0.88 - 0.25
			var hw: float = 0.085
			var lh: float = 0.68 + (1.0 - absf(frac) * 1.4) * 0.28
			var c_top := Color(0.15, 0.0, 0.90, 1.0)
			var c_bot := Color(1.0, 0.0, 0.65, 1.0)
			var b := Basis(Vector3.FORWARD, -ang * 0.85)
			var p0 := Vector3(rx, ry, 0.0) + b * Vector3(-hw, 0.0, 0.0)
			var p1 := Vector3(rx, ry, 0.0) + b * Vector3(hw, 0.0, 0.0)
			var p2 := Vector3(rx, ry, 0.0) + b * Vector3(hw * 0.72, -lh, 0.04)
			var p3 := Vector3(rx, ry, 0.0) + b * Vector3(-hw * 0.86, -lh + 0.08, -0.02)
			st_t.set_color(c_top); st_t.set_uv(Vector2(0.0, 0.0)); st_t.add_vertex(p0)
			st_t.set_color(c_top); st_t.set_uv(Vector2(1.0, 0.0)); st_t.add_vertex(p1)
			st_t.set_color(c_bot); st_t.set_uv(Vector2(1.0, 1.0)); st_t.add_vertex(p2)
			st_t.set_color(c_top); st_t.set_uv(Vector2(0.0, 0.0)); st_t.add_vertex(p0)
			st_t.set_color(c_bot); st_t.set_uv(Vector2(1.0, 1.0)); st_t.add_vertex(p2)
			st_t.set_color(c_bot); st_t.set_uv(Vector2(0.0, 1.0)); st_t.add_vertex(p3)
			st_t.set_color(c_top); st_t.set_uv(Vector2(1.0, 0.0)); st_t.add_vertex(p1)
			st_t.set_color(c_top); st_t.set_uv(Vector2(0.0, 0.0)); st_t.add_vertex(p0)
			st_t.set_color(c_bot); st_t.set_uv(Vector2(0.0, 1.0)); st_t.add_vertex(p3)
			st_t.set_color(c_top); st_t.set_uv(Vector2(1.0, 0.0)); st_t.add_vertex(p1)
			st_t.set_color(c_bot); st_t.set_uv(Vector2(0.0, 1.0)); st_t.add_vertex(p3)
			st_t.set_color(c_bot); st_t.set_uv(Vector2(1.0, 1.0)); st_t.add_vertex(p2)
		st_t.generate_normals()
		var tal_mi := MeshInstance3D.new()
		tal_mi.name = "SevenClothTalismans"
		tal_mi.mesh = st_t.commit()
		tal_mi.material_override = tal_mat
		_talisman_group.add_child(tal_mi)

		# 2. Swirling oxidized-jade gale brush ribbons (scrolling fei-bai VFX!)
		var gale_mat: ShaderMaterial = InkMeshBuilder.make_brush_slash_material(1, Color("#5e7a6b"), 0.72, 1.0, 0.06, 0.95)
		_gale_ribbon_node = MeshInstance3D.new()
		_gale_ribbon_node.name = "ArvanGaleRibbons"
		_gale_ribbon_node.mesh = InkMeshBuilder.build_brush_ground_arc_mesh(1.22, 1.98, 22)
		_gale_ribbon_node.position = Vector3(0.0, mesh_height * 0.44, 0.0)
		_gale_ribbon_node.rotation_degrees = Vector3(14.0, 0.0, -10.0)
		_gale_ribbon_node.material_override = gale_mat
		visual_parent.add_child(_gale_ribbon_node)

		# 3. Sculpted 3.4m Wind-Bell Glaive accent hanging beneath shoulder bell
		var glaive := MeshInstance3D.new()
		glaive.name = "WindBellGlaive"
		glaive.mesh = InkMeshBuilder.build_calligraphic_blade_mesh(1.75, 0.38)
		glaive.position = Vector3(0.76, mesh_height * 0.62, -0.72)
		glaive.rotation_degrees = Vector3(16.0, 82.0, 22.0)
		glaive.material_override = InkMeshBuilder.make_env_material(Color("#5e7a6b"), Color("#3a3f45"), Color("#efe6d5"), 100.0, 1.0)
		visual_parent.add_child(glaive)

	func _on_boss_physics_tick(dt: float) -> void:
		if _gale_ribbon_node != null and is_instance_valid(_gale_ribbon_node):
			_gale_ribbon_node.visible = not _healed
			_gale_ribbon_node.rotate_y(dt * (2.6 if phase >= 3 else (1.8 if phase == 2 else 1.2)))
		if _talisman_group != null and is_instance_valid(_talisman_group):
			_talisman_group.visible = not _healed

	func _select_next_pattern() -> Dictionary:
		if phase >= 3:
			match _pattern_index % 3:
				0:
					return {"name": "tempest_dive", "telegraph": 0.66, "duration": 0.68, "recover": 1.15}
				1:
					return {"name": "cyclone_sweep", "telegraph": 0.68, "duration": 0.92, "recover": 1.10}
				_:
					return {"name": "wind_scroll_fan", "telegraph": 0.62, "duration": 0.52, "recover": 0.95}
		var mod: int = _pattern_index % (3 if phase >= 2 else 2)
		match mod:
			0:
				return {"name": "wind_scroll_fan", "telegraph": 0.68, "duration": 0.55, "recover": 0.95}
			1:
				return {"name": "gale_lunge", "telegraph": 0.72, "duration": 0.52, "recover": 1.05}
			_:
				return {"name": "cyclone_sweep", "telegraph": 0.75, "duration": 0.95, "recover": 1.15}

	func _on_pattern_telegraph(pattern_name: String) -> void:
		if pattern_name == "gale_lunge" or pattern_name == "cyclone_sweep" or pattern_name == "tempest_dive":
			_spawn_telegraph_indicator(_self_pos(), 1.15, 0.72, true, 10.0, _locked_dir)
		else:
			_spawn_telegraph_indicator(_self_pos(), 2.3, 0.68, false)

	func _on_pattern_start(_pattern_name: String) -> void:
		_fired_phase_shot = false
		_lunge_hit_done = false
		_second_beat_done = false

	func fire_wind_fan(bolt_count: int = 3) -> void:
		var origin: Vector3 = _self_pos() + Vector3(0.0, 1.48, 0.0) + _locked_dir * 0.95
		var spread_deg: float = 34.0 if bolt_count <= 3 else 54.0
		var half: float = spread_deg * 0.5
		for idx: int in range(bolt_count):
			var frac: float = float(idx) / float(maxi(1, bolt_count - 1))
			var angle_rad: float = deg_to_rad(-half + spread_deg * frac)
			var shot_dir: Vector3 = _locked_dir.rotated(Vector3.UP, angle_rad)
			var tint: Color = Color("#b8332a") if (idx == bolt_count / 2) else Color("#5e7a6b")
			_spawn_boss_projectile(origin, shot_dir, 16.5, 13.0, 0.36, tint, 3.4, true)
		_emit_bus(&"sfx_requested", ["brush_draw", origin])
		arena_hazard_spawned.emit({
			"type": "wind_scroll_fan",
			"boss_id": boss_id,
			"origin": origin,
			"count": bolt_count,
		})

	func _on_pattern_tick(pattern_name: String, progress: float, _dt: float) -> void:
		match pattern_name:
			"wind_scroll_fan":
				if not _fired_phase_shot and progress >= 0.25:
					_fired_phase_shot = true
					fire_wind_fan(5 if phase >= 2 else 3)

			"gale_lunge":
				if progress < 0.72:
					velocity.x = _locked_dir.x * 14.5
					velocity.z = _locked_dir.z * 14.5
					if _has_cover_between(_self_pos(), _self_pos() + _locked_dir * 1.45, LAYER_INK_CONSTRUCT):
						velocity = Vector3.ZERO
						_knockback_vel = -_locked_dir * 5.0
						_lunge_hit_done = true
						_emit_bus(&"sfx_requested", ["ink_solidify", _self_pos()])
						_enter_state(BossState.STAGGERED)
						return
					if not _lunge_hit_done:
						if _deal_melee_strike(_self_pos(), _locked_dir, 3.2, 65.0, 16.0, 6.5, false, true):
							_lunge_hit_done = true
				else:
					velocity.x *= 0.6
					velocity.z *= 0.6

			"cyclone_sweep":
				if not _fired_phase_shot and progress >= 0.18:
					_fired_phase_shot = true
					fire_wind_fan(5)
					_spawn_expanding_ring(_self_pos(), 1.2, 9.5, 9.0, 11.0, 0.8, Color("#5e7a6b"), false)
				if progress >= 0.55 and progress < 0.92:
					if not _second_beat_done:
						_second_beat_done = true
						if player_ref != null and is_instance_valid(player_ref):
							_locked_dir = _flat_dir_to(_node_pos(player_ref))
					velocity.x = _locked_dir.x * 13.5
					velocity.z = _locked_dir.z * 13.5
					if _has_cover_between(_self_pos(), _self_pos() + _locked_dir * 1.45, LAYER_INK_CONSTRUCT):
						velocity = Vector3.ZERO
						_emit_bus(&"sfx_requested", ["ink_solidify", _self_pos()])
						_enter_state(BossState.STAGGERED)
						return
					if not _lunge_hit_done:
						if _deal_melee_strike(_self_pos(), _locked_dir, 3.3, 70.0, 17.0, 7.0, false, true):
							_lunge_hit_done = true

			"tempest_dive":
				if progress < 0.62:
					velocity.x = _locked_dir.x * 16.0
					velocity.z = _locked_dir.z * 16.0
					if _has_cover_between(_self_pos(), _self_pos() + _locked_dir * 1.5, LAYER_INK_CONSTRUCT):
						velocity = Vector3.ZERO
						_knockback_vel = -_locked_dir * 5.5
						_lunge_hit_done = true
						_emit_bus(&"sfx_requested", ["ink_solidify", _self_pos()])
						_enter_state(BossState.STAGGERED)
						return
					if not _lunge_hit_done:
						if _deal_melee_strike(_self_pos(), _locked_dir, 3.4, 72.0, 18.0, 7.5, false, true):
							_lunge_hit_done = true
				elif not _fired_phase_shot:
					_fired_phase_shot = true
					velocity = Vector3.ZERO
					fire_wind_fan(5)


## ============================================================================
## 2. VALZAR — Cliff Colossus (Drazora)
## Teaches: Ink Bridge traversal across chasm anchors to close in & break stance.
## ============================================================================
class ValzarBoss extends BossBase:
	var _wave_fired: bool = false
	var _cleave_done: bool = false
	var _barrage_shots: int = 0

	func _configure_boss_profile() -> void:
		boss_id = "valzar"
		display_name_ar = "ڤالزار — عملاق الجرف"
		display_name_en = "Valzar, Cliff Colossus"
		realm_id = "drazora"
		unlocked_ability = "extended_bridge"
		max_hp = 310.0
		move_speed = 3.2
		preferred_range = 7.5
		stagger_max = 105.0
		mesh_height = 2.85
		mesh_shoulder_width = 1.05
		mesh_horned = true
		mesh_has_shield = true
		mesh_has_staff = true
		corrupt_wash_color = Color("#47423e")
		corrupt_accent_color = Color("#6f645a")
		healed_wash_color = Color("#8d9286")
		healed_accent_color = Color("#d2d0c2")

	func _build_custom_boss_meshes(visual_parent: Node3D) -> void:
		var sides: Array[int] = [-1, 1]
		for side: int in sides:
			var pauldron: MeshInstance3D = MeshInstance3D.new()
			pauldron.name = "CliffPauldron_%d" % side
			pauldron.mesh = InkMeshBuilder.build_organic_rock_mesh(41 + side, Vector3(0.55, 0.45, 0.55))
			pauldron.position = Vector3(float(side) * 0.92, mesh_height * 0.72, 0.0)
			pauldron.material_override = _body_mat
			visual_parent.add_child(pauldron)

	func _modify_incoming_damage(amount: float, is_heavy: bool) -> float:
		if is_heavy:
			stagger_value += 14.0
			return amount * 1.15
		return amount

	func _select_next_pattern() -> Dictionary:
		var dist: float = 10.0
		if player_ref != null and is_instance_valid(player_ref):
			dist = _self_pos().distance_to(_node_pos(player_ref))
		if dist > 6.2:
			if phase >= 2 and (_pattern_index % 2 == 1):
				return {"name": "boulder_barrage", "telegraph": 0.85, "duration": 0.95, "recover": 1.25}
			return {"name": "chasm_shockwave", "telegraph": 0.78, "duration": 0.65, "recover": 1.05}
		if phase >= 2 and (_pattern_index % 3 == 2):
			return {"name": "boulder_barrage", "telegraph": 0.85, "duration": 0.95, "recover": 1.25}
		return {"name": "cliff_cleave", "telegraph": 0.88, "duration": 0.55, "recover": 1.2}

	func _on_pattern_telegraph(pattern_name: String) -> void:
		if pattern_name == "chasm_shockwave":
			_spawn_telegraph_indicator(_self_pos(), 1.45, 0.78, true, 13.0, _locked_dir)
		else:
			_spawn_telegraph_indicator(_self_pos(), 3.2, 0.85, false)

	func _on_pattern_start(_pattern_name: String) -> void:
		_wave_fired = false
		_cleave_done = false
		_barrage_shots = 0

	func _on_pattern_tick(pattern_name: String, progress: float, _dt: float) -> void:
		match pattern_name:
			"chasm_shockwave":
				if not _wave_fired and progress >= 0.3:
					_wave_fired = true
					var origin: Vector3 = _self_pos() + Vector3(0.0, 0.95, 0.0) + _locked_dir * 1.1
					_spawn_boss_projectile(origin, _locked_dir, 14.5, 16.0, 0.55, Color("#b73e29"), 3.8, true)
					if phase >= 2:
						_spawn_boss_projectile(origin, _locked_dir.rotated(Vector3.UP, 0.22), 14.0, 14.0, 0.45, Color("#b73e29"), 3.8, true)
						_spawn_boss_projectile(origin, _locked_dir.rotated(Vector3.UP, -0.22), 14.0, 14.0, 0.45, Color("#b73e29"), 3.8, true)
					_emit_bus(&"sfx_requested", ["blovin_tremor", origin])
					_emit_bus(&"haptic_requested", ["heavy_impact"])
					arena_hazard_spawned.emit({"type": "chasm_shockwave", "boss_id": boss_id, "origin": origin})

			"cliff_cleave":
				if not _cleave_done and progress >= 0.42:
					_cleave_done = true
					_deal_melee_strike(_self_pos(), _locked_dir, 3.85, 80.0, 20.0, 8.0, false, false)
					_spawn_expanding_ring(_self_pos(), 1.2, 6.5, 8.5, 14.0, 0.85, Color("#b73e29"), false)
					_emit_bus(&"sfx_requested", ["sword_heavy", _self_pos()])
					_emit_bus(&"haptic_requested", ["heavy_impact"])

			"boulder_barrage":
				var target_shots: int = int(progress * 3.0) + 1
				while _barrage_shots < mini(3, target_shots):
					_barrage_shots += 1
					var yaw_off: float = float(_barrage_shots - 2) * 0.26
					var dir_s: Vector3 = _locked_dir.rotated(Vector3.UP, yaw_off)
					var origin_b: Vector3 = _self_pos() + Vector3(0.0, 1.5, 0.0) + dir_s * 1.1
					_spawn_boss_projectile(origin_b, dir_s, 13.0, 15.0, 0.48, Color("#8f4232"), 3.6, true)
					_emit_bus(&"sfx_requested", ["sword_heavy", origin_b])
				if not _wave_fired and progress >= 0.8:
					_wave_fired = true
					_spawn_expanding_ring(_self_pos(), 1.2, 11.5, 8.0, 15.0, 0.9, Color("#b73e29"), false)


## ============================================================================
## 3. NOTHIR — Eclipse Weaver (Noxil)
## Teaches: Fighting without Shadow! Activates Shadow-Suppression Obelisk pinning
## the warrior's Shadow until the obelisk is shattered or Nothir is parried.
## ============================================================================
class EclipseObelisk extends StaticBody3D:
	signal obelisk_shattered(obelisk: Node3D)

	var max_hp: float = 45.0
	var current_hp: float = 45.0
	var _alive: bool = true

	func _ready() -> void:
		collision_layer = BossBase.LAYER_ENEMIES
		collision_mask = BossBase.LAYER_TERRAIN | BossBase.LAYER_PLAYER
		if not is_in_group("enemies"):
			add_to_group("enemies")
		if not is_in_group("boss_hazards"):
			add_to_group("boss_hazards")

		var col: CollisionShape3D = CollisionShape3D.new()
		var cyl: CylinderShape3D = CylinderShape3D.new()
		cyl.radius = 0.65
		cyl.height = 2.8
		col.shape = cyl
		col.position = Vector3(0.0, 1.4, 0.0)
		add_child(col)

		var pillar: MeshInstance3D = MeshInstance3D.new()
		pillar.mesh = InkMeshBuilder.build_ruined_pillar_mesh(0.88)
		pillar.scale = Vector3(0.72, 0.85, 0.72)
		pillar.material_override = InkMeshBuilder.make_env_material(Color("#2d2a3d"), Color("#6d5575")).duplicate() as ShaderMaterial
		add_child(pillar)

		var orb: MeshInstance3D = MeshInstance3D.new()
		var sphere: SphereMesh = SphereMesh.new()
		sphere.radius = 0.36
		orb.mesh = sphere
		orb.position = Vector3(0.0, 2.65, 0.0)
		orb.material_override = InkMeshBuilder.make_seal_material(Color("#b73e29")).duplicate() as StandardMaterial3D
		add_child(orb)

	func is_alive() -> bool:
		return _alive

	func take_damage(amount: float, is_heavy: bool = false, _knockback: Vector3 = Vector3.ZERO) -> bool:
		if not _alive:
			return false
		var mult: float = 2.0 if is_heavy else 1.0
		current_hp = maxf(0.0, current_hp - maxf(0.0, amount) * mult)
		if current_hp <= 0.0:
			shatter()
		return true

	func shatter() -> void:
		if not _alive:
			return
		_alive = false
		collision_layer = 0
		if is_in_group("enemies"):
			remove_from_group("enemies")
		obelisk_shattered.emit(self)
		queue_free()


class NothirBoss extends BossBase:
	var _active_obelisk: EclipseObelisk = null
	var _obelisk_cooldown: float = 2.0
	var _flurry_hits: int = 0
	var _bolts_fired: bool = false

	func _configure_boss_profile() -> void:
		boss_id = "nothir"
		display_name_ar = "نوثير — ناسج الكسوف"
		display_name_en = "Nothir, Eclipse Weaver"
		realm_id = "noxil"
		unlocked_ability = "shadow_lunge"
		max_hp = 290.0
		move_speed = 4.9
		preferred_range = 4.2
		stagger_max = 85.0
		mesh_height = 2.45
		mesh_shoulder_width = 0.72
		mesh_horned = true
		mesh_has_shield = false
		mesh_has_staff = true
		corrupt_wash_color = Color("#323142")
		corrupt_accent_color = Color("#655d7a")
		healed_wash_color = Color("#84919e")
		healed_accent_color = Color("#d2dbe3")

	func _build_custom_boss_meshes(visual_parent: Node3D) -> void:
		var crown: MeshInstance3D = MeshInstance3D.new()
		crown.name = "EclipseCrescent"
		var torus: TorusMesh = TorusMesh.new()
		torus.inner_radius = 0.42
		torus.outer_radius = 0.52
		torus.rings = 16
		torus.ring_segments = 6
		crown.mesh = torus
		crown.position = Vector3(0.0, mesh_height + 0.25, 0.0)
		crown.rotation_degrees = Vector3(90.0, 0.0, 0.0)
		crown.material_override = InkMeshBuilder.make_seal_material(Color("#b73e29")).duplicate() as StandardMaterial3D
		visual_parent.add_child(crown)

	func is_obelisk_active() -> bool:
		return _active_obelisk != null and is_instance_valid(_active_obelisk) and _active_obelisk.is_alive()

	func get_obelisk() -> Node3D:
		return _active_obelisk if is_obelisk_active() else null

	func activate_suppression_obelisk() -> Node3D:
		if is_obelisk_active():
			return _active_obelisk
		var obelisk: EclipseObelisk = EclipseObelisk.new()
		obelisk.name = "ShadowSuppressionObelisk"
		var host: Node = get_parent() if get_parent() != null else self
		host.add_child(obelisk)
		var obelisk_pos: Vector3 = arena_center + Vector3(3.2 * _orbit_sign, 0.0, -1.2)
		if obelisk.is_inside_tree():
			obelisk.global_position = obelisk_pos
		else:
			obelisk.position = obelisk_pos
		obelisk.obelisk_shattered.connect(_on_obelisk_shattered)
		_active_obelisk = obelisk

		var shadow: Node = _get_player_shadow()
		if shadow != null and shadow.has_method("set_suppressed"):
			shadow.call("set_suppressed", true, obelisk_pos)

		_emit_bus(&"sfx_requested", ["dragon_rumble", obelisk_pos])
		_emit_bus(&"status_toast", ["مسلّة الكسوف تقيّد ظلّك — حطّمها أو صدّ نوثير!", 2.8])
		arena_hazard_spawned.emit({
			"type": "shadow_suppression_obelisk",
			"boss_id": boss_id,
			"obelisk_pos": obelisk_pos,
			"active": true,
		})
		return obelisk

	func _release_shadow_suppression() -> void:
		if _active_obelisk != null and is_instance_valid(_active_obelisk):
			if _active_obelisk.obelisk_shattered.is_connected(_on_obelisk_shattered):
				_active_obelisk.obelisk_shattered.disconnect(_on_obelisk_shattered)
			_active_obelisk.queue_free()
		_active_obelisk = null

		var shadow: Node = _get_player_shadow()
		if shadow != null and shadow.has_method("set_suppressed"):
			shadow.call("set_suppressed", false, Vector3.ZERO)

	func _on_obelisk_shattered(_obelisk: Node3D) -> void:
		_active_obelisk = null
		_obelisk_cooldown = 11.0
		var shadow: Node = _get_player_shadow()
		if shadow != null and shadow.has_method("set_suppressed"):
			shadow.call("set_suppressed", false, Vector3.ZERO)
		_emit_bus(&"sfx_requested", ["parry_clang", _self_pos()])
		_emit_bus(&"status_toast", ["تحرّر ظلّك من الكسوف!", 2.2])
		arena_hazard_spawned.emit({
			"type": "shadow_suppression_obelisk",
			"boss_id": boss_id,
			"active": false,
		})
		if not _healed:
			stagger_value = 0.0
			_enter_state(BossState.STAGGERED)

	func _on_parried_custom() -> void:
		# Parrying Nothir shatters any active suppression obelisk immediately!
		if is_obelisk_active():
			_active_obelisk.shatter()

	func _on_boss_physics_tick(dt: float) -> void:
		if _obelisk_cooldown > 0.0 and not is_obelisk_active():
			_obelisk_cooldown = maxf(0.0, _obelisk_cooldown - dt)

	func _select_next_pattern() -> Dictionary:
		if not is_obelisk_active() and _obelisk_cooldown <= 0.0:
			return {"name": "eclipse_obelisk", "telegraph": 0.72, "duration": 0.55, "recover": 0.95}
		if _pattern_index % 2 == 0:
			return {"name": "weaver_flurry", "telegraph": 0.58, "duration": 0.85 if phase >= 2 else 0.65, "recover": 1.0}
		return {"name": "eclipse_bolts", "telegraph": 0.62, "duration": 0.5, "recover": 0.92}

	func _on_pattern_telegraph(pattern_name: String) -> void:
		if pattern_name == "eclipse_obelisk":
			_spawn_telegraph_indicator(arena_center + Vector3(3.2 * _orbit_sign, 0.0, -1.2), 1.6, 0.72, false)
		else:
			_spawn_telegraph_indicator(_self_pos(), 2.4, 0.6, false)

	func _on_pattern_start(_pattern_name: String) -> void:
		_flurry_hits = 0
		_bolts_fired = false

	func _on_pattern_tick(pattern_name: String, progress: float, _dt: float) -> void:
		match pattern_name:
			"eclipse_obelisk":
				if not _bolts_fired and progress >= 0.35:
					_bolts_fired = true
					activate_suppression_obelisk()
					_spawn_expanding_ring(_self_pos(), 1.0, 7.5, 8.0, 12.0, 0.8, Color("#734f82"), false)

			"weaver_flurry":
				var max_beats: int = 3 if phase >= 2 else 2
				var desired_beat: int = int(progress * float(max_beats)) + 1
				if _flurry_hits < mini(max_beats, desired_beat):
					_flurry_hits += 1
					if player_ref != null and is_instance_valid(player_ref):
						_locked_dir = _flat_dir_to(_node_pos(player_ref))
					velocity.x = _locked_dir.x * 9.5
					velocity.z = _locked_dir.z * 9.5
					_deal_melee_strike(_self_pos(), _locked_dir, 3.1, 75.0, 13.0, 4.5, false, true)
					_emit_bus(&"sfx_requested", ["sword_light", _self_pos()])

			"eclipse_bolts":
				if not _bolts_fired and progress >= 0.3:
					_bolts_fired = true
					var origin: Vector3 = _self_pos() + Vector3(0.0, 1.35, 0.0) + _locked_dir * 0.8
					var count: int = 4 if phase >= 2 else 3
					for idx: int in range(count):
						var ang: float = deg_to_rad(-24.0 + (48.0 * float(idx) / float(maxi(1, count - 1))))
						_spawn_boss_projectile(origin, _locked_dir.rotated(Vector3.UP, ang), 15.5, 13.0, 0.3, Color("#b73e29"), 3.2, true)
					_emit_bus(&"sfx_requested", ["brush_draw", origin])

	func _on_reset_custom() -> void:
		_release_shadow_suppression()
		_obelisk_cooldown = 1.5

	func _on_healed_custom() -> void:
		_release_shadow_suppression()

	func _on_cleanup_custom() -> void:
		_release_shadow_suppression()


## ============================================================================
## 4. ILARION — Tempest of Reeds (Silora)
## Teaches: Cover-to-cover advancing against arena-wide Razor-Squall sweeps
## blocked cleanly by stone cover pillars (Layer 1) or Ink Barriers (Layer 4).
## ============================================================================
class IlarionBoss extends BossBase:
	var _squall_fired: bool = false
	var _darts_fired: int = 0
	var _dash_done: bool = false

	func _configure_boss_profile() -> void:
		boss_id = "ilarion"
		display_name_ar = "إيلاريون — عاصفة القصب"
		display_name_en = "Ilarion, Tempest of Reeds"
		realm_id = "silora"
		unlocked_ability = "shadow_step"
		max_hp = 300.0
		move_speed = 5.2
		preferred_range = 7.8
		stagger_max = 85.0
		mesh_height = 2.40
		mesh_shoulder_width = 0.74
		mesh_horned = false
		mesh_has_shield = false
		mesh_has_staff = true
		corrupt_wash_color = Color("#35494a")
		corrupt_accent_color = Color("#5d7d79")
		healed_wash_color = Color("#6d998d")
		healed_accent_color = Color("#cce0d7")

	func _build_custom_boss_meshes(visual_parent: Node3D) -> void:
		for i: int in range(3):
			var reed: MeshInstance3D = MeshInstance3D.new()
			reed.name = "TempestReed_%d" % i
			var cyl: CylinderMesh = CylinderMesh.new()
			cyl.top_radius = 0.02
			cyl.bottom_radius = 0.06
			cyl.height = 1.65
			cyl.radial_segments = 6
			reed.mesh = cyl
			reed.position = Vector3(float(i - 1) * 0.32, mesh_height * 0.68, 0.36)
			reed.rotation_degrees = Vector3(-16.0, 0.0, float(i - 1) * 14.0)
			reed.material_override = _body_mat
			visual_parent.add_child(reed)

	func _select_next_pattern() -> Dictionary:
		var mod: int = _pattern_index % (3 if phase >= 2 else 2)
		match mod:
			0:
				return {"name": "razor_squall", "telegraph": 1.1, "duration": 0.65, "recover": 1.2}
			1:
				return {"name": "reed_darts", "telegraph": 0.62, "duration": 0.72, "recover": 0.95}
			_:
				return {"name": "squall_dash", "telegraph": 0.65, "duration": 0.55, "recover": 1.05}

	func _on_pattern_telegraph(pattern_name: String) -> void:
		if pattern_name == "razor_squall":
			_spawn_telegraph_indicator(_self_pos(), 4.5, 1.1, true, 22.0, _locked_dir)
			_emit_bus(&"status_toast", ["عاصفة القصب — احتمِ خلف عمود أو حاجز حبر!", 2.2])
			arena_hazard_spawned.emit({
				"type": "razor_squall_telegraph",
				"boss_id": boss_id,
				"origin": _self_pos(),
				"duration": 1.1,
			})
		else:
			_spawn_telegraph_indicator(_self_pos(), 1.8, 0.62, false)

	func _on_pattern_start(_pattern_name: String) -> void:
		_squall_fired = false
		_darts_fired = 0
		_dash_done = false

	func trigger_razor_squall_check() -> bool:
		var origin: Vector3 = _self_pos()
		_spawn_expanding_ring(origin, 1.5, 20.0, 18.0, 0.0, 99.0, Color("#b73e29"), false)
		_emit_bus(&"sfx_requested", ["wind_loop", origin])

		if player_ref == null or not is_instance_valid(player_ref):
			return false
		var p_pos: Vector3 = _node_pos(player_ref)
		# Protected by ANY stone cover pillar (Layer 1) OR player Ink Barrier (Layer 4)!
		if _has_cover_between(origin, p_pos, LAYER_TERRAIN | LAYER_INK_CONSTRUCT):
			_emit_bus(&"sfx_requested", ["ink_solidify", p_pos])
			arena_hazard_spawned.emit({
				"type": "razor_squall_blocked_by_cover",
				"boss_id": boss_id,
				"pos": p_pos,
			})
			return false

		var push_dir: Vector3 = _flat_dir_to(p_pos)
		var landed: bool = _apply_hit_to_player(18.0, push_dir * 8.5, true)
		arena_hazard_spawned.emit({
			"type": "razor_squall_hit",
			"boss_id": boss_id,
			"hit": landed,
		})
		return landed

	func _on_pattern_tick(pattern_name: String, progress: float, _dt: float) -> void:
		match pattern_name:
			"razor_squall":
				if not _squall_fired and progress >= 0.3:
					_squall_fired = true
					trigger_razor_squall_check()

			"reed_darts":
				var max_darts: int = 5 if phase >= 2 else 4
				var desired: int = int(progress * float(max_darts)) + 1
				while _darts_fired < mini(max_darts, desired):
					_darts_fired += 1
					if player_ref != null and is_instance_valid(player_ref):
						_locked_dir = _flat_dir_to(_node_pos(player_ref))
					var spread: float = deg_to_rad(float((_darts_fired % 3) - 1) * 9.0)
					var origin: Vector3 = _self_pos() + Vector3(0.0, 1.35, 0.0) + _locked_dir * 0.8
					_spawn_boss_projectile(origin, _locked_dir.rotated(Vector3.UP, spread), 17.5, 11.0, 0.28, Color("#b73e29"), 3.2, true)
					_emit_bus(&"sfx_requested", ["brush_draw", origin])

			"squall_dash":
				if progress < 0.72:
					velocity.x = _locked_dir.x * 15.0
					velocity.z = _locked_dir.z * 15.0
					if not _dash_done:
						if _deal_melee_strike(_self_pos(), _locked_dir, 3.2, 75.0, 16.0, 6.0, false, true):
							_dash_done = true
				else:
					velocity.x *= 0.5
					velocity.z *= 0.5
