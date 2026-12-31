class_name InkUiTheme
extends RefCounted

# SHADOW INK — REFORGED V2.0
# Warm parchment, aged ink, muted jade, and restrained vermilion (<5% screen area).
# Keeps container layout_direction LTR for predictable anchor placement while forcing
# TEXT_DIRECTION_RTL on Arabic text widgets (prevents Godot flipping labels outside panels).

const PAPER_BG := Color("#efe6d5")       # Warm Parchment
const PAPER_IVORY := Color("#f7f2e7")    # Ivory Highlight
const PAPER_WARM := Color("#e8dec8")     # Soft Aged Parchment
const PAPER_PANEL := Color(0.969, 0.949, 0.906, 0.86)
const INK_CARBON := Color("#0d0d0f")     # Exclusive semantic ink accent
const INK_DARK := Color("#23292d")       # UI dark text
const INK_DEEP := Color("#161b1e")       # UI headings
const INK_PANEL := Color(0.114, 0.133, 0.149, 0.88)
const INK_MUTED := Color("#4a4e52")      # Diluted Ink Gray
const WASH_BORDER := Color(0.290, 0.306, 0.322, 0.42)
const CRIMSON_SEAL := Color("#b8332a")   # Vermilion Red (<5% screen area)
const CRIMSON_DARK := Color("#8c241e")
const JADE_HEALED := Color("#5e7a6b")    # Muted Jade
const JADE_TEXT := Color("#3e5449")      # Accessible deep jade for light paper
const PAPER_TEXT := Color("#f7f2e7")

const SEAL_ATLAS_PATH := "res://assets/textures/dry_brush_atlas.png"

static var _cached_font: Font = null
static var _cached_seal_tex: Texture2D = null
static var _seal_checked: bool = false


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


static func get_vermilion_seal_texture() -> Texture2D:
	if _seal_checked:
		return _cached_seal_tex
	_seal_checked = true
	if not ResourceLoader.exists(SEAL_ATLAS_PATH):
		return null
	var res: Resource = ResourceLoader.load(SEAL_ATLAS_PATH)
	if not (res is Texture2D):
		return null
	var src_img: Image = (res as Texture2D).get_image()
	if src_img == null or src_img.is_empty():
		return null
	if src_img.is_compressed():
		src_img.decompress()
	src_img.convert(Image.FORMAT_RGBA8)
	var w: int = src_img.get_width()
	var h: int = src_img.get_height()
	var qx: int = w / 2
	var qy: int = h / 2
	var qw: int = w - qx
	var qh: int = h - qy
	var seal_img := Image.create(qw, qh, false, Image.FORMAT_RGBA8)
	# Convert black background of Q3 carved vermilion seal cleanly into transparent alpha.
	for y: int in range(qh):
		for x: int in range(qw):
			var c: Color = src_img.get_pixel(qx + x, qy + y)
			var peak: float = maxf(c.r, maxf(c.g, c.b))
			var alpha: float = clampf((peak - 0.08) * 1.45, 0.0, 1.0)
			if alpha <= 0.01:
				seal_img.set_pixel(x, y, Color(CRIMSON_SEAL.r, CRIMSON_SEAL.g, CRIMSON_SEAL.b, 0.0))
			else:
				var inv: float = 1.0 / maxf(peak, 0.001)
				seal_img.set_pixel(x, y, Color(clampf(c.r * inv, 0.0, 1.0), clampf(c.g * inv, 0.0, 1.0), clampf(c.b * inv, 0.0, 1.0), alpha))
	_cached_seal_tex = ImageTexture.create_from_image(seal_img)
	return _cached_seal_tex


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


static func make_paper_panel(border_width: int = 1, corner_radius: int = 6, alpha: float = 0.88) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(PAPER_IVORY.r, PAPER_IVORY.g, PAPER_IVORY.b, alpha)
	sb.border_color = WASH_BORDER
	sb.set_border_width_all(border_width)
	sb.set_corner_radius_all(corner_radius)
	sb.content_margin_left = 14.0
	sb.content_margin_right = 14.0
	sb.content_margin_top = 10.0
	sb.content_margin_bottom = 10.0
	sb.shadow_color = Color(0.11, 0.13, 0.14, 0.10)
	sb.shadow_size = 5
	return sb


static func make_minimal_pill_panel(alpha: float = 0.84, radius: int = 16) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(PAPER_IVORY.r, PAPER_IVORY.g, PAPER_IVORY.b, alpha)
	sb.border_color = Color(INK_MUTED.r, INK_MUTED.g, INK_MUTED.b, 0.34)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = 12.0
	sb.content_margin_right = 12.0
	sb.content_margin_top = 6.0
	sb.content_margin_bottom = 6.0
	return sb


static func make_ink_panel(border_width: int = 1, corner_radius: int = 6, alpha: float = 0.86) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(INK_PANEL.r, INK_PANEL.g, INK_PANEL.b, alpha)
	sb.border_color = Color(0.937, 0.902, 0.835, 0.30)
	sb.set_border_width_all(border_width)
	sb.set_corner_radius_all(corner_radius)
	sb.content_margin_left = 16.0
	sb.content_margin_right = 16.0
	sb.content_margin_top = 10.0
	sb.content_margin_bottom = 10.0
	return sb


static func make_seal_accent_box(color: Color = CRIMSON_SEAL) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = color
	sb.set_corner_radius_all(3)
	return sb


static func make_menu_link_style(is_primary: bool = false, is_hover: bool = false, is_pressed: bool = false) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.content_margin_left = 16.0
	sb.content_margin_right = 18.0
	sb.content_margin_top = 9.0
	sb.content_margin_bottom = 9.0
	sb.set_corner_radius_all(4)
	if is_primary:
		sb.bg_color = CRIMSON_DARK if is_pressed else (CRIMSON_SEAL.lightened(0.06) if is_hover else Color(CRIMSON_SEAL.r, CRIMSON_SEAL.g, CRIMSON_SEAL.b, 0.94))
		sb.border_color = Color(PAPER_IVORY.r, PAPER_IVORY.g, PAPER_IVORY.b, 0.45)
		sb.set_border_width_all(1)
	else:
		sb.bg_color = Color(PAPER_IVORY.r, PAPER_IVORY.g, PAPER_IVORY.b, 0.86 if is_pressed else (0.72 if is_hover else 0.40))
		sb.border_width_right = 3 if is_hover else 1
		sb.border_width_bottom = 1
		sb.border_color = CRIMSON_SEAL if is_hover else Color(INK_MUTED.r, INK_MUTED.g, INK_MUTED.b, 0.28)
	return sb


static func make_button_style(is_primary: bool = false, is_hover: bool = false, is_pressed: bool = false, is_dark: bool = false) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.set_corner_radius_all(6)
	sb.content_margin_left = 14.0
	sb.content_margin_right = 14.0
	sb.content_margin_top = 8.0
	sb.content_margin_bottom = 8.0

	if is_primary:
		if is_pressed:
			sb.bg_color = CRIMSON_DARK
		elif is_hover:
			sb.bg_color = CRIMSON_SEAL.lightened(0.07)
		else:
			sb.bg_color = CRIMSON_SEAL
		sb.border_color = Color(0.969, 0.949, 0.906, 0.35)
		sb.set_border_width_all(1)
	elif is_dark:
		if is_pressed:
			sb.bg_color = INK_DEEP
		elif is_hover:
			sb.bg_color = INK_DARK.lightened(0.08)
		else:
			sb.bg_color = Color(INK_PANEL.r, INK_PANEL.g, INK_PANEL.b, 0.84)
		sb.border_color = Color(0.937, 0.902, 0.835, 0.32)
		sb.set_border_width_all(1)
	else:
		if is_pressed:
			sb.bg_color = PAPER_WARM.darkened(0.08)
		elif is_hover:
			sb.bg_color = Color(PAPER_IVORY.r, PAPER_IVORY.g, PAPER_IVORY.b, 0.96)
		else:
			sb.bg_color = Color(PAPER_IVORY.r, PAPER_IVORY.g, PAPER_IVORY.b, 0.86)
		sb.border_color = INK_DARK if is_hover else WASH_BORDER
		sb.set_border_width_all(1)
	return sb


static func make_bar_bg(radius: int = 3) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.18, 0.20, 0.22, 0.34)
	sb.border_color = Color(0.29, 0.31, 0.32, 0.22)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(radius)
	return sb


static func make_bar_fill(color: Color, radius: int = 2) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = color
	sb.set_corner_radius_all(radius)
	return sb


static func style_button(btn: Button, is_primary: bool = false, is_dark: bool = false) -> void:
	var font: Font = resolve_font()
	btn.add_theme_font_override("font", font)
	btn.add_theme_stylebox_override("normal", make_button_style(is_primary, false, false, is_dark))
	btn.add_theme_stylebox_override("hover", make_button_style(is_primary, true, false, is_dark))
	btn.add_theme_stylebox_override("pressed", make_button_style(is_primary, false, true, is_dark))
	btn.add_theme_stylebox_override("focus", make_button_style(is_primary, true, false, is_dark))
	var disabled_sb := make_button_style(false, false, false, is_dark)
	disabled_sb.bg_color.a = 0.42
	btn.add_theme_stylebox_override("disabled", disabled_sb)

	var text_col: Color = PAPER_TEXT if (is_primary or is_dark) else INK_DEEP
	btn.add_theme_color_override("font_color", text_col)
	btn.add_theme_color_override("font_hover_color", text_col)
	btn.add_theme_color_override("font_pressed_color", text_col)
	btn.add_theme_color_override("font_focus_color", text_col)
	btn.add_theme_color_override("font_disabled_color", Color(text_col.r, text_col.g, text_col.b, 0.48))


static func style_menu_link(btn: Button, is_primary: bool = false) -> void:
	var font: Font = resolve_font()
	btn.add_theme_font_override("font", font)
	btn.add_theme_stylebox_override("normal", make_menu_link_style(is_primary, false, false))
	btn.add_theme_stylebox_override("hover", make_menu_link_style(is_primary, true, false))
	btn.add_theme_stylebox_override("pressed", make_menu_link_style(is_primary, false, true))
	btn.add_theme_stylebox_override("focus", make_menu_link_style(is_primary, true, false))
	var text_col: Color = PAPER_TEXT if is_primary else INK_DEEP
	btn.add_theme_color_override("font_color", text_col)
	btn.add_theme_color_override("font_hover_color", text_col)
	btn.add_theme_color_override("font_pressed_color", text_col)
	btn.add_theme_color_override("font_focus_color", text_col)


static func build_theme(font_override: Font = null) -> Theme:
	var font: Font = font_override if font_override != null else resolve_font()
	var t := Theme.new()
	t.default_font = font
	t.default_font_size = 17

	t.set_stylebox("panel", "PanelContainer", make_paper_panel())
	t.set_stylebox("normal", "Button", make_button_style(false, false, false, false))
	t.set_stylebox("hover", "Button", make_button_style(false, true, false, false))
	t.set_stylebox("pressed", "Button", make_button_style(false, false, true, false))
	t.set_stylebox("focus", "Button", make_button_style(false, true, false, false))

	t.set_color("font_color", "Label", INK_DEEP)
	t.set_color("font_color", "Button", INK_DEEP)
	t.set_color("font_hover_color", "Button", INK_DEEP)
	t.set_color("font_pressed_color", "Button", INK_DEEP)
	t.set_color("font_color", "CheckButton", INK_DEEP)
	t.set_color("font_color", "OptionButton", INK_DEEP)

	t.set_stylebox("background", "ProgressBar", make_bar_bg())
	t.set_stylebox("fill", "ProgressBar", make_bar_fill(CRIMSON_SEAL))
	return t


static func apply_rtl_tree(root_node: Node, rtl: bool) -> void:
	var font: Font = resolve_font()
	_apply_rtl_recursive(root_node, rtl, font)


static func _apply_rtl_recursive(node: Node, rtl: bool, font: Font) -> void:
	if node is Control:
		var ctrl: Control = node as Control
		var force_ltr: bool = bool(ctrl.get_meta("force_ltr", false))
		var use_rtl: bool = rtl and not force_ltr
		# Keep container layout_direction LTR so explicit anchors/margins stay pixel-stable;
		# apply RTL shaping strictly to text controls!
		ctrl.layout_direction = Control.LAYOUT_DIRECTION_LTR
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
		_apply_rtl_recursive(child, rtl, font)
