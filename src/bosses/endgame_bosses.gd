class_name EndgameBosses
extends RefCounted

## Factory & implementations for the 2 canonical Nihilor endgame climax bosses:
## 1. "ink_dragon"       (نيهيلور المرحلة 1 — التنين الحبري):
##    Wraps real 14-bone skinned 3D DragonRig, circles the paper void, performs
##    Paper-Edge Erasure sweeps forcing Ink Bridge crossings, swoops low for
##    head/core strikes, and upon defeat triggers Shadow fading & Final Bridge readiness!
## 2. "unmasked_teacher" (نيهيلور المرحلة 3 — المعلّم بلا قناع):
##    Strongest final multi-phase swordsman boss fought by the Shadowless warrior;
##    mirrored calligraphic slashes, feints, rapid parryable flurries, wave arcs,
##    and upon defeat emits EventBus.game_victory_reached!


static func spawn_endgame_boss(
	boss_id: String,
	parent: Node3D,
	arena_center: Vector3,
	player_ref: Node3D,
	ink_caster_ref: Node3D
) -> BossBase:
	var boss: BossBase = null
	match boss_id:
		"ink_dragon":
			boss = InkDragonBoss.new()
		"unmasked_teacher":
			boss = UnmaskedTeacherBoss.new()
		_:
			boss = InkDragonBoss.new()

	boss.name = "EndgameBoss_%s" % boss_id
	if parent != null:
		parent.add_child(boss)
	boss.setup_boss(player_ref, arena_center, "nihilor", ink_caster_ref)
	return boss


## ============================================================================
## NIHILOR STAGE 1 — THE INK DRAGON (التنين الحبري)
## Wraps 14-bone DragonRig (canonical dense black ink entity #3), performs
## Paper-Edge Erasure sweeps & low head swoops, then unlocks Final Bridge!
## ============================================================================
class InkDragonBoss extends BossBase:
	var _dragon_rig: DragonRig = null
	var _dragon_mode: String = "circle_sky"
	var _dragon_target: Vector3 = Vector3.ZERO
	var _erasure_active_timer: float = 0.0
	var _erasure_meshes: Array[MeshInstance3D] = []
	var _rain_drops_fired: int = 0
	var _swoop_hit_done: bool = false
	var _erasure_triggered: bool = false

	func _configure_boss_profile() -> void:
		boss_id = "ink_dragon"
		display_name_ar = "التنين الحبري"
		display_name_en = "The Ink Dragon"
		realm_id = "nihilor"
		unlocked_ability = "final_bridge_ready"
		is_endgame_boss = true
		uses_gravity = false
		uses_default_fighter_visual = false
		max_hp = 420.0
		move_speed = 6.5
		preferred_range = 6.5
		trigger_radius = 22.0
		stagger_max = 110.0
		mesh_height = 3.2

	func _build_custom_boss_meshes(_visual_parent: Node3D) -> void:
		if _dragon_rig != null and is_instance_valid(_dragon_rig):
			_dragon_rig.cleanup()
			_dragon_rig.queue_free()
		_dragon_rig = DragonRig.new()
		_dragon_rig.name = "NihilorInkDragonRig"
		_dragon_rig.top_level = true
		add_child(_dragon_rig)
		_dragon_mode = "circle_sky"
		_dragon_target = arena_center + Vector3(0.0, 6.0, 0.0)
		if _dragon_rig.is_inside_tree():
			_dragon_rig.global_position = _dragon_target
		else:
			_dragon_rig.position = _dragon_target
		_dragon_rig.set_behavior_pose("circle_sky", 0.016, _dragon_target)

	func _modify_incoming_damage(amount: float, _is_heavy: bool) -> float:
		if _dragon_rig != null and is_instance_valid(_dragon_rig):
			_dragon_rig.set_hit_flash(1.0)
		return amount

	func get_dragon_rig() -> DragonRig:
		return _dragon_rig

	func get_bone_count() -> int:
		if _dragon_rig != null and is_instance_valid(_dragon_rig):
			return _dragon_rig.get_bone_count()
		return 0

	func get_camera_focus_point() -> Vector3:
		if _dragon_rig != null and is_instance_valid(_dragon_rig):
			return _dragon_rig.get_head_global_position()
		return _self_pos() + Vector3(0.0, 3.0, 0.0)

	func _on_boss_physics_tick(dt: float) -> void:
		if _erasure_active_timer > 0.0:
			_erasure_active_timer -= dt
			if _erasure_active_timer <= 0.0:
				_clear_erasure_visuals()
				arena_hazard_spawned.emit({
					"type": "paper_edge_erasure_restored",
					"boss_id": boss_id,
					"erased_segments": ["outer_west", "outer_east"],
				})

		if _dragon_rig == null or not is_instance_valid(_dragon_rig):
			return

		var pose_mode: String = _dragon_mode
		if _healed or state == BossState.HEALING or state == BossState.HEALED:
			pose_mode = "dissolving"
		elif state == BossState.STAGGERED:
			pose_mode = "staggered"

		var pose_target: Vector3 = _dragon_target
		if pose_mode == "circle_sky":
			pose_target = arena_center + Vector3(0.0, 5.2, 0.0)
		elif pose_mode == "staggered":
			pose_target = arena_center + Vector3(0.0, 0.85, -1.5)

		_dragon_rig.set_behavior_pose(pose_mode, dt, pose_target)

		# Position strikable core collider low during swoops/recover/stagger so warrior strikes head!
		var desired_pos: Vector3 = arena_center + Vector3(0.0, 3.2, -3.5)
		if state == BossState.STAGGERED or state == BossState.RECOVER:
			if player_ref != null and is_instance_valid(player_ref):
				var to_p: Vector3 = _flat_dir_to(_node_pos(player_ref))
				desired_pos = _node_pos(player_ref) - to_p * 2.2
				desired_pos.y = arena_center.y + 0.55
			else:
				desired_pos = arena_center + Vector3(0.0, 0.55, -2.0)
		elif pose_mode == "swoop_attack" or pose_mode == "erase_sweep":
			desired_pos = _dragon_target
			desired_pos.y = arena_center.y + 0.9

		if is_inside_tree():
			global_position = global_position.lerp(desired_pos, clampf(dt * 4.2, 0.0, 1.0))
		else:
			position = position.lerp(desired_pos, clampf(dt * 4.2, 0.0, 1.0))

	func _tick_neutral_movement(_dir_to_player: Vector3, _dist_to_player: float, _dt: float) -> void:
		velocity = Vector3.ZERO
		_dragon_mode = "circle_sky"

	func _select_next_pattern() -> Dictionary:
		var mod: int = _pattern_index % 3
		match mod:
			0:
				return {"name": "paper_edge_erasure", "telegraph": 0.9, "duration": 1.35, "recover": 1.45}
			1:
				return {"name": "ink_rain_circle", "telegraph": 0.72, "duration": 1.05, "recover": 1.15}
			_:
				return {"name": "low_head_swoop", "telegraph": 0.78, "duration": 0.95, "recover": 1.75}

	func _on_pattern_telegraph(pattern_name: String) -> void:
		var p_pos: Vector3 = _node_pos(player_ref) if (player_ref != null and is_instance_valid(player_ref)) else arena_center
		if pattern_name == "paper_edge_erasure":
			_dragon_target = arena_center + Vector3(0.0, 2.2, 0.0)
			_spawn_telegraph_indicator(arena_center + Vector3(-8.5, 0.0, 0.0), 3.6, 0.9, false)
			_spawn_telegraph_indicator(arena_center + Vector3(8.5, 0.0, 0.0), 3.6, 0.9, false)
			_emit_bus(&"sfx_requested", ["dragon_rumble", arena_center])
			_emit_bus(&"status_toast", ["التنين يمحو حواف الصفحة — ارسم جسراً من الحبر!", 2.6])
		elif pattern_name == "low_head_swoop":
			_dragon_target = p_pos + Vector3(0.0, 0.9, 0.0)
			_spawn_telegraph_indicator(p_pos, 1.8, 0.78, true, 12.0, _locked_dir)
			_emit_bus(&"sfx_requested", ["dragon_rumble", _dragon_target])
		else:
			_dragon_target = p_pos + Vector3(0.0, 4.5, 0.0)
			_spawn_telegraph_indicator(p_pos, 2.5, 0.72, false)

	func _on_pattern_start(pattern_name: String) -> void:
		_rain_drops_fired = 0
		_swoop_hit_done = false
		_erasure_triggered = false
		match pattern_name:
			"paper_edge_erasure":
				_dragon_mode = "erase_sweep"
			"low_head_swoop":
				_dragon_mode = "swoop_attack"
			_:
				_dragon_mode = "circle_sky"

	func trigger_paper_edge_erasure() -> void:
		_clear_erasure_visuals()
		_erasure_active_timer = 6.5
		var erased_offsets: Array[Vector3] = [
			Vector3(-8.5, 0.06, 0.0),
			Vector3(8.5, 0.06, 0.0),
		]
		var host: Node = get_parent() if get_parent() != null else self
		for off: Vector3 in erased_offsets:
			var void_patch: MeshInstance3D = MeshInstance3D.new()
			void_patch.name = "ErasedPaperVoidPatch"
			var plane: PlaneMesh = PlaneMesh.new()
			plane.size = Vector2(6.8, 13.0)
			void_patch.mesh = plane
			var void_mat: StandardMaterial3D = StandardMaterial3D.new()
			void_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			void_mat.albedo_color = Color("#f6f3eb")
			void_patch.material_override = void_mat
			host.add_child(void_patch)
			var patch_pos: Vector3 = arena_center + off
			if void_patch.is_inside_tree():
				void_patch.global_position = patch_pos
			else:
				void_patch.position = patch_pos
			_erasure_meshes.append(void_patch)

		_emit_bus(&"sfx_requested", ["dragon_rumble", arena_center])
		_emit_bus(&"haptic_requested", ["heavy_impact"])
		arena_hazard_spawned.emit({
			"type": "paper_edge_erasure",
			"boss_id": boss_id,
			"erased_segments": ["outer_west", "outer_east"],
			"duration": 6.5,
			"center": arena_center,
		})

	func _clear_erasure_visuals() -> void:
		for m: MeshInstance3D in _erasure_meshes:
			if m != null and is_instance_valid(m):
				m.queue_free()
		_erasure_meshes.clear()
		_erasure_active_timer = 0.0

	func _on_pattern_tick(pattern_name: String, progress: float, _dt: float) -> void:
		match pattern_name:
			"paper_edge_erasure":
				var sweep_x: float = lerpf(-11.0, 11.0, progress)
				_dragon_target = arena_center + Vector3(sweep_x, 1.4, sin(progress * PI) * 3.0)
				if not _erasure_triggered and progress >= 0.35:
					_erasure_triggered = true
					trigger_paper_edge_erasure()
					_spawn_expanding_ring(arena_center, 1.8, 14.0, 10.0, 16.0, 0.95, Color("#b73e29"), false)

			"ink_rain_circle":
				var max_drops: int = 5 if phase >= 2 else 4
				var desired: int = int(progress * float(max_drops)) + 1
				while _rain_drops_fired < mini(max_drops, desired):
					_rain_drops_fired += 1
					var angle: float = float(_rain_drops_fired) * (TAU / float(max_drops))
					var drop_pos: Vector3 = arena_center + Vector3(cos(angle) * 4.8, 0.0, sin(angle) * 4.8)
					if _rain_drops_fired == 1 and player_ref != null and is_instance_valid(player_ref):
						drop_pos = _node_pos(player_ref)
					_spawn_expanding_ring(drop_pos, 0.5, 3.8, 7.2, 15.0, 0.9, Color("#b73e29"), false)
					_emit_bus(&"sfx_requested", ["ink_solidify", drop_pos])

			"low_head_swoop":
				if not _swoop_hit_done and progress >= 0.32 and progress <= 0.72:
					if _deal_melee_strike(_self_pos(), _locked_dir, 4.2, 85.0, 20.0, 8.0, false, true):
						_swoop_hit_done = true

	func _on_pattern_end(_pattern_name: String) -> void:
		if not _healed:
			_dragon_mode = "circle_sky"

	func _on_zero_hp() -> void:
		if _healed:
			return
		_healed = true
		_encounter_active = false
		_cleanup_hazards()
		_clear_erasure_visuals()
		_dragon_mode = "dissolving"
		collision_layer = 0
		collision_mask = 0
		if is_in_group("enemies"):
			remove_from_group("enemies")
		_enter_state(BossState.HEALING)
		_emit_bus(&"sfx_requested", ["dragon_rumble", _self_pos()])
		_emit_bus(&"sfx_requested", ["heal_chime", _self_pos()])
		_emit_bus(&"boss_healed", [boss_id, realm_id, unlocked_ability])
		_emit_bus(&"status_toast", ["تبدّد التنين الحبري — استعدّ للجسر الأخير", 3.4])
		arena_hazard_spawned.emit({
			"type": "final_bridge_ready",
			"boss_id": boss_id,
			"realm_id": realm_id,
		})
		boss_healed_signal.emit(boss_id, realm_id, unlocked_ability)

	func _on_reset_custom() -> void:
		_clear_erasure_visuals()
		_dragon_mode = "circle_sky"

	func _on_cleanup_custom() -> void:
		_clear_erasure_visuals()
		if _dragon_rig != null and is_instance_valid(_dragon_rig):
			_dragon_rig.cleanup()
			_dragon_rig.queue_free()
		_dragon_rig = null


## ============================================================================
## NIHILOR STAGE 3 — THE UNMASKED TEACHER (المعلّم بلا قناع)
## Strongest final multi-phase swordsman duel fought by the Shadowless warrior.
## Mirrored slashes, feints, rapid parryable flurries, wave arcs -> Victory!
## ============================================================================
class UnmaskedTeacherBoss extends BossBase:
	var _stroke_index: int = 0
	var _feint_cut_done: bool = false
	var _wave_fired: bool = false
	var _thrust_hit_done: bool = false
	var _victory_emitted: bool = false

	func _configure_boss_profile() -> void:
		boss_id = "unmasked_teacher"
		display_name_ar = "المعلّم بلا قناع"
		display_name_en = "The Unmasked Teacher"
		realm_id = "nihilor"
		unlocked_ability = "mastery_complete"
		is_endgame_boss = true
		max_hp = 480.0
		move_speed = 5.6
		preferred_range = 3.8
		stagger_max = 115.0
		mesh_height = 2.38
		mesh_shoulder_width = 0.76
		mesh_horned = false
		mesh_has_shield = false
		mesh_has_staff = true
		# Austere calligraphic iron-slate & pale parchment silk (non-black-ink grandmaster!)
		corrupt_wash_color = Color("#283036")
		corrupt_accent_color = Color("#c7bfb0")
		healed_wash_color = Color("#8f9a98")
		healed_accent_color = Color("#eae4d7")

	func _build_custom_boss_meshes(visual_parent: Node3D) -> void:
		# Grandmaster crimson seal sash & calligraphy blade silhouette
		var sash: MeshInstance3D = MeshInstance3D.new()
		sash.name = "GrandmasterSash"
		var prism: PrismMesh = PrismMesh.new()
		prism.size = Vector3(0.44, 0.92, 0.14)
		sash.mesh = prism
		sash.position = Vector3(0.0, mesh_height * 0.52, 0.30)
		sash.rotation_degrees = Vector3(12.0, 0.0, 0.0)
		sash.material_override = InkMeshBuilder.make_seal_material(Color("#b73e29")).duplicate() as StandardMaterial3D
		visual_parent.add_child(sash)

	func _on_phase_two_entered() -> void:
		_emit_bus(&"status_toast", ["المعلّم يرفع سيفه بلا قناع — أرني ما تعلّمت!", 2.8])

	func _select_next_pattern() -> Dictionary:
		var count: int = 5 if phase >= 2 else 4
		var mod: int = _pattern_index % count
		match mod:
			0:
				return {"name": "mirrored_slash", "telegraph": 0.52, "duration": 0.85, "recover": 0.92}
			1:
				return {"name": "calligraphic_feint", "telegraph": 0.68, "duration": 0.68, "recover": 0.98}
			2:
				return {"name": "parry_flurry", "telegraph": 0.55, "duration": 1.15 if phase >= 2 else 0.95, "recover": 1.15}
			3:
				return {"name": "white_page_wave_arc", "telegraph": 0.62, "duration": 0.6, "recover": 0.95}
			_:
				return {"name": "master_thrust", "telegraph": 0.66, "duration": 0.52, "recover": 1.15}

	func _on_pattern_telegraph(pattern_name: String) -> void:
		if pattern_name == "master_thrust":
			_spawn_telegraph_indicator(_self_pos(), 1.15, 0.66, true, 12.0, _locked_dir)
		elif pattern_name == "white_page_wave_arc":
			_spawn_telegraph_indicator(_self_pos(), 2.8, 0.62, false)
		else:
			_spawn_telegraph_indicator(_self_pos(), 2.3, 0.55, false)

	func _on_pattern_start(_pattern_name: String) -> void:
		_stroke_index = 0
		_feint_cut_done = false
		_wave_fired = false
		_thrust_hit_done = false

	func _on_pattern_tick(pattern_name: String, progress: float, _dt: float) -> void:
		match pattern_name:
			"mirrored_slash":
				# Mirrors the warrior's 3-hit calligraphic combo (parryable rhythm!)
				var desired: int = int(progress * 3.0) + 1
				if _stroke_index < mini(3, desired):
					_stroke_index += 1
					if player_ref != null and is_instance_valid(player_ref):
						_locked_dir = _flat_dir_to(_node_pos(player_ref))
					velocity.x = _locked_dir.x * 10.5
					velocity.z = _locked_dir.z * 10.5
					var dmg: float = 14.0 if _stroke_index < 3 else 19.0
					_deal_melee_strike(_self_pos(), _locked_dir, 3.3, 80.0, dmg, 5.5, false, false)
					_emit_bus(&"sfx_requested", ["sword_heavy" if _stroke_index == 3 else "sword_light", _self_pos()])

			"calligraphic_feint":
				# Baits early dodge during first 45%, then steps sideways and strikes sharply!
				if progress < 0.45:
					var sidestep: Vector3 = Vector3(-_locked_dir.z, 0.0, _locked_dir.x) * _orbit_sign
					velocity.x = sidestep.x * 7.2
					velocity.z = sidestep.z * 7.2
				elif not _feint_cut_done:
					_feint_cut_done = true
					if player_ref != null and is_instance_valid(player_ref):
						_locked_dir = _flat_dir_to(_node_pos(player_ref))
					velocity.x = _locked_dir.x * 13.0
					velocity.z = _locked_dir.z * 13.0
					_deal_melee_strike(_self_pos(), _locked_dir, 3.6, 95.0, 18.0, 6.5, false, false)
					_emit_bus(&"sfx_requested", ["sword_heavy", _self_pos()])

			"parry_flurry":
				var max_strokes: int = 5 if phase >= 2 else 4
				var desired_s: int = int(progress * float(max_strokes)) + 1
				if _stroke_index < mini(max_strokes, desired_s):
					_stroke_index += 1
					if player_ref != null and is_instance_valid(player_ref):
						_locked_dir = _flat_dir_to(_node_pos(player_ref))
					velocity.x = _locked_dir.x * 8.8
					velocity.z = _locked_dir.z * 8.8
					_deal_melee_strike(_self_pos(), _locked_dir, 3.1, 75.0, 12.0, 4.0, false, false)
					_emit_bus(&"sfx_requested", ["sword_light", _self_pos()])

			"white_page_wave_arc":
				if not _wave_fired and progress >= 0.32:
					_wave_fired = true
					var origin: Vector3 = _self_pos() + Vector3(0.0, 1.25, 0.0) + _locked_dir * 0.9
					var count: int = 5 if phase >= 2 else 3
					for idx: int in range(count):
						var ang: float = deg_to_rad(-36.0 + 72.0 * float(idx) / float(maxi(1, count - 1)))
						_spawn_boss_projectile(origin, _locked_dir.rotated(Vector3.UP, ang), 17.5, 16.0, 0.4, Color("#b73e29"), 3.2, false)
					_emit_bus(&"sfx_requested", ["sword_heavy", origin])
					arena_hazard_spawned.emit({"type": "white_page_wave_arc", "boss_id": boss_id, "origin": origin})

			"master_thrust":
				if progress < 0.72:
					velocity.x = _locked_dir.x * 17.5
					velocity.z = _locked_dir.z * 17.5
					if not _thrust_hit_done:
						if _deal_melee_strike(_self_pos(), _locked_dir, 3.6, 55.0, 22.0, 8.5, false, false):
							_thrust_hit_done = true
				else:
					velocity.x *= 0.45
					velocity.z *= 0.45

	func _on_zero_hp() -> void:
		if _victory_emitted:
			return
		_victory_emitted = true
		heal_guardian()
		_emit_bus(&"status_toast", ["اكتمل الطريق — لم تَعُد بحاجةٍ إلى ظلّك", 4.0])
		_emit_bus(&"game_victory_reached", [])

	func _on_reset_custom() -> void:
		_victory_emitted = false
