class_name MainMenuUi
extends Control

signal start_new_game
signal continue_game
signal open_settings
signal open_world_select
signal quit_requested


class SumiBackdrop extends Control:
	func _draw() -> void:
		var s: Vector2 = size
		if s.x <= 1.0 or s.y <= 1.0:
			return

		draw_rect(Rect2(Vector2.ZERO, s), InkUiTheme.PAPER_WARM, true)

		var far_pts := PackedVector2Array([
			Vector2(0.0, s.y),
			Vector2(0.0, s.y * 0.62),
			Vector2(s.x * 0.14, s.y * 0.44),
			Vector2(s.x * 0.28, s.y * 0.56),
			Vector2(s.x * 0.44, s.y * 0.36),
			Vector2(s.x * 0.60, s.y * 0.52),
			Vector2(s.x * 0.78, s.y * 0.42),
			Vector2(s.x, s.y * 0.58),
			Vector2(s.x, s.y),
		])
		draw_colored_polygon(far_pts, Color(0.28, 0.34, 0.36, 0.16))

		var mid_pts := PackedVector2Array([
			Vector2(0.0, s.y),
			Vector2(0.0, s.y * 0.74),
			Vector2(s.x * 0.18, s.y * 0.54),
			Vector2(s.x * 0.34, s.y * 0.66),
			Vector2(s.x * 0.52, s.y * 0.60),
			Vector2(s.x * 0.70, s.y * 0.76),
			Vector2(s.x, s.y * 0.70),
			Vector2(s.x, s.y),
		])
		draw_colored_polygon(mid_pts, Color(0.14, 0.19, 0.21, 0.22))

		var stroke_pts := PackedVector2Array([
			Vector2(s.x * 0.08, s.y * 0.86),
			Vector2(s.x * 0.26, s.y * 0.80),
			Vector2(s.x * 0.45, s.y * 0.84),
			Vector2(s.x * 0.62, s.y * 0.89),
		])
		draw_polyline(stroke_pts, Color(0.09, 0.12, 0.14, 0.35), 4.0, true)

		draw_circle(Vector2(s.x * 0.26, s.y * 0.26), minf(s.x, s.y) * 0.11, Color(0.718, 0.243, 0.161, 0.14))

		var frame_pad: float = 22.0
		draw_rect(
			Rect2(Vector2(frame_pad, frame_pad), s - Vector2(frame_pad * 2.0, frame_pad * 2.0)),
			Color(0.18, 0.23, 0.25, 0.22),
			false,
			1.5
		)


var _backdrop: SumiBackdrop = null
var _title_ar: Label = null
var _title_en: Label = null
var _tagline: Label = null
var _seal_label: Label = null
var _btn_continue: Button = null
var _btn_new_game: Button = null
var _btn_world_select: Button = null
var _btn_settings: Button = null
var _btn_credits: Button = null
var _btn_quit: Button = null
var _credits_overlay: ColorRect = null
var _credits_title: Label = null
var _credits_body: Label = null
var _credits_close: Button = null
var _footer_label: Label = null


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	theme = InkUiTheme.build_theme()

	_build_ui()
	refresh_menu()

	var eb: Node = get_node_or_null("/root/EventBus")
	if eb != null and eb.has_signal("settings_changed"):
		if not eb.is_connected("settings_changed", Callable(self, "refresh_menu")):
			eb.connect("settings_changed", Callable(self, "refresh_menu"))


func _build_ui() -> void:
	_backdrop = SumiBackdrop.new()
	_backdrop.name = "SumiBackdrop"
	_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	_backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_backdrop)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 64)
	margin.add_theme_constant_override("margin_right", 64)
	margin.add_theme_constant_override("margin_top", 48)
	margin.add_theme_constant_override("margin_bottom", 42)
	add_child(margin)

	var root_vbox := VBoxContainer.new()
	root_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_vbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	margin.add_child(root_vbox)

	var content_row := HBoxContainer.new()
	content_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content_row.add_theme_constant_override("separation", 36)
	root_vbox.add_child(content_row)

	var menu_column := VBoxContainer.new()
	menu_column.custom_minimum_size = Vector2(390.0, 0.0)
	menu_column.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	menu_column.add_theme_constant_override("separation", 14)
	content_row.add_child(menu_column)

	var header_row := HBoxContainer.new()
	header_row.add_theme_constant_override("separation", 14)
	menu_column.add_child(header_row)

	var seal_panel := PanelContainer.new()
	seal_panel.custom_minimum_size = Vector2(46.0, 46.0)
	seal_panel.add_theme_stylebox_override("panel", InkUiTheme.make_seal_accent_box(InkUiTheme.CRIMSON_SEAL))
	header_row.add_child(seal_panel)

	_seal_label = Label.new()
	_seal_label.text = "حبر"
	_seal_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_seal_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_seal_label.add_theme_font_size_override("font_size", 18)
	_seal_label.add_theme_color_override("font_color", InkUiTheme.PAPER_TEXT)
	seal_panel.add_child(_seal_label)

	var title_box := VBoxContainer.new()
	title_box.add_theme_constant_override("separation", 2)
	header_row.add_child(title_box)

	_title_ar = Label.new()
	_title_ar.text = "ظلّ الحبر"
	_title_ar.add_theme_font_size_override("font_size", 46)
	_title_ar.add_theme_color_override("font_color", InkUiTheme.INK_DEEP)
	title_box.add_child(_title_ar)

	_title_en = Label.new()
	_title_en.text = "SHADOW INK"
	_title_en.set_meta("force_ltr", true)
	_title_en.add_theme_font_size_override("font_size", 15)
	_title_en.add_theme_color_override("font_color", InkUiTheme.CRIMSON_SEAL)
	title_box.add_child(_title_en)

	_tagline = Label.new()
	_tagline.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tagline.add_theme_font_size_override("font_size", 17)
	_tagline.add_theme_color_override("font_color", InkUiTheme.INK_MUTED)
	menu_column.add_child(_tagline)

	var divider := ColorRect.new()
	divider.custom_minimum_size = Vector2(0.0, 2.0)
	divider.color = Color(0.14, 0.19, 0.21, 0.25)
	menu_column.add_child(divider)

	var btn_panel := PanelContainer.new()
	btn_panel.add_theme_stylebox_override("panel", InkUiTheme.make_paper_panel(1, 4, 0.88))
	menu_column.add_child(btn_panel)

	var btn_list := VBoxContainer.new()
	btn_list.add_theme_constant_override("separation", 10)
	btn_panel.add_child(btn_list)

	_btn_continue = _make_menu_button(true)
	_btn_continue.pressed.connect(func() -> void:
		_play_tap()
		continue_game.emit()
	)
	btn_list.add_child(_btn_continue)

	_btn_new_game = _make_menu_button(false)
	_btn_new_game.pressed.connect(func() -> void:
		_play_tap()
		start_new_game.emit()
	)
	btn_list.add_child(_btn_new_game)

	_btn_world_select = _make_menu_button(false)
	_btn_world_select.pressed.connect(func() -> void:
		_play_tap()
		open_world_select.emit()
	)
	btn_list.add_child(_btn_world_select)

	_btn_settings = _make_menu_button(false)
	_btn_settings.pressed.connect(func() -> void:
		_play_tap()
		open_settings.emit()
	)
	btn_list.add_child(_btn_settings)

	_btn_credits = _make_menu_button(false)
	_btn_credits.pressed.connect(func() -> void:
		_play_tap()
		show_credits(true)
	)
	btn_list.add_child(_btn_credits)

	_btn_quit = _make_menu_button(false)
	_btn_quit.pressed.connect(func() -> void:
		_play_tap()
		quit_requested.emit()
	)
	btn_list.add_child(_btn_quit)

	var negative_space := Control.new()
	negative_space.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	negative_space.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content_row.add_child(negative_space)

	_footer_label = Label.new()
	_footer_label.add_theme_font_size_override("font_size", 13)
	_footer_label.add_theme_color_override("font_color", InkUiTheme.INK_MUTED)
	root_vbox.add_child(_footer_label)

	_build_credits_modal()


func _make_menu_button(is_primary: bool) -> Button:
	var btn := Button.new()
	btn.custom_minimum_size = Vector2(0.0, 44.0)
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn.add_theme_font_size_override("font_size", 19)
	InkUiTheme.style_button(btn, is_primary, false)
	return btn


func _build_credits_modal() -> void:
	_credits_overlay = ColorRect.new()
	_credits_overlay.name = "CreditsOverlay"
	_credits_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_credits_overlay.color = Color(0.06, 0.08, 0.09, 0.72)
	_credits_overlay.visible = false
	add_child(_credits_overlay)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_credits_overlay.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(580.0, 380.0)
	panel.add_theme_stylebox_override("panel", InkUiTheme.make_paper_panel(2, 4, 0.97))
	center.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 14)
	panel.add_child(vbox)

	_credits_title = Label.new()
	_credits_title.add_theme_font_size_override("font_size", 26)
	_credits_title.add_theme_color_override("font_color", InkUiTheme.CRIMSON_SEAL)
	vbox.add_child(_credits_title)

	_credits_body = Label.new()
	_credits_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_credits_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_credits_body.add_theme_font_size_override("font_size", 16)
	_credits_body.add_theme_color_override("font_color", InkUiTheme.INK_DARK)
	vbox.add_child(_credits_body)

	_credits_close = Button.new()
	_credits_close.custom_minimum_size = Vector2(160.0, 40.0)
	_credits_close.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	InkUiTheme.style_button(_credits_close, true, false)
	_credits_close.pressed.connect(func() -> void:
		_play_tap()
		show_credits(false)
	)
	vbox.add_child(_credits_close)


func refresh_menu() -> void:
	var is_ar: bool = InkUiTheme.is_arabic()
	var has_save: bool = false
	var sm: Node = get_node_or_null("/root/SaveManager")
	if sm != null and sm.has_method("has_save"):
		has_save = bool(sm.call("has_save"))

	_btn_continue.visible = has_save
	_btn_continue.disabled = not has_save
	InkUiTheme.style_button(_btn_continue, has_save, false)
	InkUiTheme.style_button(_btn_new_game, not has_save, false)

	_title_ar.text = "ظلّ الحبر" if is_ar else "SHADOW INK"
	_title_en.text = "SHADOW INK" if is_ar else "ظلّ الحبر"
	_tagline.text = "تسعة عوالم مجروحة... وظلٌّ واحد يخطّ الطريق." if is_ar else "Nine wounded realms. One living shadow."
	_btn_continue.text = InkUiTheme.tr_text("menu_continue", "متابعة الرحلة", "Continue Journey")
	_btn_new_game.text = InkUiTheme.tr_text("menu_new_game", "رحلة جديدة", "New Game")
	_btn_world_select.text = InkUiTheme.tr_text("menu_world_map", "خريطة العوالم", "World Select")
	_btn_settings.text = InkUiTheme.tr_text("menu_settings", "الإعدادات", "Settings")
	_btn_credits.text = InkUiTheme.tr_text("menu_credits", "طاقم العمل", "Credits")
	_btn_quit.text = InkUiTheme.tr_text("menu_quit", "خروج", "Quit")
	_footer_label.text = "بدون اتصال · بلا موسيقى · أصوات الطبيعة وحدها" if is_ar else "100% Offline · Zero Music · Pure Nature Audio"

	_credits_title.text = "طاقم العمل والمصادر" if is_ar else "Credits & Provenance"
	var lines: Array[String] = StoryDatabase.get_credits_lines("ar" if is_ar else "en")
	_credits_body.text = "\n".join(lines)
	_credits_close.text = "إغلاق" if is_ar else "Close"

	InkUiTheme.apply_rtl_tree(self, is_ar)


func show_menu() -> void:
	visible = true
	show_credits(false)
	refresh_menu()


func hide_menu() -> void:
	visible = false
	show_credits(false)


func show_credits(visible_flag: bool) -> void:
	if _credits_overlay != null:
		_credits_overlay.visible = visible_flag


func _play_tap() -> void:
	var eb: Node = get_node_or_null("/root/EventBus")
	if eb != null and eb.has_signal("sfx_requested"):
		eb.emit_signal("sfx_requested", "ui_tap", Vector3.ZERO)
