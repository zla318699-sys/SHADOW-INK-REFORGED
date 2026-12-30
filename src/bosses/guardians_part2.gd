class_name GuardiansPart2
extends RefCounted

## Factory & implementations for the 4 Part II Realm Guardians:
## 5. "kalith"         (إجنار — كاليث حداد الرماد [PROPOSAL])       -> unlocks "heavy_cleave"
## 6. "morvan"         (بلوڤين — مورڤان حارس الصقيع [PROPOSAL])     -> unlocks "frost_anchor"
## 7. "anivora_warden" (أنيڤورا — حارس الأطلال وتجلّي التنين)       -> unlocks "blade_shadow_union"
## 8. "arkos"          (ميكاڤور — أركوس مهندس التروس [PROPOSAL])    -> unlocks "dual_construct"


static func spawn_guardian(
	boss_id: String,
	parent: Node3D,
	arena_center: Vector3,
	player_ref: Node3D,
	ink_caster_ref: Node3D
) -> BossBase:
	var boss: BossBase = null
	var default_realm: String = "ignar"
	match boss_id:
		"kalith":
			boss = KalithBoss.new()
			default_realm = "ignar"
		"morvan":
			boss = MorvanBoss.new()
			default_realm = "blovin"
		"anivora_warden":
			boss = AnivoraWardenBoss.new()
			default_realm = "anivora"
		"arkos":
			boss = ArkosBoss.new()
			default_realm = "mekavor"
		_:
			boss = KalithBoss.new()
			default_realm = "ignar"

	boss.name = "Guardian_%s" % boss_id
	if parent != null:
		parent.add_child(boss)
	boss.setup_boss(player_ref, arena_center, default_realm, ink_caster_ref)
	return boss


## ============================================================================
## 5. KALITH — Ash Smith (Ignar) [PROPOSAL]
## Expanding ember-ring ground waves (jump/dodge) + armored ash guard broken by
## Heavy Cleave or Parry.
## ============================================================================
class KalithBoss extends BossBase:
	var _armor_active: bool = true
	var _armor_broken_timer: float = 0.0
	var _ring_count: int = 0
	var _strike_done: bool = false
	var _armor_crest: MeshInstance3D = null

	func _configure_boss_profile() -> void:
		boss_id = "kalith"
		display_name_ar = "كاليث — حداد الرماد"
		display_name_en = "Kalith, Ash Smith [PROPOSAL]"
		realm_id = "ignar"
		unlocked_ability = "heavy_cleave"
		max_hp = 340.0
		move_speed = 3.8
		preferred_range = 4.6
		stagger_max = 100.0
		mesh_height = 2.60
		mesh_shoulder_width = 0.96
		mesh_horned = true
		mesh_has_shield = true
		mesh_has_staff = true
		corrupt_wash_color = Color("#3d3332")
		corrupt_accent_color = Color("#7a4a3f")
		healed_wash_color = Color("#8f857b")
		healed_accent_color = Color("#d9d0c1")

	func _build_custom_boss_meshes(visual_parent: Node3D) -> void:
		_armor_crest = MeshInstance3D.new()
		_armor_crest.name = "AshForgeGuardPlate"
		_armor_crest.mesh = InkMeshBuilder.build_organic_rock_mesh(77, Vector3(0.7, 0.85, 0.35))
		_armor_crest.position = Vector3(-0.72, mesh_height * 0.56, -0.45)
		_armor_crest.material_override = InkMeshBuilder.make_seal_material(Color("#b73e29")).duplicate() as StandardMaterial3D
		visual_parent.add_child(_armor_crest)

	func is_armor_active() -> bool:
		return _armor_active

	func _modify_incoming_damage(amount: float, is_heavy: bool) -> float:
		if _armor_active and state != BossState.STAGGERED:
			if is_heavy:
				_shatter_ash_armor()
				return amount * 1.25
			_emit_bus(&"sfx_requested", ["parry_clang", _self_pos()])
			return amount * 0.25
		return amount

	func _shatter_ash_armor() -> void:
		_armor_active = false
		_armor_broken_timer = 7.0
		if _armor_crest != null:
			_armor_crest.visible = false
		_emit_bus(&"sfx_requested", ["parry_clang", _self_pos()])
		_emit_bus(&"haptic_requested", ["heavy_impact"])
		_emit_bus(&"status_toast", ["تحطّم درع الرماد!", 1.8])
		_enter_state(BossState.STAGGERED)

	func _on_parried_custom() -> void:
		if _armor_active:
			_armor_active = false
			_armor_broken_timer = 7.0
			if _armor_crest != null:
				_armor_crest.visible = false

	func _on_boss_physics_tick(dt: float) -> void:
		if not _armor_active and not _healed and _armor_broken_timer > 0.0:
			_armor_broken_timer -= dt
			if _armor_broken_timer <= 0.0:
				_armor_active = true
				if _armor_crest != null:
					_armor_crest.visible = true

	func _select_next_pattern() -> Dictionary:
		var mod: int = _pattern_index % 3
		match mod:
			0:
				return {"name": "ember_ring_slam", "telegraph": 0.78, "duration": 0.9 if phase >= 2 else 0.55, "recover": 1.1}
			1:
				return {"name": "ash_guard_charge", "telegraph": 0.72, "duration": 0.6, "recover": 1.05}
			_:
				return {"name": "kiln_hammer", "telegraph": 0.85, "duration": 0.48, "recover": 1.2}

	func _on_pattern_telegraph(pattern_name: String) -> void:
		if pattern_name == "ash_guard_charge":
			_spawn_telegraph_indicator(_self_pos(), 1.3, 0.72, true, 9.5, _locked_dir)
		else:
			_spawn_telegraph_indicator(_self_pos(), 3.4, 0.78, false)

	func _on_pattern_start(_pattern_name: String) -> void:
		_ring_count = 0
		_strike_done = false

	func _on_pattern_tick(pattern_name: String, progress: float, _dt: float) -> void:
		match pattern_name:
			"ember_ring_slam":
				var expected_rings: int = 2 if phase >= 2 else 1
				var desired: int = 1 if progress < 0.6 else expected_rings
				if progress >= 0.25 and _ring_count < desired:
					_ring_count += 1
					_spawn_expanding_ring(_self_pos(), 1.1, 13.5, 8.8, 17.0, 0.85, Color("#c94628"), false)
					_emit_bus(&"sfx_requested", ["blovin_tremor", _self_pos()])
					_emit_bus(&"haptic_requested", ["heavy_impact"])

			"ash_guard_charge":
				if progress < 0.75:
					velocity.x = _locked_dir.x * 12.2
					velocity.z = _locked_dir.z * 12.2
					if _has_cover_between(_self_pos(), _self_pos() + _locked_dir * 1.4, LAYER_INK_CONSTRUCT):
						velocity = Vector3.ZERO
						_emit_bus(&"sfx_requested", ["ink_solidify", _self_pos()])
						_enter_state(BossState.RECOVER)
						return
					if not _strike_done:
						if _deal_melee_strike(_self_pos(), _locked_dir, 3.2, 70.0, 18.0, 7.5, false, true):
							_strike_done = true

			"kiln_hammer":
				if not _strike_done and progress >= 0.42:
					_strike_done = true
					_deal_melee_strike(_self_pos(), _locked_dir, 3.6, 80.0, 21.0, 8.0, false, false)
					_emit_bus(&"sfx_requested", ["sword_heavy", _self_pos()])

	func _on_reset_custom() -> void:
		_armor_active = true
		_armor_broken_timer = 0.0
		if _armor_crest != null:
			_armor_crest.visible = true

	func _on_healed_custom() -> void:
		_armor_active = false
		if _armor_crest != null:
			_armor_crest.visible = false


## ============================================================================
## 6. MORVAN — Frost Guardian (Blovin) [PROPOSAL]
## Tremor stomps (EventBus.haptic_requested("blovin_tremor")) & frost slide waves
## countered by anchored Ink Bridges.
## ============================================================================
class MorvanBoss extends BossBase:
	var _stomp_fired: bool = false
	var _second_stomp: bool = false
	var _frost_slip_timer: float = 0.0

	func _configure_boss_profile() -> void:
		boss_id = "morvan"
		display_name_ar = "مورڤان — حارس الصقيع"
		display_name_en = "Morvan, Frost Guardian [PROPOSAL]"
		realm_id = "blovin"
		unlocked_ability = "frost_anchor"
		max_hp = 345.0
		move_speed = 3.7
		preferred_range = 5.4
		stagger_max = 100.0
		mesh_height = 2.75
		mesh_shoulder_width = 0.98
		mesh_horned = true
		mesh_has_shield = false
		mesh_has_staff = true
		corrupt_wash_color = Color("#47545e")
		corrupt_accent_color = Color("#7e94a3")
		healed_wash_color = Color("#9fb1ba")
		healed_accent_color = Color("#dde8ed")

	func _build_custom_boss_meshes(visual_parent: Node3D) -> void:
		var sides: Array[int] = [-1, 1]
		for side: int in sides:
			var shard: MeshInstance3D = MeshInstance3D.new()
			shard.name = "GlacierCrest_%d" % side
			var prism: PrismMesh = PrismMesh.new()
			prism.size = Vector3(0.42, 0.95, 0.35)
			shard.mesh = prism
			shard.position = Vector3(float(side) * 0.78, mesh_height * 0.80, 0.12)
			shard.rotation_degrees = Vector3(0.0, 0.0, float(side) * -22.0)
			shard.material_override = _body_mat
			visual_parent.add_child(shard)

	func _on_frost_ring_hit_player() -> void:
		if player_ref != null and is_instance_valid(player_ref) and player_ref.has_method("set_ice_traction"):
			player_ref.call("set_ice_traction", true)
			_frost_slip_timer = 2.6

	func _clear_frost_traction() -> void:
		if _frost_slip_timer > 0.0:
			_frost_slip_timer = 0.0
			if player_ref != null and is_instance_valid(player_ref) and player_ref.has_method("set_ice_traction"):
				player_ref.call("set_ice_traction", false)

	func _on_boss_physics_tick(dt: float) -> void:
		if _frost_slip_timer > 0.0:
			_frost_slip_timer -= dt
			if _frost_slip_timer <= 0.0:
				if player_ref != null and is_instance_valid(player_ref) and player_ref.has_method("set_ice_traction"):
					player_ref.call("set_ice_traction", false)

	func _select_next_pattern() -> Dictionary:
		var mod: int = _pattern_index % 3
		match mod:
			0:
				return {"name": "tremor_stomp", "telegraph": 0.75, "duration": 0.65, "recover": 1.05}
			1:
				return {"name": "frost_slide_wave", "telegraph": 0.7, "duration": 0.7, "recover": 1.0}
			_:
				return {"name": "glacier_halberd", "telegraph": 0.78, "duration": 0.85, "recover": 1.15}

	func _on_pattern_telegraph(pattern_name: String) -> void:
		if pattern_name == "frost_slide_wave":
			_spawn_telegraph_indicator(_self_pos(), 2.2, 0.7, true, 12.0, _locked_dir)
		else:
			_spawn_telegraph_indicator(_self_pos(), 3.6, 0.75, false)

	func _on_pattern_start(_pattern_name: String) -> void:
		_stomp_fired = false
		_second_stomp = false

	func _on_pattern_tick(pattern_name: String, progress: float, _dt: float) -> void:
		match pattern_name:
			"tremor_stomp":
				if not _stomp_fired and progress >= 0.3:
					_stomp_fired = true
					_emit_bus(&"haptic_requested", ["blovin_tremor"])
					_emit_bus(&"sfx_requested", ["blovin_tremor", _self_pos()])
					_spawn_expanding_ring(_self_pos(), 1.2, 14.5, 9.2, 16.0, 0.9, Color("#7397ad"), true)
					arena_hazard_spawned.emit({"type": "blovin_tremor_stomp", "boss_id": boss_id, "center": _self_pos()})

			"frost_slide_wave":
				if not _stomp_fired and progress >= 0.3:
					_stomp_fired = true
					var origin: Vector3 = _self_pos() + Vector3(0.0, 0.6, 0.0) + _locked_dir * 1.1
					var bolts: int = 5 if phase >= 2 else 3
					for idx: int in range(bolts):
						var ang: float = deg_to_rad(-28.0 + 56.0 * float(idx) / float(maxi(1, bolts - 1)))
						_spawn_boss_projectile(origin, _locked_dir.rotated(Vector3.UP, ang), 14.0, 14.0, 0.42, Color("#78a2ba"), 3.4, true)
					_emit_bus(&"sfx_requested", ["blovin_tremor", origin])
					_emit_bus(&"haptic_requested", ["blovin_tremor"])

			"glacier_halberd":
				if not _stomp_fired and progress >= 0.32:
					_stomp_fired = true
					_deal_melee_strike(_self_pos(), _locked_dir, 3.8, 95.0, 19.0, 7.5, false, true)
					_emit_bus(&"sfx_requested", ["sword_heavy", _self_pos()])
				if phase >= 2 and not _second_stomp and progress >= 0.72:
					_second_stomp = true
					_emit_bus(&"haptic_requested", ["blovin_tremor"])
					_emit_bus(&"sfx_requested", ["blovin_tremor", _self_pos()])
					_spawn_expanding_ring(_self_pos(), 1.1, 11.5, 9.5, 15.0, 0.85, Color("#7397ad"), true)

	func _on_reset_custom() -> void:
		_clear_frost_traction()

	func _on_healed_custom() -> void:
		_clear_frost_traction()

	func _on_cleanup_custom() -> void:
		_clear_frost_traction()


## ============================================================================
## 7. ANIVORA WARDEN — Ruin Guardian & Overhead Dragon Manifestation (Anivora)
## Accompanied by a real 3D 14-bone DragonRig circling & swooping overhead!
## ============================================================================
class AnivoraWardenBoss extends BossBase:
	var _overhead_dragon: DragonRig = null
	var _dragon_mode: String = "circle_sky"
	var _dragon_target: Vector3 = Vector3.ZERO
	var _combo_hits: int = 0
	var _drops_spawned: int = 0

	func _configure_boss_profile() -> void:
		boss_id = "anivora_warden"
		display_name_ar = "حارس الأطلال وتجلّي التنين"
		display_name_en = "Anivora Ruin Warden"
		realm_id = "anivora"
		unlocked_ability = "blade_shadow_union"
		max_hp = 360.0
		move_speed = 4.7
		preferred_range = 4.5
		stagger_max = 95.0
		mesh_height = 2.45
		mesh_shoulder_width = 0.80
		mesh_horned = false
		mesh_has_shield = false
		mesh_has_staff = true
		corrupt_wash_color = Color("#3d3936")
		corrupt_accent_color = Color("#6e645b")
		healed_wash_color = Color("#948d7a")
		healed_accent_color = Color("#ded6c4")

	func _build_custom_boss_meshes(_visual_parent: Node3D) -> void:
		if _overhead_dragon != null and is_instance_valid(_overhead_dragon):
			_overhead_dragon.cleanup()
			_overhead_dragon.queue_free()
		_overhead_dragon = DragonRig.new()
		_overhead_dragon.name = "AnivoraOverheadDragon"
		_overhead_dragon.top_level = true
		add_child(_overhead_dragon)
		_dragon_mode = "circle_sky"
		_dragon_target = arena_center + Vector3(0.0, 9.5, 0.0)
		if _overhead_dragon.is_inside_tree():
			_overhead_dragon.global_position = _dragon_target
		else:
			_overhead_dragon.position = _dragon_target

	func get_dragon_rig() -> DragonRig:
		return _overhead_dragon

	func _on_boss_physics_tick(dt: float) -> void:
		if _overhead_dragon != null and is_instance_valid(_overhead_dragon):
			var target: Vector3 = _dragon_target if _dragon_mode == "swoop_attack" else (arena_center + Vector3(0.0, 9.5, 0.0))
			_overhead_dragon.set_behavior_pose(_dragon_mode, dt, target)

	func _select_next_pattern() -> Dictionary:
		var mod: int = _pattern_index % 3
		match mod:
			0:
				return {"name": "ruin_blade_combo", "telegraph": 0.62, "duration": 0.85 if phase >= 2 else 0.62, "recover": 1.0}
			1:
				return {"name": "dragon_swoop_barrage", "telegraph": 0.85, "duration": 1.15, "recover": 1.15}
			_:
				return {"name": "ash_pillar_wave", "telegraph": 0.68, "duration": 0.55, "recover": 1.0}

	func _on_pattern_telegraph(pattern_name: String) -> void:
		if pattern_name == "dragon_swoop_barrage":
			var p_pos: Vector3 = _node_pos(player_ref) if (player_ref != null and is_instance_valid(player_ref)) else arena_center
			_dragon_target = p_pos + Vector3(0.0, 2.2, 0.0)
			_spawn_telegraph_indicator(p_pos, 2.4, 0.85, false)
			_emit_bus(&"sfx_requested", ["dragon_rumble", _dragon_target])
		else:
			_spawn_telegraph_indicator(_self_pos(), 2.6, 0.65, false)

	func _on_pattern_start(pattern_name: String) -> void:
		_combo_hits = 0
		_drops_spawned = 0
		if pattern_name == "dragon_swoop_barrage":
			_dragon_mode = "swoop_attack"

	func _on_pattern_tick(pattern_name: String, progress: float, _dt: float) -> void:
		match pattern_name:
			"ruin_blade_combo":
				var max_hits: int = 3 if phase >= 2 else 2
				var desired: int = int(progress * float(max_hits)) + 1
				if _combo_hits < mini(max_hits, desired):
					_combo_hits += 1
					if player_ref != null and is_instance_valid(player_ref):
						_locked_dir = _flat_dir_to(_node_pos(player_ref))
					velocity.x = _locked_dir.x * 8.5
					velocity.z = _locked_dir.z * 8.5
					_deal_melee_strike(_self_pos(), _locked_dir, 3.3, 80.0, 15.0, 5.5, false, true)
					_emit_bus(&"sfx_requested", ["sword_light", _self_pos()])

			"dragon_swoop_barrage":
				var max_drops: int = 4 if phase >= 2 else 3
				var desired_drops: int = int(progress * float(max_drops)) + 1
				while _drops_spawned < mini(max_drops, desired_drops):
					_drops_spawned += 1
					var drop_pos: Vector3 = _dragon_target
					if _overhead_dragon != null and is_instance_valid(_overhead_dragon):
						var head_pos: Vector3 = _overhead_dragon.get_head_global_position()
						drop_pos = Vector3(head_pos.x, arena_center.y, head_pos.z)
					else:
						drop_pos = arena_center + Vector3(float(_drops_spawned - 2) * 3.0, 0.0, 0.0)
					_spawn_expanding_ring(drop_pos, 0.6, 4.2, 6.8, 15.0, 0.9, Color("#b73e29"), false)
					arena_hazard_spawned.emit({
						"type": "dragon_ink_drop",
						"boss_id": boss_id,
						"pos": drop_pos,
					})

			"ash_pillar_wave":
				if _combo_hits == 0 and progress >= 0.3:
					_combo_hits = 1
					var origin: Vector3 = _self_pos() + Vector3(0.0, 1.2, 0.0) + _locked_dir * 0.9
					_spawn_boss_projectile(origin, _locked_dir.rotated(Vector3.UP, 0.16), 15.0, 15.0, 0.4, Color("#b73e29"), 3.4, true)
					_spawn_boss_projectile(origin, _locked_dir.rotated(Vector3.UP, -0.16), 15.0, 15.0, 0.4, Color("#b73e29"), 3.4, true)
					_emit_bus(&"sfx_requested", ["sword_heavy", origin])

	func _on_pattern_end(pattern_name: String) -> void:
		if pattern_name == "dragon_swoop_barrage" and not _healed:
			_dragon_mode = "circle_sky"

	func _on_reset_custom() -> void:
		_dragon_mode = "circle_sky"

	func _on_healed_custom() -> void:
		_dragon_mode = "dissolving"

	func _on_cleanup_custom() -> void:
		if _overhead_dragon != null and is_instance_valid(_overhead_dragon):
			_overhead_dragon.cleanup()
			_overhead_dragon.queue_free()
		_overhead_dragon = null


## ============================================================================
## 8. ARKOS — Gear Architect (Mekavor) [PROPOSAL]
## Rotating seal-beam sweeps (cut short by Ink Barriers!) & chasm gear shifts
## requiring both Ink Barrier & Ink Bridge.
## ============================================================================
class ArkosBoss extends BossBase:
	var _clockwork_halo: MeshInstance3D = null
	var _beam_mesh: MeshInstance3D = null
	var _beam_start_yaw: float = 0.0
	var _beam_hit_cooldown: float = 0.0
	var _action_fired: bool = false

	func _configure_boss_profile() -> void:
		boss_id = "arkos"
		display_name_ar = "أركوس — مهندس التروس"
		display_name_en = "Arkos, Gear Architect [PROPOSAL]"
		realm_id = "mekavor"
		unlocked_ability = "dual_construct"
		max_hp = 370.0
		move_speed = 4.1
		preferred_range = 6.4
		stagger_max = 105.0
		mesh_height = 2.55
		mesh_shoulder_width = 0.88
		mesh_horned = true
		mesh_has_shield = false
		mesh_has_staff = true
		corrupt_wash_color = Color("#45433b")
		corrupt_accent_color = Color("#7d7359")
		healed_wash_color = Color("#889681")
		healed_accent_color = Color("#d7dfd0")

	func _build_custom_boss_meshes(visual_parent: Node3D) -> void:
		_clockwork_halo = MeshInstance3D.new()
		_clockwork_halo.name = "ArkosClockworkHalo"
		_clockwork_halo.mesh = InkMeshBuilder.build_clockwork_ring_mesh(1.85, 12)
		_clockwork_halo.position = Vector3(0.0, mesh_height * 0.68, 0.45)
		_clockwork_halo.rotation_degrees = Vector3(90.0, 0.0, 0.0)
		_clockwork_halo.material_override = _body_mat
		visual_parent.add_child(_clockwork_halo)

		_beam_mesh = MeshInstance3D.new()
		_beam_mesh.name = "RotatingSealBeam"
		var cyl: CylinderMesh = CylinderMesh.new()
		cyl.top_radius = 0.16
		cyl.bottom_radius = 0.16
		cyl.height = 1.0
		cyl.radial_segments = 8
		_beam_mesh.mesh = cyl
		_beam_mesh.material_override = InkMeshBuilder.make_seal_material(Color("#b73e29")).duplicate() as StandardMaterial3D
		_beam_mesh.visible = false
		visual_parent.add_child(_beam_mesh)

	func _on_boss_physics_tick(dt: float) -> void:
		if _clockwork_halo != null and is_instance_valid(_clockwork_halo):
			var spin: float = 0.35 if _healed else (1.8 if phase >= 2 else 1.1)
			_clockwork_halo.rotation.z += dt * spin
		if _beam_hit_cooldown > 0.0:
			_beam_hit_cooldown = maxf(0.0, _beam_hit_cooldown - dt)

	func _select_next_pattern() -> Dictionary:
		var mod: int = _pattern_index % 3
		match mod:
			0:
				return {"name": "rotating_seal_beam", "telegraph": 0.82, "duration": 1.45, "recover": 1.2}
			1:
				return {"name": "chasm_gear_shift", "telegraph": 0.78, "duration": 0.65, "recover": 1.05}
			_:
				return {"name": "pendulum_strike", "telegraph": 0.65, "duration": 0.58, "recover": 1.0}

	func _on_pattern_telegraph(pattern_name: String) -> void:
		if pattern_name == "rotating_seal_beam":
			_spawn_telegraph_indicator(_self_pos(), 1.1, 0.82, true, 14.0, _locked_dir)
		else:
			_spawn_telegraph_indicator(_self_pos(), 2.8, 0.7, false)

	func _on_pattern_start(pattern_name: String) -> void:
		_action_fired = false
		_beam_hit_cooldown = 0.0
		if pattern_name == "rotating_seal_beam":
			_beam_start_yaw = atan2(-_locked_dir.x, -_locked_dir.z) - deg_to_rad(90.0)
			if _beam_mesh != null:
				_beam_mesh.visible = true
			_emit_bus(&"sfx_requested", ["ink_solidify", _self_pos()])
			arena_hazard_spawned.emit({"type": "rotating_seal_beam", "boss_id": boss_id, "origin": _self_pos()})

	func _on_pattern_tick(pattern_name: String, progress: float, _dt: float) -> void:
		match pattern_name:
			"rotating_seal_beam":
				var sweep_arc: float = deg_to_rad(270.0 if phase >= 2 else 180.0)
				var cur_yaw: float = _beam_start_yaw + sweep_arc * progress
				var beam_dir: Vector3 = Vector3(-sin(cur_yaw), 0.0, -cos(cur_yaw)).normalized()
				var beam_origin: Vector3 = _self_pos() + Vector3(0.0, 1.25, 0.0)
				var max_len: float = 15.0
				var actual_len: float = max_len

				# Ink Barrier (Layer 4) or stone cover (Layer 1) slices beam short!
				if is_inside_tree() and get_world_3d() != null and get_world_3d().direct_space_state != null:
					var q: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(beam_origin, beam_origin + beam_dir * max_len)
					q.collision_mask = LAYER_TERRAIN | LAYER_INK_CONSTRUCT
					q.collide_with_bodies = true
					q.exclude = [get_rid()]
					var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(q)
					if not hit.is_empty():
						var hpos: Vector3 = hit.get("position", beam_origin + beam_dir * max_len) as Vector3
						actual_len = clampf(beam_origin.distance_to(hpos), 0.6, max_len)

				if _beam_mesh != null and is_instance_valid(_beam_mesh):
					_beam_mesh.visible = true
					var basis_inv: Basis = (global_transform.basis if is_inside_tree() else transform.basis).inverse()
					var local_dir: Vector3 = basis_inv * beam_dir
					_beam_mesh.position = Vector3(0.0, 1.25, 0.0) + local_dir * (actual_len * 0.5)
					_beam_mesh.scale = Vector3(1.0, actual_len, 1.0)
					_beam_mesh.rotation = Vector3(PI * 0.5, atan2(-local_dir.x, -local_dir.z), 0.0)

				if _beam_hit_cooldown <= 0.0 and player_ref != null and is_instance_valid(player_ref):
					var p_pos: Vector3 = _node_pos(player_ref) + Vector3(0.0, 1.0, 0.0)
					var to_p: Vector3 = p_pos - beam_origin
					var proj_d: float = to_p.dot(beam_dir)
					if proj_d > 0.4 and proj_d <= actual_len:
						var perp: Vector3 = to_p - beam_dir * proj_d
						if Vector2(perp.x, perp.z).length() <= 0.85 and absf(perp.y) <= 1.2:
							_beam_hit_cooldown = 0.65
							_apply_hit_to_player(16.0, beam_dir * 6.5, true)

			"chasm_gear_shift":
				if not _action_fired and progress >= 0.3:
					_action_fired = true
					_spawn_expanding_ring(_self_pos(), 1.2, 13.0, 9.0, 15.0, 0.85, Color("#b73e29"), false)
					var origin: Vector3 = _self_pos() + Vector3(0.0, 1.2, 0.0) + _locked_dir * 1.0
					_spawn_boss_projectile(origin, _locked_dir, 15.5, 14.0, 0.42, Color("#b73e29"), 3.5, true)
					_emit_bus(&"sfx_requested", ["blovin_tremor", _self_pos()])
					arena_hazard_spawned.emit({
						"type": "chasm_shift",
						"boss_id": boss_id,
						"center": arena_center,
						"duration": 5.5,
					})

			"pendulum_strike":
				if progress < 0.7:
					velocity.x = _locked_dir.x * 11.5
					velocity.z = _locked_dir.z * 11.5
					if not _action_fired:
						if _deal_melee_strike(_self_pos(), _locked_dir, 3.4, 75.0, 17.0, 6.5, false, true):
							_action_fired = true

	func _on_pattern_end(pattern_name: String) -> void:
		if pattern_name == "rotating_seal_beam" and _beam_mesh != null:
			_beam_mesh.visible = false

	func _on_reset_custom() -> void:
		if _beam_mesh != null:
			_beam_mesh.visible = false

	func _on_healed_custom() -> void:
		if _beam_mesh != null:
			_beam_mesh.visible = false
