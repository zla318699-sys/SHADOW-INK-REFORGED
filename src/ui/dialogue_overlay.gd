class_name DialogueOverlay
extends Control

# SHADOW INK — REFORGED V2.0
# Minimal warm-parchment / ink dialogue scroll with crisp RTL Arabic shaping.

signal dialogue_started
signal dialogue_finished

var _panel: PanelContainer = null
var _speaker_lbl: Label = null
var _body_lbl: Label = null
var _counter_lbl: Label = null
var _btn_next: Button = null
var _btn_skip: Button = null

var _lines: Array[String] = []
var _index: int = 0
var _active: bool = false


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	theme = InkUiTheme.build_theme()
	visible = false

	_build_ui()

	var eb: Node = get_node_or_null("/root/EventBus")
	if eb != null:
		if eb.has_signal("dialogue_requested") and not eb.is_connected("dialogue_requested", Callable(self, "show_dialogue")):
			eb.connect("dialogue_requested", Callable(self, "show_dialogue"))
		if eb.has_signal("settings_changed") and not eb.is_connected("settings_changed", Callable(self, "_refresh_labels")):
			eb.connect("settings_changed", Callable(self, "_refresh_labels"))


func _build_ui() -> void:
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	margin.offset_top = -188.0
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_theme_constant_override("margin_left", 96)
	margin.add_theme_constant_override("margin_right", 96)
	margin.add_theme_constant_override("margin_bottom", 24)
	add_child(margin)

	_panel = PanelContainer.new()
	_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_panel.add_theme_stylebox_override("panel", InkUiTheme.make_paper_panel(1, 8, 0.92))
	_panel.gui_input.connect(_on_panel_gui_input)
	margin.add_child(_panel)

	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 16)
	_panel.add_child(hbox)

	var text_col := VBoxContainer.new()
	text_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text_col.add_theme_constant_override("separation", 6)
	hbox.add_child(text_col)

	var top_bar := HBoxContainer.new()
	top_bar.add_theme_constant_override("separation", 12)
	text_col.add_child(top_bar)

	_counter_lbl = Label.new()
	_counter_lbl.set_meta("force_ltr", true)
	_counter_lbl.add_theme_font_size_override("font_size", 13)
	_counter_lbl.add_theme_color_override("font_color", InkUiTheme.INK_MUTED)
	top_bar.add_child(_counter_lbl)

	_speaker_lbl = Label.new()
	_speaker_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_speaker_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_speaker_lbl.add_theme_font_size_override("font_size", 18)
	_speaker_lbl.add_theme_color_override("font_color", InkUiTheme.CRIMSON_SEAL)
	top_bar.add_child(_speaker_lbl)

	_body_lbl = Label.new()
	_body_lbl.custom_minimum_size = Vector2(0.0, 66.0)
	_body_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_body_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body_lbl.add_theme_font_size_override("font_size", 20)
	_body_lbl.add_theme_color_override("font_color", InkUiTheme.INK_DEEP)
	text_col.add_child(_body_lbl)

	var controls_row := HBoxContainer.new()
	controls_row.alignment = BoxContainer.ALIGNMENT_BEGIN
	controls_row.add_theme_constant_override("separation", 10)
	text_col.add_child(controls_row)

	_btn_next = Button.new()
	_btn_next.custom_minimum_size = Vector2(108.0, 34.0)
	_btn_next.add_theme_font_size_override("font_size", 15)
	InkUiTheme.style_button(_btn_next, true, false)
	_btn_next.pressed.connect(advance_line)
	controls_row.add_child(_btn_next)

	_btn_skip = Button.new()
	_btn_skip.custom_minimum_size = Vector2(88.0, 34.0)
	_btn_skip.add_theme_font_size_override("font_size", 14)
	InkUiTheme.style_button(_btn_skip, false, false)
	_btn_skip.pressed.connect(skip_dialogue)
	controls_row.add_child(_btn_skip)

	var seal_bar := ColorRect.new()
	seal_bar.name = "CrimsonSealBar"
	seal_bar.custom_minimum_size = Vector2(4.0, 0.0)
	seal_bar.size_flags_vertical = Control.SIZE_EXPAND_FILL
	seal_bar.color = InkUiTheme.CRIMSON_SEAL
	hbox.add_child(seal_bar)

	_refresh_labels()


func show_dialogue(lines: Array, speaker_ar: String) -> void:
	_lines.clear()
	for line_v: Variant in lines:
		var s: String = String(line_v).strip_edges()
		if not s.is_empty():
			_lines.append(s)
	if _lines.is_empty():
		return

	_index = 0
	_active = true
	visible = true
	_speaker_lbl.text = speaker_ar
	_refresh_labels()
	_render_current_line()
	dialogue_started.emit()


func advance_line() -> void:
	if not _active:
		return
	_play_tap()
	_index += 1
	if _index >= _lines.size():
		_finish()
		return
	_render_current_line()


func skip_dialogue() -> void:
	if not _active:
		return
	_play_tap()
	_finish()


func is_active() -> bool:
	return _active


func _unhandled_input(event: InputEvent) -> void:
	if not _active:
		return
	if event.is_action_pressed("ui_accept"):
		advance_line()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_cancel"):
		skip_dialogue()
		get_viewport().set_input_as_handled()


func _on_panel_gui_input(event: InputEvent) -> void:
	if not _active:
		return
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			advance_line()


func _render_current_line() -> void:
	if _index < 0 or _index >= _lines.size():
		return
	_body_lbl.text = _lines[_index]
	_counter_lbl.text = "%d / %d" % [_index + 1, _lines.size()]
	var is_ar: bool = InkUiTheme.is_arabic()
	var is_last: bool = (_index + 1 >= _lines.size())
	_body_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT if is_ar else HORIZONTAL_ALIGNMENT_LEFT
	_speaker_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT if is_ar else HORIZONTAL_ALIGNMENT_LEFT
	_btn_next.text = ("متابعة" if is_ar else "Finish") if is_last else ("التالي" if is_ar else "Next")
	InkUiTheme.apply_rtl_tree(self, is_ar)


func _refresh_labels() -> void:
	var is_ar: bool = InkUiTheme.is_arabic()
	if _btn_skip != null:
		_btn_skip.text = "تخطي" if is_ar else "Skip"
	if _btn_next != null:
		_btn_next.text = "التالي" if is_ar else "Next"
	InkUiTheme.apply_rtl_tree(self, is_ar)


func _finish() -> void:
	_active = false
	visible = false
	_lines.clear()
	_index = 0
	dialogue_finished.emit()


func _play_tap() -> void:
	var eb: Node = get_node_or_null("/root/EventBus")
	if eb != null and eb.has_signal("sfx_requested"):
		eb.emit_signal("sfx_requested", "ui_tap", Vector3.ZERO)
