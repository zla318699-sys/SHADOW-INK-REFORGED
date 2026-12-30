class_name InkUiTheme
extends RefCounted

const PAPER_BG := Color("#f2ede2")
const PAPER_WARM := Color("#eee7d6")
const PAPER_PANEL := Color(0.949, 0.929, 0.886, 0.94)
const INK_DARK := Color("#172224")
const INK_DEEP := Color("#101619")
const INK_PANEL := Color(0.090, 0.133, 0.141, 0.92)
const INK_MUTED := Color("#4c595d")
const WASH_BORDER := Color(0.24, 0.30, 0.32, 0.58)
const CRIMSON_SEAL := Color("#b73e29")
const CRIMSON_DARK := Color("#8c2d1d")
const JADE_HEALED := Color("#4d7c70")
const PAPER_TEXT := Color("#f4efe4")

static var _cached_font: Font = null


static func resolve_font() -> Font:
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	if tree != null and tree.root != null:
		var lm: Node = tree.root.get_node_or_null("LocalizationManager")
		if lm != null and lm.has_method("get_font"):
			var f: Variant = lm.call("get_font")
			if f is Font and f != null:
				_cached_font = f as Font
				return _cached_font

	if _cached_font != null:
		return _cached_font

	if ResourceLoader.exists("res://assets/fonts/NotoSansArabic.ttf"):
		var loaded: Resource = ResourceLoader.load("res://assets/fonts/NotoSansArabic.ttf")
		if loaded is Font:
			_cached_font = loaded as Font
			return _cached_font

	return ThemeDB.fallback_font


static func is_arabic() -> bool:
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	if tree != null and tree.root != null:
		var lm: Node = tree.root.get_node_or_null("LocalizationManager")
		if lm != null and lm.has_method("get_lang"):
			return String(lm.call("get_lang")) != "en"
	return true


static func tr_text(key: String, fallback_ar: String, fallback_en: String) -> String:
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	if tree != null and tree.root != null:
		var lm: Node = tree.root.get_node_or_null("LocalizationManager")
		if lm != null and lm.has_method("tr_key"):
			var res: String = String(lm.call("tr_key", key))
			if not res.is_empty() and res != key:
				return res
	return fallback_ar if is_arabic() else fallback_en


static func make_paper_panel(border_width: int = 2, corner_radius: int = 4, alpha: float = 0.94) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(PAPER_BG.r, PAPER_BG.g, PAPER_BG.b, alpha)
	sb.border_color = WASH_BORDER
	sb.set_border_width_all(border_width)
	sb.set_corner_radius_all(corner_radius)
	sb.content_margin_left = 18.0
	sb.content_margin_right = 18.0
	sb.content_margin_top = 14.0
	sb.content_margin_bottom = 14.0
	sb.shadow_color = Color(0.06, 0.08, 0.09, 0.14)
	sb.shadow_size = 6
	return sb


static func make_ink_panel(border_width: int = 1, corner_radius: int = 4, alpha: float = 0.92) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(INK_DARK.r, INK_DARK.g, INK_DARK.b, alpha)
	sb.border_color = Color(0.84, 0.80, 0.72, 0.35)
	sb.set_border_width_all(border_width)
	sb.set_corner_radius_all(corner_radius)
	sb.content_margin_left = 18.0
	sb.content_margin_right = 18.0
	sb.content_margin_top = 12.0
	sb.content_margin_bottom = 12.0
	return sb


static func make_seal_accent_box(color: Color = CRIMSON_SEAL) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = color
	sb.set_corner_radius_all(2)
	return sb


static func make_button_style(is_primary: bool = false, is_hover: bool = false, is_pressed: bool = false, is_dark: bool = false) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.set_corner_radius_all(3)
	sb.content_margin_left = 18.0
	sb.content_margin_right = 18.0
	sb.content_margin_top = 10.0
	sb.content_margin_bottom = 10.0

	if is_primary:
		if is_pressed:
			sb.bg_color = CRIMSON_DARK
		elif is_hover:
			sb.bg_color = CRIMSON_SEAL.lightened(0.08)
		else:
			sb.bg_color = CRIMSON_SEAL
		sb.border_color = Color(0.95, 0.92, 0.86, 0.35)
		sb.set_border_width_all(1)
	elif is_dark:
		if is_pressed:
			sb.bg_color = INK_DEEP
		elif is_hover:
			sb.bg_color = INK_DARK.lightened(0.10)
		else:
			sb.bg_color = Color(INK_DARK.r, INK_DARK.g, INK_DARK.b, 0.88)
		sb.border_color = Color(0.90, 0.86, 0.78, 0.38)
		sb.set_border_width_all(1)
	else:
		if is_pressed:
			sb.bg_color = PAPER_WARM.darkened(0.10)
		elif is_hover:
			sb.bg_color = PAPER_BG.lightened(0.04)
		else:
			sb.bg_color = Color(PAPER_BG.r, PAPER_BG.g, PAPER_BG.b, 0.92)
		sb.border_color = INK_DARK if is_hover else WASH_BORDER
		sb.set_border_width_all(1)
	return sb


static func make_bar_bg() -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.11, 0.12, 0.72)
	sb.border_color = Color(0.90, 0.86, 0.78, 0.28)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(2)
	return sb


static func make_bar_fill(color: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = color
	sb.set_corner_radius_all(1)
	return sb


static func style_button(btn: Button, is_primary: bool = false, is_dark: bool = false) -> void:
	var font: Font = resolve_font()
	btn.add_theme_font_override("font", font)
	btn.add_theme_stylebox_override("normal", make_button_style(is_primary, false, false, is_dark))
	btn.add_theme_stylebox_override("hover", make_button_style(is_primary, true, false, is_dark))
	btn.add_theme_stylebox_override("pressed", make_button_style(is_primary, false, true, is_dark))
	btn.add_theme_stylebox_override("focus", make_button_style(is_primary, true, false, is_dark))
	var disabled_sb := make_button_style(false, false, false, is_dark)
	disabled_sb.bg_color.a = 0.45
	btn.add_theme_stylebox_override("disabled", disabled_sb)

	var text_col: Color = PAPER_TEXT if (is_primary or is_dark) else INK_DARK
	btn.add_theme_color_override("font_color", text_col)
	btn.add_theme_color_override("font_hover_color", text_col)
	btn.add_theme_color_override("font_pressed_color", text_col)
	btn.add_theme_color_override("font_focus_color", text_col)
	btn.add_theme_color_override("font_disabled_color", Color(text_col.r, text_col.g, text_col.b, 0.45))


static func build_theme(font_override: Font = null) -> Theme:
	var font: Font = font_override if font_override != null else resolve_font()
	var t := Theme.new()
	t.default_font = font
	t.default_font_size = 18

	t.set_stylebox("panel", "PanelContainer", make_paper_panel())
	t.set_stylebox("normal", "Button", make_button_style(false, false, false, false))
	t.set_stylebox("hover", "Button", make_button_style(false, true, false, false))
	t.set_stylebox("pressed", "Button", make_button_style(false, false, true, false))
	t.set_stylebox("focus", "Button", make_button_style(false, true, false, false))

	t.set_color("font_color", "Label", INK_DARK)
	t.set_color("font_color", "Button", INK_DARK)
	t.set_color("font_hover_color", "Button", INK_DEEP)
	t.set_color("font_pressed_color", "Button", INK_DEEP)
	t.set_color("font_color", "CheckButton", INK_DARK)
	t.set_color("font_color", "OptionButton", INK_DARK)

	t.set_stylebox("background", "ProgressBar", make_bar_bg())
	t.set_stylebox("fill", "ProgressBar", make_bar_fill(CRIMSON_SEAL))
	return t


static func apply_rtl_tree(root_node: Node, rtl: bool) -> void:
	var font: Font = resolve_font()
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	var lm: Node = null
	if tree != null and tree.root != null:
		lm = tree.root.get_node_or_null("LocalizationManager")
	_apply_rtl_recursive(root_node, rtl, font, lm)


static func _apply_rtl_recursive(node: Node, rtl: bool, font: Font, lm: Node) -> void:
	if node is Control:
		var ctrl: Control = node as Control
		var force_ltr: bool = bool(ctrl.get_meta("force_ltr", false))
		var use_rtl: bool = rtl and not force_ltr
		if lm != null and lm.has_method("apply_rtl") and not force_ltr:
			lm.call("apply_rtl", ctrl)
		ctrl.layout_direction = Control.LAYOUT_DIRECTION_RTL if use_rtl else Control.LAYOUT_DIRECTION_LTR
		ctrl.add_theme_font_override("font", font)

		if ctrl is Label:
			var lbl: Label = ctrl as Label
			lbl.text_direction = Control.TEXT_DIRECTION_RTL if use_rtl else Control.TEXT_DIRECTION_LTR
		elif ctrl is Button:
			var btn: Button = ctrl as Button
			btn.text_direction = Control.TEXT_DIRECTION_RTL if use_rtl else Control.TEXT_DIRECTION_LTR
		elif ctrl is RichTextLabel:
			var rtl_lbl: RichTextLabel = ctrl as RichTextLabel
			rtl_lbl.text_direction = Control.TEXT_DIRECTION_RTL if use_rtl else Control.TEXT_DIRECTION_LTR

	for child: Node in node.get_children():
		_apply_rtl_recursive(child, rtl, font, lm)
