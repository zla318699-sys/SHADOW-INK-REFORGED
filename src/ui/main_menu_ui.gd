class_name MainMenuUi
extends Control

# SHADOW INK — REFORGED V2.0
# Cinematic minimalist Arabic RTL main menu:
# Left ~62% stays fully transparent over the live 3D Teravin diorama (Hero + Shadow + Dragon).
# Right ~38% carries a soft parchment wash veil, carved Q3 vermilion seal, title, and spaced links.

signal start_new_game
signal continue_game
signal open_settings
signal open_world_select
signal quit_requested

var _title_ar: Label = null
var _title_en: Label = null
var _tagline: Label = null
var _seal_tex_rect: TextureRect = null
var _seal_fallback: PanelContainer = null
var _btn_continue: Button = null
var _btn_new_game: Button = null
var _btn_world_select: Button = null
var _btn_journal: Button = null
var _btn_settings: Button = null
var _btn_credits: Button = null
var _btn_quit: Button = null

var _credits_overlay: ColorRect = null
var _credits_title: Label = null
var _credits_body: Label = null
var _credits_close: Button = null

var _journal_overlay: ColorRect = null
var _journal_title: Label = null
var _journal_body: Label = null
var _journal_close: Button = null

var _footer_label: Label = null


class ParchmentRightVeil extends Control:
	func _draw() -> void:
		var s: Vector2 = size
		if s.x <= 2.0 or s.y <= 2.0:
			return
		# Soft translucent parchment fade only across the right ~42% so left 62% stays pure live 3D.
		var start_x: float = s.x * 0.56
		var steps: int = 18
		for i: int in range(steps):
			var t0: float = float(i) / float(steps)
			var t1: float = float(i + 1) / float(steps)
			var x0: float = lerpf(start_x, s.x, t0)
			var w: float = lerpf(start_x, s.x, t1) - x0 + 1.0
			var alpha: float = smoothstep(0.0, 1.0, t0) * 0.84
			draw_rect(Rect2(x0, 0.0, w, s.y), Color(0.937, 0.902, 0.835, alpha), true)
		# Delicate vertical brush divider line near the menu column edge.
		draw_line(
			Vector2(s.x * 0.65, s.y * 0.12),
			Vector2(s.x * 0.65, s.y * 0.88),
			Color(0.290, 0.306, 0.322, 0.18),
			1.5,
			true
		)


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	theme = InkUiTheme.build_theme()

	_build_ui()
	refresh_menu()

	var eb: Node = get_node_or_null("/root/EventBus")
	if eb != null and eb.has_signal("settings_changed"):
		if not eb.is_connected("settings_changed", Callable(self, "refresh_menu")):
			eb.connect("settings_changed", Callable(self, "refresh_menu"))


func _build_ui() -> void:
	var veil := ParchmentRightVeil.new()
	veil.name = "ParchmentRightVeil"
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(veil)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_theme_constant_override("margin_left", 44)
	margin.add_theme_constant_override("margin_right", 52)
	margin.add_theme_constant_override("margin_top", 40)
	margin.add_theme_constant_override("margin_bottom", 30)
	add_child(margin)

	var root_vbox := VBoxContainer.new()
	root_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_vbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(root_vbox)

	var content_row := HBoxContainer.new()
	content_row.layout_direction = Control.LAYOUT_DIRECTION_LTR
	content_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content_row.add_theme_constant_override("separation", 24)
	root_vbox.add_child(content_row)

	# Left ~62% stays strictly empty and mouse-transparent over the live 3D diorama.
	var live_3d_window := Control.new()
	live_3d_window.name = "Live3DDioramaWindow"
	live_3d_window.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	live_3d_window.size_flags_stretch_ratio = 1.68
	live_3d_window.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content_row.add_child(live_3d_window)

	# Right ~38% minimalist RTL menu column (no heavy boxy gray card).
	var menu_column := VBoxContainer.new()
	menu_column.name = "MenuColumnRight"
	menu_column.custom_minimum_size = Vector2(360.0, 0.0)
	menu_column.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	menu_column.mouse_filter = Control.MOUSE_FILTER_STOP
	menu_column.add_theme_constant_override("separation", 10)
	content_row.add_child(menu_column)

	var header_row := HBoxContainer.new()
	header_row.alignment = BoxContainer.ALIGNMENT_END
	header_row.add_theme_constant_override("separation", 14)
	menu_column.add_child(header_row)

	var title_box := VBoxContainer.new()
	title_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_box.add_theme_constant_override("separation", 2)
	header_row.add_child(title_box)

	_title_ar = Label.new()
	_title_ar.text = "ظلّ الحبر"
	_title_ar.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_title_ar.add_theme_font_size_override("font_size", 50)
	_title_ar.add_theme_color_override("font_color", InkUiTheme.INK_DEEP)
	title_box.add_child(_title_ar)

	_title_en = Label.new()
	_title_en.text = "SHADOW INK"
	_title_en.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_title_en.set_meta("force_ltr", true)
	_title_en.add_theme_font_size_override("font_size", 14)
	_title_en.add_theme_color_override("font_color", InkUiTheme.CRIMSON_SEAL)
	title_box.add_child(_title_en)

	var seal_tex: Texture2D = InkUiTheme.get_vermilion_seal_texture()
	if seal_tex != null:
		_seal_tex_rect = TextureRect.new()
		_seal_tex_rect.texture = seal_tex
		_seal_tex_rect.custom_minimum_size = Vector2(54.0, 54.0)
		_seal_tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_seal_tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		_seal_tex_rect.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		header_row.add_child(_seal_tex_rect)
	else:
		_seal_fallback = PanelContainer.new()
		_seal_fallback.custom_minimum_size = Vector2(46.0, 46.0)
		_seal_fallback.add_theme_stylebox_override("panel", InkUiTheme.make_seal_accent_box(InkUiTheme.CRIMSON_SEAL))
		var sl := Label.new()
		sl.text = "حبر"
		sl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		sl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		sl.add_theme_color_override("font_color", InkUiTheme.PAPER_TEXT)
		_seal_fallback.add_child(sl)
		header_row.add_child(_seal_fallback)

	_tagline = Label.new()
	_tagline.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_tagline.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tagline.add_theme_font_size_override("font_size", 16)
	_tagline.add_theme_color_override("font_color", InkUiTheme.INK_MUTED)
	menu_column.add_child(_tagline)

	var divider := ColorRect.new()
	divider.custom_minimum_size = Vector2(0.0, 2.0)
	divider.color = Color(InkUiTheme.CRIMSON_SEAL.r, InkUiTheme.CRIMSON_SEAL.g, InkUiTheme.CRIMSON_SEAL.b, 0.36)
	menu_column.add_child(divider)

	var spacer_top := Control.new()
	spacer_top.custom_minimum_size = Vector2(0.0, 6.0)
	menu_column.add_child(spacer_top)

	_btn_continue = _make_menu_button(false)
	_btn_continue.pressed.connect(func() -> void:
		_play_tap()
		continue_game.emit()
	)
	menu_column.add_child(_btn_continue)

	_btn_new_game = _make_menu_button(true)
	_btn_new_game.pressed.connect(func() -> void:
		_play_tap()
		start_new_game.emit()
	)
	menu_column.add_child(_btn_new_game)

	_btn_world_select = _make_menu_button(false)
	_btn_world_select.pressed.connect(func() -> void:
		_play_tap()
		open_world_select.emit()
	)
	menu_column.add_child(_btn_world_select)

	_btn_journal = _make_menu_button(false)
	_btn_journal.pressed.connect(func() -> void:
		_play_tap()
		_refresh_journal_text()
		show_journal(true)
	)
	menu_column.add_child(_btn_journal)

	_btn_settings = _make_menu_button(false)
	_btn_settings.pressed.connect(func() -> void:
		_play_tap()
		open_settings.emit()
	)
	menu_column.add_child(_btn_settings)

	_btn_credits = _make_menu_button(false)
	_btn_credits.pressed.connect(func() -> void:
		_play_tap()
		show_credits(true)
	)
	menu_column.add_child(_btn_credits)

	_btn_quit = _make_menu_button(false)
	_btn_quit.visible = not OS.has_feature("mobile")
	_btn_quit.pressed.connect(func() -> void:
		_play_tap()
		quit_requested.emit()
	)
	menu_column.add_child(_btn_quit)

	_footer_label = Label.new()
	_footer_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_footer_label.add_theme_font_size_override("font_size", 12)
	_footer_label.add_theme_color_override("font_color", Color(InkUiTheme.INK_MUTED.r, InkUiTheme.INK_MUTED.g, InkUiTheme.INK_MUTED.b, 0.85))
	root_vbox.add_child(_footer_label)

	_build_credits_modal()
	_build_journal_modal()


func _make_menu_button(is_primary: bool) -> Button:
	var btn := Button.new()
	btn.custom_minimum_size = Vector2(0.0, 42.0)
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn.alignment = HORIZONTAL_ALIGNMENT_RIGHT
	btn.add_theme_font_size_override("font_size", 19)
	InkUiTheme.style_menu_link(btn, is_primary)
	return btn


func _build_credits_modal() -> void:
	_credits_overlay = ColorRect.new()
	_credits_overlay.name = "CreditsOverlay"
	_credits_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_credits_overlay.color = Color(0.09, 0.11, 0.12, 0.68)
	_credits_overlay.visible = false
	_credits_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_credits_overlay)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_credits_overlay.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(580.0, 380.0)
	panel.add_theme_stylebox_override("panel", InkUiTheme.make_paper_panel(1, 8, 0.96))
	center.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	panel.add_child(vbox)

	_credits_title = Label.new()
	_credits_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_credits_title.add_theme_font_size_override("font_size", 25)
	_credits_title.add_theme_color_override("font_color", InkUiTheme.CRIMSON_SEAL)
	vbox.add_child(_credits_title)

	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(sc)

	_credits_body = Label.new()
	_credits_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_credits_body.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_credits_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_credits_body.add_theme_font_size_override("font_size", 15)
	_credits_body.add_theme_color_override("font_color", InkUiTheme.INK_DEEP)
	sc.add_child(_credits_body)

	_credits_close = Button.new()
	_credits_close.custom_minimum_size = Vector2(160.0, 38.0)
	_credits_close.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	InkUiTheme.style_button(_credits_close, true, false)
	_credits_close.pressed.connect(func() -> void:
		_play_tap()
		show_credits(false)
	)
	vbox.add_child(_credits_close)


func _build_journal_modal() -> void:
	_journal_overlay = ColorRect.new()
	_journal_overlay.name = "StoryJournalOverlay"
	_journal_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_journal_overlay.color = Color(0.09, 0.11, 0.12, 0.68)
	_journal_overlay.visible = false
	_journal_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_journal_overlay)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_journal_overlay.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(600.0, 400.0)
	panel.add_theme_stylebox_override("panel", InkUiTheme.make_paper_panel(1, 8, 0.96))
	center.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	panel.add_child(vbox)

	_journal_title = Label.new()
	_journal_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_journal_title.add_theme_font_size_override("font_size", 25)
	_journal_title.add_theme_color_override("font_color", InkUiTheme.CRIMSON_SEAL)
	vbox.add_child(_journal_title)

	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(sc)

	_journal_body = Label.new()
	_journal_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_journal_body.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_journal_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_journal_body.add_theme_font_size_override("font_size", 15)
	_journal_body.add_theme_color_override("font_color", InkUiTheme.INK_DEEP)
	sc.add_child(_journal_body)

	_journal_close = Button.new()
	_journal_close.custom_minimum_size = Vector2(160.0, 38.0)
	_journal_close.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	InkUiTheme.style_button(_journal_close, true, false)
	_journal_close.pressed.connect(func() -> void:
		_play_tap()
		show_journal(false)
	)
	vbox.add_child(_journal_close)


func _refresh_journal_text() -> void:
	var is_ar: bool = InkUiTheme.is_arabic()
	var sm: Node = get_node_or_null("/root/SaveManager")
	var healed: Array = []
	var memories: Array = []
	if sm != null:
		var st: Variant = sm.get("state")
		if st is Dictionary:
			healed = (st as Dictionary).get("healed_realms", []) as Array
			memories = (st as Dictionary).get("unlocked_memories", []) as Array
	var lines: Array[String] = []
	if is_ar:
		_journal_title.text = "سجل القصة والذكريات"
		_journal_close.text = "إغلاق"
		lines.append("العوالم المُعافاة: %d / 9" % healed.size())
		lines.append("")
		lines.append("شظايا الذاكرة:")
		if memories.is_empty():
			lines.append("— لم تُكشف ذكرى بعد. استكشف معبد تيراڤين وابحث عن الجدارية الصامتة.")
		else:
			for mem_v: Variant in memories:
				var entry: Dictionary = StoryDatabase.get_memory_entry(String(mem_v), "ar")
				if not entry.is_empty():
					lines.append("• %s: %s" % [String(entry.get("title", "")), String(entry.get("text", ""))])
	else:
		_journal_title.text = "Story Journal & Memories"
		_journal_close.text = "Close"
		lines.append("Healed Realms: %d / 9" % healed.size())
		lines.append("")
		lines.append("Recovered Memories:")
		if memories.is_empty():
			lines.append("— No memories discovered yet. Explore Teravin to find the silent mural.")
		else:
			for mem_v: Variant in memories:
				var entry_en: Dictionary = StoryDatabase.get_memory_entry(String(mem_v), "en")
				if not entry_en.is_empty():
					lines.append("• %s: %s" % [String(entry_en.get("title", "")), String(entry_en.get("text", ""))])
	_journal_body.text = "\n".join(lines)


func refresh_menu() -> void:
	var is_ar: bool = InkUiTheme.is_arabic()
	var has_save: bool = false
	var sm: Node = get_node_or_null("/root/SaveManager")
	if sm != null and sm.has_method("has_save"):
		has_save = bool(sm.call("has_save"))

	_btn_continue.visible = has_save
	_btn_continue.disabled = not has_save
	InkUiTheme.style_menu_link(_btn_continue, has_save)
	InkUiTheme.style_menu_link(_btn_new_game, not has_save)

	var align_dir: HorizontalAlignment = HORIZONTAL_ALIGNMENT_RIGHT if is_ar else HORIZONTAL_ALIGNMENT_LEFT
	_title_ar.horizontal_alignment = align_dir
	_title_en.horizontal_alignment = align_dir
	_tagline.horizontal_alignment = align_dir
	_footer_label.horizontal_alignment = align_dir
	for btn: Button in [_btn_continue, _btn_new_game, _btn_world_select, _btn_journal, _btn_settings, _btn_credits, _btn_quit]:
		btn.alignment = align_dir

	_title_ar.text = "ظلّ الحبر" if is_ar else "SHADOW INK"
	_title_en.text = "SHADOW INK" if is_ar else "ظلّ الحبر"
	_tagline.text = "تسعة عوالم مجروحة... وظلٌّ واحد يخطّ الطريق." if is_ar else "Nine wounded realms. One living shadow."
	_btn_continue.text = InkUiTheme.tr_text("menu_continue", "متابعة الرحلة", "Continue Journey")
	_btn_new_game.text = InkUiTheme.tr_text("menu_new_game", "رحلة جديدة", "New Journey")
	_btn_world_select.text = InkUiTheme.tr_text("menu_world_map", "خريطة العوالم", "World Map")
	_btn_journal.text = "سجل القصة" if is_ar else "Story Journal"
	_btn_settings.text = InkUiTheme.tr_text("menu_settings", "الإعدادات", "Settings")
	_btn_credits.text = "فريق العمل والمصادر" if is_ar else "Credits & Sources"
	_btn_quit.text = InkUiTheme.tr_text("menu_quit", "خروج", "Quit")
	_footer_label.text = "بدون اتصال · بلا موسيقى · أصوات الطبيعة وحدها" if is_ar else "Offline · Zero Music · Pure Nature Audio"

	_credits_title.text = "فريق العمل والمصادر" if is_ar else "Credits & Sources"
	var lines: Array[String] = StoryDatabase.get_credits_lines("ar" if is_ar else "en")
	_credits_body.text = "\n".join(lines)
	_credits_close.text = "إغلاق" if is_ar else "Close"
	_refresh_journal_text()

	InkUiTheme.apply_rtl_tree(self, is_ar)


func show_menu() -> void:
	visible = true
	show_credits(false)
	show_journal(false)
	refresh_menu()


func hide_menu() -> void:
	visible = false
	show_credits(false)
	show_journal(false)


func show_credits(visible_flag: bool) -> void:
	if _credits_overlay != null:
		_credits_overlay.visible = visible_flag


func show_journal(visible_flag: bool) -> void:
	if _journal_overlay != null:
		_journal_overlay.visible = visible_flag


func _play_tap() -> void:
	var eb: Node = get_node_or_null("/root/EventBus")
	if eb != null and eb.has_signal("sfx_requested"):
		eb.emit_signal("sfx_requested", "ui_tap", Vector3.ZERO)
