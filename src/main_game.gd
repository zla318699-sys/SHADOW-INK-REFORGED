class_name MainGame
extends Node3D

## Root integration controller for SHADOW INK.
## Connects WorldStreamer, WarriorController, ShadowCompanion, TouchInkCaster,
## ThirdPersonCamera, InkVfxPool, DragonRig (via Anivora/Nihilor bosses),
## DialogueDirector, MainMenuUi, GameplayHud, MobileTouchHud, DialogueOverlay,
## PauseSettingsUi, WorldMapOverlay, and PaperGrainOverlay CanvasLayer.

const PAPER_GRAIN_SHADER_PATH := "res://assets/shaders/paper_grain_overlay.gdshader"

var world_streamer: WorldStreamer = null
var ink_vfx_pool: InkVfxPool = null
var touch_ink_caster: TouchInkCaster = null
var warrior: WarriorController = null
var camera_rig: ThirdPersonCamera = null
var dialogue_director: DialogueDirector = null

var paper_grain_layer: CanvasLayer = null
var paper_grain_rect: ColorRect = null
var touch_hud_layer: CanvasLayer = null
var mobile_touch_hud: MobileTouchHud = null
var hud_layer: CanvasLayer = null
var gameplay_hud: GameplayHud = null
var dialogue_layer: CanvasLayer = null
var dialogue_overlay: DialogueOverlay = null
var overlay_layer: CanvasLayer = null
var main_menu_ui: MainMenuUi = null
var pause_settings_ui: PauseSettingsUi = null
var world_map_overlay: WorldMapOverlay = null

var _in_gameplay: bool = false
var _current_realm_data: Dictionary = {}
var _lock_target: Node3D = null
var _final_bridge_spawned: bool = false
var _menu_showcase_loaded: bool = false
var _menu_dragon: DragonRig = null
var _menu_orbit_time: float = 0.0


func _ready() -> void:
	name = "MainGame"
	_load_initial_save_and_settings()
	_build_scene_graph()
	_wire_signals()
	_apply_paper_grain_setting()
	_show_main_menu_state()


func _load_initial_save_and_settings() -> void:
	var sm: Node = get_node_or_null("/root/SaveManager")
	if sm != null and sm.has_method("has_save") and bool(sm.call("has_save")):
		if sm.has_method("load_game"):
			sm.call("load_game")
	var qm: Node = get_node_or_null("/root/QualityManager")
	if qm != null and sm != null and sm.has_method("get_setting"):
		var preset: String = String(sm.call("get_setting", "quality", "Medium"))
		if qm.has_method("apply_preset"):
			qm.call("apply_preset", preset)
		var fps_cap: int = int(sm.call("get_setting", "fps_cap", 30))
		if qm.has_method("set_fps_cap"):
			qm.call("set_fps_cap", fps_cap)
	var lm: Node = get_node_or_null("/root/LocalizationManager")
	if lm != null and sm != null and sm.has_method("get_setting"):
		var lang: String = String(sm.call("get_setting", "lang", "ar"))
		if lm.has_method("set_lang"):
			lm.call("set_lang", lang)


func _build_scene_graph() -> void:
	world_streamer = WorldStreamer.new()
	world_streamer.name = "WorldStreamer"
	add_child(world_streamer)

	ink_vfx_pool = InkVfxPool.new()
	ink_vfx_pool.name = "InkVfxPool"
	add_child(ink_vfx_pool)

	touch_ink_caster = TouchInkCaster.new()
	touch_ink_caster.name = "TouchInkCaster"
	add_child(touch_ink_caster)

	warrior = WarriorController.new()
	warrior.name = "WarriorController"
	warrior.visible = false
	warrior.set_controls_enabled(false)
	add_child(warrior)

	touch_ink_caster.bind_owner(warrior, warrior.get_shadow())

	camera_rig = ThirdPersonCamera.new()
	camera_rig.name = "ThirdPersonCamera"
	add_child(camera_rig)
	camera_rig.set_follow_target(warrior)

	dialogue_director = DialogueDirector.new()
	dialogue_director.name = "DialogueDirector"
	add_child(dialogue_director)

	# Paper-grain & antique scroll vignette full-screen overlay (Layer 5)
	paper_grain_layer = CanvasLayer.new()
	paper_grain_layer.name = "PaperGrainOverlay"
	paper_grain_layer.layer = 5
	add_child(paper_grain_layer)

	paper_grain_rect = ColorRect.new()
	paper_grain_rect.name = "PaperGrainRect"
	paper_grain_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	paper_grain_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	paper_grain_rect.color = Color.WHITE
	if ResourceLoader.exists(PAPER_GRAIN_SHADER_PATH):
		var sh: Resource = load(PAPER_GRAIN_SHADER_PATH)
		if sh is Shader:
			var smat := ShaderMaterial.new()
			smat.shader = sh as Shader
			smat.set_shader_parameter("grain_strength", 0.045)
			smat.set_shader_parameter("vignette_strength", 0.08)
			paper_grain_rect.material = smat
	paper_grain_layer.add_child(paper_grain_rect)

	# Mobile-first multi-touch HUD (Layer 10)
	touch_hud_layer = CanvasLayer.new()
	touch_hud_layer.name = "TouchHudLayer"
	touch_hud_layer.layer = 10
	add_child(touch_hud_layer)

	mobile_touch_hud = MobileTouchHud.new()
	mobile_touch_hud.name = "MobileTouchHud"
	mobile_touch_hud.visible = false
	mobile_touch_hud.set_input_enabled(false)
	touch_hud_layer.add_child(mobile_touch_hud)
	mobile_touch_hud.bind_systems(warrior, camera_rig, touch_ink_caster, true)

	# Minimalist Sumi-e Gameplay HUD (Layer 15)
	hud_layer = CanvasLayer.new()
	hud_layer.name = "HudLayer"
	hud_layer.layer = 15
	add_child(hud_layer)

	gameplay_hud = GameplayHud.new()
	gameplay_hud.name = "GameplayHud"
	gameplay_hud.visible = false
	hud_layer.add_child(gameplay_hud)

	# Dialogue Overlay (Layer 20)
	dialogue_layer = CanvasLayer.new()
	dialogue_layer.name = "DialogueLayer"
	dialogue_layer.layer = 20
	add_child(dialogue_layer)

	dialogue_overlay = DialogueOverlay.new()
	dialogue_overlay.name = "DialogueOverlay"
	dialogue_layer.add_child(dialogue_overlay)

	# Menus & Modals (Layer 30)
	overlay_layer = CanvasLayer.new()
	overlay_layer.name = "OverlayLayer"
	overlay_layer.layer = 30
	add_child(overlay_layer)

	main_menu_ui = MainMenuUi.new()
	main_menu_ui.name = "MainMenuUi"
	overlay_layer.add_child(main_menu_ui)

	pause_settings_ui = PauseSettingsUi.new()
	pause_settings_ui.name = "PauseSettingsUi"
	overlay_layer.add_child(pause_settings_ui)

	world_map_overlay = WorldMapOverlay.new()
	world_map_overlay.name = "WorldMapOverlay"
	overlay_layer.add_child(world_map_overlay)


func _wire_signals() -> void:
	main_menu_ui.start_new_game.connect(start_new_journey)
	main_menu_ui.continue_game.connect(continue_journey)
	main_menu_ui.open_settings.connect(func() -> void:
		pause_settings_ui.open_settings(true)
	)
	main_menu_ui.open_world_select.connect(func() -> void:
		var sm: Node = get_node_or_null("/root/SaveManager")
		var cur_rid: String = "teravin"
		if sm != null:
			var st: Variant = sm.get("state")
			if st is Dictionary:
				cur_rid = String((st as Dictionary).get("current_realm", "teravin"))
		world_map_overlay.open_map(cur_rid)
	)
	main_menu_ui.quit_requested.connect(func() -> void:
		get_tree().quit()
	)

	gameplay_hud.pause_requested.connect(_open_pause_menu)
	gameplay_hud.world_map_requested.connect(_open_world_map)
	gameplay_hud.retry_requested.connect(_respawn_warrior_at_checkpoint)
	gameplay_hud.return_to_menu_requested.connect(return_to_main_menu)

	pause_settings_ui.resume_requested.connect(func() -> void:
		set_paused(false)
	)
	pause_settings_ui.world_map_requested.connect(_open_world_map)
	pause_settings_ui.return_to_menu_requested.connect(return_to_main_menu)
	pause_settings_ui.closed.connect(func() -> void:
		if _in_gameplay and not world_map_overlay.visible:
			set_paused(false)
	)

	world_map_overlay.realm_travel_requested.connect(func(realm_id: String) -> void:
		set_paused(false)
		travel_to_realm(realm_id, false)
	)
	world_map_overlay.closed.connect(func() -> void:
		if _in_gameplay and not pause_settings_ui.visible:
			set_paused(false)
	)

	dialogue_overlay.dialogue_started.connect(func() -> void:
		if _in_gameplay:
			warrior.set_controls_enabled(false)
			mobile_touch_hud.set_input_enabled(false)
	)
	dialogue_overlay.dialogue_finished.connect(func() -> void:
		if _in_gameplay and not get_tree().paused and warrior.is_alive():
			warrior.set_controls_enabled(true)
			mobile_touch_hud.set_input_enabled(true)
		dialogue_director.notify_dialogue_finished()
	)

	mobile_touch_hud.ink_stroke_ended.connect(_on_ink_stroke_ended)
	mobile_touch_hud.lock_on_pressed.connect(_on_lock_on_toggled)

	warrior.slash_hit_window.connect(_on_warrior_slash_hit_window)
	warrior.died.connect(_on_warrior_died)
	warrior.interact_requested.connect(_on_warrior_interact_requested)

	var eb: Node = get_node_or_null("/root/EventBus")
	if eb != null:
		if eb.has_signal("parry_succeeded"):
			eb.connect("parry_succeeded", Callable(self, "_on_parry_succeeded"))
		if eb.has_signal("boss_encounter_started"):
			eb.connect("boss_encounter_started", Callable(self, "_on_boss_encounter_started"))
		if eb.has_signal("boss_healed"):
			eb.connect("boss_healed", Callable(self, "_on_boss_healed"))
		if eb.has_signal("settings_changed"):
			eb.connect("settings_changed", Callable(self, "_apply_paper_grain_setting"))
		if eb.has_signal("game_victory_reached"):
			eb.connect("game_victory_reached", Callable(self, "_on_game_victory_reached"))


func _clear_menu_diorama() -> void:
	if _menu_dragon != null and is_instance_valid(_menu_dragon):
		_menu_dragon.cleanup()
		_menu_dragon.queue_free()
	_menu_dragon = null
	if camera_rig != null:
		camera_rig.clear_menu_diorama_view()


func _show_main_menu_state() -> void:
	_in_gameplay = false
	set_paused(false)
	gameplay_hud.visible = false
	gameplay_hud.hide_death_overlay()
	mobile_touch_hud.visible = false
	mobile_touch_hud.set_input_enabled(false)
	pause_settings_ui.close_all()
	world_map_overlay.visible = false
	main_menu_ui.show_menu()

	# Load live 3D Teravin sanctuary diorama behind transparent left 62% of Main Menu!
	var data: Dictionary = world_streamer.load_realm("teravin", warrior, touch_ink_caster)
	_current_realm_data = data
	warrior.visible = true
	warrior.restore()
	warrior.set_controls_enabled(false)
	warrior.global_position = Vector3(-2.6, 0.0, 9.8)
	warrior.aim(Vector3(0.28, 0.0, -0.96).normalized())
	if warrior.has_method("set_showcase_pose"):
		warrior.call("set_showcase_pose", "menu_heroic")

	if dialogue_overlay != null:
		dialogue_overlay.skip_dialogue()

	_clear_menu_diorama()
	_menu_dragon = DragonRig.new()
	_menu_dragon.name = "MenuShowcaseDragon"
	_menu_dragon.scale = Vector3(0.44, 0.44, 0.44)
	add_child(_menu_dragon)
	_menu_dragon.global_position = Vector3(-5.8, 4.4, -7.5)
	_menu_orbit_time = 0.0
	for _i: int in range(6):
		_menu_dragon.set_behavior_pose("circle_sky", 0.04, Vector3(-6.4, -3.2, -9.0))

	# Shift camera right so Hero, Shadow, Pine Wind Gate, Mountains & Dragon sit strictly in left 62%.
	camera_rig.set_menu_diorama_view(Vector3(2.2, 3.0, 17.6), Vector3(-0.8, 2.8, -4.5), 48.0)

	if not _menu_showcase_loaded:
		_menu_showcase_loaded = true
		var audio: Node = get_node_or_null("/root/ProceduralAudio")
		if audio != null and audio.has_method("set_realm_ambient"):
			audio.call("set_realm_ambient", "teravin")


func start_new_journey() -> void:
	var sm: Node = get_node_or_null("/root/SaveManager")
	if sm != null:
		if sm.has_method("new_game"):
			sm.call("new_game")
		if sm.has_method("save_game"):
			sm.call("save_game")
	dialogue_director.reset_shown_beats()
	var sh: ShadowCompanion = warrior.get_shadow()
	if sh != null:
		sh.restore_shadow()
	travel_to_realm("teravin", false)


func continue_journey() -> void:
	var sm: Node = get_node_or_null("/root/SaveManager")
	var target_realm: String = "teravin"
	if sm != null:
		if sm.has_method("load_game"):
			sm.call("load_game")
		var st: Variant = sm.get("state")
		if st is Dictionary:
			target_realm = String((st as Dictionary).get("current_realm", "teravin"))
	travel_to_realm(target_realm, true)


func travel_to_realm(realm_id: String, use_checkpoint: bool = false) -> Dictionary:
	set_paused(false)
	_clear_menu_diorama()
	if warrior.has_method("set_showcase_pose"):
		warrior.call("set_showcase_pose", "")
	main_menu_ui.hide_menu()
	pause_settings_ui.close_all()
	world_map_overlay.visible = false
	gameplay_hud.hide_death_overlay()

	_in_gameplay = true
	_lock_target = null
	_final_bridge_spawned = false
	warrior.set_lock_target(null)
	camera_rig.set_lock_target(null)
	camera_rig.set_mode("EXPLORATION")

	ink_vfx_pool.clear_all()
	touch_ink_caster.clear_all()
	gameplay_hud.clear_construct_timer()

	warrior.visible = true
	warrior.restore()

	var data: Dictionary = world_streamer.load_realm(realm_id, warrior, touch_ink_caster)
	_current_realm_data = data

	var spawn_pos: Vector3 = data.get("spawn_point", Vector3(0.0, 0.25, 10.0)) as Vector3
	var sm: Node = get_node_or_null("/root/SaveManager")
	if use_checkpoint and sm != null:
		var st: Variant = sm.get("state")
		if st is Dictionary and String((st as Dictionary).get("current_realm", "")) == realm_id:
			if sm.has_method("get_checkpoint_vector"):
				spawn_pos = sm.call("get_checkpoint_vector") as Vector3
	elif sm != null and sm.has_method("set_checkpoint"):
		sm.call("set_checkpoint", realm_id, "entry", spawn_pos)

	warrior.global_position = spawn_pos
	warrior.aim(Vector3.FORWARD)
	camera_rig.snap_to_target()
	camera_rig.recenter_behind_target()

	# Bind boss arena hazards if boss exists
	var boss: Node3D = world_streamer.get_active_boss()
	if boss != null and boss.has_signal("arena_hazard_spawned"):
		var cb := Callable(self, "_on_boss_arena_hazard")
		if not boss.is_connected("arena_hazard_spawned", cb):
			boss.connect("arena_hazard_spawned", cb)

	# Sync shadow state if already sacrificed in Nihilor
	if sm != null and sm.has_method("is_shadow_lost") and bool(sm.call("is_shadow_lost")):
		var sh: ShadowCompanion = warrior.get_shadow()
		if sh != null and sh.get_mode() != "sacrificed":
			var fb_start: Vector3 = data.get("final_bridge_start", Vector3(0.0, 0.2, -55.0)) as Vector3
			var fb_end: Vector3 = data.get("final_bridge_end", Vector3(0.0, 0.2, -69.0)) as Vector3
			if realm_id == "nihilor":
				sh.sacrifice_for_final_bridge(fb_start, fb_end)

	gameplay_hud.visible = true
	mobile_touch_hud.visible = true
	var dialogue_busy: bool = dialogue_overlay.is_active()
	warrior.set_controls_enabled(not dialogue_busy)
	mobile_touch_hud.set_input_enabled(not dialogue_busy)

	return data


func return_to_main_menu() -> void:
	set_paused(false)
	_lock_target = null
	warrior.set_lock_target(null)
	camera_rig.set_lock_target(null)
	touch_ink_caster.clear_all()
	ink_vfx_pool.clear_all()
	world_streamer.unload_current_realm()
	_current_realm_data = {}
	_show_main_menu_state()


func set_paused(paused: bool) -> void:
	get_tree().paused = paused
	if mobile_touch_hud != null:
		mobile_touch_hud.set_input_enabled(_in_gameplay and not paused and not dialogue_overlay.is_active() and warrior.is_alive())
	if warrior != null:
		warrior.set_controls_enabled(_in_gameplay and not paused and not dialogue_overlay.is_active() and warrior.is_alive())


func trigger_nihilor_final_bridge() -> StaticBody3D:
	if world_streamer.get_current_realm_id() != "nihilor":
		return null
	var sh: ShadowCompanion = warrior.get_shadow()
	if sh == null:
		return null
	var fb_start: Vector3 = _current_realm_data.get("final_bridge_start", Vector3(0.0, 0.2, -54.0)) as Vector3
	var fb_end: Vector3 = _current_realm_data.get("final_bridge_end", Vector3(0.0, 0.2, -68.0)) as Vector3
	var bridge: StaticBody3D = sh.sacrifice_for_final_bridge(fb_start, fb_end)
	_final_bridge_spawned = true

	var sm: Node = get_node_or_null("/root/SaveManager")
	if sm != null:
		if sm.has_method("set_shadow_lost"):
			sm.call("set_shadow_lost", true)
		if sm.has_method("save_game"):
			sm.call("save_game")

	dialogue_director.play_final_bridge_sequence()

	var teacher: Node3D = world_streamer.spawn_nihilor_teacher_stage(warrior, touch_ink_caster)
	if teacher != null and teacher.has_signal("arena_hazard_spawned"):
		var cb := Callable(self, "_on_boss_arena_hazard")
		if not teacher.is_connected("arena_hazard_spawned", cb):
			teacher.connect("arena_hazard_spawned", cb)

	return bridge


func get_world_streamer() -> WorldStreamer:
	return world_streamer


func get_warrior() -> WarriorController:
	return warrior


func get_camera_rig() -> ThirdPersonCamera:
	return camera_rig


func get_ink_caster() -> TouchInkCaster:
	return touch_ink_caster


func get_vfx_pool() -> InkVfxPool:
	return ink_vfx_pool


func get_touch_hud() -> MobileTouchHud:
	return mobile_touch_hud


func get_gameplay_hud() -> GameplayHud:
	return gameplay_hud


func get_main_menu() -> MainMenuUi:
	return main_menu_ui


func get_dialogue_overlay() -> DialogueOverlay:
	return dialogue_overlay


func get_dialogue_director() -> DialogueDirector:
	return dialogue_director


func get_pause_ui() -> PauseSettingsUi:
	return pause_settings_ui


func get_world_map() -> WorldMapOverlay:
	return world_map_overlay


func get_active_dragon_rig() -> DragonRig:
	var boss: Node3D = world_streamer.get_active_boss()
	if boss != null and boss.has_method("get_dragon_rig"):
		var rig: Variant = boss.call("get_dragon_rig")
		if rig is DragonRig:
			return rig as DragonRig
	return null


func is_in_gameplay() -> bool:
	return _in_gameplay


func _open_pause_menu() -> void:
	if not _in_gameplay:
		return
	set_paused(true)
	pause_settings_ui.open_pause()


func _open_world_map() -> void:
	if _in_gameplay:
		set_paused(true)
	world_map_overlay.open_map(world_streamer.get_current_realm_id())


func _respawn_warrior_at_checkpoint() -> void:
	gameplay_hud.hide_death_overlay()
	gameplay_hud.clear_construct_timer()
	warrior.restore()
	touch_ink_caster.clear_all()
	var sm: Node = get_node_or_null("/root/SaveManager")
	var pos: Vector3 = _current_realm_data.get("spawn_point", Vector3(0.0, 0.25, 10.0)) as Vector3
	if sm != null and sm.has_method("get_checkpoint_vector"):
		pos = sm.call("get_checkpoint_vector") as Vector3
	warrior.global_position = pos
	var boss: Node3D = world_streamer.get_active_boss()
	if boss != null and boss.has_method("reset_encounter"):
		boss.call("reset_encounter")
	for e: Variant in world_streamer.get_active_enemies():
		if e is Node3D and is_instance_valid(e) and e.has_method("reset_to_home"):
			e.call("reset_to_home")
	gameplay_hud.hide_boss_bar()
	camera_rig.snap_to_target()
	camera_rig.set_mode("EXPLORATION")
	warrior.set_controls_enabled(true)
	mobile_touch_hud.set_input_enabled(true)


func _on_ink_stroke_ended(_screen_pos: Vector2) -> void:
	if not _in_gameplay:
		return
	var cam: Camera3D = camera_rig.get_camera()
	var anchors: Array = world_streamer.get_active_anchors()
	var forbidden: Array = world_streamer.get_active_forbidden_zones()
	var result: Dictionary = touch_ink_caster.end_screen_stroke(
		cam,
		warrior.global_position,
		warrior.get_facing(),
		anchors,
		forbidden
	)
	if bool(result.get("accepted", false)):
		var start_p: Vector3 = result.get("start", warrior.global_position) as Vector3
		var end_p: Vector3 = result.get("end", warrior.global_position) as Vector3
		ink_vfx_pool.spawn_ink_burst((start_p + end_p) * 0.5, 6, false)


func _on_lock_on_toggled() -> void:
	if not _in_gameplay:
		return
	if _lock_target != null and is_instance_valid(_lock_target):
		_lock_target = null
		warrior.set_lock_target(null)
		camera_rig.set_lock_target(null)
		return

	var best: Node3D = null
	var best_dist: float = 24.0
	var candidates: Array = []
	for e: Variant in world_streamer.get_active_enemies():
		candidates.append(e)
	var boss: Node3D = world_streamer.get_active_boss()
	if boss != null:
		candidates.append(boss)

	for item: Variant in candidates:
		var node: Node3D = item as Node3D
		if node == null or not is_instance_valid(node):
			continue
		if node.has_method("is_alive") and not bool(node.call("is_alive")):
			continue
		if node.has_method("is_healed") and bool(node.call("is_healed")):
			continue
		var d: float = warrior.global_position.distance_to(node.global_position)
		if d < best_dist:
			best_dist = d
			best = node

	_lock_target = best
	warrior.set_lock_target(best)
	camera_rig.set_lock_target(best)


func _on_warrior_slash_hit_window(attack_kind: String, damage: float, reach: float, facing_dir: Vector3) -> void:
	var is_heavy: bool = (attack_kind == "heavy" or attack_kind == "parry_counter")
	var slash_pos: Vector3 = warrior.global_position + Vector3(0.0, 1.08, 0.0) + facing_dir * 0.85
	ink_vfx_pool.spawn_slash_arc(slash_pos, facing_dir, is_heavy)

	var flat_facing := Vector3(facing_dir.x, 0.0, facing_dir.z)
	if flat_facing.length_squared() < 0.001:
		flat_facing = Vector3.FORWARD
	else:
		flat_facing = flat_facing.normalized()

	var cos_limit: float = cos(deg_to_rad(80.0))
	var targets: Array = []
	for grp: String in ["enemies", "bosses"]:
		for n: Node in get_tree().get_nodes_in_group(grp):
			if not targets.has(n):
				targets.append(n)

	var hit_any: bool = false
	for item: Variant in targets:
		var target_node: Node3D = item as Node3D
		if target_node == null or not is_instance_valid(target_node):
			continue
		if target_node.has_method("is_alive") and not bool(target_node.call("is_alive")):
			continue
		if target_node.has_method("is_healed") and bool(target_node.call("is_healed")):
			continue
		var delta_v: Vector3 = target_node.global_position - warrior.global_position
		if absf(delta_v.y) > 2.8:
			continue
		var planar := Vector3(delta_v.x, 0.0, delta_v.z)
		var dist: float = planar.length()
		if dist > reach + 0.9:
			continue
		if dist > 0.35 and planar.normalized().dot(flat_facing) < cos_limit:
			continue
		if target_node.has_method("take_damage"):
			var kb: Vector3 = flat_facing * (6.5 if is_heavy else 3.5)
			var dealt: bool = bool(target_node.call("take_damage", damage, is_heavy, kb))
			if dealt:
				hit_any = true
				ink_vfx_pool.spawn_ink_burst(target_node.global_position + Vector3(0.0, 1.1, 0.0), 8 if is_heavy else 5, is_heavy)

	if hit_any:
		camera_rig.add_trauma(0.22 if is_heavy else 0.11)


func _on_warrior_died() -> void:
	mobile_touch_hud.set_input_enabled(false)
	gameplay_hud.show_death_overlay()


func _on_warrior_interact_requested(world_pos: Vector3) -> void:
	if not _in_gameplay:
		return
	var res: String = world_streamer.try_interact_near(world_pos)
	if res == "world_map":
		_open_world_map()
	elif res == "final_bridge":
		trigger_nihilor_final_bridge()


func _on_parry_succeeded(world_pos: Vector3) -> void:
	ink_vfx_pool.spawn_parry_ring(world_pos + Vector3(0.0, 1.05, 0.0))
	camera_rig.add_trauma(0.28)


func _on_boss_encounter_started(_boss_id: String, _display_name_ar: String, _max_hp: float) -> void:
	camera_rig.set_mode("BOSS")
	camera_rig.add_trauma(0.22)


func _on_boss_healed(boss_id: String, realm_id: String, unlocked_ability: String) -> void:
	var boss: Node3D = world_streamer.get_active_boss()
	var wave_pos: Vector3 = boss.global_position if (boss != null and is_instance_valid(boss)) else warrior.global_position
	ink_vfx_pool.spawn_heal_wave(wave_pos)
	camera_rig.set_mode("EXPLORATION")

	var sm: Node = get_node_or_null("/root/SaveManager")
	if sm != null:
		if boss_id == "ink_dragon":
			if sm.has_method("unlock_ability"):
				sm.call("unlock_ability", "final_bridge_ready")
			if sm.has_method("save_game"):
				sm.call("save_game")
		elif boss_id == "unmasked_teacher":
			if sm.has_method("mark_realm_healed"):
				sm.call("mark_realm_healed", "nihilor", "unmasked_teacher", "ink_mastery")
			if sm.has_method("save_game"):
				sm.call("save_game")
		else:
			if sm.has_method("mark_realm_healed"):
				sm.call("mark_realm_healed", realm_id, boss_id, unlocked_ability)
			if sm.has_method("save_game"):
				sm.call("save_game")


func _on_boss_arena_hazard(hazard_info: Dictionary) -> void:
	var htype: String = String(hazard_info.get("type", ""))
	if htype == "boss_intro_focus":
		var focus_p: Vector3 = hazard_info.get("focus_pos", warrior.global_position) as Vector3
		camera_rig.set_contextual_focus(focus_p, 8.2, 0.24)
	elif htype == "final_bridge_ready":
		if world_streamer.get_current_realm_id() == "nihilor" and not _final_bridge_spawned:
			var eb: Node = get_node_or_null("/root/EventBus")
			if eb != null and eb.has_signal("status_toast"):
				eb.emit_signal("status_toast", "اقترب من حافة الهاوية لتكوين الجسر الأخير", 3.4)


func _on_game_victory_reached() -> void:
	dialogue_director.play_ending_sequence()


func _apply_paper_grain_setting() -> void:
	if paper_grain_layer == null:
		return
	var qm: Node = get_node_or_null("/root/QualityManager")
	if qm != null and qm.has_method("is_grain_enabled"):
		paper_grain_layer.visible = bool(qm.call("is_grain_enabled"))
	else:
		paper_grain_layer.visible = true


func _unhandled_key_input(event: InputEvent) -> void:
	if not (event is InputEventKey):
		return
	var ke: InputEventKey = event as InputEventKey
	if not ke.pressed or ke.echo:
		return
	if ke.physical_keycode == KEY_ESCAPE and _in_gameplay and not dialogue_overlay.is_active():
		if world_map_overlay.visible:
			world_map_overlay.close_map()
		elif pause_settings_ui.visible:
			pause_settings_ui.close_all()
			set_paused(false)
		else:
			_open_pause_menu()
		get_viewport().set_input_as_handled()
	elif ke.physical_keycode == KEY_M and _in_gameplay and not dialogue_overlay.is_active():
		if world_map_overlay.visible:
			world_map_overlay.close_map()
		else:
			_open_world_map()
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if not _in_gameplay:
		if _menu_dragon != null and is_instance_valid(_menu_dragon):
			_menu_orbit_time += delta
			_menu_dragon.set_behavior_pose("circle_sky", minf(delta, 0.05), Vector3(-6.4, -3.2, -9.0))
		return
	if get_tree().paused:
		return

	warrior.camera_yaw = camera_rig.get_yaw()

	# Clear lock target if defeated/freed
	if _lock_target != null:
		var still_valid: bool = is_instance_valid(_lock_target)
		if still_valid and _lock_target.has_method("is_alive"):
			still_valid = bool(_lock_target.call("is_alive"))
		if still_valid and _lock_target.has_method("is_healed"):
			still_valid = not bool(_lock_target.call("is_healed"))
		if not still_valid:
			_lock_target = null
			warrior.set_lock_target(null)
			camera_rig.set_lock_target(null)

	# Update contextual interact button glow
	var prompt: String = world_streamer.get_nearest_interact_prompt(warrior.global_position, 3.8)
	mobile_touch_hud.set_interact_available(not prompt.is_empty())

	# Camera mode tracking (Boss -> Lock-On -> Combat -> Exploration)
	var boss: Node3D = world_streamer.get_active_boss()
	var boss_active: bool = false
	if boss != null and is_instance_valid(boss):
		if boss.has_method("is_healed") and not bool(boss.call("is_healed")):
			if boss.has_method("get_state_name"):
				var bstate: String = String(boss.call("get_state_name"))
				if bstate != "DORMANT" and bstate != "HEALED":
					boss_active = true
				elif warrior.global_position.distance_to(boss.global_position) < 16.5 and boss.has_method("activate_encounter"):
					boss.call("activate_encounter")
					boss_active = true

	if _lock_target != null:
		camera_rig.set_mode("LOCK_ON")
	elif boss_active:
		if camera_rig.get_mode_name() != "CONTEXTUAL":
			camera_rig.set_mode("BOSS")
	else:
		var near_enemy: bool = false
		for e: Variant in world_streamer.get_active_enemies():
			var en: Node3D = e as Node3D
			if en != null and is_instance_valid(en) and en.has_method("is_alive") and bool(en.call("is_alive")):
				if warrior.global_position.distance_to(en.global_position) < 11.0:
					near_enemy = true
					break
		if camera_rig.get_mode_name() != "CONTEXTUAL":
			camera_rig.set_mode("COMBAT" if near_enemy else "EXPLORATION")
