class_name GameplayHud
extends Control

signal pause_requested
signal world_map_requested
signal retry_requested
signal return_to_menu_requested

var _health_bar: ProgressBar = null
var _ink_bar: ProgressBar = null
var _stamina_bar: ProgressBar = null
var _health_lbl: Label = null
var _ink_lbl: Label = null
var _stamina_lbl: Label = null
var _shadow_badge: Label = null
var _construct_box: PanelContainer = null
var _construct_lbl: Label = null
var _construct_bar: ProgressBar = null
var _quest_lbl: Label = null

var _boss_box: PanelContainer = null
var _boss_name_lbl: Label = null
var _boss_phase_lbl: Label = null
var _boss_bar: ProgressBar = null

var _realm_banner: PanelContainer = null
var _realm_title_lbl: Label = null
var _realm_sub_lbl: Label = null

var _toast_box: PanelContainer = null
var _toast_lbl: Label = null

var _fps_lbl: Label = null
var _btn_pause: Button = null
var _btn_map: Button = null
var _btn_progress: Button = null

var _progress_overlay: ColorRect = null
var _progress_title: Label = null
var _progress_body: Label = null
var _progress_close: Button = null

var _death_overlay: ColorRect = null
var _death_title: Label = null
var _death_sub: Label = null
var _btn_retry: Button = null
var _btn_death_map: Button = null

var _victory_overlay: ColorRect = null
var _victory_title: Label = null
var _victory_body: Label = null
var _btn_victory_menu: Button = null

var _construct_total: float = 0.0
var _construct_left: float = 0.0
var _banner_timer: float = 0.0
var _toast_timer: float = 0.0
var _fps_accum: float = 0.0
var _shadow_mode: String = "following"
var _renderer_tag: String = "Mobile"


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	theme = InkUiTheme.build_theme()

	var method_name: String = String(ProjectSettings.get_setting("rendering/renderer/rendering_method", "mobile"))
	_renderer_tag = "GL3" if method_name.contains("gl_compatibility") else "Vulkan"

	_build_hud()
	_connect_events()
	refresh_localization()


func _process(delta: float) -> void:
	if _construct_left > 0.0:
		_construct_left = maxf(0.0, _construct_left - delta)
		if _construct_bar != null and _construct_total > 0.0:
			_construct_bar.value = (_construct_left / _construct_total) * 100.0
		if _construct_left <= 0.0 and _construct_box != null:
			_construct_box.visible = false

	if _banner_timer > 0.0:
		_banner_timer -= delta
		if _realm_banner != null:
			_realm_banner.modulate.a = clampf(_banner_timer * 1.2, 0.0, 1.0) if _banner_timer < 0.85 else 1.0
			if _banner_timer <= 0.0:
				_realm_banner.visible = false

	if _toast_timer > 0.0:
		_toast_timer -= delta
		if _toast_box != null:
			_toast_box.modulate.a = clampf(_toast_timer * 1.5, 0.0, 1.0) if _toast_timer < 0.65 else 1.0
			if _toast_timer <= 0.0:
				_toast_box.visible = false

	_fps_accum += delta
	if _fps_accum >= 0.35:
		_fps_accum = 0.0
		if _fps_lbl != null:
			_fps_lbl.text = "%d FPS · %s" % [int(Engine.get_frames_per_second()), _renderer_tag]


func _connect_events() -> void:
	var eb: Node = get_node_or_null("/root/EventBus")
	if eb == null:
		return
	if eb.has_signal("player_vitals_changed"):
		eb.connect("player_vitals_changed", Callable(self, "update_vitals"))
	if eb.has_signal("shadow_state_changed"):
		eb.connect("shadow_state_changed", Callable(self, "update_shadow_state"))
	if eb.has_signal("ink_construct_stabilized"):
		eb.connect("ink_construct_stabilized", Callable(self, "show_construct_timer"))
	if eb.has_signal("ink_construct_expired"):
		eb.connect("ink_construct_expired", Callable(self, "_on_construct_expired"))
	if eb.has_signal("boss_encounter_started"):
		eb.connect("boss_encounter_started", Callable(self, "_on_boss_started"))
	if eb.has_signal("boss_health_changed"):
		eb.connect("boss_health_changed", Callable(self, "_on_boss_health_changed"))
	if eb.has_signal("boss_healed"):
		eb.connect("boss_healed", Callable(self, "_on_boss_healed"))
	if eb.has_signal("realm_loaded"):
		eb.connect("realm_loaded", Callable(self, "_on_realm_loaded"))
	if eb.has_signal("status_toast"):
		eb.connect("status_toast", Callable(self, "show_toast"))
	if eb.has_signal("side_quest_updated"):
		eb.connect("side_quest_updated", Callable(self, "_on_side_quest_updated"))
	if eb.has_signal("game_victory_reached"):
		eb.connect("game_victory_reached", Callable(self, "show_victory_screen"))
	if eb.has_signal("settings_changed"):
		eb.connect("settings_changed", Callable(self, "refresh_localization"))


func _build_hud() -> void:
	var top_margin := MarginContainer.new()
	top_margin.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_margin.add_theme_constant_override("margin_left", 22)
	top_margin.add_theme_constant_override("margin_right", 22)
	top_margin.add_theme_constant_override("margin_top", 16)
	add_child(top_margin)

	var top_row := HBoxContainer.new()
	top_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_row.add_theme_constant_override("separation", 18)
	top_margin.add_child(top_row)

	var vitals_panel := PanelContainer.new()
	vitals_panel.custom_minimum_size = Vector2(268.0, 0.0)
	vitals_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vitals_panel.add_theme_stylebox_override("panel", InkUiTheme.make_paper_panel(1, 3, 0.86))
	top_row.add_child(vitals_panel)

	var vitals_col := VBoxContainer.new()
	vitals_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vitals_col.add_theme_constant_override("separation", 6)
	vitals_panel.add_child(vitals_col)

	var hp_row: Dictionary = _make_bar_row(InkUiTheme.CRIMSON_SEAL, 10.0)
	_health_lbl = hp_row["label"] as Label
	_health_bar = hp_row["bar"] as ProgressBar
	vitals_col.add_child(hp_row["box"] as Control)

	var ink_row: Dictionary = _make_bar_row(InkUiTheme.INK_DEEP, 8.0)
	_ink_lbl = ink_row["label"] as Label
	_ink_bar = ink_row["bar"] as ProgressBar
	vitals_col.add_child(ink_row["box"] as Control)

	var sta_row: Dictionary = _make_bar_row(InkUiTheme.JADE_HEALED, 7.0)
	_stamina_lbl = sta_row["label"] as Label
	_stamina_bar = sta_row["bar"] as ProgressBar
	vitals_col.add_child(sta_row["box"] as Control)

	_shadow_badge = Label.new()
	_shadow_badge.add_theme_font_size_override("font_size", 13)
	_shadow_badge.add_theme_color_override("font_color", InkUiTheme.INK_DARK)
	vitals_col.add_child(_shadow_badge)

	_construct_box = PanelContainer.new()
	_construct_box.visible = false
	_construct_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_construct_box.add_theme_stylebox_override("panel", InkUiTheme.make_ink_panel(1, 3, 0.86))
	vitals_col.add_child(_construct_box)

	var c_col := VBoxContainer.new()
	c_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c_col.add_theme_constant_override("separation", 3)
	_construct_box.add_child(c_col)

	_construct_lbl = Label.new()
	_construct_lbl.add_theme_font_size_override("font_size", 12)
	_construct_lbl.add_theme_color_override("font_color", InkUiTheme.PAPER_TEXT)
	c_col.add_child(_construct_lbl)

	_construct_bar = ProgressBar.new()
	_construct_bar.custom_minimum_size = Vector2(0.0, 6.0)
	_construct_bar.show_percentage = false
	_construct_bar.add_theme_stylebox_override("background", InkUiTheme.make_bar_bg())
	_construct_bar.add_theme_stylebox_override("fill", InkUiTheme.make_bar_fill(InkUiTheme.CRIMSON_SEAL))
	c_col.add_child(_construct_bar)

	_quest_lbl = Label.new()
	_quest_lbl.visible = false
	_quest_lbl.add_theme_font_size_override("font_size", 12)
	_quest_lbl.add_theme_color_override("font_color", InkUiTheme.JADE_HEALED)
	vitals_col.add_child(_quest_lbl)

	var center_col := VBoxContainer.new()
	center_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center_col.add_theme_constant_override("separation", 10)
	top_row.add_child(center_col)

	_boss_box = PanelContainer.new()
	_boss_box.visible = false
	_boss_box.custom_minimum_size = Vector2(420.0, 0.0)
	_boss_box.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_boss_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boss_box.add_theme_stylebox_override("panel", InkUiTheme.make_ink_panel(1, 3, 0.90))
	center_col.add_child(_boss_box)

	var b_col := VBoxContainer.new()
	b_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b_col.add_theme_constant_override("separation", 5)
	_boss_box.add_child(b_col)

	var b_head := HBoxContainer.new()
	b_head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b_col.add_child(b_head)

	_boss_name_lbl = Label.new()
	_boss_name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_boss_name_lbl.add_theme_font_size_override("font_size", 17)
	_boss_name_lbl.add_theme_color_override("font_color", InkUiTheme.PAPER_TEXT)
	b_head.add_child(_boss_name_lbl)

	_boss_phase_lbl = Label.new()
	_boss_phase_lbl.add_theme_font_size_override("font_size", 13)
	_boss_phase_lbl.add_theme_color_override("font_color", InkUiTheme.CRIMSON_SEAL)
	b_head.add_child(_boss_phase_lbl)

	_boss_bar = ProgressBar.new()
	_boss_bar.custom_minimum_size = Vector2(0.0, 11.0)
	_boss_bar.show_percentage = false
	_boss_bar.add_theme_stylebox_override("background", InkUiTheme.make_bar_bg())
	_boss_bar.add_theme_stylebox_override("fill", InkUiTheme.make_bar_fill(InkUiTheme.CRIMSON_SEAL))
	b_col.add_child(_boss_bar)

	_realm_banner = PanelContainer.new()
	_realm_banner.visible = false
	_realm_banner.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_realm_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_realm_banner.add_theme_stylebox_override("panel", InkUiTheme.make_paper_panel(1, 3, 0.90))
	center_col.add_child(_realm_banner)

	var rb_col := VBoxContainer.new()
	rb_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rb_col.add_theme_constant_override("separation", 2)
	_realm_banner.add_child(rb_col)

	_realm_title_lbl = Label.new()
	_realm_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_realm_title_lbl.add_theme_font_size_override("font_size", 24)
	_realm_title_lbl.add_theme_color_override("font_color", InkUiTheme.INK_DEEP)
	rb_col.add_child(_realm_title_lbl)

	_realm_sub_lbl = Label.new()
	_realm_sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_realm_sub_lbl.add_theme_font_size_override("font_size", 14)
	_realm_sub_lbl.add_theme_color_override("font_color", InkUiTheme.INK_MUTED)
	rb_col.add_child(_realm_sub_lbl)

	_toast_box = PanelContainer.new()
	_toast_box.visible = false
	_toast_box.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_toast_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_box.add_theme_stylebox_override("panel", InkUiTheme.make_ink_panel(1, 3, 0.88))
	center_col.add_child(_toast_box)

	var t_row := HBoxContainer.new()
	t_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	t_row.add_theme_constant_override("separation", 10)
	_toast_box.add_child(t_row)

	var t_seal := ColorRect.new()
	t_seal.custom_minimum_size = Vector2(4.0, 22.0)
	t_seal.color = InkUiTheme.CRIMSON_SEAL
	t_row.add_child(t_seal)

	_toast_lbl = Label.new()
	_toast_lbl.add_theme_font_size_override("font_size", 16)
	_toast_lbl.add_theme_color_override("font_color", InkUiTheme.PAPER_TEXT)
	t_row.add_child(_toast_lbl)

	var actions_col := VBoxContainer.new()
	actions_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	actions_col.add_theme_constant_override("separation", 6)
	top_row.add_child(actions_col)

	var actions_row := HBoxContainer.new()
	actions_row.add_theme_constant_override("separation", 6)
	actions_col.add_child(actions_row)

	_btn_progress = _make_hud_btn()
	_btn_progress.pressed.connect(func() -> void: toggle_progress_overlay())
	actions_row.add_child(_btn_progress)

	_btn_map = _make_hud_btn()
	_btn_map.pressed.connect(func() -> void: world_map_requested.emit())
	actions_row.add_child(_btn_map)

	_btn_pause = _make_hud_btn()
	_btn_pause.pressed.connect(func() -> void: pause_requested.emit())
	actions_row.add_child(_btn_pause)

	var fps_panel := PanelContainer.new()
	fps_panel.size_flags_horizontal = Control.SIZE_SHRINK_END
	fps_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fps_panel.add_theme_stylebox_override("panel", InkUiTheme.make_ink_panel(1, 3, 0.72))
	actions_col.add_child(fps_panel)

	_fps_lbl = Label.new()
	_fps_lbl.text = "60 FPS · %s" % _renderer_tag
	_fps_lbl.set_meta("force_ltr", true)
	_fps_lbl.add_theme_font_size_override("font_size", 12)
	_fps_lbl.add_theme_color_override("font_color", InkUiTheme.PAPER_TEXT)
	fps_panel.add_child(_fps_lbl)

	_build_progress_overlay()
	_build_death_overlay()
	_build_victory_overlay()


func _make_bar_row(fill_col: Color, bar_h: float) -> Dictionary:
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 2)

	var lbl := Label.new()
	lbl.add_theme_font_size_override("font_size", 12)
	lbl.add_theme_color_override("font_color", InkUiTheme.INK_MUTED)
	box.add_child(lbl)

	var bar := ProgressBar.new()
	bar.custom_minimum_size = Vector2(0.0, bar_h)
	bar.value = 100.0
	bar.show_percentage = false
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_theme_stylebox_override("background", InkUiTheme.make_bar_bg())
	bar.add_theme_stylebox_override("fill", InkUiTheme.make_bar_fill(fill_col))
	box.add_child(bar)

	return {"box": box, "label": lbl, "bar": bar}


func _make_hud_btn() -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(78.0, 36.0)
	b.add_theme_font_size_override("font_size", 14)
	InkUiTheme.style_button(b, false, false)
	return b


func _build_progress_overlay() -> void:
	_progress_overlay = ColorRect.new()
	_progress_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_progress_overlay.color = Color(0.06, 0.08, 0.09, 0.72)
	_progress_overlay.visible = false
	_progress_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_progress_overlay)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_progress_overlay.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(560.0, 380.0)
	panel.add_theme_stylebox_override("panel", InkUiTheme.make_paper_panel(2, 4, 0.96))
	center.add_child(panel)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 12)
	panel.add_child(col)

	_progress_title = Label.new()
	_progress_title.add_theme_font_size_override("font_size", 24)
	_progress_title.add_theme_color_override("font_color", InkUiTheme.CRIMSON_SEAL)
	col.add_child(_progress_title)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(scroll)

	_progress_body = Label.new()
	_progress_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_progress_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_progress_body.add_theme_font_size_override("font_size", 15)
	_progress_body.add_theme_color_override("font_color", InkUiTheme.INK_DARK)
	scroll.add_child(_progress_body)

	_progress_close = Button.new()
	_progress_close.custom_minimum_size = Vector2(140.0, 40.0)
	_progress_close.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	InkUiTheme.style_button(_progress_close, true, false)
	_progress_close.pressed.connect(func() -> void: _progress_overlay.visible = false)
	col.add_child(_progress_close)


func _build_death_overlay() -> void:
	_death_overlay = ColorRect.new()
	_death_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_death_overlay.color = Color(0.06, 0.08, 0.09, 0.78)
	_death_overlay.visible = false
	_death_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_death_overlay)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_death_overlay.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(420.0, 220.0)
	panel.add_theme_stylebox_override("panel", InkUiTheme.make_paper_panel(2, 4, 0.96))
	center.add_child(panel)

	var col := VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 14)
	panel.add_child(col)

	_death_title = Label.new()
	_death_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_death_title.add_theme_font_size_override("font_size", 30)
	_death_title.add_theme_color_override("font_color", InkUiTheme.CRIMSON_SEAL)
	col.add_child(_death_title)

	_death_sub = Label.new()
	_death_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_death_sub.add_theme_font_size_override("font_size", 16)
	_death_sub.add_theme_color_override("font_color", InkUiTheme.INK_MUTED)
	col.add_child(_death_sub)

	var btn_row := HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	btn_row.add_theme_constant_override("separation", 12)
	col.add_child(btn_row)

	_btn_retry = Button.new()
	_btn_retry.custom_minimum_size = Vector2(150.0, 42.0)
	InkUiTheme.style_button(_btn_retry, true, false)
	_btn_retry.pressed.connect(func() -> void:
		hide_death_overlay()
		retry_requested.emit()
	)
	btn_row.add_child(_btn_retry)

	_btn_death_map = Button.new()
	_btn_death_map.custom_minimum_size = Vector2(150.0, 42.0)
	InkUiTheme.style_button(_btn_death_map, false, false)
	_btn_death_map.pressed.connect(func() -> void:
		hide_death_overlay()
		world_map_requested.emit()
	)
	btn_row.add_child(_btn_death_map)


func _build_victory_overlay() -> void:
	_victory_overlay = ColorRect.new()
	_victory_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_victory_overlay.color = Color(0.94, 0.91, 0.85, 0.96)
	_victory_overlay.visible = false
	_victory_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_victory_overlay)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_victory_overlay.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(620.0, 420.0)
	panel.add_theme_stylebox_override("panel", InkUiTheme.make_paper_panel(2, 4, 0.98))
	center.add_child(panel)

	var col := VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 16)
	panel.add_child(col)

	_victory_title = Label.new()
	_victory_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_victory_title.add_theme_font_size_override("font_size", 32)
	_victory_title.add_theme_color_override("font_color", InkUiTheme.CRIMSON_SEAL)
	col.add_child(_victory_title)

	_victory_body = Label.new()
	_victory_body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_victory_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_victory_body.add_theme_font_size_override("font_size", 17)
	_victory_body.add_theme_color_override("font_color", InkUiTheme.INK_DARK)
	col.add_child(_victory_body)

	_btn_victory_menu = Button.new()
	_btn_victory_menu.custom_minimum_size = Vector2(210.0, 44.0)
	_btn_victory_menu.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	InkUiTheme.style_button(_btn_victory_menu, true, false)
	_btn_victory_menu.pressed.connect(func() -> void:
		_victory_overlay.visible = false
		return_to_menu_requested.emit()
	)
	col.add_child(_btn_victory_menu)


func update_vitals(health: float, max_health: float, ink_energy: float, max_energy: float, stamina: float) -> void:
	if _health_bar != null:
		_health_bar.value = clampf((health / maxf(max_health, 1.0)) * 100.0, 0.0, 100.0)
	if _ink_bar != null:
		_ink_bar.value = clampf((ink_energy / maxf(max_energy, 1.0)) * 100.0, 0.0, 100.0)
	if _stamina_bar != null:
		_stamina_bar.value = clampf(stamina, 0.0, 100.0)


func update_shadow_state(mode: String) -> void:
	_shadow_mode = mode
	if _shadow_badge == null:
		return
	var is_ar: bool = InkUiTheme.is_arabic()
	match mode:
		"anchoring":
			_shadow_badge.text = "الظل: يثبّت الحبر" if is_ar else "Shadow: Anchoring Ink"
			_shadow_badge.add_theme_color_override("font_color", InkUiTheme.CRIMSON_SEAL)
		"attacking":
			_shadow_badge.text = "الظل: اندفاع" if is_ar else "Shadow: Lunging"
			_shadow_badge.add_theme_color_override("font_color", InkUiTheme.CRIMSON_SEAL)
		"suppressed":
			_shadow_badge.text = "الظل: مقيّد بالكسوف" if is_ar else "Shadow: Eclipse Suppressed"
			_shadow_badge.add_theme_color_override("font_color", InkUiTheme.INK_MUTED)
		"sacrificed":
			_shadow_badge.text = "الظل: الجسر الأخير" if is_ar else "Shadow: The Final Bridge"
			_shadow_badge.add_theme_color_override("font_color", InkUiTheme.INK_MUTED)
		_:
			_shadow_badge.text = "الظل: ملازم" if is_ar else "Shadow: Bound"
			_shadow_badge.add_theme_color_override("font_color", InkUiTheme.INK_DARK)


func show_construct_timer(kind: String, duration: float) -> void:
	_construct_total = maxf(duration, 0.1)
	_construct_left = _construct_total
	if _construct_box != null:
		_construct_box.visible = true
	if _construct_lbl != null:
		var is_ar: bool = InkUiTheme.is_arabic()
		if kind == "bridge":
			_construct_lbl.text = "جسر حبر نشط" if is_ar else "Active Ink Bridge"
		else:
			_construct_lbl.text = "حاجز حبر نشط" if is_ar else "Active Ink Barrier"
	if _construct_bar != null:
		_construct_bar.value = 100.0


func clear_construct_timer() -> void:
	_construct_left = 0.0
	if _construct_box != null:
		_construct_box.visible = false


func show_boss_bar(boss_name: String, max_hp: float) -> void:
	if _boss_box != null:
		_boss_box.visible = true
	if _boss_name_lbl != null:
		_boss_name_lbl.text = boss_name
	if _boss_phase_lbl != null:
		_boss_phase_lbl.text = "المرحلة ١" if InkUiTheme.is_arabic() else "Phase I"
	if _boss_bar != null:
		_boss_bar.max_value = maxf(max_hp, 1.0)
		_boss_bar.value = maxf(max_hp, 1.0)


func update_boss_bar(current_hp: float, max_hp: float, phase: int) -> void:
	if _boss_bar != null:
		_boss_bar.max_value = maxf(max_hp, 1.0)
		_boss_bar.value = clampf(current_hp, 0.0, maxf(max_hp, 1.0))
	if _boss_phase_lbl != null:
		if InkUiTheme.is_arabic():
			_boss_phase_lbl.text = "المرحلة ٢" if phase >= 2 else "المرحلة ١"
		else:
			_boss_phase_lbl.text = "Phase II" if phase >= 2 else "Phase I"


func hide_boss_bar() -> void:
	if _boss_box != null:
		_boss_box.visible = false


func show_realm_banner(title_text: String, subtitle_text: String, is_healed: bool) -> void:
	if _realm_banner == null:
		return
	var healed_suffix: String = ""
	if is_healed:
		healed_suffix = " · مُعافى" if InkUiTheme.is_arabic() else " · Healed"
	_realm_title_lbl.text = title_text + healed_suffix
	_realm_sub_lbl.text = subtitle_text
	_realm_banner.visible = true
	_realm_banner.modulate.a = 1.0
	_banner_timer = 3.6


func show_toast(text_msg: String, duration: float = 2.6) -> void:
	if _toast_box == null:
		return
	_toast_lbl.text = text_msg
	_toast_box.visible = true
	_toast_box.modulate.a = 1.0
	_toast_timer = maxf(duration, 1.0)


func show_death_overlay() -> void:
	if _death_overlay != null:
		_death_overlay.visible = true


func hide_death_overlay() -> void:
	if _death_overlay != null:
		_death_overlay.visible = false


func show_victory_screen() -> void:
	if _victory_overlay == null:
		return
	var is_ar: bool = InkUiTheme.is_arabic()
	_victory_title.text = "استقرّ الحبر — النهاية" if is_ar else "The Ink Settled — Victory"
	var credits: Array[String] = StoryDatabase.get_credits_lines("ar" if is_ar else "en")
	_victory_body.text = "\n".join(credits)
	_btn_victory_menu.text = "العودة للقائمة الرئيسية" if is_ar else "Return to Main Menu"
	_victory_overlay.visible = true
	InkUiTheme.apply_rtl_tree(_victory_overlay, is_ar)


func toggle_progress_overlay() -> void:
	if _progress_overlay == null:
		return
	_progress_overlay.visible = not _progress_overlay.visible
	if _progress_overlay.visible:
		_refresh_progress_text()


func refresh_localization() -> void:
	var is_ar: bool = InkUiTheme.is_arabic()
	_health_lbl.text = "العافية" if is_ar else "Health"
	_ink_lbl.text = "طاقة الحبر" if is_ar else "Ink Energy"
	_stamina_lbl.text = "التحمّل" if is_ar else "Stamina"
	_btn_pause.text = "إيقاف" if is_ar else "Pause"
	_btn_map.text = "العوالم" if is_ar else "Map"
	_btn_progress.text = "السجل" if is_ar else "Log"

	_death_title.text = "تبدّد الحبر..." if is_ar else "The Ink Faded..."
	_death_sub.text = "عد إلى آخر نقطة عبور وأعد الكرّة" if is_ar else "Return to the last ink lantern and try again."
	_btn_retry.text = "إعادة المحاولة" if is_ar else "Retry"
	_btn_death_map.text = "خريطة العوالم" if is_ar else "World Map"

	_progress_title.text = "القدرات والذكريات" if is_ar else "Abilities & Memories"
	_progress_close.text = "إغلاق" if is_ar else "Close"
	update_shadow_state(_shadow_mode)
	if _progress_overlay != null and _progress_overlay.visible:
		_refresh_progress_text()

	InkUiTheme.apply_rtl_tree(self, is_ar)


func _refresh_progress_text() -> void:
	var is_ar: bool = InkUiTheme.is_arabic()
	var sm: Node = get_node_or_null("/root/SaveManager")
	var healed: Array = []
	var abilities: Array = []
	var memories: Array = []
	var quests: Array = []
	if sm != null:
		var st: Variant = sm.get("state")
		if st is Dictionary:
			var sd: Dictionary = st
			healed = sd.get("healed_realms", []) as Array
			abilities = sd.get("unlocked_abilities", []) as Array
			memories = sd.get("unlocked_memories", []) as Array
			quests = sd.get("completed_side_quests", []) as Array

	var lines: Array[String] = []
	if is_ar:
		lines.append("العوالم المُعافاة: %d / 9" % healed.size())
		lines.append("المهام الجانبية المكتملة: %d / 9" % quests.size())
		lines.append("")
		lines.append("القدرات المفتوحة:")
		if abilities.is_empty():
			lines.append("— لم تُفتح قدرة بعد (اشفِ أرفان في تيراڤين)")
		else:
			for ab_v: Variant in abilities:
				lines.append("• %s" % _ability_name(String(ab_v), true))
		lines.append("")
		lines.append("الذكريات المستعادة:")
		if memories.is_empty():
			lines.append("— لا توجد ذكريات مسجّلة بعد")
		else:
			for mem_v: Variant in memories:
				var entry: Dictionary = StoryDatabase.get_memory_entry(String(mem_v), "ar")
				if not entry.is_empty():
					lines.append("• %s: %s" % [String(entry.get("title", "")), String(entry.get("text", ""))])
	else:
		lines.append("Healed Realms: %d / 9" % healed.size())
		lines.append("Completed Side Quests: %d / 9" % quests.size())
		lines.append("")
		lines.append("Unlocked Abilities:")
		if abilities.is_empty():
			lines.append("— None yet (Heal Arvan in Teravin)")
		else:
			for ab_v: Variant in abilities:
				lines.append("• %s" % _ability_name(String(ab_v), false))
		lines.append("")
		lines.append("Recovered Memories:")
		if memories.is_empty():
			lines.append("— No memories recovered yet")
		else:
			for mem_v: Variant in memories:
				var entry_en: Dictionary = StoryDatabase.get_memory_entry(String(mem_v), "en")
				if not entry_en.is_empty():
					lines.append("• %s: %s" % [String(entry_en.get("title", "")), String(entry_en.get("text", ""))])

	_progress_body.text = "\n".join(lines)


func _ability_name(ab_id: String, is_ar: bool) -> String:
	var table: Dictionary = {
		"barrier_parry": ["صدّ الحاجز", "Barrier Parry"],
		"extended_bridge": ["جسر الحبر الممتد", "Extended Ink Bridge"],
		"shadow_lunge": ["اندفاع الظل", "Shadow Lunge"],
		"shadow_step": ["خطوة الظل", "Shadow Step"],
		"heavy_cleave": ["شقّ الحبر الثقيل", "Heavy Cleave"],
		"frost_anchor": ["مرساة الصقيع", "Frost Anchor"],
		"blade_shadow_union": ["اتحاد النصل والظل", "Blade-Shadow Union"],
		"dual_construct": ["البناء الحبري المزدوج", "Dual Ink Construct"],
		"ink_mastery": ["إتقان الصفحة البيضاء", "White-Page Mastery"],
	}
	if table.has(ab_id):
		var pair: Array = table[ab_id]
		return String(pair[0] if is_ar else pair[1])
	return ab_id


func _on_construct_expired(_kind: String) -> void:
	clear_construct_timer()


func _on_boss_started(_boss_id: String, display_name_ar: String, max_hp: float) -> void:
	show_boss_bar(display_name_ar, max_hp)


func _on_boss_health_changed(_boss_id: String, current_hp: float, max_hp: float, phase: int) -> void:
	update_boss_bar(current_hp, max_hp, phase)


func _on_boss_healed(_boss_id: String, realm_id: String, unlocked_ability: String) -> void:
	hide_boss_bar()
	var is_ar: bool = InkUiTheme.is_arabic()
	var meta: Dictionary = RealmRegistry.get_realm_meta(realm_id)
	var rname: String = String(meta.get("name_ar" if is_ar else "name_en", realm_id))
	var ab_txt: String = _ability_name(unlocked_ability, is_ar)
	var msg: String = "شُفي حارس %s · فُتحت: %s" % [rname, ab_txt] if is_ar else "%s Guardian Healed · Unlocked: %s" % [rname, ab_txt]
	show_toast(msg, 3.6)


func _on_realm_loaded(realm_id: String, _display_name_ar: String, is_healed: bool) -> void:
	hide_boss_bar()
	var is_ar: bool = InkUiTheme.is_arabic()
	var meta: Dictionary = RealmRegistry.get_realm_meta(realm_id)
	var t: String = String(meta.get("name_ar" if is_ar else "name_en", realm_id))
	var sub: String = String(meta.get("subtitle_ar" if is_ar else "subtitle_en", ""))
	show_realm_banner(t, sub, is_healed)
	if _quest_lbl != null:
		_quest_lbl.visible = false


func _on_side_quest_updated(_quest_id: String, progress: int, target: int, completed: bool) -> void:
	if _quest_lbl == null:
		return
	var is_ar: bool = InkUiTheme.is_arabic()
	_quest_lbl.visible = true
	if completed:
		_quest_lbl.text = "اكتملت المهمة الجانبية (%d/%d)" % [progress, target] if is_ar else "Side Quest Complete (%d/%d)" % [progress, target]
	else:
		_quest_lbl.text = "مهمة جانبية: %d / %d" % [progress, target] if is_ar else "Side Quest: %d / %d" % [progress, target]
