class_name WorldMapOverlay
extends Control

# SHADOW INK — REFORGED V2.0
# Scroll of the Nine Realms (sequential canon order, healed-state return travel).

signal realm_travel_requested(realm_id: String)
signal closed

var _title_lbl: Label = null
var _subtitle_lbl: Label = null
var _list_box: VBoxContainer = null
var _btn_close: Button = null
var _current_realm_id: String = "teravin"


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_STOP
	theme = InkUiTheme.build_theme()
	visible = false

	_build_ui()

	var eb: Node = get_node_or_null("/root/EventBus")
	if eb != null and eb.has_signal("settings_changed"):
		if not eb.is_connected("settings_changed", Callable(self, "_on_settings_changed")):
			eb.connect("settings_changed", Callable(self, "_on_settings_changed"))


func _build_ui() -> void:
	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.09, 0.11, 0.12, 0.66)
	add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var scroll_panel := PanelContainer.new()
	scroll_panel.custom_minimum_size = Vector2(760.0, 540.0)
	scroll_panel.add_theme_stylebox_override("panel", InkUiTheme.make_paper_panel(1, 8, 0.96))
	center.add_child(scroll_panel)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 12)
	scroll_panel.add_child(col)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 12)
	col.add_child(head)

	var head_txt := VBoxContainer.new()
	head_txt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(head_txt)

	_title_lbl = Label.new()
	_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_title_lbl.add_theme_font_size_override("font_size", 27)
	_title_lbl.add_theme_color_override("font_color", InkUiTheme.INK_DEEP)
	head_txt.add_child(_title_lbl)

	_subtitle_lbl = Label.new()
	_subtitle_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_subtitle_lbl.add_theme_font_size_override("font_size", 13)
	_subtitle_lbl.add_theme_color_override("font_color", InkUiTheme.INK_MUTED)
	head_txt.add_child(_subtitle_lbl)

	var seal_tex: Texture2D = InkUiTheme.get_vermilion_seal_texture()
	if seal_tex != null:
		var st := TextureRect.new()
		st.texture = seal_tex
		st.custom_minimum_size = Vector2(44.0, 44.0)
		st.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		st.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		head.add_child(st)
	else:
		var seal := ColorRect.new()
		seal.custom_minimum_size = Vector2(6.0, 40.0)
		seal.color = InkUiTheme.CRIMSON_SEAL
		head.add_child(seal)

	var divider := ColorRect.new()
	divider.custom_minimum_size = Vector2(0.0, 1.5)
	divider.color = Color(InkUiTheme.INK_MUTED.r, InkUiTheme.INK_MUTED.g, InkUiTheme.INK_MUTED.b, 0.25)
	col.add_child(divider)

	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(sc)

	_list_box = VBoxContainer.new()
	_list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list_box.add_theme_constant_override("separation", 8)
	sc.add_child(_list_box)

	_btn_close = Button.new()
	_btn_close.custom_minimum_size = Vector2(160.0, 38.0)
	_btn_close.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	InkUiTheme.style_button(_btn_close, false, false)
	_btn_close.pressed.connect(func() -> void:
		_play_tap()
		close_map()
	)
	col.add_child(_btn_close)


func open_map(current_realm_id: String = "") -> void:
	if not current_realm_id.is_empty():
		_current_realm_id = current_realm_id
	visible = true
	refresh_realms(_current_realm_id)


func close_map() -> void:
	visible = false
	closed.emit()


func refresh_realms(current_realm_id: String = "") -> void:
	if not current_realm_id.is_empty():
		_current_realm_id = current_realm_id
	if _list_box == null:
		return

	var is_ar: bool = InkUiTheme.is_arabic()
	_title_lbl.text = "مخطوطة العوالم التسعة" if is_ar else "Scroll of the Nine Realms"
	_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT if is_ar else HORIZONTAL_ALIGNMENT_LEFT
	_subtitle_lbl.text = "افتح العوالم بالتتابع وعد بحرّية إلى كل عالم شفيته" if is_ar else "Unlock realms sequentially and return freely to every healed realm."
	_subtitle_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT if is_ar else HORIZONTAL_ALIGNMENT_LEFT
	_btn_close.text = "إغلاق" if is_ar else "Close"

	for child: Node in _list_box.get_children():
		_list_box.remove_child(child)
		child.queue_free()

	var sm: Node = get_node_or_null("/root/SaveManager")
	var completed_quests: Array = []
	if sm != null:
		var st: Variant = sm.get("state")
		if st is Dictionary:
			completed_quests = (st as Dictionary).get("completed_side_quests", []) as Array

	for rid: String in RealmRegistry.REALM_ORDER:
		var meta: Dictionary = RealmRegistry.get_realm_meta(rid)
		var idx: int = int(meta.get("index", 0))
		var is_unlocked: bool = (idx == 0)
		var is_healed: bool = false
		if sm != null:
			if sm.has_method("is_realm_unlocked"):
				is_unlocked = bool(sm.call("is_realm_unlocked", rid))
			if sm.has_method("is_realm_healed"):
				is_healed = bool(sm.call("is_realm_healed", rid))

		var row_panel := PanelContainer.new()
		var is_current: bool = (rid == _current_realm_id)
		var panel_sb: StyleBoxFlat = InkUiTheme.make_paper_panel(2 if is_current else 1, 6, 0.90 if is_unlocked else 0.54)
		if is_current:
			panel_sb.border_color = InkUiTheme.CRIMSON_SEAL
		row_panel.add_theme_stylebox_override("panel", panel_sb)
		_list_box.add_child(row_panel)

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		row_panel.add_child(row)

		var travel_btn := Button.new()
		travel_btn.custom_minimum_size = Vector2(118.0, 36.0)
		travel_btn.disabled = not is_unlocked
		if is_current:
			travel_btn.text = "هنا الآن" if is_ar else "Current"
		elif is_healed:
			travel_btn.text = "عودة" if is_ar else "Return"
		elif is_unlocked:
			travel_btn.text = "ارتحل" if is_ar else "Travel"
		else:
			travel_btn.text = "مغلق" if is_ar else "Locked"
		InkUiTheme.style_button(travel_btn, is_unlocked and not is_healed and not is_current, false)
		travel_btn.pressed.connect(_on_travel_pressed.bind(rid))
		row.add_child(travel_btn)

		var info_col := VBoxContainer.new()
		info_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info_col.add_theme_constant_override("separation", 2)
		row.add_child(info_col)

		var name_lbl := Label.new()
		var rname: String = String(meta.get("name_ar" if is_ar else "name_en", rid))
		var rsub: String = String(meta.get("subtitle_ar" if is_ar else "subtitle_en", ""))
		name_lbl.text = "%d. %s — %s" % [idx + 1, rname, rsub]
		name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT if is_ar else HORIZONTAL_ALIGNMENT_LEFT
		name_lbl.add_theme_font_size_override("font_size", 17)
		name_lbl.add_theme_color_override("font_color", InkUiTheme.INK_DEEP if is_unlocked else InkUiTheme.INK_MUTED)
		info_col.add_child(name_lbl)

		var qid: String = String(meta.get("side_quest_id", ""))
		var q_done: bool = completed_quests.has(qid)
		var gname: String = String(meta.get("boss_name_ar" if is_ar else "boss_name_en", ""))
		var q_status: String = ("المهمة الجانبية: مكتملة" if q_done else "المهمة الجانبية: متاحة") if is_ar else ("Side Quest: Done" if q_done else "Side Quest: Available")
		var detail_lbl := Label.new()
		detail_lbl.text = "%s · %s" % [gname, q_status]
		detail_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT if is_ar else HORIZONTAL_ALIGNMENT_LEFT
		detail_lbl.add_theme_font_size_override("font_size", 13)
		detail_lbl.add_theme_color_override("font_color", InkUiTheme.INK_MUTED)
		info_col.add_child(detail_lbl)

		var seal_box := PanelContainer.new()
		seal_box.custom_minimum_size = Vector2(74.0, 40.0)
		var seal_col: Color = InkUiTheme.JADE_HEALED if is_healed else (InkUiTheme.CRIMSON_SEAL if is_unlocked else InkUiTheme.INK_MUTED)
		seal_box.add_theme_stylebox_override("panel", InkUiTheme.make_seal_accent_box(seal_col))
		row.add_child(seal_box)

		var seal_lbl := Label.new()
		seal_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		seal_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		seal_lbl.add_theme_font_size_override("font_size", 13)
		seal_lbl.add_theme_color_override("font_color", InkUiTheme.PAPER_TEXT)
		seal_lbl.text = ("مُعافى" if is_healed else ("نشط" if is_unlocked else "مغلق")) if is_ar else ("Healed" if is_healed else ("Active" if is_unlocked else "Locked"))
		seal_box.add_child(seal_lbl)

	InkUiTheme.apply_rtl_tree(self, is_ar)


func _on_travel_pressed(target_rid: String) -> void:
	_play_tap()
	close_map()
	realm_travel_requested.emit(target_rid)


func _on_settings_changed() -> void:
	if visible:
		refresh_realms(_current_realm_id)


func _play_tap() -> void:
	var eb: Node = get_node_or_null("/root/EventBus")
	if eb != null and eb.has_signal("sfx_requested"):
		eb.emit_signal("sfx_requested", "ui_tap", Vector3.ZERO)
