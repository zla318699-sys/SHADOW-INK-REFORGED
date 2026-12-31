extends SceneTree

## Windowed 1280x720 visual verification capture harness for SHADOW INK — REFORGED V2.0.
## Captures 9 PNG screenshots of the Teravin Vertical Slice + Nihilor dragon and records
## per-shot Performance monitors into a JSON metrics file.
##
## User args (after `--`):
##   --metrics-out=<res:// or absolute path>   (default res://evidence/after_reforged_metrics_<driver>.json)
##   --no-shots                                 (metrics only; do not write PNGs — used for the vulkan pass)
##
## NOTE: Cloud VM software rendering (Mesa llvmpipe / lavapipe) is NOT evidence of
## Windows ~7GB RAM iGPU or real Android device performance.

const TEST_SAVE_PATH := "user://qa_visual_capture_save_v2.json"
const EVIDENCE_DIR := "res://evidence/screenshots"

var _captured_count: int = 0
var _failed_count: int = 0
var _write_shots: bool = true
var _metrics_out: String = ""
var _metrics: Array = []


func _initialize() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg == "--no-shots":
			_write_shots = false
		elif arg.begins_with("--metrics-out="):
			_metrics_out = arg.substr("--metrics-out=".length())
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


func _driver_name() -> String:
	return RenderingServer.get_current_rendering_driver_name()


func _sample_metrics(shot_name: String) -> void:
	# Let the frame settle and average FPS over a short window.
	var t0: int = Time.get_ticks_usec()
	await _wait_frames(30)
	var elapsed_s: float = maxf(float(Time.get_ticks_usec() - t0) / 1000000.0, 0.0001)
	_metrics.append({
		"shot": shot_name,
		"avg_fps_30_frames": snappedf(30.0 / elapsed_s, 0.01),
		"engine_fps_monitor": Performance.get_monitor(Performance.TIME_FPS),
		"frame_time_ms": snappedf(Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, 0.001),
		"draw_calls": Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
		"primitives": Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),
		"objects": Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME),
		"video_mem_mb": snappedf(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0, 0.01),
		"static_mem_mb": snappedf(Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0, 0.01),
		"node_count": Performance.get_monitor(Performance.OBJECT_NODE_COUNT),
	})


func _save_screenshot(filename: String, pre_snap: Callable = Callable()) -> bool:
	await _wait_frames(6)
	await _sample_metrics(filename)
	if not _write_shots:
		_captured_count += 1
		print("[METRICS ONLY] %s" % filename)
		return true
	if pre_snap.is_valid():
		pre_snap.call()
		await _wait_frames(2)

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

	var w: int = img.get_width()
	var h: int = img.get_height()
	var first_col: Color = img.get_pixel(w / 4, h / 4)
	var variance: float = 0.0
	for gx: int in range(1, 8):
		for gy: int in range(1, 6):
			var c: Color = img.get_pixel((w * gx) / 8, (h * gy) / 6)
			variance += absf(c.r - first_col.r) + absf(c.g - first_col.g) + absf(c.b - first_col.b)

	var abs_dir: String = ProjectSettings.globalize_path(EVIDENCE_DIR)
	DirAccess.make_dir_recursive_absolute(abs_dir)
	var path_ev: String = "%s/%s" % [abs_dir, filename]
	var err: Error = img.save_png(path_ev)
	var ok: bool = (err == OK and w >= 640 and h >= 360 and variance > 0.25)
	if ok:
		_captured_count += 1
		print("[CAPTURE OK] %s (%dx%d, variance=%.2f) -> %s" % [filename, w, h, variance, path_ev])
	else:
		_failed_count += 1
		print("[CAPTURE FAIL] %s (err=%d size=%dx%d var=%.3f)" % [filename, err, w, h, variance])
	return ok


func _clear_transient_banners(hud: GameplayHud) -> void:
	if hud == null:
		return
	hud.clear_construct_timer()
	hud._process(5.0)
	hud._process(0.5)


func _dismiss_dialogues(game: MainGame) -> void:
	var dlg: DialogueOverlay = game.get_dialogue_overlay()
	for _i: int in range(6):
		if dlg != null and dlg.is_active():
			dlg.skip_dialogue()
			await _wait_frames(2)


func _place_cam(cam_rig: ThirdPersonCamera, focus: Vector3, dist: float, pitch: float) -> void:
	cam_rig.set_contextual_focus(focus, dist, pitch)
	cam_rig.snap_to_target()


func _run_captures() -> void:
	print("=== SHADOW INK: visual_review_capture (1280x720) driver=%s shots=%s ===" % [_driver_name(), str(_write_shots)])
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
	await _wait_frames(12)

	# 01: Main Menu — live Teravin diorama (left 62%) + paper menu (right 38%)
	game.get_main_menu().refresh_menu()
	await _wait_frames(10)
	await _save_screenshot("01-main-menu-arabic-rtl.png")

	# 02: Teravin entry — pines, wind gate, lanterns, hero + living shadow + touch HUD
	game.start_new_journey()
	await _wait_physics(6)
	await _dismiss_dialogues(game)
	var warrior: WarriorController = game.get_warrior()
	var cam_rig: ThirdPersonCamera = game.get_camera_rig()
	var streamer: WorldStreamer = game.get_world_streamer()
	var ink_caster: TouchInkCaster = game.get_ink_caster()
	warrior.global_position = Vector3(0.0, 0.25, 8.5)
	warrior.aim(Vector3.FORWARD)
	cam_rig.set_mode("EXPLORATION")
	cam_rig.recenter_behind_target()
	cam_rig.snap_to_target()
	await _wait_physics(8)
	_clear_transient_banners(game.get_gameplay_hud())
	await _save_screenshot("02-teravin-ink-wash-hud.png")

	# 03: Ink bridge across chasm + fei-bai barrier anchored by the shadow
	sm.call("unlock_ability", "dual_construct")
	var anchors: Array = streamer.get_active_anchors()
	var cam: Camera3D = cam_rig.get_camera()
	if not anchors.is_empty():
		var pair: Array = anchors[0] as Array
		var a_pt: Vector3 = pair[0] as Vector3
		var b_pt: Vector3 = pair[1] as Vector3
		var dir_ab: Vector3 = (b_pt - a_pt).normalized()
		warrior.global_position = a_pt - dir_ab * 2.4 + Vector3(0.0, 0.2, 0.0)
		warrior.aim(dir_ab)
		cam_rig.set_mode("EXPLORATION")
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
		await _wait_physics(24)
		ink_caster.reset_cooldown()
		ink_caster.cast_from_slash(warrior.global_position, dir_ab.rotated(Vector3.UP, 0.55), [], 1)
		await _wait_physics(10)
		warrior.get_shadow().command_anchor(a_pt.lerp(b_pt, 0.5), 0.9)
		await _wait_physics(4)
	_clear_transient_banners(game.get_gameplay_hud())
	await _save_screenshot("03-touch-ink-bridge-barrier.png")

	# 04: Arvan 2.75m — talismans, glaive, circular arena + boss HUD
	ink_caster.clear_all()
	warrior.get_shadow().restore_shadow()
	var realm_data: Dictionary = streamer.get_current_realm_data()
	var arena_center: Vector3 = realm_data.get("boss_arena_center", Vector3(0.0, 0.2, -46.0)) as Vector3
	var arvan: Node3D = streamer.get_active_boss()
	warrior.restore()
	warrior.global_position = arena_center + Vector3(0.0, 0.2, 5.0)
	warrior.aim(Vector3.FORWARD)
	if arvan != null:
		arvan.global_position = arena_center + Vector3(0.0, 0.2, -1.4)
		if arvan.has_method("activate_encounter"):
			arvan.call("activate_encounter")
	await _wait_physics(4)
	await _dismiss_dialogues(game)
	_clear_transient_banners(game.get_gameplay_hud())
	if arvan != null and arvan.has_method("take_damage"):
		arvan.call("take_damage", 58.0, true)
	if arvan != null and arvan.has_method("fire_wind_fan"):
		arvan.call("fire_wind_fan", 5)
	_place_cam(cam_rig, arena_center + Vector3(0.0, 1.8, -0.8), 9.0, 0.10)
	await _wait_physics(6)
	_clear_transient_banners(game.get_gameplay_hud())
	await _save_screenshot("04-arvan-boss-encounter.png")

	# 09 (taken in Teravin before travel): pure #0D0D0F Hero mid-slash + brush arc + parry ring vs STAGGER foe
	if arvan != null and arvan.has_method("reset_encounter"):
		arvan.call("reset_encounter")
	game.get_gameplay_hud().hide_boss_bar()
	game.get_gameplay_hud().hide_death_overlay()
	var enemies: Array = streamer.get_active_enemies()
	var foe: Node3D = null
	for e: Variant in enemies:
		if e is Node3D and is_instance_valid(e):
			foe = e as Node3D
			break
	var combat_pos := Vector3(0.0, 0.25, -24.0)
	warrior.restore()
	warrior.is_invulnerable = true
	warrior.global_position = combat_pos
	warrior.aim(Vector3.FORWARD)
	if foe != null:
		foe.global_position = combat_pos + Vector3(0.8, 0.2, -2.5)
		if foe.has_method("_enter_state"):
			foe.call("_enter_state", EnemyBase.AIState.STAGGER)
	await _wait_physics(4)
	_place_cam(cam_rig, combat_pos + Vector3(0.3, 1.3, -1.2), 6.4, 0.12)
	var vfx: InkVfxPool = game.get_vfx_pool()
	var pre_09 := func() -> void:
		warrior.restore()
		warrior.is_invulnerable = true
		warrior.global_position = combat_pos
		warrior.aim(Vector3(0.28, 0.0, -0.96).normalized())
		if warrior.get_animator() != null:
			warrior.get_animator().play_state("attack_1", 1, 0.65, 0.016)
		if foe != null and is_instance_valid(foe):
			foe.global_position = combat_pos + Vector3(0.8, 0.2, -2.5)
			if foe.has_method("_enter_state"):
				foe.call("_enter_state", EnemyBase.AIState.STAGGER)
		vfx.clear_all()
		vfx.spawn_slash_arc(warrior.global_position + Vector3(0.15, 1.15, -1.0), Vector3.FORWARD, true)
		vfx.spawn_parry_ring(warrior.global_position + Vector3(0.2, 0.18, -0.5))
		vfx.spawn_ink_burst(combat_pos + Vector3(0.75, 1.25, -2.2), 12, false)
	_clear_transient_banners(game.get_gameplay_hud())
	var shot09_ok: bool = await _save_screenshot("09-combat-parry-game-feel.png", pre_09)

	# 08: Silent Mural courtyard + waterfall sanctuary
	warrior.restore()
	warrior.is_invulnerable = true
	game.get_gameplay_hud().hide_death_overlay()
	game.get_gameplay_hud().hide_boss_bar()
	warrior.global_position = Vector3(-1.8, 0.25, -22.5)
	warrior.aim(Vector3(-0.6, 0.0, -0.8).normalized())
	_place_cam(cam_rig, Vector3(-5.2, 1.8, -25.8), 9.6, 0.18)
	await _wait_frames(6)
	_clear_transient_banners(game.get_gameplay_hud())
	await _save_screenshot("08-teravin-puzzles-and-mural.png")

	# 06: 3/4 FRONT heroic view of Hero (kasa / twin horns / armor / scarf / reed ink blade)
	warrior.restore()
	warrior.is_invulnerable = true
	game.get_gameplay_hud().hide_death_overlay()
	game.get_gameplay_hud().hide_boss_bar()
	warrior.global_position = Vector3(0.0, 0.25, 10.0)
	warrior.aim(Vector3(0.32, 0.0, 0.95).normalized())
	if warrior.has_method("set_showcase_pose"):
		warrior.call("set_showcase_pose", "menu_heroic")
	cam_rig.set_menu_diorama_view(warrior.global_position + Vector3(-1.9, 1.65, 3.8), warrior.global_position + Vector3(0.0, 1.15, 0.0), 46.0)
	await _wait_frames(8)
	_clear_transient_banners(game.get_gameplay_hud())
	await _save_screenshot("06-hero-multi-angle-silhouettes.png")
	cam_rig.clear_menu_diorama_view()
	if warrior.has_method("set_showcase_pose"):
		warrior.call("set_showcase_pose", "")

	# 07: Living Shadow detached 2.0m beside Hero with visible dynamic ink tether
	warrior.restore()
	warrior.is_invulnerable = true
	game.get_gameplay_hud().hide_death_overlay()
	game.get_gameplay_hud().hide_boss_bar()
	var shadow: ShadowCompanion = warrior.get_shadow()
	warrior.global_position = Vector3(-0.9, 0.25, 7.6)
	warrior.aim(Vector3(0.25, 0.0, 0.96).normalized())
	var anchor_pt: Vector3 = warrior.global_position + Vector3(2.2, 0.0, -0.4)
	shadow.command_anchor(anchor_pt, 5.0)
	await _wait_physics(16)
	cam_rig.set_menu_diorama_view(warrior.global_position + Vector3(1.1, 2.2, 5.2), warrior.global_position + Vector3(1.0, 0.85, -0.2), 50.0)
	await _wait_frames(6)
	_clear_transient_banners(game.get_gameplay_hud())
	await _save_screenshot("07-living-shadow-states.png")
	cam_rig.clear_menu_diorama_view()

	# 05: Nihilor 14-bone ink dragon swooping horizontally across the parchment void (full body + 7 tail ribbons)
	game.travel_to_realm("nihilor", false)
	await _wait_physics(5)
	await _dismiss_dialogues(game)
	var nihilor_data: Dictionary = streamer.get_current_realm_data()
	var n_center: Vector3 = nihilor_data.get("boss_arena_center", Vector3(0.0, 0.2, -32.0)) as Vector3
	var dragon_boss: Node3D = streamer.get_active_boss()
	warrior.restore()
	warrior.is_invulnerable = true
	warrior.global_position = n_center + Vector3(0.0, 0.25, 9.2)
	warrior.aim(Vector3.FORWARD)
	if dragon_boss != null:
		if dragon_boss.has_method("activate_encounter"):
			dragon_boss.call("activate_encounter")
		await _wait_physics(3)
		await _dismiss_dialogues(game)
		_clear_transient_banners(game.get_gameplay_hud())
		var rig: DragonRig = game.get_active_dragon_rig()
		if rig != null:
			dragon_boss.set("_dragon_mode", "swoop_attack")
			var swoop_target: Vector3 = n_center + Vector3(6.2, 2.0, -3.0)
			dragon_boss.set("_dragon_target", swoop_target)
			rig.global_position = n_center + Vector3(-5.0, 2.8, -3.8)
			rig.cleanup()
			for _step: int in range(10):
				rig.set_behavior_pose("swoop_attack", 0.04, swoop_target)
			cam_rig.set_menu_diorama_view(n_center + Vector3(0.0, 3.8, 19.5), n_center + Vector3(-0.6, 2.4, -2.5), 54.0)
	await _wait_frames(3)
	_clear_transient_banners(game.get_gameplay_hud())
	await _save_screenshot("05-nihilor-3d-ink-dragon.png")
	cam_rig.clear_menu_diorama_view()

	game.queue_free()
	await _wait_frames(2)
	_cleanup_test_save()

	# Sort metrics by shot name for readability and write JSON.
	_metrics.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return String(a["shot"]) < String(b["shot"]))
	var out_path: String = _metrics_out
	if out_path.is_empty():
		out_path = "res://evidence/after_reforged_metrics_%s.json" % _driver_name()
	var abs_out: String = ProjectSettings.globalize_path(out_path) if out_path.begins_with("res://") or out_path.begins_with("user://") else out_path
	var payload: Dictionary = {
		"rendering_driver": _driver_name(),
		"rendering_method": String(ProjectSettings.get_setting("rendering/renderer/rendering_method", "")),
		"video_adapter": RenderingServer.get_video_adapter_name(),
		"video_vendor": RenderingServer.get_video_adapter_vendor(),
		"resolution": "1280x720",
		"quality_preset": "High",
		"warning_ar": "قياسات بيئة سحابية بعرض برمجي (llvmpipe/lavapipe) — ليست دليلًا على أداء جهاز Windows بذاكرة ~7GB أو أي جهاز Android حقيقي.",
		"shots": _metrics,
	}
	var f: FileAccess = FileAccess.open(abs_out, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(payload, "  "))
		f.close()
		print("[METRICS] wrote %s" % abs_out)
	else:
		print("[METRICS FAIL] could not write %s" % abs_out)

	print("=== CAPTURE SUMMARY: CAPTURED=%d FAILED=%d (shot09_ok=%s) ===" % [_captured_count, _failed_count, str(shot09_ok)])
	if _failed_count > 0 or _captured_count < 9:
		quit(1)
	else:
		quit(0)
