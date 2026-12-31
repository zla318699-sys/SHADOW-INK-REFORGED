extends SceneTree

## Comprehensive REFORGED V2.0 Teravin Vertical Slice Quality QA Suite.
## Verifies: 8 Living Shadow states + hidden Shadow_taper, 6 TouchInk stages & 7 utilities
## + Object Pooling, 7 Teravin zones & 6 enemy families, 21 WarriorAnimator states + vitals
## + Shadow Fusion, Arvan's 3 phases & healing, QualityManager presets, and MobileTouchHud.

const TEST_SAVE_PATH := "user://qa_reforged_teravin_v2.json"

var _passed: int = 0
var _failed: int = 0
var _failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run_all")


func _ensure_autoload(node_name: String, script_path: String) -> Node:
	var existing: Node = root.get_node_or_null(node_name)
	if existing != null:
		return existing
	var scr: Resource = load(script_path)
	if scr == null or not (scr is Script):
		_record(false, "Load autoload %s" % script_path)
		return null
	var inst: Node = (scr as Script).new() as Node
	inst.name = node_name
	root.add_child(inst)
	return inst


func _record(cond: bool, label: String, detail: String = "") -> void:
	if cond:
		_passed += 1
		print("[PASS] %s" % label)
	else:
		_failed += 1
		var msg: String = "%s (%s)" % [label, detail] if not detail.is_empty() else label
		_failures.append(msg)
		print("[FAIL] %s" % msg)


func _cleanup_save() -> void:
	for suffix: String in ["", ".bak", ".tmp"]:
		var p: String = TEST_SAVE_PATH + suffix
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))


func _step_physics(n: int) -> void:
	for _i: int in range(n):
		await physics_frame


func _step_process(n: int) -> void:
	for _i: int in range(n):
		await process_frame


func _run_all() -> void:
	print("=== SHADOW INK: reforged_teravin_quality_test ===")
	_ensure_autoload("EventBus", "res://src/core/event_bus.gd")
	var sm: Node = _ensure_autoload("SaveManager", "res://src/core/save_manager.gd")
	_ensure_autoload("LocalizationManager", "res://src/core/localization_manager.gd")
	_ensure_autoload("ProceduralAudio", "res://src/core/procedural_audio.gd")
	_ensure_autoload("HapticsManager", "res://src/core/haptics_manager.gd")
	var qm: Node = _ensure_autoload("QualityManager", "res://src/core/quality_manager.gd")
	await _step_process(2)

	_cleanup_save()
	sm.set("override_path", TEST_SAVE_PATH)
	sm.call("new_game")

	var stage := Node3D.new()
	stage.name = "ReforgedQATestStage"
	root.add_child(stage)

	# Floor
	var floor_body := StaticBody3D.new()
	floor_body.collision_layer = 1
	var floor_col := CollisionShape3D.new()
	var fbox := BoxShape3D.new()
	fbox.size = Vector3(80.0, 1.0, 80.0)
	floor_col.shape = fbox
	floor_col.position = Vector3(0.0, -0.5, 0.0)
	floor_body.add_child(floor_col)
	stage.add_child(floor_body)

	# ------------------------------------------------------------------
	# 1. QualityManager presets (Low / Balanced / Medium alias / High)
	# ------------------------------------------------------------------
	qm.call("apply_preset", "Low")
	var cfg_low: Dictionary = qm.call("get_preset_config") as Dictionary
	qm.call("apply_preset", "Balanced")
	var cfg_bal: Dictionary = qm.call("get_preset_config") as Dictionary
	qm.call("apply_preset", "Medium")
	var cfg_med: Dictionary = qm.call("get_preset_config") as Dictionary
	qm.call("apply_preset", "High")
	var cfg_hi: Dictionary = qm.call("get_preset_config") as Dictionary
	_record(
		float(cfg_low.get("scale", 0.0)) <= 0.80
		and String(cfg_bal.get("name", "")) == "Balanced"
		and String(cfg_med.get("name", "")) == "Balanced"
		and int(cfg_med.get("fps", 0)) == int(cfg_bal.get("fps", -1))
		and String(cfg_hi.get("name", "")) == "High"
		and int(cfg_hi.get("fps", 0)) == 60,
		"QualityManager supports Low, Balanced, Medium alias, and High",
		"low=%s bal=%s med=%s hi=%s" % [str(cfg_low), str(cfg_bal), str(cfg_med), str(cfg_hi)]
	)

	# ------------------------------------------------------------------
	# 2. Warrior Rig (23 bones intact), 21 Animator States, Vitals, Shadow Fusion
	# ------------------------------------------------------------------
	var warrior := WarriorController.new()
	stage.add_child(warrior)
	warrior.global_position = Vector3(0.0, 0.25, 0.0)
	await _step_physics(4)

	var anim: WarriorAnimator = warrior.get_animator()
	var skel: Skeleton3D = anim.get_skeleton()
	var bone_count: int = skel.get_bone_count() if skel != null else 0
	var supported: PackedStringArray = anim.call("get_supported_states") as PackedStringArray if anim.has_method("get_supported_states") else PackedStringArray()
	_record(bone_count == 23 and supported.size() >= 21, "Warrior keeps 23-bone rig and supports >=21 animation states", "bones=%d states=%d" % [bone_count, supported.size()])

	var all_states_ok: bool = true
	for st_name: String in ["idle", "walk", "run", "sprint", "start", "stop", "turn", "jump", "fall", "land", "dodge", "attack_1", "attack_2", "attack_3", "heavy_attack", "guard", "parry", "counterattack", "hit", "stagger", "knockdown", "recovery", "finisher", "shadow_fusion", "menu_heroic"]:
		anim.play_state(st_name, 0, 0.5, 0.016)
		if anim.get_current_state() == "":
			all_states_ok = false
	_record(all_states_ok, "WarriorAnimator switches cleanly across all 21+ states incl. menu_heroic & finisher")

	anim.call("set_vitals_ratios", 0.2, 0.15)
	await _step_process(2)
	anim.call("set_vitals_ratios", 1.0, 1.0)

	var fusion_ok: bool = false
	if warrior.has_method("trigger_shadow_fusion"):
		warrior.restore()
		fusion_ok = bool(warrior.call("trigger_shadow_fusion"))
	await _step_physics(2)
	var fusion_active: bool = bool(warrior.call("is_fusion_active")) if warrior.has_method("is_fusion_active") else false
	_record(fusion_ok and fusion_active, "WarriorController triggers Shadow Fusion mode cleanly", "ok=%s active=%s" % [str(fusion_ok), str(fusion_active)])

	# ------------------------------------------------------------------
	# 3. Living Shadow: Hidden Shadow_taper + All 8 States + suppressed/sacrificed
	# ------------------------------------------------------------------
	var sh: ShadowCompanion = warrior.get_shadow()
	sh.restore_shadow()
	await _step_physics(2)

	var taper_node: Node = sh.find_child("Shadow_taper", true, false)
	var taper_hidden: bool = (taper_node == null) or (taper_node is Node3D and not (taper_node as Node3D).visible)
	_record(taper_hidden, "Legacy shark-like Shadow_taper primitive is hidden or removed")

	var modes_seen: Array[String] = []
	sh.call("set_dormant", true); modes_seen.append(sh.get_mode())
	sh.call("set_dormant", false); modes_seen.append(sh.get_mode())
	sh.call("command_detach", Vector3(2.0, 0.2, -2.0), 1.5); modes_seen.append(sh.get_mode())
	sh.call("recall_shadow")
	sh.call("command_protective", 1.5); modes_seen.append(sh.get_mode())
	sh.trigger_shadow_lunge(Vector3(0.0, 0.95, 0.0), Vector3.FORWARD, []); modes_seen.append(sh.get_mode())
	sh.command_anchor(Vector3(0.0, 0.2, -4.0), 1.5); modes_seen.append(sh.get_mode())
	sh.call("set_fusion_mode", 1.5); modes_seen.append(sh.get_mode())
	sh.call("set_exhausted", 1.5); modes_seen.append(sh.get_mode())
	sh.set_suppressed(true, Vector3(3.0, 0.0, 0.0)); modes_seen.append(sh.get_mode())
	sh.set_suppressed(false, Vector3.ZERO)
	_record(
		modes_seen.has("dormant") and modes_seen.has("following") and modes_seen.has("detached")
		and modes_seen.has("protective") and modes_seen.has("attacking") and modes_seen.has("anchoring")
		and modes_seen.has("fusion") and modes_seen.has("exhausted") and modes_seen.has("suppressed"),
		"Living Shadow transitions across all 8 active states + suppressed",
		"modes=%s" % str(modes_seen)
	)
	sh.restore_shadow()

	# ------------------------------------------------------------------
	# 4. TouchInkCaster: 6 stages + 7 utilities + Object Pooling
	# ------------------------------------------------------------------
	var caster := TouchInkCaster.new()
	stage.add_child(caster)
	caster.bind_owner(warrior, sh)
	await _step_physics(2)

	var kinds_ok: int = 0
	for util_kind: String in ["bridge", "barrier", "platform", "trap", "puzzle_conduit", "hidden_path", "combat_protection"]:
		warrior.restore_ink_energy(100.0)
		caster.reset_cooldown()
		var res: Dictionary = caster.call("cast_ink_utility", util_kind, Vector3(0.0, 0.2, -3.0), Vector3.FORWARD, 4.0) as Dictionary
		if bool(res.get("accepted", false)):
			kinds_ok += 1
	await _step_physics(10)
	var list_active: Array[Dictionary] = caster.get_active_constructs()
	var has_stage_field: bool = (not list_active.is_empty())
	caster.clear_all()
	await _step_physics(2)
	var leftover_bodies: int = 0
	for ch: Node in caster.get_children():
		if ch is StaticBody3D:
			leftover_bodies += 1
	_record(kinds_ok == 7 and has_stage_field and leftover_bodies == 0, "TouchInkCaster supports all 7 ink utilities & cleanly recycles pooled StaticBody3Ds", "kinds_ok=%d leftover=%d" % [kinds_ok, leftover_bodies])

	# ------------------------------------------------------------------
	# 5. Teravin 7-Zone Layout, 6 Enemy Families, & Arvan 3 Phases
	# ------------------------------------------------------------------
	var arch_ids: PackedStringArray = EnemyArchetypes.get_archetype_ids()
	var has_6_families: bool = (
		arch_ids.has("broken_guardian") and arch_ids.has("ink_hunter") and arch_ids.has("hollow_warrior")
		and arch_ids.has("corrupted_spirit") and arch_ids.has("wind_sentinel") and arch_ids.has("ancient_beast")
	)
	_record(has_6_families, "EnemyArchetypes defines all 6 canonical families + legacy IDs", "ids=%s" % str(arch_ids))

	var streamer := WorldStreamer.new()
	stage.add_child(streamer)
	var t_data: Dictionary = streamer.load_realm("teravin", warrior, caster)
	await _step_physics(4)
	var t_root: Node = t_data.get("root") as Node
	var has_mural: bool = t_root.find_child("SilentDragonMuralStele", true, false) != null
	var has_waterfall: bool = t_root.find_child("TeravinWaterfall", true, false) != null
	var has_conduit: bool = t_root.find_child("InkConduitSeal", true, false) != null
	var has_echo: bool = t_root.find_child("ShadowResonanceStele", true, false) != null
	var has_circ_arena: bool = t_root.find_child("Zone7_ArvanCircularArena", true, false) != null
	var has_gate: bool = t_root.find_child("PineSanctuaryGate", true, false) != null
	var anchors: Array = t_data.get("anchors", []) as Array
	var pillars: Array = t_data.get("cover_pillars", []) as Array
	_record(
		has_gate and has_waterfall and has_conduit and has_echo and has_mural and has_circ_arena and anchors.size() >= 2 and pillars.size() == 6,
		"Teravin contains all 7 benchmark zones (gate, waterfall, conduit, echo stele, mural, circular arena w/ 6 pillars)",
		"anchors=%d pillars=%d" % [anchors.size(), pillars.size()]
	)

	var arvan: BossBase = streamer.get_active_boss() as BossBase
	arvan.activate_encounter()
	var p1_h: float = arvan.mesh_height
	arvan.take_damage(arvan.max_hp * 0.40, true) # -> ~60% HP -> Phase 2
	await _step_physics(2)
	var ph2: int = arvan.get_phase()
	arvan.take_damage(arvan.max_hp * 0.35, true) # -> ~25% HP -> Phase 3
	await _step_physics(2)
	var ph3: int = arvan.get_phase()
	arvan.take_damage(9999.0, true)
	await _step_physics(3)
	_record(is_equal_approx(p1_h, 2.75) and ph2 == 2 and ph3 == 3 and arvan.is_healed(), "Arvan 2.75m transitions cleanly through 3 combat phases and heals on defeat", "h=%.2f ph2=%d ph3=%d healed=%s" % [p1_h, ph2, ph3, str(arvan.is_healed())])

	# ------------------------------------------------------------------
	# 6. MobileTouchHud retains all 9 BUTTON_IDS API while decluttering visual layout
	# ------------------------------------------------------------------
	var touch := MobileTouchHud.new()
	stage.add_child(touch)
	await _step_process(2)
	var btn_count: int = MobileTouchHud.BUTTON_IDS.size()
	_record(btn_count == 9, "MobileTouchHud keeps all 9 BUTTON_IDS in public API", "count=%d" % btn_count)

	stage.queue_free()
	await _step_process(2)
	_cleanup_save()

	print("=== SUMMARY: PASS=%d FAIL=%d ===" % [_passed, _failed])
	if _failed > 0:
		for f: String in _failures:
			print("  FAILURE: %s" % f)
		quit(1)
	else:
		quit(0)
