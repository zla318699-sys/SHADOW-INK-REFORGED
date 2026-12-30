class_name MobileTouchHud
extends Control

## Mobile-first landscape multi-touch HUD for SHADOW INK.
## Left virtual movement joystick (0.14 deadzone, >0.85 auto-sprint outer ring),
## right camera drag + ergonomic radial Sumi-e action seals, dedicated Ink Draw
## toggle / hold-to-draw canvas with Line2D preview, left-handed mirror support,
## display safe areas, button scaling (0.8..1.35), and simultaneous keyboard/mouse support.

signal move_vector_changed(vec: Vector2)
signal look_delta_received(delta_px: Vector2)
signal light_attack_pressed()
signal heavy_attack_pressed()
signal dodge_pressed()
signal guard_changed(held: bool)
signal jump_pressed()
signal shadow_ability_pressed()
signal lock_on_pressed()
signal interact_pressed()
signal ink_draw_mode_changed(active: bool)
signal ink_stroke_began(screen_pos: Vector2)
signal ink_stroke_moved(screen_pos: Vector2)
signal ink_stroke_ended(screen_pos: Vector2)

const JOYSTICK_DEADZONE := 0.14
const AUTO_SPRINT_THRESHOLD := 0.85
const BASE_JOY_RADIUS := 74.0
const TOP_RESERVED_BAR_PX := 82.0
const HOLD_DRAW_DRAG_THRESHOLD_PX := 26.0

const PAPER_FILL := Color(0.95, 0.92, 0.85, 0.72)
const PAPER_PRESSED := Color(0.11, 0.14, 0.17, 0.88)
const INK_BORDER := Color(0.10, 0.13, 0.16, 0.85)
const CRIMSON_SEAL := Color(0.718, 0.243, 0.161, 0.92)
const TEXT_DARK := Color(0.10, 0.13, 0.16, 0.95)
const TEXT_LIGHT := Color(0.96, 0.93, 0.87, 0.96)

const BUTTON_IDS: PackedStringArray = [
	"light_attack",
	"heavy_attack",
	"dodge",
	"guard",
	"jump",
	"shadow",
	"lock_on",
	"interact",
	"ink_draw",
]

var _bound_warrior: Node3D = null
var _bound_camera: Node3D = null
var _bound_ink_caster: Node3D = null
var _auto_dispatch: bool = false

var _left_handed: bool = false
var _button_scale: float = 1.0
var _input_enabled: bool = true
var _interact_available: bool = false
var _ink_draw_mode: bool = false

var _joy_center: Vector2 = Vector2(148.0, 565.0)
var _joy_radius: float = BASE_JOY_RADIUS
var _joy_finger: int = -1
var _joy_vector: Vector2 = Vector2.ZERO
var _combined_move: Vector2 = Vector2.ZERO

var _cam_finger: int = -1
var _draw_finger: int = -1
var _draw_hold_finger: int = -1
var _draw_hold_origin: Vector2 = Vector2.ZERO
var _button_fingers: Dictionary = {} # int -> String
var _pressed_buttons: Dictionary = {} # String -> bool
var _kb_guard_held: bool = false
var _rmb_guard_held: bool = false
var _guard_active: bool = false

var _btn_centers: Dictionary = {} # String -> Vector2
var _btn_radii: Dictionary = {} # String -> float
var _btn_labels: Dictionary = {} # String -> Label
var _draw_hint_label: Label = null
var _stroke_line: Line2D = null
var _pulse_clock: float = 0.0
var _last_viewport_size: Vector2 = Vector2.ZERO


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_child_nodes()
	apply_settings()
	refresh_layout()

	var bus: Node = _get_event_bus()
	if bus != null and bus.has_signal("settings_changed"):
		bus.connect("settings_changed", Callable(self, "apply_settings"))


func _get_event_bus() -> Node:
	return get_node_or_null("/root/EventBus")


func _get_save_manager() -> Node:
	return get_node_or_null("/root/SaveManager")


func _get_loc_manager() -> Node:
	return get_node_or_null("/root/LocalizationManager")


func _get_font() -> Font:
	var loc: Node = _get_loc_manager()
	if loc != null and loc.has_method("get_font"):
		var f: Variant = loc.call("get_font")
		if f is Font:
			return f as Font
	if ResourceLoader.exists("res://assets/fonts/NotoSansArabic.ttf"):
		var res: Resource = load("res://assets/fonts/NotoSansArabic.ttf")
		if res is Font:
			return res as Font
	return null


func _is_arabic() -> bool:
	var loc: Node = _get_loc_manager()
	if loc != null and loc.has_method("get_lang"):
		return String(loc.call("get_lang")) == "ar"
	var save_mgr: Node = _get_save_manager()
	if save_mgr != null and save_mgr.has_method("get_setting"):
		return String(save_mgr.call("get_setting", "lang", "ar")) == "ar"
	return true


func _button_caption(btn_id: String) -> String:
	var ar: bool = _is_arabic()
	match btn_id:
		"light_attack":
			return "هجوم" if ar else "Slash"
		"heavy_attack":
			return "قوي" if ar else "Heavy"
		"dodge":
			return "مراوغة" if ar else "Dodge"
		"guard":
			return "صد" if ar else "Guard"
		"jump":
			return "قفز" if ar else "Jump"
		"shadow":
			return "الظل" if ar else "Shadow"
		"lock_on":
			return "تثبيت" if ar else "Lock"
		"interact":
			return "تفاعل" if ar else "Use"
		"ink_draw":
			return "رسم الحبر" if ar else "Ink Draw"
	return btn_id


func _build_child_nodes() -> void:
	_stroke_line = Line2D.new()
	_stroke_line.name = "InkStrokePreview2D"
	_stroke_line.width = 7.5
	_stroke_line.default_color = Color(0.06, 0.08, 0.10, 0.90)
	_stroke_line.begin_cap_mode = Line2D.LINE_CAP_ROUND
	_stroke_line.end_cap_mode = Line2D.LINE_CAP_ROUND
	_stroke_line.joint_mode = Line2D.LINE_JOINT_ROUND
	var curve := Curve.new()
	curve.add_point(Vector2(0.0, 0.45))
	curve.add_point(Vector2(0.35, 1.0))
	curve.add_point(Vector2(0.75, 0.95))
	curve.add_point(Vector2(1.0, 0.35))
	_stroke_line.width_curve = curve
	add_child(_stroke_line)

	var font_res: Font = _get_font()
	for btn_id in BUTTON_IDS:
		var lbl := Label.new()
		lbl.name = "Lbl_%s" % btn_id
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		if font_res != null:
			lbl.add_theme_font_override("font", font_res)
		add_child(lbl)
		_btn_labels[btn_id] = lbl
		_pressed_buttons[btn_id] = false

	_draw_hint_label = Label.new()
	_draw_hint_label.name = "InkDrawHintLabel"
	_draw_hint_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_draw_hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_draw_hint_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if font_res != null:
		_draw_hint_label.add_theme_font_override("font", font_res)
	_draw_hint_label.add_theme_font_size_override("font_size", 18)
	_draw_hint_label.add_theme_color_override("font_color", TEXT_DARK)
	_draw_hint_label.visible = false
	add_child(_draw_hint_label)


func bind_systems(warrior: Node3D, camera_rig: Node3D, ink_caster: Node3D = null, auto_dispatch: bool = true) -> void:
	_bound_warrior = warrior
	_bound_camera = camera_rig
	_bound_ink_caster = ink_caster
	_auto_dispatch = auto_dispatch


func apply_settings() -> void:
	var save_mgr: Node = _get_save_manager()
	if save_mgr != null and save_mgr.has_method("get_setting"):
		_left_handed = bool(save_mgr.call("get_setting", "left_handed", false))
		_button_scale = clampf(float(save_mgr.call("get_setting", "button_scale", 1.0)), 0.8, 1.35)
	_update_captions()
	refresh_layout()


func set_left_handed(enabled: bool) -> void:
	_left_handed = enabled
	refresh_layout()


func set_button_scale(scale_val: float) -> void:
	_button_scale = clampf(scale_val, 0.8, 1.35)
	refresh_layout()


func set_ink_draw_mode(active: bool) -> void:
	if _ink_draw_mode == active:
		return
	_ink_draw_mode = active
	if not active:
		_draw_finger = -1
		if _stroke_line != null:
			_stroke_line.clear_points()
	if _draw_hint_label != null:
		_draw_hint_label.visible = active
	ink_draw_mode_changed.emit(active)
	queue_redraw()


func is_ink_draw_mode() -> bool:
	return _ink_draw_mode


func set_interact_available(available: bool) -> void:
	_interact_available = available
	queue_redraw()


func set_input_enabled(enabled: bool) -> void:
	_input_enabled = enabled
	if not enabled:
		_reset_all_touches()


func get_virtual_move() -> Vector2:
	return _combined_move


func is_auto_sprinting() -> bool:
	return _combined_move.length() > AUTO_SPRINT_THRESHOLD


func _reset_all_touches() -> void:
	_joy_finger = -1
	_cam_finger = -1
	_draw_finger = -1
	_draw_hold_finger = -1
	_button_fingers.clear()
	for btn_id in BUTTON_IDS:
		_pressed_buttons[btn_id] = false
	_joy_vector = Vector2.ZERO
	_combined_move = Vector2.ZERO
	_kb_guard_held = false
	_rmb_guard_held = false
	_update_guard_state()
	if _stroke_line != null:
		_stroke_line.clear_points()
	if _auto_dispatch and _bound_warrior != null and _bound_warrior.has_method("set_virtual_move"):
		_bound_warrior.call("set_virtual_move", Vector2.ZERO)
	move_vector_changed.emit(Vector2.ZERO)
	queue_redraw()


func _update_captions() -> void:
	var ar: bool = _is_arabic()
	var font_res: Font = _get_font()
	for btn_id in BUTTON_IDS:
		var lbl_var: Variant = _btn_labels.get(btn_id, null)
		if lbl_var is Label:
			var lbl: Label = lbl_var as Label
			lbl.text = _button_caption(btn_id)
			lbl.text_direction = Control.TEXT_DIRECTION_RTL if ar else Control.TEXT_DIRECTION_LTR
			if font_res != null:
				lbl.add_theme_font_override("font", font_res)
	if _draw_hint_label != null:
		_draw_hint_label.text = (
			"وضع رسم الحبر — اسحب لرسم جسر أو حاجز" if ar
			else "Ink Draw Mode — Drag to paint a Bridge or Barrier"
		)
		_draw_hint_label.text_direction = Control.TEXT_DIRECTION_RTL if ar else Control.TEXT_DIRECTION_LTR


func _get_safe_margins(vp_size: Vector2) -> Rect2:
	var screen_size: Vector2i = DisplayServer.screen_get_size()
	var safe_i: Rect2i = DisplayServer.get_display_safe_area()
	if screen_size.x <= 0 or screen_size.y <= 0 or safe_i.size.x <= 0 or safe_i.size.y <= 0:
		return Rect2(Vector2(20.0, 16.0), vp_size - Vector2(40.0, 32.0))
	var sx: float = vp_size.x / float(screen_size.x)
	var sy: float = vp_size.y / float(screen_size.y)
	var left: float = maxf(18.0, float(safe_i.position.x) * sx)
	var top: float = maxf(14.0, float(safe_i.position.y) * sy)
	var right: float = minf(vp_size.x - 18.0, float(safe_i.position.x + safe_i.size.x) * sx)
	var bottom: float = minf(vp_size.y - 16.0, float(safe_i.position.y + safe_i.size.y) * sy)
	return Rect2(Vector2(left, top), Vector2(maxf(200.0, right - left), maxf(150.0, bottom - top)))


func refresh_layout() -> void:
	var vp_size: Vector2 = get_viewport_rect().size
	if vp_size.x < 10.0 or vp_size.y < 10.0:
		vp_size = Vector2(1280.0, 720.0)
	_last_viewport_size = vp_size

	var safe: Rect2 = _get_safe_margins(vp_size)
	var sc: float = _button_scale
	_joy_radius = BASE_JOY_RADIUS * sc

	var joy_x: float = (safe.position.x + safe.size.x - 118.0 * sc) if _left_handed else (safe.position.x + 118.0 * sc)
	var joy_y: float = safe.position.y + safe.size.y - 114.0 * sc
	_joy_center = Vector2(joy_x, joy_y)

	# Anchor center for the radial action cluster (bottom-right normally, mirrored bottom-left if left_handed).
	var dir_sign: float = 1.0 if _left_handed else -1.0
	var primary_x: float = (safe.position.x + 108.0 * sc) if _left_handed else (safe.position.x + safe.size.x - 108.0 * sc)
	var primary_y: float = safe.position.y + safe.size.y - 102.0 * sc
	var primary := Vector2(primary_x, primary_y)

	_btn_centers["light_attack"] = primary
	_btn_radii["light_attack"] = 44.0 * sc

	_btn_centers["heavy_attack"] = primary + Vector2(dir_sign * 78.0 * sc, -66.0 * sc)
	_btn_radii["heavy_attack"] = 35.0 * sc

	_btn_centers["dodge"] = primary + Vector2(dir_sign * 106.0 * sc, 10.0 * sc)
	_btn_radii["dodge"] = 34.0 * sc

	_btn_centers["guard"] = primary + Vector2(dir_sign * 14.0 * sc, -106.0 * sc)
	_btn_radii["guard"] = 36.0 * sc

	_btn_centers["jump"] = primary + Vector2(-dir_sign * 42.0 * sc, -168.0 * sc)
	_btn_radii["jump"] = 31.0 * sc

	_btn_centers["shadow"] = primary + Vector2(dir_sign * 156.0 * sc, -82.0 * sc)
	_btn_radii["shadow"] = 33.0 * sc

	_btn_centers["ink_draw"] = primary + Vector2(dir_sign * 196.0 * sc, 6.0 * sc)
	_btn_radii["ink_draw"] = 39.0 * sc

	_btn_centers["interact"] = primary + Vector2(dir_sign * 102.0 * sc, -162.0 * sc)
	_btn_radii["interact"] = 30.0 * sc

	_btn_centers["lock_on"] = primary + Vector2(-dir_sign * 18.0 * sc, -242.0 * sc)
	_btn_radii["lock_on"] = 27.0 * sc

	for btn_id in BUTTON_IDS:
		var lbl_var: Variant = _btn_labels.get(btn_id, null)
		if lbl_var is Label:
			var lbl: Label = lbl_var as Label
			var c_var: Variant = _btn_centers.get(btn_id, Vector2.ZERO)
			var center: Vector2 = c_var if c_var is Vector2 else Vector2.ZERO
			var rad: float = float(_btn_radii.get(btn_id, 32.0))
			lbl.position = center - Vector2(rad, rad * 0.55)
			lbl.size = Vector2(rad * 2.0, rad * 1.1)
			var fsize: int = int(roundf(clampf(rad * 0.37, 11.0, 20.0)))
			lbl.add_theme_font_size_override("font_size", fsize)

	if _draw_hint_label != null:
		_draw_hint_label.position = Vector2(vp_size.x * 0.5 - 240.0, safe.position.y + safe.size.y - 46.0)
		_draw_hint_label.size = Vector2(480.0, 34.0)

	queue_redraw()


func _hit_test_button(pos: Vector2) -> String:
	for btn_id in BUTTON_IDS:
		var c_var: Variant = _btn_centers.get(btn_id, Vector2.ZERO)
		var center: Vector2 = c_var if c_var is Vector2 else Vector2.ZERO
		var rad: float = float(_btn_radii.get(btn_id, 32.0)) * 1.14
		if pos.distance_to(center) <= rad:
			return btn_id
	return ""


func _is_in_joystick_zone(pos: Vector2) -> bool:
	var vp_size: Vector2 = _last_viewport_size
	if pos.y < TOP_RESERVED_BAR_PX:
		return false
	if pos.distance_to(_joy_center) <= _joy_radius * 1.45:
		return true
	if _left_handed:
		return pos.x > vp_size.x * 0.62 and pos.y > vp_size.y * 0.52
	return pos.x < vp_size.x * 0.38 and pos.y > vp_size.y * 0.52


func _is_in_camera_zone(pos: Vector2) -> bool:
	var vp_size: Vector2 = _last_viewport_size
	if pos.y < TOP_RESERVED_BAR_PX:
		return false
	if _left_handed:
		return pos.x <= vp_size.x * 0.60
	return pos.x >= vp_size.x * 0.40


func _update_joystick_from_pos(pos: Vector2) -> void:
	var delta_v: Vector2 = pos - _joy_center
	var max_r: float = maxf(_joy_radius, 1.0)
	var raw_norm: Vector2 = delta_v / max_r
	var mag: float = raw_norm.length()
	if mag < JOYSTICK_DEADZONE:
		_joy_vector = Vector2.ZERO
	else:
		var remapped: float = clampf((mag - JOYSTICK_DEADZONE) / (1.0 - JOYSTICK_DEADZONE), 0.0, 1.0)
		_joy_vector = raw_norm.normalized() * remapped
	queue_redraw()


func _update_guard_state() -> void:
	var next_guard: bool = bool(_pressed_buttons.get("guard", false)) or _kb_guard_held or _rmb_guard_held
	if next_guard != _guard_active:
		_guard_active = next_guard
		guard_changed.emit(_guard_active)
		if _auto_dispatch and _bound_warrior != null and _bound_warrior.has_method("set_guard_held"):
			_bound_warrior.call("set_guard_held", _guard_active)


func _dispatch_button_press(btn_id: String) -> void:
	match btn_id:
		"light_attack":
			light_attack_pressed.emit()
			if _auto_dispatch and _bound_warrior != null and _bound_warrior.has_method("request_light_attack"):
				_bound_warrior.call("request_light_attack")
		"heavy_attack":
			heavy_attack_pressed.emit()
			if _auto_dispatch and _bound_warrior != null and _bound_warrior.has_method("request_heavy_attack"):
				_bound_warrior.call("request_heavy_attack")
		"dodge":
			dodge_pressed.emit()
			if _auto_dispatch and _bound_warrior != null and _bound_warrior.has_method("request_dodge"):
				_bound_warrior.call("request_dodge")
		"guard":
			_update_guard_state()
		"jump":
			jump_pressed.emit()
			if _auto_dispatch and _bound_warrior != null and _bound_warrior.has_method("request_jump"):
				_bound_warrior.call("request_jump")
		"shadow":
			shadow_ability_pressed.emit()
			if _auto_dispatch and _bound_warrior != null and _bound_warrior.has_method("request_shadow_ability"):
				_bound_warrior.call("request_shadow_ability")
		"lock_on":
			lock_on_pressed.emit()
		"interact":
			interact_pressed.emit()
			if _auto_dispatch and _bound_warrior != null and _bound_warrior.has_method("request_interact"):
				_bound_warrior.call("request_interact")


func _begin_ink_stroke_finger(finger_idx: int, pos: Vector2) -> void:
	_draw_finger = finger_idx
	if _stroke_line != null:
		_stroke_line.clear_points()
		_stroke_line.add_point(pos)
	ink_stroke_began.emit(pos)
	if _auto_dispatch and _bound_ink_caster != null and _bound_camera != null:
		if _bound_camera.has_method("get_camera") and _bound_ink_caster.has_method("begin_screen_stroke"):
			var cam: Variant = _bound_camera.call("get_camera")
			if cam is Camera3D:
				_bound_ink_caster.call("begin_screen_stroke", pos, cam)
	queue_redraw()


func _move_ink_stroke_finger(pos: Vector2) -> void:
	if _stroke_line != null:
		var pts: int = _stroke_line.get_point_count()
		if pts == 0 or _stroke_line.get_point_position(pts - 1).distance_to(pos) >= 8.0:
			_stroke_line.add_point(pos)
	ink_stroke_moved.emit(pos)
	if _auto_dispatch and _bound_ink_caster != null and _bound_ink_caster.has_method("append_screen_stroke"):
		_bound_ink_caster.call("append_screen_stroke", pos)


func _end_ink_stroke_finger(pos: Vector2) -> void:
	_draw_finger = -1
	if _stroke_line != null:
		_stroke_line.clear_points()
	ink_stroke_ended.emit(pos)
	set_ink_draw_mode(false)
	queue_redraw()


func _input(event: InputEvent) -> void:
	if not _input_enabled or not is_visible_in_tree():
		return

	if event is InputEventScreenTouch:
		var te: InputEventScreenTouch = event as InputEventScreenTouch
		_handle_screen_touch(te)
	elif event is InputEventScreenDrag:
		var de: InputEventScreenDrag = event as InputEventScreenDrag
		_handle_screen_drag(de)
	elif event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_RIGHT and not _ink_draw_mode:
			_rmb_guard_held = mb.pressed
			_update_guard_state()


func _unhandled_key_input(event: InputEvent) -> void:
	if not _input_enabled or not is_visible_in_tree():
		return
	if not (event is InputEventKey):
		return
	var ke: InputEventKey = event as InputEventKey
	if ke.echo:
		return

	match ke.physical_keycode:
		KEY_F, KEY_J:
			if ke.pressed:
				_dispatch_button_press("light_attack")
		KEY_G, KEY_K:
			if ke.pressed:
				_dispatch_button_press("heavy_attack")
		KEY_CTRL, KEY_C:
			if ke.pressed:
				_dispatch_button_press("dodge")
		KEY_Q, KEY_L:
			_kb_guard_held = ke.pressed
			_update_guard_state()
		KEY_SPACE:
			if ke.pressed:
				_dispatch_button_press("jump")
		KEY_V, KEY_X:
			if ke.pressed:
				_dispatch_button_press("shadow")
		KEY_E:
			if ke.pressed:
				_dispatch_button_press("interact")
		KEY_TAB:
			if ke.pressed:
				_dispatch_button_press("lock_on")
		KEY_T:
			if ke.pressed:
				set_ink_draw_mode(not _ink_draw_mode)


func _handle_screen_touch(te: InputEventScreenTouch) -> void:
	var idx: int = te.index
	var pos: Vector2 = te.position

	if te.pressed:
		var hit_btn: String = _hit_test_button(pos)
		if hit_btn != "":
			if hit_btn == "ink_draw":
				_draw_hold_finger = idx
				_draw_hold_origin = pos
				_pressed_buttons["ink_draw"] = true
				queue_redraw()
				return
			_button_fingers[idx] = hit_btn
			_pressed_buttons[hit_btn] = true
			_dispatch_button_press(hit_btn)
			queue_redraw()
			return

		if _ink_draw_mode and _draw_finger == -1 and pos.y >= TOP_RESERVED_BAR_PX:
			_begin_ink_stroke_finger(idx, pos)
			return

		if _joy_finger == -1 and _is_in_joystick_zone(pos):
			_joy_finger = idx
			_update_joystick_from_pos(pos)
			return

		if _cam_finger == -1 and _is_in_camera_zone(pos):
			_cam_finger = idx
			return
	else:
		if idx == _draw_hold_finger:
			_draw_hold_finger = -1
			_pressed_buttons["ink_draw"] = false
			if idx == _draw_finger:
				_end_ink_stroke_finger(pos)
			else:
				# Clean tap on the Ink Draw seal toggles Draw Mode ON/OFF.
				set_ink_draw_mode(not _ink_draw_mode)
			queue_redraw()
			return

		if idx == _draw_finger:
			_end_ink_stroke_finger(pos)
			return

		if idx == _joy_finger:
			_joy_finger = -1
			_joy_vector = Vector2.ZERO
			queue_redraw()
			return

		if idx == _cam_finger:
			_cam_finger = -1
			return

		if _button_fingers.has(idx):
			var released_btn: String = String(_button_fingers[idx])
			_button_fingers.erase(idx)
			_pressed_buttons[released_btn] = false
			if released_btn == "guard":
				_update_guard_state()
			queue_redraw()


func _handle_screen_drag(de: InputEventScreenDrag) -> void:
	var idx: int = de.index
	var pos: Vector2 = de.position

	if idx == _draw_hold_finger and _draw_finger == -1:
		if pos.distance_to(_draw_hold_origin) >= HOLD_DRAW_DRAG_THRESHOLD_PX:
			set_ink_draw_mode(true)
			_begin_ink_stroke_finger(idx, _draw_hold_origin)
			_move_ink_stroke_finger(pos)
		return

	if idx == _draw_finger:
		_move_ink_stroke_finger(pos)
		return

	if idx == _joy_finger:
		_update_joystick_from_pos(pos)
		return

	if idx == _cam_finger:
		look_delta_received.emit(de.relative)
		if _auto_dispatch and _bound_camera != null and _bound_camera.has_method("apply_look_delta"):
			_bound_camera.call("apply_look_delta", de.relative)


func _read_keyboard_move() -> Vector2:
	var kb := Vector2.ZERO
	if Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT):
		kb.x -= 1.0
	if Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT):
		kb.x += 1.0
	if Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP):
		kb.y -= 1.0
	if Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN):
		kb.y += 1.0
	if kb.length_squared() > 0.001:
		kb = kb.normalized()
		if not Input.is_physical_key_pressed(KEY_SHIFT):
			kb *= 0.78
	return kb


func _process(delta: float) -> void:
	var vp_size: Vector2 = get_viewport_rect().size
	if vp_size.distance_squared_to(_last_viewport_size) > 4.0:
		refresh_layout()

	if _interact_available or _ink_draw_mode:
		_pulse_clock += delta * 4.5
		queue_redraw()

	if not _input_enabled or not is_visible_in_tree():
		return

	var next_move: Vector2 = _joy_vector if _joy_vector.length_squared() > 0.001 else _read_keyboard_move()
	if next_move.distance_squared_to(_combined_move) > 0.0001 or next_move.length_squared() > 0.001:
		_combined_move = next_move
		move_vector_changed.emit(_combined_move)
		if _auto_dispatch and _bound_warrior != null and _bound_warrior.has_method("set_virtual_move"):
			_bound_warrior.call("set_virtual_move", _combined_move)


func _draw() -> void:
	# Ink Draw Mode rice-paper calligraphic border overlay.
	if _ink_draw_mode:
		var vp: Vector2 = _last_viewport_size
		var pulse_a: float = 0.45 + 0.25 * sin(_pulse_clock)
		var border_rect := Rect2(Vector2(14.0, TOP_RESERVED_BAR_PX), Vector2(vp.x - 28.0, vp.y - TOP_RESERVED_BAR_PX - 14.0))
		draw_rect(border_rect, Color(0.95, 0.92, 0.85, 0.12), true)
		draw_rect(border_rect, Color(CRIMSON_SEAL.r, CRIMSON_SEAL.g, CRIMSON_SEAL.b, pulse_a), false, 3.0)
		var hint_bg := Rect2(Vector2(vp.x * 0.5 - 245.0, vp.y - 52.0), Vector2(490.0, 36.0))
		draw_rect(hint_bg, Color(0.95, 0.92, 0.85, 0.90), true)
		draw_rect(hint_bg, CRIMSON_SEAL, false, 2.0)

	# Virtual Joystick ring + auto-sprint outer ring (>0.85) + deadzone ring + thumb knob.
	draw_circle(_joy_center, _joy_radius, Color(PAPER_FILL.r, PAPER_FILL.g, PAPER_FILL.b, 0.50))
	draw_arc(_joy_center, _joy_radius, 0.0, TAU, 36, INK_BORDER, 2.5, true)
	draw_arc(
		_joy_center,
		_joy_radius * AUTO_SPRINT_THRESHOLD,
		0.0,
		TAU,
		32,
		CRIMSON_SEAL if is_auto_sprinting() else Color(0.14, 0.18, 0.20, 0.35),
		2.0 if is_auto_sprinting() else 1.2,
		true
	)
	draw_arc(_joy_center, _joy_radius * JOYSTICK_DEADZONE, 0.0, TAU, 16, Color(0.12, 0.15, 0.18, 0.25), 1.0, true)

	var knob_pos: Vector2 = _joy_center + _joy_vector * (_joy_radius * 0.72)
	var knob_col: Color = CRIMSON_SEAL if is_auto_sprinting() else Color(0.08, 0.11, 0.13, 0.86)
	draw_circle(knob_pos, _joy_radius * 0.32, knob_col)
	draw_arc(knob_pos, _joy_radius * 0.32, 0.0, TAU, 24, Color(0.95, 0.92, 0.85, 0.75), 1.8, true)

	# Radial Sumi-e Action Seals.
	for btn_id in BUTTON_IDS:
		var c_var: Variant = _btn_centers.get(btn_id, Vector2.ZERO)
		var center: Vector2 = c_var if c_var is Vector2 else Vector2.ZERO
		var rad: float = float(_btn_radii.get(btn_id, 32.0))
		var is_pressed: bool = bool(_pressed_buttons.get(btn_id, false))
		var is_active_draw: bool = (btn_id == "ink_draw" and _ink_draw_mode)
		var is_active_guard: bool = (btn_id == "guard" and _guard_active)

		var fill_col: Color = PAPER_FILL
		var ring_col: Color = INK_BORDER
		var txt_col: Color = TEXT_DARK

		if is_active_draw:
			fill_col = CRIMSON_SEAL
			ring_col = INK_BORDER
			txt_col = TEXT_LIGHT
		elif is_pressed or is_active_guard:
			fill_col = PAPER_PRESSED
			ring_col = CRIMSON_SEAL if (btn_id in ["heavy_attack", "guard", "ink_draw"]) else PAPER_FILL
			txt_col = TEXT_LIGHT
		elif btn_id == "shadow":
			fill_col = Color(0.10, 0.13, 0.16, 0.78)
			ring_col = Color(0.92, 0.89, 0.82, 0.72)
			txt_col = TEXT_LIGHT
		elif btn_id in ["heavy_attack", "ink_draw"]:
			ring_col = CRIMSON_SEAL

		if btn_id == "interact" and _interact_available:
			var pulse_r: float = rad + 4.0 + sin(_pulse_clock) * 3.0
			draw_arc(center, pulse_r, 0.0, TAU, 24, CRIMSON_SEAL, 2.2, true)

		draw_circle(center, rad, fill_col)
		draw_arc(center, rad, 0.0, TAU, 28, ring_col, 2.4, true)
		draw_arc(center, rad - 4.0, 0.0, TAU, 24, Color(ring_col.r, ring_col.g, ring_col.b, 0.28), 1.0, true)

		var lbl_var: Variant = _btn_labels.get(btn_id, null)
		if lbl_var is Label:
			(lbl_var as Label).add_theme_color_override("font_color", txt_col)
