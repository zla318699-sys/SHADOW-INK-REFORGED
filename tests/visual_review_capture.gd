extends SceneTree

## Windowed 1280x720 visual verification capture harness for SHADOW INK.
## Captures 5 crisp PNG screenshots demonstrating Arabic RTL Sumi-e UI,
## Teravin 3D Ink-Wash world + Mobile Touch HUD, active Touch Ink Bridge & Barrier,
## Arvan boss encounter, and Nihilor 14-bone 3D Serpentine Ink Dragon.
## Saves PNGs to BOTH D:\SHADOW-INK\Game\evidence\screenshots\ AND the QA brain directory.

const TEST_SAVE_PATH := "user://qa_visual_capture_save_v2.json"
const EVIDENCE_DIR := "D:/SHADOW-INK/Game/evidence/screenshots"
const BRAIN_DIR := "C:/Users/Royal/.gemini/antigravity/brain/ca213e95-8cc1-4bad-ba1a-8120f9022791"

var _captured_count: int = 0
var _failed_count: int = 0


func _initialize() -> void:
	call_deferred("_run_captures")


func _ensure_autoload(node_name: String, script_path: String) -> Node:
	var existing: Node = root.get_node_or_null(node_name)
	if existing != null:
		return existing
	var scr: Resource = load(script_path)
	if scr == null or not (scr is Script):
		return null
	var inst: Node = (scr as Script).new() as Node
	inst.name = node_name
	root.add_child(inst)
	return inst


func _cleanup_test_save() -> void:
	for suffix: String in ["", ".bak", ".tmp"]:
		var p: String = TEST_SAVE_PATH + suffix
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))


func _wait_frames(n: int) -> void:
	for _i: int in range(n):
		await process_frame


func _wait_physics(n: int) -> void:
	for _i: int in range(n):
		await physics_frame


func _save_screenshot(filename: String) -> bool:
	await _wait_frames(6)
	var tex: ViewportTexture = root.get_texture()
	if tex == null:
		print("[CAPTURE FAIL] %s: null viewport texture" % filename)
		_failed_count += 1
		return false
	var img: Image = tex.get_image()
	if img == null or img.is_empty():
		print("[CAPTURE FAIL] %s: empty image" % filename)
		_failed_count += 1
		return false

	# Verify image isn't flat/uniform blank by sampling a grid
	var w: int = img.get_width()
	var h: int = img.get_height()
	var first_col: Color = img.get_pixel(w / 4, h / 4)
	var variance: float = 0.0
	for gx: int in range(1, 8):
		for gy: int in range(1, 6):
			var c: Color = img.get_pixel((w * gx) / 8, (h * gy) / 6)
			variance += absf(c.r - first_col.r) + absf(c.g - first_col.g) + absf(c.b - first_col.b)

	DirAccess.make_dir_recursive_absolute(EVIDENCE_DIR)
	DirAccess.make_dir_recursive_absolute(BRAIN_DIR)
	var path_ev: String = "%s/%s" % [EVIDENCE_DIR, filename]
	var path_br: String = "%s/%s" % [BRAIN_DIR, filename]

	var err1: Error = img.save_png(path_ev)
	var err2: Error = img.save_png(path_br)
	var ok: bool = (err1 == OK and err2 == OK and w >= 640 and h >= 360 and variance > 0.25)
	if ok:
		_captured_count += 1
		print("[CAPTURE OK] %s (%dx%d, variance=%.2f) -> %s & %s" % [filename, w, h, variance, path_ev, path_br])
	else:
		_failed_count += 1
		print("[CAPTURE FAIL] %s (err1=%d err2=%d size=%dx%d var=%.3f)" % [filename, err1, err2, w, h, variance])
	return ok


func _clear_transient_banners(hud: GameplayHud) -> void:
	if hud == null:
		return
	hud.clear_construct_timer()
	# Fast-forward transient center banners/toasts so boss & dragon remain unobstructed
	hud._process(5.0)
	hud._process(0.5)


func _dismiss_dialogues(game: MainGame) -> void:
	var dlg: DialogueOverlay = game.get_dialogue_overlay()
	for _i: int in range(4):
		if dlg != null and dlg.is_active():
			dlg.skip_dialogue()
			await _wait_frames(2)


func _run_captures() -> void:
	print("=== SHADOW INK: visual_review_capture (1280x720) ===")
	DisplayServer.window_set_size(Vector2i(1280, 720))
	root.size = Vector2i(1280, 720)

	_ensure_autoload("EventBus", "res://src/core/event_bus.gd")
	var sm: Node = _ensure_autoload("SaveManager", "res://src/core/save_manager.gd")
	var lm: Node = _ensure_autoload("LocalizationManager", "res://src/core/localization_manager.gd")
	_ensure_autoload("ProceduralAudio", "res://src/core/procedural_audio.gd")
	_ensure_autoload("HapticsManager", "res://src/core/haptics_manager.gd")
	var qm: Node = _ensure_autoload("QualityManager", "res://src/core/quality_manager.gd")
	await _wait_frames(3)

	_cleanup_test_save()
	sm.set("override_path", TEST_SAVE_PATH)
	sm.call("new_game")
	sm.call("set_setting", "lang", "ar")
	lm.call("set_lang", "ar")
	qm.call("apply_preset", "High")

	var main_packed: PackedScene = load("res://main.tscn") as PackedScene
	if main_packed == null:
		print("[CAPTURE FAIL] Could not load res://main.tscn")
		quit(1)
		return

	var game: MainGame = main_packed.instantiate() as MainGame
	root.add_child(game)
	await _wait_frames(8)

	# ------------------------------------------------------------------
	# Screenshot 1: Main Menu Arabic RTL
	# ------------------------------------------------------------------
	game.get_main_menu().refresh_menu()
	await _save_screenshot("01-main-menu-arabic-rtl.png")

	# ------------------------------------------------------------------
	# Screenshot 2: Teravin Ink-Wash World + Warrior + Shadow + Mobile Touch HUD
	# ------------------------------------------------------------------
	game.start_new_journey()
	await _wait_physics(6)
	await _dismiss_dialogues(game)
	var warrior: WarriorController = game.get_warrior()
	var cam_rig: ThirdPersonCamera = game.get_camera_rig()
	warrior.global_position = Vector3(0.0, 0.25, 6.5)
	warrior.aim(Vector3.FORWARD)
	cam_rig.recenter_behind_target()
	cam_rig.snap_to_target()
	await _wait_physics(6)
	await _save_screenshot("02-teravin-ink-wash-hud.png")

	# ------------------------------------------------------------------
	# Screenshot 3: Active Touch Ink Bridge & Ink Barrier + Shadow Tether
	# ------------------------------------------------------------------
	sm.call("unlock_ability", "dual_construct")
	var streamer: WorldStreamer = game.get_world_streamer()
	var ink_caster: TouchInkCaster = game.get_ink_caster()
	var anchors: Array = streamer.get_active_anchors()
	var cam: Camera3D = cam_rig.get_camera()

	if not anchors.is_empty():
		var pair: Array = anchors[0] as Array
		var a_pt: Vector3 = pair[0] as Vector3
		var b_pt: Vector3 = pair[1] as Vector3
		var dir_ab: Vector3 = (b_pt - a_pt).normalized()
		warrior.global_position = a_pt - dir_ab * 2.2 + Vector3(0.0, 0.2, 0.0)
		warrior.aim(dir_ab)
		cam_rig.recenter_behind_target()
		cam_rig.apply_look_delta(Vector2(-75.0, 38.0))
		cam_rig.snap_to_target()
		await _wait_physics(4)

		var scr_a: Vector2 = cam.unproject_position(a_pt)
		var scr_b: Vector2 = cam.unproject_position(b_pt)
		ink_caster.reset_cooldown()
		ink_caster.begin_screen_stroke(scr_a, cam)
		ink_caster.append_screen_stroke(scr_a.lerp(scr_b, 0.5))
		ink_caster.append_screen_stroke(scr_b)
		ink_caster.end_screen_stroke(cam, warrior.global_position, warrior.get_facing(), anchors, [])
		await _wait_physics(22)

		# Also cast an angled Ink Barrier beside the bridge entry while Shadow anchors
		ink_caster.reset_cooldown()
		var side_dir: Vector3 = dir_ab.rotated(Vector3.UP, 0.55)
		ink_caster.cast_from_slash(warrior.global_position, side_dir, [], 1)
		await _wait_physics(10)
		warrior.get_shadow().command_anchor(a_pt.lerp(b_pt, 0.5), 0.9)
		await _wait_physics(4)

	await _save_screenshot("03-touch-ink-bridge-barrier.png")

	# ------------------------------------------------------------------
	# Screenshot 4: Arvan Boss Encounter + Boss HP Bar + Combat Telegraph
	# ------------------------------------------------------------------
	ink_caster.clear_all()
	warrior.get_shadow().restore_shadow()
	var realm_data: Dictionary = streamer.get_current_realm_data()
	var arena_center: Vector3 = realm_data.get("boss_arena_center", Vector3(0.0, 0.2, -46.0)) as Vector3
	var arvan: Node3D = streamer.get_active_boss()
	warrior.restore()
	warrior.global_position = arena_center + Vector3(0.0, 0.2, 4.4)
	warrior.aim(Vector3.FORWARD)
	if arvan != null:
		arvan.global_position = arena_center + Vector3(0.0, 0.2, -1.2)
		if arvan.has_method("activate_encounter"):
			arvan.call("activate_encounter")
	await _wait_physics(4)
	await _dismiss_dialogues(game)
	_clear_transient_banners(game.get_gameplay_hud())
	if arvan != null and arvan.has_method("take_damage"):
		arvan.call("take_damage", 58.0, true)
	if arvan != null and arvan.has_method("fire_wind_fan"):
		arvan.call("fire_wind_fan", 5)
	game.get_vfx_pool().spawn_slash_arc(warrior.global_position + Vector3(0.0, 1.15, -1.3), Vector3.FORWARD, true)
	cam_rig.set_contextual_focus(arena_center + Vector3(0.0, 1.3, -0.5), 7.8, 0.14)
	cam_rig.snap_to_target()
	await _wait_physics(6)
	_clear_transient_banners(game.get_gameplay_hud())
	await _save_screenshot("04-arvan-boss-encounter.png")

	# ------------------------------------------------------------------
	# Screenshot 5: Nihilor 3D 14-Bone Serpentine Ink Dragon
	# ------------------------------------------------------------------
	game.travel_to_realm("nihilor", false)
	await _wait_physics(5)
	await _dismiss_dialogues(game)
	var nihilor_data: Dictionary = streamer.get_current_realm_data()
	var n_center: Vector3 = nihilor_data.get("boss_arena_center", Vector3(0.0, 0.2, -28.0)) as Vector3
	var dragon_boss: Node3D = streamer.get_active_boss()
	warrior.restore()
	warrior.global_position = n_center + Vector3(0.0, 0.25, 8.2)
	warrior.aim(Vector3.FORWARD)

	if dragon_boss != null:
		if dragon_boss.has_method("activate_encounter"):
			dragon_boss.call("activate_encounter")
		await _wait_physics(3)
		await _dismiss_dialogues(game)
		_clear_transient_banners(game.get_gameplay_hud())
		var rig: DragonRig = game.get_active_dragon_rig()
		if rig != null:
			# Put InkDragonBoss in active swoop_attack so the 14-bone serpentine dragon
			# sweeps low and dramatically across the white-paper void in front of the Warrior!
			dragon_boss.set("_dragon_mode", "swoop_attack")
			var swoop_target: Vector3 = n_center + Vector3(2.4, 1.4, 1.8)
			dragon_boss.set("_dragon_target", swoop_target)
			rig.global_position = n_center + Vector3(-5.8, 3.6, -2.5)
			for _step: int in range(18):
				rig.set_behavior_pose("swoop_attack", 0.045, swoop_target)
			var mid_focus: Vector3 = rig.get_head_global_position().lerp(warrior.global_position + Vector3(0.0, 1.4, 0.0), 0.35)
			cam_rig.set_contextual_focus(mid_focus, 11.5, 0.08)
			cam_rig.snap_to_target()

	await _wait_frames(3)
	_clear_transient_banners(game.get_gameplay_hud())
	await _save_screenshot("05-nihilor-3d-ink-dragon.png")

	game.queue_free()
	await _wait_frames(2)
	_cleanup_test_save()

	print("=== CAPTURE SUMMARY: CAPTURED=%d FAILED=%d ===" % [_captured_count, _failed_count])
	if _failed_count > 0 or _captured_count < 5:
		quit(1)
	else:
		quit(0)
