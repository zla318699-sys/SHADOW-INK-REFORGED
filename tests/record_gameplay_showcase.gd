extends Node

## Automated 7.5-second (225 frames @ 30 FPS) gameplay showcase recorder for SHADOW INK — REFORGED V2.0.
## Drives the real MainGame scene through:
##   0..35:   Live Main Menu Teravin diorama (Hero + Shadow + circling 14-bone Dragon)
##   36..80:  Running & jumping along Teravin pine road + Wind Gate
##   81..125: Organic Touch Ink Bridge & fei-bai Barrier anchored by the Living Shadow
##   126..160: Active combat with calligraphic brush slash & parry ring
##   161..195: Arvan 2.75m Wind Guardian encounter in the circular 6-pillar shrine arena
##   196..225: 14-bone Ink Dragon swoop over clean Nihilor parchment void

const TEST_SAVE_PATH := "user://qa_movie_save_v2.json"

var _frame: int = 0
var _game: MainGame = null
var _warrior: WarriorController = null
var _cam_rig: ThirdPersonCamera = null
var _streamer: WorldStreamer = null
var _ink_caster: TouchInkCaster = null
var _arvan: Node3D = null
var _dragon_boss: Node3D = null
var _dragon_rig: DragonRig = null
var _n_center: Vector3 = Vector3(0.0, 0.2, -32.0)


func _ensure_autoload(node_name: String, script_path: String) -> Node:
	var existing: Node = get_tree().root.get_node_or_null(node_name)
	if existing != null:
		return existing
	var scr: Resource = load(script_path)
	if scr == null or not (scr is Script):
		return null
	var inst: Node = (scr as Script).new() as Node
	inst.name = node_name
	get_tree().root.add_child(inst)
	return inst


func _cleanup_test_save() -> void:
	for suffix: String in ["", ".bak", ".tmp"]:
		var p: String = TEST_SAVE_PATH + suffix
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))


func _dismiss_dialogues() -> void:
	if _game == null:
		return
	var dlg: DialogueOverlay = _game.get_dialogue_overlay()
	for _i: int in range(6):
		if dlg != null and dlg.is_active():
			dlg.skip_dialogue()


func _clear_banners() -> void:
	if _game == null:
		return
	var hud: GameplayHud = _game.get_gameplay_hud()
	if hud != null:
		hud.clear_construct_timer()
		hud._process(5.0)
		hud._process(0.5)


func _ready() -> void:
	DisplayServer.window_set_size(Vector2i(1280, 720))
	get_tree().root.size = Vector2i(1280, 720)

	_ensure_autoload("EventBus", "res://src/core/event_bus.gd")
	var sm: Node = _ensure_autoload("SaveManager", "res://src/core/save_manager.gd")
	var lm: Node = _ensure_autoload("LocalizationManager", "res://src/core/localization_manager.gd")
	_ensure_autoload("ProceduralAudio", "res://src/core/procedural_audio.gd")
	_ensure_autoload("HapticsManager", "res://src/core/haptics_manager.gd")
	var qm: Node = _ensure_autoload("QualityManager", "res://src/core/quality_manager.gd")

	_cleanup_test_save()
	if sm != null:
		sm.set("override_path", TEST_SAVE_PATH)
		sm.call("new_game")
		sm.call("set_setting", "lang", "ar")
	if lm != null:
		lm.call("set_lang", "ar")
	if qm != null:
		qm.call("apply_preset", "High")

	var main_packed: PackedScene = load("res://main.tscn") as PackedScene
	if main_packed != null:
		_game = main_packed.instantiate() as MainGame
		get_tree().root.add_child.call_deferred(_game)


func _bind_refs() -> void:
	if _game == null:
		return
	if _warrior == null:
		_warrior = _game.get_warrior()
	if _cam_rig == null:
		_cam_rig = _game.get_camera_rig()
	if _streamer == null:
		_streamer = _game.get_world_streamer()
	if _ink_caster == null:
		_ink_caster = _game.get_ink_caster()


func _process(delta: float) -> void:
	_bind_refs()
	if _game == null or _warrior == null or _cam_rig == null or _streamer == null or _ink_caster == null:
		return

	var dt: float = maxf(delta, 1.0 / 30.0)
	_frame += 1

	# 0..35: Live Main Menu diorama
	if _frame == 1:
		_game.get_main_menu().refresh_menu()
	elif _frame < 36:
		return

	# 36..80: Enter Teravin & run + jump through the Wind Gate
	elif _frame == 36:
		_game.start_new_journey()
		_dismiss_dialogues()
		_clear_banners()
		_warrior.global_position = Vector3(0.0, 0.25, 10.5)
		_warrior.aim(Vector3.FORWARD)
		_cam_rig.set_mode("EXPLORATION")
		_cam_rig.recenter_behind_target()
		_cam_rig.snap_to_target()
	elif _frame > 36 and _frame <= 80:
		_dismiss_dialogues()
		_warrior.set_virtual_move(Vector2(0.0, -1.0))
		if _frame == 54:
			_warrior.request_jump()
		if _frame == 68:
			_clear_banners()

	# 81..125: Organic Touch Ink Bridge & fei-bai Barrier anchored by Shadow
	elif _frame == 81:
		_warrior.set_virtual_move(Vector2.ZERO)
		var sm: Node = get_tree().root.get_node_or_null("SaveManager")
		if sm != null:
			sm.call("unlock_ability", "dual_construct")
		var anchors: Array = _streamer.get_active_anchors()
		if not anchors.is_empty():
			var pair: Array = anchors[0] as Array
			var a_pt: Vector3 = pair[0] as Vector3
			var b_pt: Vector3 = pair[1] as Vector3
			var dir_ab: Vector3 = (b_pt - a_pt).normalized()
			_warrior.global_position = a_pt - dir_ab * 2.4 + Vector3(0.0, 0.2, 0.0)
			_warrior.aim(dir_ab)
			_cam_rig.set_mode("EXPLORATION")
			_cam_rig.recenter_behind_target()
			_cam_rig.apply_look_delta(Vector2(-70.0, 34.0))
			_cam_rig.snap_to_target()
			var cam: Camera3D = _cam_rig.get_camera()
			var scr_a: Vector2 = cam.unproject_position(a_pt)
			var scr_b: Vector2 = cam.unproject_position(b_pt)
			_ink_caster.reset_cooldown()
			_ink_caster.begin_screen_stroke(scr_a, cam)
			_ink_caster.append_screen_stroke(scr_a.lerp(scr_b, 0.5))
			_ink_caster.append_screen_stroke(scr_b)
			_ink_caster.end_screen_stroke(cam, _warrior.global_position, _warrior.get_facing(), anchors, [])
			_warrior.get_shadow().command_anchor(a_pt.lerp(b_pt, 0.5), 1.4)
		_clear_banners()
	elif _frame == 98:
		_ink_caster.reset_cooldown()
		_ink_caster.cast_from_slash(_warrior.global_position, _warrior.get_facing().rotated(Vector3.UP, 0.55), [], 1)
	elif _frame > 98 and _frame <= 125:
		_warrior.set_virtual_move(Vector2(0.0, -0.35))

	# 126..160: Active combat with brush slash arc & parry flash
	elif _frame == 126:
		_warrior.set_virtual_move(Vector2.ZERO)
		_ink_caster.clear_all()
		_warrior.get_shadow().restore_shadow()
		var combat_pos := Vector3(0.0, 0.25, -24.0)
		_warrior.restore()
		_warrior.global_position = combat_pos
		_warrior.aim(Vector3.FORWARD)
		var enemies: Array = _streamer.get_active_enemies()
		for e: Variant in enemies:
			if e is Node3D and is_instance_valid(e):
				(e as Node3D).global_position = combat_pos + Vector3(0.5, 0.2, -2.5)
				if e.has_method("_enter_state"):
					e.call("_enter_state", EnemyBase.AIState.TELEGRAPH)
				break
		_cam_rig.set_contextual_focus(combat_pos + Vector3(0.2, 1.3, -1.2), 6.5, 0.14)
		_cam_rig.snap_to_target()
		_clear_banners()
	elif _frame == 134 or _frame == 148:
		var vfx: InkVfxPool = _game.get_vfx_pool()
		if _frame == 134:
			_warrior.request_light_attack()
			vfx.spawn_slash_arc(_warrior.global_position + Vector3(0.0, 1.1, -0.9), Vector3.FORWARD, false)
			vfx.spawn_ink_burst(_warrior.global_position + Vector3(0.4, 1.2, -2.3), 10, false)
		else:
			vfx.spawn_parry_ring(_warrior.global_position + Vector3(0.0, 1.05, -0.3))
			vfx.spawn_slash_arc(_warrior.global_position + Vector3(0.0, 1.15, -1.1), Vector3.FORWARD, true)

	# 161..195: Arvan 2.75m Wind Guardian encounter
	elif _frame == 161:
		var realm_data: Dictionary = _streamer.get_current_realm_data()
		var arena_center: Vector3 = realm_data.get("boss_arena_center", Vector3(0.0, 0.2, -46.0)) as Vector3
		_arvan = _streamer.get_active_boss()
		_warrior.restore()
		_warrior.global_position = arena_center + Vector3(0.0, 0.2, 5.2)
		_warrior.aim(Vector3.FORWARD)
		if _arvan != null:
			_arvan.global_position = arena_center + Vector3(0.0, 0.2, -1.4)
			if _arvan.has_method("activate_encounter"):
				_arvan.call("activate_encounter")
			if _arvan.has_method("take_damage"):
				_arvan.call("take_damage", 58.0, true)
			if _arvan.has_method("fire_wind_fan"):
				_arvan.call("fire_wind_fan", 5)
		_dismiss_dialogues()
		_clear_banners()
		_cam_rig.set_contextual_focus(arena_center + Vector3(0.0, 1.8, -0.8), 9.2, 0.11)
		_cam_rig.snap_to_target()
	elif _frame == 178 and _arvan != null and is_instance_valid(_arvan):
		if _arvan.has_method("fire_wind_fan"):
			_arvan.call("fire_wind_fan", 5)
		_clear_banners()

	# 196..225: Nihilor 14-bone Ink Dragon swoop
	elif _frame == 196:
		_game.travel_to_realm("nihilor", false)
		_dismiss_dialogues()
		var nihilor_data: Dictionary = _streamer.get_current_realm_data()
		_n_center = nihilor_data.get("boss_arena_center", Vector3(0.0, 0.2, -32.0)) as Vector3
		_dragon_boss = _streamer.get_active_boss()
		_warrior.restore()
		_warrior.global_position = _n_center + Vector3(0.0, 0.25, 8.2)
		_warrior.aim(Vector3.FORWARD)
		if _dragon_boss != null:
			if _dragon_boss.has_method("activate_encounter"):
				_dragon_boss.call("activate_encounter")
			_dismiss_dialogues()
			_dragon_rig = _game.get_active_dragon_rig()
			if _dragon_rig != null:
				_dragon_boss.set("_dragon_mode", "swoop_attack")
				var swoop_target: Vector3 = _n_center + Vector3(2.8, 1.2, 1.2)
				_dragon_boss.set("_dragon_target", swoop_target)
				_dragon_rig.global_position = _n_center + Vector3(-6.4, 3.2, -4.5)
				_dragon_rig.cleanup()
				for _s: int in range(12):
					_dragon_rig.set_behavior_pose("swoop_attack", 0.04, swoop_target)
		_clear_banners()
	elif _frame > 196 and _dragon_rig != null and is_instance_valid(_dragon_rig):
		var swoop_target: Vector3 = _n_center + Vector3(2.8, 1.2, 1.2)
		_dragon_rig.set_behavior_pose("swoop_attack", dt, swoop_target)
		var mid_focus: Vector3 = _dragon_rig.get_head_global_position().lerp(_warrior.global_position + Vector3(0.0, 1.8, 0.0), 0.30) + Vector3(0.0, 1.4, 0.0)
		_cam_rig.set_contextual_focus(mid_focus, 15.2, 0.08)
		_cam_rig.snap_to_target()
		if _frame == 202:
			_dismiss_dialogues()
			_clear_banners()


func _exit_tree() -> void:
	_cleanup_test_save()
