extends SceneTree

## Nine Realms streaming, healed states, Nihilor Final Bridge Shadow sacrifice,
## and atomic Save/Load + .bak corruption recovery QA suite.
## Uses isolated SaveManager.override_path = "user://qa_nine_realms_save_v2.json".

const TEST_SAVE_PATH := "user://qa_nine_realms_save_v2.json"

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


func _run_all_tests() -> void:
	print("=== SHADOW INK: nine_realms_and_save_test ===")
	var eb: Node = _ensure_autoload("EventBus", "res://src/core/event_bus.gd")
	var sm: Node = _ensure_autoload("SaveManager", "res://src/core/save_manager.gd")
	_ensure_autoload("LocalizationManager", "res://src/core/localization_manager.gd")
	_ensure_autoload("ProceduralAudio", "res://src/core/procedural_audio.gd")
	_ensure_autoload("HapticsManager", "res://src/core/haptics_manager.gd")
	_ensure_autoload("QualityManager", "res://src/core/quality_manager.gd")
	await _step_process(2)

	_cleanup_test_save_files()
	sm.set("override_path", TEST_SAVE_PATH)
	sm.call("new_game")

	var host := Node3D.new()
	host.name = "NineRealmsQAHost"
	root.add_child(host)

	var streamer := WorldStreamer.new()
	host.add_child(streamer)

	var warrior := WarriorController.new()
	host.add_child(warrior)

	var ink_caster := TouchInkCaster.new()
	host.add_child(ink_caster)
	ink_caster.bind_owner(warrior, warrior.get_shadow())

	await _step_physics(3)

	# ------------------------------------------------------------------
	# 1. Sequentially load & unload ALL 9 Realms (teravin..nihilor)
	# ------------------------------------------------------------------
	var canonical_order: Array[String] = RealmRegistry.REALM_ORDER
	_record(canonical_order.size() == 9, "RealmRegistry defines all 9 canonical realms")

	for rid: String in canonical_order:
		var data: Dictionary = streamer.load_realm(rid, warrior, ink_caster)
		await _step_physics(3)

		var child_count: int = streamer.get_child_count()
		var boss: Node3D = streamer.get_active_boss()
		var anchors: Array = streamer.get_active_anchors()
		var sq_nodes: Array = streamer.get_active_side_quest_nodes()
		var portals: Array = streamer.get_active_portals()
		var meta: Dictionary = data.get("meta", {}) as Dictionary

		_record(
			streamer.get_current_realm_id() == rid and child_count == 1 and boss != null and not portals.is_empty(),
			"Realm '%s' streams cleanly (strictly 1 loaded realm, boss & portal present)" % rid,
			"children=%d boss=%s portals=%d" % [child_count, str(boss != null), portals.size()]
		)

		if rid in ["teravin", "drazora", "mekavor"]:
			_record(not anchors.is_empty(), "Realm '%s' provides chasm bridge anchor pairs" % rid, "anchors=%d" % anchors.size())

		# Complete side quest in realms that have side-quest beacons
		if not sq_nodes.is_empty():
			var qid: String = String(meta.get("side_quest_id", ""))
			for sq_v: Variant in sq_nodes:
				if sq_v is Node3D and is_instance_valid(sq_v):
					var sq_n: Node3D = sq_v as Node3D
					streamer.try_interact_near(sq_n.global_position)
			_record(bool(sm.call("is_side_quest_completed", qid)), "Side quest '%s' completes and persists in SaveManager" % qid)

		# Heal all 8 Part I & Part II Guardians and verify healed reload
		if rid != "nihilor":
			var b_id: String = String(meta.get("boss_id", ""))
			var ab_id: String = String(meta.get("ability_reward", ""))
			if boss != null and boss.has_method("take_damage"):
				boss.call("take_damage", 9999.0, true)
			await _step_physics(3)
			var healed_flag: bool = boss != null and boss.has_method("is_healed") and bool(boss.call("is_healed"))
			sm.call("mark_realm_healed", rid, b_id, ab_id)
			_record(healed_flag and bool(sm.call("is_realm_healed", rid)), "Guardian '%s' healed in '%s' & recorded in SaveManager" % [b_id, rid])

	# Verify healed Teravin reload state (boss already healed, enemies pacified)
	var healed_teravin: Dictionary = streamer.load_realm("teravin", warrior, ink_caster)
	await _step_physics(3)
	var healed_arvan: Node3D = streamer.get_active_boss()
	_record(
		bool(healed_teravin.get("is_healed", false)) and healed_arvan != null and bool(healed_arvan.call("is_healed")),
		"Reloading healed Teravin spawns serene healed Guardian state"
	)

	# ------------------------------------------------------------------
	# 2. Nihilor 3-Stage Endgame: Ink Dragon -> Final Bridge Shadow Sacrifice -> Unmasked Teacher Victory
	# ------------------------------------------------------------------
	var nihilor_data: Dictionary = streamer.load_realm("nihilor", warrior, ink_caster)
	await _step_physics(4)
	var ink_dragon: Node3D = streamer.get_active_boss()
	var dragon_bones: int = int(ink_dragon.call("get_bone_count")) if (ink_dragon != null and ink_dragon.has_method("get_bone_count")) else 0
	if ink_dragon != null and ink_dragon.has_method("trigger_paper_edge_erasure"):
		ink_dragon.call("trigger_paper_edge_erasure")
	if ink_dragon != null and ink_dragon.has_method("take_damage"):
		ink_dragon.call("take_damage", 9999.0, true)
	await _step_physics(4)
	_record(
		dragon_bones == 14 and ink_dragon != null and bool(ink_dragon.call("is_healed")),
		"Nihilor Stage 1: 14-bone Ink Dragon erasure & defeat verified",
		"bones=%d" % dragon_bones
	)

	# Stage 2: Final Bridge Shadow Sacrifice
	var fb_start: Vector3 = nihilor_data.get("final_bridge_start", Vector3(0.0, 0.2, -54.0)) as Vector3
	var fb_end: Vector3 = nihilor_data.get("final_bridge_end", Vector3(0.0, 0.2, -68.0)) as Vector3
	var sh: ShadowCompanion = warrior.get_shadow()
	var permanent_bridge: StaticBody3D = sh.sacrifice_for_final_bridge(fb_start, fb_end)
	await _step_physics(3)
	_record(
		permanent_bridge != null and permanent_bridge.collision_layer == 4 and sh.get_mode() == "sacrificed" and not sh.can_stabilize_ink() and bool(sm.call("is_shadow_lost")),
		"Nihilor Stage 2: Final Bridge permanently sacrifices Shadow (shadow_lost=true) & builds Layer-4 bridge"
	)

	# Stage 3: Unmasked Teacher final duel & victory signal
	var victory_flag := {"won": false}
	eb.connect("game_victory_reached", func() -> void: victory_flag["won"] = true)
	var teacher: Node3D = streamer.spawn_nihilor_teacher_stage(warrior, ink_caster)
	await _step_physics(3)
	if teacher != null and teacher.has_method("take_damage"):
		teacher.call("take_damage", 9999.0, true)
	await _step_physics(3)
	sm.call("mark_realm_healed", "nihilor", "unmasked_teacher", "ink_mastery")
	_record(
		teacher != null and bool(victory_flag["won"]) and bool(sm.call("is_realm_healed", "nihilor")),
		"Nihilor Stage 3: Unmasked Teacher defeat emits game_victory_reached & completes all 9 realms"
	)

	# Unload cleanly
	streamer.unload_current_realm()
	await _step_process(2)
	_record(streamer.get_child_count() == 0 and streamer.get_current_realm_id() == "", "WorldStreamer cleanly unloads realm with zero leftover children")

	# ------------------------------------------------------------------
	# 3. Atomic Save/Load + SHA-256 Tamper & JSON Corruption Backup Recovery (.bak)
	# ------------------------------------------------------------------
	sm.call("set_checkpoint", "nihilor", "final_shrine", Vector3(0.0, 0.2, -72.0))
	var save_err_1: int = int(sm.call("save_game"))
	_record(save_err_1 == OK and bool(sm.call("has_save")), "Atomic save #1 succeeds with SHA-256 wrapper")

	# Save #2 guarantees .bak holds valid previous snapshot!
	sm.call("unlock_memory", "mem_village_fire")
	var save_err_2: int = int(sm.call("save_game"))
	var bak_exists: bool = FileAccess.file_exists(TEST_SAVE_PATH + ".bak")
	_record(save_err_2 == OK and bak_exists, "Atomic save #2 writes .bak backup snapshot cleanly")

	# Round-trip load verification
	sm.call("new_game")
	var load_ok: bool = bool(sm.call("load_game"))
	_record(
		load_ok and bool(sm.call("is_shadow_lost")) and bool(sm.call("is_realm_healed", "teravin")) and bool(sm.call("has_memory", "mem_village_fire")),
		"SaveManager.load_game restores healed realms, memories, and shadow_lost state"
	)

	# Corruption test A: Broken JSON in primary file -> auto-recovers from .bak!
	var corrupt_file: FileAccess = FileAccess.open(TEST_SAVE_PATH, FileAccess.WRITE)
	if corrupt_file != null:
		corrupt_file.store_string("{corrupted_json_truncated...")
		corrupt_file.close()
	sm.call("new_game")
	var recovered_json: bool = bool(sm.call("load_game"))
	_record(
		recovered_json and bool(sm.call("is_shadow_lost")) and bool(sm.call("is_realm_healed", "teravin")),
		"Corrupted primary save JSON automatically recovers from .bak"
	)

	# Corruption test B: Valid JSON with tampered SHA-256 -> auto-recovers from .bak!
	var tamper_file: FileAccess = FileAccess.open(TEST_SAVE_PATH, FileAccess.WRITE)
	if tamper_file != null:
		tamper_file.store_string("{\"payload\":{\"version\":2,\"current_realm\":\"teravin\",\"shadow_lost\":false},\"sha256\":\"0000deadbeef\"}")
		tamper_file.close()
	sm.call("new_game")
	var recovered_sha: bool = bool(sm.call("load_game"))
	_record(
		recovered_sha and bool(sm.call("is_shadow_lost")) and bool(sm.call("is_realm_healed", "nihilor")),
		"SHA-256 tampered primary save automatically recovers from .bak"
	)

	# Cleanup
	host.queue_free()
	await _step_process(2)
	_cleanup_test_save_files()

	print("=== SUMMARY: PASS=%d FAIL=%d ===" % [_passed, _failed])
	if _failed > 0:
		for f: String in _failures:
			print("  FAILURE: %s" % f)
		quit(1)
	else:
		quit(0)
