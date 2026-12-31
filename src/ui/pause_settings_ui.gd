class_name PauseSettingsUi
extends Control

# SHADOW INK — REFORGED V2.0
# Minimal parchment Pause & Settings overlay with Low/Balanced/High quality,
# FPS cap (30/60), camera_shake toggle, haptics_enabled toggle, touch button_scale,
# hud_opacity, and diagnostic show_fps toggle (zero music slider!).

signal resume_requested
signal return_to_menu_requested
signal world_map_requested
signal closed

var _pause_panel: PanelContainer = null
var _settings_panel: PanelContainer = null

var _pause_title: Label = null
var _btn_resume: Button = null
var _btn_open_settings: Button = null
var _btn_world_map: Button = null
var _btn_save_now: Button = null
var _btn_return_menu: Button = null

var _settings_title: Label = null
var _lbl_quality: Label = null
var _opt_quality: OptionButton = null
var _lbl_fps: Label = null
var _opt_fps: OptionButton = null
var _lbl_lang: Label = null
var _opt_lang: OptionButton = null
var _chk_left_handed: CheckButton = null
var _lbl_btn_scale: Label = null
var _sld_btn_scale: HSlider = null
var _lbl_hud_opacity: Label = null
var _sld_hud_opacity: HSlider = null
var _lbl_cam_sens: Label = null
var _sld_cam_sens: HSlider = null
var _chk_camera_shake: CheckButton = null
var _chk_haptics: CheckButton = null
var _chk_show_fps: CheckButton = null
var _lbl_sfx_vol: Label = null
var _sld_sfx_vol: HSlider = null
var _btn_settings_back: Button = null

var _opened_from_menu: bool = false
var _syncing: bool = false


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_STOP
	theme = InkUiTheme.build_theme()
	visible = false

	_build_ui()
	_sync_from_save()
	refresh_localization()


func _build_ui() -> void:
	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.09, 0.11, 0.12, 0.66)
	add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	_pause_panel = PanelContainer.new()
	_pause_panel.custom_minimum_size = Vector2(390.0, 0.0)
	_pause_panel.add_theme_stylebox_override("panel", InkUiTheme.make_paper_panel(1, 8, 0.96))
	center.add_child(_pause_panel)

	var p_col := VBoxContainer.new()
	p_col.add_theme_constant_override("separation", 10)
	_pause_panel.add_child(p_col)

	_pause_title = Label.new()
	_pause_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_pause_title.add_theme_font_size_override("font_size", 27)
	_pause_title.add_theme_color_override("font_color", InkUiTheme.INK_DEEP)
	p_col.add_child(_pause_title)

	_btn_resume = _make_btn(true)
	_btn_resume.pressed.connect(func() -> void:
		_play_tap()
		close_all()
		resume_requested.emit()
	)
	p_col.add_child(_btn_resume)

	_btn_open_settings = _make_btn(false)
	_btn_open_settings.pressed.connect(func() -> void:
		_play_tap()
		_pause_panel.visible = false
		_settings_panel.visible = true
		_sync_from_save()
	)
	p_col.add_child(_btn_open_settings)

	_btn_world_map = _make_btn(false)
	_btn_world_map.pressed.connect(func() -> void:
		_play_tap()
		close_all()
		world_map_requested.emit()
	)
	p_col.add_child(_btn_world_map)

	_btn_save_now = _make_btn(false)
	_btn_save_now.pressed.connect(_on_save_now)
	p_col.add_child(_btn_save_now)

	_btn_return_menu = _make_btn(false)
	_btn_return_menu.pressed.connect(func() -> void:
		_play_tap()
		close_all()
		return_to_menu_requested.emit()
	)
	p_col.add_child(_btn_return_menu)

	_settings_panel = PanelContainer.new()
	_settings_panel.custom_minimum_size = Vector2(580.0, 0.0)
	_settings_panel.visible = false
	_settings_panel.add_theme_stylebox_override("panel", InkUiTheme.make_paper_panel(1, 8, 0.97))
	center.add_child(_settings_panel)

	var s_col := VBoxContainer.new()
	s_col.add_theme_constant_override("separation", 8)
	_settings_panel.add_child(s_col)

	_settings_title = Label.new()
	_settings_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_settings_title.add_theme_font_size_override("font_size", 24)
	_settings_title.add_theme_color_override("font_color", InkUiTheme.CRIMSON_SEAL)
	s_col.add_child(_settings_title)

	var q_row: Dictionary = _make_option_row(["Low", "Balanced", "High"])
	_lbl_quality = q_row["label"] as Label
	_opt_quality = q_row["option"] as OptionButton
	_opt_quality.item_selected.connect(_on_quality_selected)
	s_col.add_child(q_row["box"] as Control)

	var f_row: Dictionary = _make_option_row(["30 FPS", "60 FPS"])
	_lbl_fps = f_row["label"] as Label
	_opt_fps = f_row["option"] as OptionButton
	_opt_fps.item_selected.connect(_on_fps_selected)
	s_col.add_child(f_row["box"] as Control)

	var l_row: Dictionary = _make_option_row(["العربية", "English"])
	_lbl_lang = l_row["label"] as Label
	_opt_lang = l_row["option"] as OptionButton
	_opt_lang.item_selected.connect(_on_lang_selected)
	s_col.add_child(l_row["box"] as Control)

	_chk_left_handed = CheckButton.new()
	_chk_left_handed.toggled.connect(func(v: bool) -> void: _save_setting("left_handed", v))
	s_col.add_child(_chk_left_handed)

	var scale_row: Dictionary = _make_slider_row(0.8, 1.35, 0.05)
	_lbl_btn_scale = scale_row["label"] as Label
	_sld_btn_scale = scale_row["slider"] as HSlider
	_sld_btn_scale.value_changed.connect(func(v: float) -> void: _save_setting("button_scale", v))
	s_col.add_child(scale_row["box"] as Control)

	var op_row: Dictionary = _make_slider_row(0.35, 1.0, 0.05)
	_lbl_hud_opacity = op_row["label"] as Label
	_sld_hud_opacity = op_row["slider"] as HSlider
	_sld_hud_opacity.value_changed.connect(func(v: float) -> void: _save_setting("hud_opacity", v))
	s_col.add_child(op_row["box"] as Control)

	var cam_row: Dictionary = _make_slider_row(0.5, 2.0, 0.05)
	_lbl_cam_sens = cam_row["label"] as Label
	_sld_cam_sens = cam_row["slider"] as HSlider
	_sld_cam_sens.value_changed.connect(func(v: float) -> void: _save_setting("camera_sens", v))
	s_col.add_child(cam_row["box"] as Control)

	_chk_camera_shake = CheckButton.new()
	_chk_camera_shake.toggled.connect(func(v: bool) -> void:
		_save_setting("camera_shake", v)
		_save_setting("reduce_shake", not v)
	)
	s_col.add_child(_chk_camera_shake)

	_chk_haptics = CheckButton.new()
	_chk_haptics.toggled.connect(func(v: bool) -> void:
		_save_setting("haptics_enabled", v)
		_save_setting("haptics", v)
	)
	s_col.add_child(_chk_haptics)

	_chk_show_fps = CheckButton.new()
	_chk_show_fps.toggled.connect(func(v: bool) -> void: _save_setting("show_fps", v))
	s_col.add_child(_chk_show_fps)

	var vol_row: Dictionary = _make_slider_row(0.0, 1.0, 0.05)
	_lbl_sfx_vol = vol_row["label"] as Label
	_sld_sfx_vol = vol_row["slider"] as HSlider
	_sld_sfx_vol.value_changed.connect(func(v: float) -> void: _save_setting("sfx_volume", v))
	s_col.add_child(vol_row["box"] as Control)

	_btn_settings_back = _make_btn(true)
	_btn_settings_back.pressed.connect(func() -> void:
		_play_tap()
		if _opened_from_menu:
			close_all()
		else:
			_settings_panel.visible = false
			_pause_panel.visible = true
	)
	s_col.add_child(_btn_settings_back)


func _make_btn(is_primary: bool) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(0.0, 40.0)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.add_theme_font_size_override("font_size", 17)
	InkUiTheme.style_button(b, is_primary, false)
	return b


func _make_option_row(items: Array[String]) -> Dictionary:
	var box := HBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	var opt := OptionButton.new()
	opt.custom_minimum_size = Vector2(180.0, 34.0)
	for item_str: String in items:
		opt.add_item(item_str)
	box.add_child(opt)
	var lbl := Label.new()
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	lbl.add_theme_font_size_override("font_size", 15)
	box.add_child(lbl)
	return {"box": box, "label": lbl, "option": opt}


func _make_slider_row(min_v: float, max_v: float, step_v: float) -> Dictionary:
	var box := HBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	var sld := HSlider.new()
	sld.custom_minimum_size = Vector2(180.0, 24.0)
	sld.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	sld.min_value = min_v
	sld.max_value = max_v
	sld.step = step_v
	box.add_child(sld)
	var lbl := Label.new()
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	lbl.add_theme_font_size_override("font_size", 15)
	box.add_child(lbl)
	return {"box": box, "label": lbl, "slider": sld}


func open_pause() -> void:
	_opened_from_menu = false
	visible = true
	_pause_panel.visible = true
	_settings_panel.visible = false
	_sync_from_save()
	refresh_localization()


func open_settings(from_main_menu: bool = false) -> void:
	_opened_from_menu = from_main_menu
	visible = true
	_pause_panel.visible = false
	_settings_panel.visible = true
	_sync_from_save()
	refresh_localization()


func close_all() -> void:
	visible = false
	_pause_panel.visible = false
	_settings_panel.visible = false
	closed.emit()


func _sync_from_save() -> void:
	_syncing = true
	var sm: Node = get_node_or_null("/root/SaveManager")
	var quality: String = "Balanced"
	var fps_cap: int = 30
	var lang: String = "ar"
	var left_handed: bool = false
	var btn_scale: float = 1.0
	var hud_opacity: float = 0.85
	var cam_sens: float = 1.0
	var camera_shake: bool = true
	var haptics: bool = true
	var show_fps: bool = false
	var sfx_vol: float = 0.85

	if sm != null and sm.has_method("get_setting"):
		quality = String(sm.call("get_setting", "quality", "Balanced"))
		fps_cap = int(sm.call("get_setting", "fps_cap", 30))
		lang = String(sm.call("get_setting", "lang", "ar"))
		left_handed = bool(sm.call("get_setting", "left_handed", false))
		btn_scale = float(sm.call("get_setting", "button_scale", 1.0))
		hud_opacity = float(sm.call("get_setting", "hud_opacity", 0.85))
		cam_sens = float(sm.call("get_setting", "camera_sens", 1.0))
		var legacy_reduce: bool = bool(sm.call("get_setting", "reduce_shake", false))
		camera_shake = bool(sm.call("get_setting", "camera_shake", not legacy_reduce))
		var legacy_hap: bool = bool(sm.call("get_setting", "haptics", true))
		haptics = bool(sm.call("get_setting", "haptics_enabled", legacy_hap))
		show_fps = bool(sm.call("get_setting", "show_fps", false))
		sfx_vol = float(sm.call("get_setting", "sfx_volume", 0.85))

	var q_low: String = quality.strip_edges().to_lower()
	_opt_quality.selected = 0 if q_low == "low" else (2 if q_low == "high" else 1)
	_opt_fps.selected = 1 if fps_cap >= 60 else 0
	_opt_lang.selected = 1 if lang == "en" else 0
	_chk_left_handed.button_pressed = left_handed
	_sld_btn_scale.value = btn_scale
	_sld_hud_opacity.value = hud_opacity
	_sld_cam_sens.value = cam_sens
	_chk_camera_shake.button_pressed = camera_shake
	_chk_haptics.button_pressed = haptics
	_chk_show_fps.button_pressed = show_fps
	_sld_sfx_vol.value = sfx_vol
	_syncing = false


func _on_quality_selected(idx: int) -> void:
	if _syncing:
		return
	var preset: String = "Low" if idx == 0 else ("High" if idx == 2 else "Balanced")
	var qm: Node = get_node_or_null("/root/QualityManager")
	if qm != null and qm.has_method("apply_preset"):
		qm.call("apply_preset", preset)
	_save_setting("quality", preset)


func _on_fps_selected(idx: int) -> void:
	if _syncing:
		return
	var cap: int = 60 if idx == 1 else 30
	var qm: Node = get_node_or_null("/root/QualityManager")
	if qm != null and qm.has_method("set_fps_cap"):
		qm.call("set_fps_cap", cap)
	_save_setting("fps_cap", cap)


func _on_lang_selected(idx: int) -> void:
	if _syncing:
		return
	var code: String = "en" if idx == 1 else "ar"
	var lm: Node = get_node_or_null("/root/LocalizationManager")
	if lm != null and lm.has_method("set_lang"):
		lm.call("set_lang", code)
	_save_setting("lang", code)
	refresh_localization()


func _save_setting(key: String, value: Variant) -> void:
	if _syncing:
		return
	var sm: Node = get_node_or_null("/root/SaveManager")
	if sm != null:
		if sm.has_method("set_setting"):
			sm.call("set_setting", key, value)
		if sm.has_method("save_game"):
			sm.call("save_game")
	var eb: Node = get_node_or_null("/root/EventBus")
	if eb != null and eb.has_signal("settings_changed"):
		eb.emit_signal("settings_changed")


func _on_save_now() -> void:
	_play_tap()
	var sm: Node = get_node_or_null("/root/SaveManager")
	if sm != null and sm.has_method("save_game"):
		sm.call("save_game")
	var eb: Node = get_node_or_null("/root/EventBus")
	if eb != null and eb.has_signal("status_toast"):
		var msg: String = "تم حفظ التقدم" if InkUiTheme.is_arabic() else "Progress Saved"
		eb.emit_signal("status_toast", msg, 2.2)


func refresh_localization() -> void:
	var is_ar: bool = InkUiTheme.is_arabic()
	var align_dir: HorizontalAlignment = HORIZONTAL_ALIGNMENT_RIGHT if is_ar else HORIZONTAL_ALIGNMENT_LEFT

	_pause_title.text = "إيقاف مؤقت" if is_ar else "Paused"
	_btn_resume.text = "استئناف اللعب" if is_ar else "Resume"
	_btn_open_settings.text = "الإعدادات" if is_ar else "Settings"
	_btn_world_map.text = "خريطة العوالم" if is_ar else "World Map"
	_btn_save_now.text = "حفظ الآن" if is_ar else "Save Now"
	_btn_return_menu.text = "العودة للقائمة الرئيسية" if is_ar else "Return to Main Menu"

	_settings_title.text = "الإعدادات" if is_ar else "Settings"
	_lbl_quality.text = "جودة الرسوميات" if is_ar else "Graphics Quality"
	_lbl_fps.text = "حد الإطارات" if is_ar else "FPS Cap"
	_lbl_lang.text = "اللغة" if is_ar else "Language"
	_chk_left_handed.text = "تخطيط اليد اليسرى للمس" if is_ar else "Left-Handed Touch Layout"
	_lbl_btn_scale.text = "حجم أزرار اللمس" if is_ar else "Touch Button Scale"
	_lbl_hud_opacity.text = "شفافية أزرار اللمس" if is_ar else "Touch HUD Opacity"
	_lbl_cam_sens.text = "حساسية الكاميرا" if is_ar else "Camera Sensitivity"
	_chk_camera_shake.text = "اهتزاز الكاميرا" if is_ar else "Camera Shake"
	_chk_haptics.text = "الاهتزاز اللمسي" if is_ar else "Haptics Feedback"
	_chk_show_fps.text = "إظهار مؤشر FPS التشخيصي" if is_ar else "Show Diagnostic FPS"
	_lbl_sfx_vol.text = "مستوى أصوات الطبيعة والقتال" if is_ar else "Nature & Combat SFX Volume"
	_btn_settings_back.text = "عودة" if is_ar else "Back"

	for lbl: Label in [_lbl_quality, _lbl_fps, _lbl_lang, _lbl_btn_scale, _lbl_hud_opacity, _lbl_cam_sens, _lbl_sfx_vol]:
		lbl.horizontal_alignment = align_dir

	_opt_quality.set_item_text(0, "منخفض" if is_ar else "Low")
	_opt_quality.set_item_text(1, "متوازن" if is_ar else "Balanced")
	_opt_quality.set_item_text(2, "مرتفع" if is_ar else "High")

	InkUiTheme.apply_rtl_tree(self, is_ar)


func _play_tap() -> void:
	var eb: Node = get_node_or_null("/root/EventBus")
	if eb != null and eb.has_signal("sfx_requested"):
		eb.emit_signal("sfx_requested", "ui_tap", Vector3.ZERO)
