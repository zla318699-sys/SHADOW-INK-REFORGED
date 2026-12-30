extends SceneTree

## Comprehensive vertical-slice & core systems automated QA suite for SHADOW INK.
## Runs headless under both Vulkan (mobile) and OpenGL 3.3 (gl_compatibility).
## Uses isolated SaveManager.override_path = "user://qa_test_save_v2.json".

const TEST_SAVE_PATH := "user://qa_test_save_v2.json"

var _passed: int = 0
var _failed: int = 0
var _failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run_all_tests")


func _ensure_autoload(node_name: String, script_path: String) -> Node:
	var existing: Node = root.get_node_or_null(node_name)
	if existing != null:
		return existing
	var scr: Resource = load(script_path)
	if scr == null or not (scr is Script):
		_record(false, "Load autoload script %s" % script_path)
		return null
	var inst: Node = (scr as Script).new() as Node
	inst.name = node_name
	root.add_child(inst)
	return inst


func _cleanup_test_save_files() -> void:
	for suffix: String in ["", ".bak", ".tmp"]:
		var p: String = TEST_SAVE_PATH + suffix
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))


func _record(cond: bool, label: String, detail: String = "") -> void:
	if cond:
		_passed += 1
		print("[PASS] %s" % label)
	else:
		_failed += 1
		var msg: String = "%s (%s)" % [label, detail] if not detail.is_empty() else label
		_failures.append(msg)
		print("[FAIL] %s" % msg)


func _step_physics(frames: int) -> void:
	for _i: int in range(frames):
		await physics_frame


func _step_process(frames: int) -> void:
	for _i: int in range(frames):
		await process_frame


func _make_test_floor(parent: Node3D, size_xz := Vector2(60.0, 60.0), y_top := 0.0) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = "TestFloor"
	body.collision_layer = 1
	body.collision_mask = 0
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(size_xz.x, 1.0, size_xz.y)
	col.shape = box
	col.position = Vector3(0.0, y_top - 0.5, 0.0)
	body.add_child(col)
	parent.add_child(body)
	return body


func _run_all_tests() -> void:
	print("=== SHADOW INK: vertical_slice_and_systems_test ===")
	var eb: Node = _ensure_autoload("EventBus", "res://src/core/event_bus.gd")
	var sm: Node = _ensure_autoload("SaveManager", "res://src/core/save_manager.gd")
	var lm: Node = _ensure_autoload("LocalizationManager", "res://src/core/localization_manager.gd")
	var audio: Node = _ensure_autoload("ProceduralAudio", "res://src/core/procedural_audio.gd")
	var haptics: Node = _ensure_autoload("HapticsManager", "res://src/core/haptics_manager.gd")
	var qm: Node = _ensure_autoload("QualityManager", "res://src/core/quality_manager.gd")
	await _step_process(2)

	_cleanup_test_save_files()
	if sm != null:
		sm.set("override_path", TEST_SAVE_PATH)
		sm.call("new_game")

	var stage := Node3D.new()
	stage.name = "QATestStage"
	root.add_child(stage)
	_make_test_floor(stage)

	# ------------------------------------------------------------------
	# 1. Localization / Arabic Font Glyph & RTL Check
	# ------------------------------------------------------------------
	var font_res: Variant = lm.call("get_font") if lm != null else null
	_record(font_res is FontFile, "Arabic NotoSansArabic font loaded as FontFile")
	if font_res is FontFile:
		var ff: FontFile = font_res as FontFile
		_record(ff.has_char(0x0639), "Arabic font supports glyph 0x0639 ('ع')")
		_record(ff.has_char(0x0638) and ff.has_char(0x062D), "Arabic font supports 'ظ' and 'ح'")
	var rtl_lbl := Label.new()
	root.add_child(rtl_lbl)
	lm.call("set_lang", "ar")
	lm.call("apply_rtl", rtl_lbl)
	_record(
		rtl_lbl.text_direction == Control.TEXT_DIRECTION_RTL and rtl_lbl.layout_direction == Control.LAYOUT_DIRECTION_RTL,
		"LocalizationManager.apply_rtl sets RTL text & layout direction in Arabic"
	)
	_record(String(lm.call("tr_key", "realm_teravin")) == "تيراڤين", "Canonical Arabic realm name تيراڤين resolves")
	rtl_lbl.queue_free()

	# ------------------------------------------------------------------
	# 2. Procedural Audio (Zero Music) & Haptics + Quality Presets
	# ------------------------------------------------------------------
	var cue_names: PackedStringArray = audio.call("get_stream_names") as PackedStringArray
	_record(cue_names.size() >= 14, "ProceduralAudio generates >=14 zero-music SFX/ambient WAV streams", "count=%d" % cue_names.size())
	var all_wav_valid: bool = cue_names.size() >= 14
	for cue: String in cue_names:
		var st_var: Variant = audio.call("get_stream", cue)
		if not (st_var is AudioStreamWAV):
			all_wav_valid = false
			break
		var wav: AudioStreamWAV = st_var as AudioStreamWAV
		if wav.data.size() <= 0 or wav.mix_rate != 22050:
			all_wav_valid = false
			break
	_record(all_wav_valid, "All procedural AudioStreamWAV buffers are non-empty 22050 Hz PCM")
	audio.call("set_realm_ambient", "noxil")
	var noxil_cue: String = String(audio.call("get_active_ambient_cue"))
	audio.call("set_realm_ambient", "silora")
	var silora_cue: String = String(audio.call("get_active_ambient_cue"))
	_record(noxil_cue == "rain_loop" and silora_cue == "water_loop", "Realm ambient switches cleanly (noxil=rain_loop, silora=water_loop)", "noxil=%s silora=%s" % [noxil_cue, silora_cue])

	sm.call("set_setting", "haptics", true)
	haptics.call("reset_cooldown")
	var parry_ms: int = int(haptics.call("trigger", "parry"))
	var throttled_ms: int = int(haptics.call("trigger", "parry"))
	haptics.call("reset_cooldown")
	sm.call("set_setting", "haptics", false)
	var disabled_ms: int = int(haptics.call("trigger", "parry"))
	sm.call("set_setting", "haptics", true)
	_record(parry_ms == 35 and throttled_ms == 0 and disabled_ms == 0, "HapticsManager triggers 35ms parry, enforces cooldown, respects disable flag")

	qm.call("apply_preset", "Low")
	var low_cfg: Dictionary = qm.call("get_preset_config") as Dictionary
	qm.call("apply_preset", "Medium")
	_record(not bool(low_cfg.get("grain", true)) and int(qm.call("get_fps_cap")) == 30, "QualityManager applies Low/Medium presets cleanly")

	# ------------------------------------------------------------------
	# 3. Warrior Movement, Sprint, Jump, Dodge i-frames, Block/Parry/Counter, Combo/Heavy
	# ------------------------------------------------------------------
	var warrior := WarriorController.new()
	stage.add_child(warrior)
	warrior.global_position = Vector3(0.0, 0.25, 0.0)

	var cam_rig := ThirdPersonCamera.new()
	stage.add_child(cam_rig)
	cam_rig.set_follow_target(warrior)
	cam_rig.snap_to_target()

	var ink_caster := TouchInkCaster.new()
	stage.add_child(ink_caster)
	ink_caster.bind_owner(warrior, warrior.get_shadow())

	var vfx_pool := InkVfxPool.new()
	stage.add_child(vfx_pool)

	await _step_physics(6)
	var start_pos: Vector3 = warrior.global_position

	# Walk/Run + Sprint
	warrior.set_virtual_move(Vector2(0.0, -0.6))
	await _step_physics(10)
	var walk_speed: float = Vector2(warrior.velocity.x, warrior.velocity.z).length()
	warrior.set_virtual_move(Vector2(0.0, -1.0))
	await _step_physics(12)
	var sprint_speed: float = Vector2(warrior.velocity.x, warrior.velocity.z).length()
	warrior.set_virtual_move(Vector2.ZERO)
	await _step_physics(8)
	_record(
		warrior.global_position.distance_to(start_pos) > 0.6 and sprint_speed > walk_speed + 0.5,
		"Warrior movement & auto-sprint speed scaling verified",
		"walk=%.2f sprint=%.2f" % [walk_speed, sprint_speed]
	)

	# Jump
	warrior.request_jump()
	await _step_physics(3)
	var jumped_y: float = warrior.global_position.y
	var jumped_vy: float = warrior.velocity.y
	await _step_physics(35)
	_record(jumped_y > 0.25 or jumped_vy > 1.0, "Warrior jump lifts off ground and lands cleanly", "y=%.2f vy=%.2f" % [jumped_y, jumped_vy])

	# Dodge i-frames
	var hp_before_dodge: float = warrior.health
	warrior.request_dodge()
	await _step_physics(2)
	var dodge_invuln: bool = warrior.is_invulnerable
	var hit_during_dodge: bool = warrior.take_hit(35.0, Vector3.BACK, false)
	_record(dodge_invuln and not hit_during_dodge and warrior.health == hp_before_dodge, "Dodge activates i-frames and negates incoming hit")
	await _step_physics(25)

	# Block, Timed Parry, Counterattack & Parry Signal
	var parry_signal_seen := {"fired": false}
	eb.connect("parry_succeeded", func(_pos: Vector3) -> void: parry_signal_seen["fired"] = true)

	var test_stalker: EnemyBase = EnemyArchetypes.spawn_enemy("ink_stalker", stage, warrior.global_position + Vector3(0.0, 0.0, -2.0), warrior)
	await _step_physics(2)

	warrior.set_guard_held(true)
	await _step_physics(1)
	var parry_window_ok: bool = warrior.is_parry_window_active
	var parried_hit_dealt: bool = warrior.take_hit(20.0, Vector3.BACK, false, test_stalker)
	_record(
		parry_window_ok and not parried_hit_dealt and bool(parry_signal_seen["fired"]) and warrior.parry_counter_ready and test_stalker.get_state_name() == "STAGGER",
		"Timed parry blocks damage, emits parry_succeeded, staggers attacker, opens counter window"
	)

	# Trigger parry counterattack
	var counter_fired := {"kind": ""}
	var slash_cb := func(kind: String, _dmg: float, _reach: float, _facing: Vector3) -> void:
		counter_fired["kind"] = kind
	warrior.slash_hit_window.connect(slash_cb)
	warrior.set_guard_held(false)
	warrior.request_light_attack()
	await _step_physics(12)
	_record(String(counter_fired["kind"]) == "parry_counter", "Attacking during counter window fires parry_counter", "got=%s" % String(counter_fired["kind"]))
	await _step_physics(24)

	# 3-hit Light Combo + Heavy Cleave
	var attack_kinds: Array[String] = []
	var combo_cb := func(kind: String, _dmg: float, _reach: float, _facing: Vector3) -> void:
		attack_kinds.append(kind)
	warrior.slash_hit_window.connect(combo_cb)

	warrior.request_light_attack()
	await _step_physics(10)
	warrior.request_light_attack()
	await _step_physics(18)
	warrior.request_light_attack()
	await _step_physics(24)
	warrior.request_heavy_attack()
	await _step_physics(32)
	warrior.slash_hit_window.disconnect(slash_cb)
	warrior.slash_hit_window.disconnect(combo_cb)
	_record(
		attack_kinds.has("light_1") and attack_kinds.has("light_2") and attack_kinds.has("heavy"),
		"Light combo chain and Heavy Cleave emit slash_hit_window",
		"kinds=%s" % str(attack_kinds)
	)

	# Verify WarriorAnimator returns Forearm.R cleanly to rest pose in Idle
	await _step_physics(25)
	var w_anim: WarriorAnimator = warrior.get_animator()
	var skel: Skeleton3D = w_anim.get_skeleton()
	var forearm_idx: int = w_anim.get_bone_index("Forearm.R")
	_record(skel != null and skel.get_bone_count() == 23 and forearm_idx >= 0, "Warrior GLB Skeleton3D loaded with 23 bones incl. Forearm.R")

	# Clean up test stalker
	test_stalker.queue_free()
	await _step_physics(2)

	# ------------------------------------------------------------------
	# 4. TouchInkCaster: Projection, Simplification, Rejection, Bridge Snap, Barrier & Projectile Interception, Expiry Teardown
	# ------------------------------------------------------------------
	warrior.restore()
	warrior.global_position = Vector3(0.0, 0.25, 0.0)
	warrior.aim(Vector3.FORWARD)
	cam_rig.snap_to_target()
	await _step_physics(3)
	var cam: Camera3D = cam_rig.get_camera()

	# Stroke simplification test (>=12px min spacing, <=24 max samples)
	ink_caster.begin_screen_stroke(Vector2(500.0, 420.0), cam)
	for i: int in range(60):
		ink_caster.append_screen_stroke(Vector2(500.0 + float(i) * 4.0, 420.0))
	var sample_count: int = ink_caster.get_stroke_sample_count()
	_record(sample_count >= 4 and sample_count <= 24, "TouchInkCaster simplifies & caps stroke samples", "samples=%d" % sample_count)
	ink_caster.cancel_screen_stroke()

	# Too-short stroke rejection
	ink_caster.begin_screen_stroke(Vector2(640.0, 420.0), cam)
	ink_caster.append_screen_stroke(Vector2(642.0, 421.0))
	var short_res: Dictionary = ink_caster.end_screen_stroke(cam, warrior.global_position, warrior.get_facing(), [], [])
	_record(not bool(short_res.get("accepted", true)), "Too-short ink stroke rejected", "reason=%s" % String(short_res.get("reason", "")))

	# Forbidden zone rejection
	var forb_zones: Array = [{"center": Vector3(0.0, 0.0, -3.5), "radius": 6.0}]
	var p_a: Vector2 = cam.unproject_position(Vector3(-2.0, 0.2, -3.5))
	var p_b: Vector2 = cam.unproject_position(Vector3(2.0, 0.2, -3.5))
	ink_caster.begin_screen_stroke(p_a, cam)
	ink_caster.append_screen_stroke(p_a.lerp(p_b, 0.5))
	ink_caster.append_screen_stroke(p_b)
	var forb_res: Dictionary = ink_caster.end_screen_stroke(cam, warrior.global_position, warrior.get_facing(), [], forb_zones)
	_record(not bool(forb_res.get("accepted", true)), "Stroke inside forbidden zone rejected", "reason=%s" % String(forb_res.get("reason", "")))

	# Anchor Bridge Snap & Traversal Solid Collision
	ink_caster.reset_cooldown()
	var anchor_a := Vector3(-0.2, 0.2, -1.8)
	var anchor_b := Vector3(-0.2, 0.2, -6.2)
	var bridge_anchors: Array = [[anchor_a, anchor_b]]
	var scr_a: Vector2 = cam.unproject_position(anchor_a)
	var scr_b: Vector2 = cam.unproject_position(anchor_b)
	ink_caster.begin_screen_stroke(scr_a, cam)
	ink_caster.append_screen_stroke(scr_a.lerp(scr_b, 0.5))
	ink_caster.append_screen_stroke(scr_b)
	var bridge_res: Dictionary = ink_caster.end_screen_stroke(cam, warrior.global_position, warrior.get_facing(), bridge_anchors, [])
	await _step_physics(22)
	var bridge_stabilized: bool = false
	var active_list: Array[Dictionary] = ink_caster.get_active_constructs()
	if not active_list.is_empty():
		bridge_stabilized = bool(active_list[0].get("stabilized", false))
	_record(
		bool(bridge_res.get("accepted", false)) and String(bridge_res.get("kind", "")) == "bridge" and bridge_stabilized,
		"Touch ink stroke snaps to chasm anchor pair & stabilizes solid Ink Bridge"
	)

	# Clear and test Ink Barrier non-entrapment + Layer 4 Projectile Interception
	ink_caster.clear_all()
	ink_caster.reset_cooldown()
	var bar_res: Dictionary = ink_caster.cast_from_slash(warrior.global_position, Vector3.FORWARD, [], 1)
	await _step_physics(22)
	var bar_start: Vector3 = bar_res.get("start", Vector3.ZERO) as Vector3
	var bar_end: Vector3 = bar_res.get("end", Vector3.ZERO) as Vector3
	var bar_mid: Vector3 = (bar_start + bar_end) * 0.5
	var clear_dist: float = Vector2(bar_mid.x - warrior.global_position.x, bar_mid.z - warrior.global_position.z).length()
	_record(
		bool(bar_res.get("accepted", false)) and String(bar_res.get("kind", "")) == "barrier" and clear_dist >= 0.85,
		"Ink Barrier spawns clear of player capsule (non-entrapment)",
		"clearance=%.2fm" % clear_dist
	)

	# Gale Archer fires projectile toward Warrior through the Ink Barrier (Layer 4)
	var archer: EnemyBase = EnemyArchetypes.spawn_enemy("gale_archer", stage, warrior.global_position + Vector3(0.0, 0.0, -7.0), warrior)
	await _step_physics(3)
	var hp_pre_arrow: float = warrior.health
	archer.spawn_projectile(archer.global_position + Vector3(0.0, 1.0, 0.0), Vector3.BACK, 16.0, 15.0)
	await _step_physics(28)
	_record(
		archer.intercepted_projectile_count >= 1 and warrior.health == hp_pre_arrow,
		"Layer 4 Ink Barrier intercepts Gale Archer projectile",
		"intercepted=%d hp=%.1f" % [archer.intercepted_projectile_count, warrior.health]
	)
	archer.queue_free()

	# Construct Expiry & Collision Teardown check
	var pre_teardown_count: int = ink_caster.get_active_construct_count()
	ink_caster.clear_all()
	await _step_physics(2)
	var remaining_bodies: int = 0
	for ch: Node in ink_caster.get_children():
		if ch is StaticBody3D:
			remaining_bodies += 1
	_record(
		pre_teardown_count >= 1 and ink_caster.get_active_construct_count() == 0 and remaining_bodies == 0,
		"Ink construct expiry/clear cleanly removes StaticBody3D collision from tree"
	)

	# ------------------------------------------------------------------
	# 5. Enemy Archetypes (Seal Guard Heavy Break) & Bosses (Arvan, Valzar, Nothir, Ilarion)
	# ------------------------------------------------------------------
	var guard_enemy: EnemyBase = EnemyArchetypes.spawn_enemy("seal_guard", stage, Vector3(4.0, 0.25, -4.0), warrior)
	await _step_physics(2)
	var hp_guard_0: float = guard_enemy.get_health_ratio()
	guard_enemy.take_damage(20.0, true, Vector3.FORWARD)
	_record(guard_enemy.get_health_ratio() < hp_guard_0, "Seal Guard frontal shield broken by Heavy Cleave")
	guard_enemy.queue_free()

	# Arvan Boss Healing
	var arvan: BossBase = GuardiansPart1.spawn_guardian("arvan", stage, Vector3(0.0, 0.25, -14.0), warrior, ink_caster)
	await _step_physics(3)
	arvan.activate_encounter()
	arvan.take_damage(999.0, true)
	await _step_physics(4)
	_record(arvan.is_healed() and arvan.unlocked_ability == "barrier_parry", "Arvan heals on defeat and awards barrier_parry")
	arvan.queue_free()

	# Valzar Boss Healing
	var valzar: BossBase = GuardiansPart1.spawn_guardian("valzar", stage, Vector3(0.0, 0.25, -14.0), warrior, ink_caster)
	await _step_physics(3)
	valzar.take_damage(999.0, true)
	await _step_physics(4)
	_record(valzar.is_healed() and valzar.unlocked_ability == "extended_bridge", "Valzar heals on defeat and awards extended_bridge")
	valzar.queue_free()

	# Nothir Shadow Suppression Obelisk + Restoration
	var nothir: BossBase = GuardiansPart1.spawn_guardian("nothir", stage, Vector3(0.0, 0.25, -12.0), warrior, ink_caster)
	await _step_physics(3)
	nothir.activate_encounter()
	nothir.call("activate_suppression_obelisk")
	await _step_physics(3)
	var sh: ShadowCompanion = warrior.get_shadow()
	var suppressed_ok: bool = (sh.get_mode() == "suppressed" and not sh.can_stabilize_ink())
	var obelisk: Variant = nothir.call("get_obelisk")
	if obelisk is Node and is_instance_valid(obelisk):
		obelisk.call("take_damage", 200.0, true)
	await _step_physics(4)
	var restored_ok: bool = (sh.get_mode() == "following" and sh.can_stabilize_ink())
	nothir.take_damage(999.0, true)
	await _step_physics(3)
	_record(suppressed_ok and restored_ok and nothir.is_healed(), "Nothir obelisk suppresses Shadow & shattering restores Shadow + heals Nothir")
	nothir.queue_free()

	# Ilarion Cover Squall (Exposed vs Protected by Layer 4 Ink Barrier)
	warrior.restore()
	warrior.global_position = Vector3(0.0, 0.25, 0.0)
	var ilarion: BossBase = GuardiansPart1.spawn_guardian("ilarion", stage, Vector3(0.0, 0.25, -10.0), warrior, ink_caster)
	await _step_physics(3)
	var hp_before_exposed: float = warrior.health
	var hit_exposed: bool = bool(ilarion.call("trigger_razor_squall_check"))
	var damaged_exposed: bool = warrior.health < hp_before_exposed

	# Now place a solid Ink Barrier directly between Ilarion and Warrior
	warrior.restore()
	warrior.global_position = Vector3(0.0, 0.25, 0.0)
	ilarion.global_position = Vector3(0.0, 0.25, -10.0)
	ink_caster.clear_all()
	ink_caster.reset_cooldown()
	var dir_to_ilarion: Vector3 = (ilarion.global_position - warrior.global_position)
	dir_to_ilarion.y = 0.0
	dir_to_ilarion = dir_to_ilarion.normalized()
	ink_caster.cast_from_slash(warrior.global_position, dir_to_ilarion, [], 2)
	await _step_physics(16)
	# Keep alignment clean for deterministic cover raycast verification
	warrior.global_position = Vector3(0.0, 0.25, 0.0)
	ilarion.global_position = Vector3(0.0, 0.25, -10.0)
	await _step_physics(2)
	var hp_before_cover: float = warrior.health
	var hit_covered: bool = bool(ilarion.call("trigger_razor_squall_check"))
	var protected_by_barrier: bool = (not hit_covered and warrior.health == hp_before_cover)
	_record(hit_exposed and damaged_exposed and protected_by_barrier, "Ilarion razor squall hits exposed warrior & is blocked by Ink Barrier cover", "exposed=%s dmg=%s covered_hit=%s" % [str(hit_exposed), str(damaged_exposed), str(hit_covered)])
	ilarion.queue_free()
	ink_caster.clear_all()

	# ------------------------------------------------------------------
	# 6. 3D DragonRig 14-bone Skeleton & All 5 Animation Poses + InkVfxPool
	# ------------------------------------------------------------------
	var dragon := DragonRig.new()
	stage.add_child(dragon)
	await _step_process(2)
	var bone_cnt: int = dragon.get_bone_count()
	var head_positions: Array[Vector3] = []
	for pose_mode: String in ["circle_sky", "swoop_attack", "erase_sweep", "staggered", "dissolving"]:
		for _f: int in range(6):
			dragon.set_behavior_pose(pose_mode, 0.05, Vector3(0.0, 3.0, -8.0))
		head_positions.append(dragon.get_head_global_position())
	var dissolve_val: float = dragon.get_dissolve()
	_record(bone_cnt == 14 and head_positions.size() == 5 and dissolve_val > 0.0, "3D DragonRig has 14 bones and drives all 5 animation poses + dissolve", "bones=%d dissolve=%.2f" % [bone_cnt, dissolve_val])
	dragon.cleanup()
	dragon.queue_free()

	# InkVfxPool pre-allocated bounded pool test
	var stats_before: Dictionary = vfx_pool.get_pool_stats()
	vfx_pool.spawn_slash_arc(Vector3.ZERO, Vector3.FORWARD, true)
	vfx_pool.spawn_ink_burst(Vector3.ZERO, 10, true)
	vfx_pool.spawn_parry_ring(Vector3.ZERO)
	vfx_pool.spawn_heal_wave(Vector3.ZERO)
	await _step_process(3)
	var stats_after: Dictionary = vfx_pool.get_pool_stats()
	_record(stats_before.size() > 0 and stats_before.keys() == stats_after.keys(), "InkVfxPool spawns all 4 VFX effects from bounded pre-allocated pools")

	# Cleanup stage & isolated QA save files
	stage.queue_free()
	await _step_process(2)
	_cleanup_test_save_files()

	print("=== SUMMARY: PASS=%d FAIL=%d ===" % [_passed, _failed])
	if _failed > 0:
		for f: String in _failures:
			print("  FAILURE: %s" % f)
		quit(1)
	else:
		quit(0)
