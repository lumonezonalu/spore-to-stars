class_name UITheme
extends RefCounted

## Glossy Supercell UI theming with bundled NotoSansSC-Bold.otf only
## and GL Compatibility gloss sweep shader materials.

const FONT_PATH := "res://assets/fonts/NotoSansSC-Bold.otf"
const GLOSS_SHADER_PATH := "res://assets/shaders/gloss_sweep.gdshader"

const _BOLD_FONT: Font = preload("res://assets/fonts/NotoSansSC-Bold.otf")
const _GLOSS_SHADER: Shader = preload("res://assets/shaders/gloss_sweep.gdshader")


static func get_bold_font() -> Font:
	return _BOLD_FONT


static func get_font() -> Font:
	return _BOLD_FONT


static func create_gloss_material(speed: float = 0.72, intensity: float = 0.32) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = _GLOSS_SHADER
	mat.set_shader_parameter("sweep_speed", speed)
	mat.set_shader_parameter("sweep_intensity", intensity)
	return mat


static func make_panel_style(
	bg: Color = ArtPalette.UI_PANEL_BG,
	border: Color = ArtPalette.UI_PANEL_BORDER,
	radius: int = 16,
	border_w: int = 3
) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.border_width_left = border_w
	sb.border_width_right = border_w
	sb.border_width_top = border_w
	sb.border_width_bottom = border_w + 3
	sb.corner_radius_top_left = radius
	sb.corner_radius_top_right = radius
	sb.corner_radius_bottom_left = radius
	sb.corner_radius_bottom_right = radius
	sb.shadow_color = Color(0.03, 0.05, 0.12, 0.55)
	sb.shadow_size = 5
	sb.shadow_offset = Vector2(0.0, 4.0)
	sb.content_margin_left = 12.0
	sb.content_margin_right = 12.0
	sb.content_margin_top = 10.0
	sb.content_margin_bottom = 10.0
	return sb


static func make_hud_pill_style(border: Color = ArtPalette.UI_PANEL_BORDER) -> StyleBoxFlat:
	var sb := make_panel_style(Color(0.08, 0.12, 0.24, 0.88), border, 14, 2)
	sb.border_width_bottom = 4
	sb.shadow_size = 3
	sb.shadow_offset = Vector2(0.0, 2.0)
	sb.content_margin_left = 10.0
	sb.content_margin_right = 10.0
	sb.content_margin_top = 4.0
	sb.content_margin_bottom = 5.0
	return sb


static func make_mutation_card_style(affinity: String, highlighted: bool = false) -> StyleBoxFlat:
	var accent: Color = ArtPalette.get_affinity_color(affinity)
	var bg: Color = Color(0.11, 0.15, 0.28, 0.97).lerp(accent, 0.16 if highlighted else 0.10)
	var border_col: Color = ArtPalette.GOLD if highlighted else accent
	var sb := make_panel_style(bg, border_col, 16, 3 if not highlighted else 4)
	sb.border_width_bottom = 7 if highlighted else 6
	sb.content_margin_left = 12.0
	sb.content_margin_right = 12.0
	sb.content_margin_top = 10.0
	sb.content_margin_bottom = 12.0
	return sb


static func make_codex_card_style(unlocked: bool, affinity: String = "") -> StyleBoxFlat:
	if not unlocked:
		var locked_sb := make_panel_style(Color(0.07, 0.09, 0.18, 0.94), Color("#334155"), 16, 3)
		locked_sb.border_width_bottom = 5
		return locked_sb
	var accent: Color = ArtPalette.get_affinity_color(affinity)
	var bg: Color = Color(0.10, 0.14, 0.26, 0.97).lerp(accent, 0.14)
	var sb := make_panel_style(bg, accent, 16, 3)
	sb.border_width_bottom = 6
	return sb


static func _make_button_box(
	fill: Color,
	border: Color,
	bottom_lip: int,
	top_pad: float,
	bottom_pad: float,
	radius: int = 14
) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = fill
	sb.border_color = border
	sb.border_width_left = 3
	sb.border_width_right = 3
	sb.border_width_top = 3
	sb.border_width_bottom = bottom_lip
	sb.corner_radius_top_left = radius
	sb.corner_radius_top_right = radius
	sb.corner_radius_bottom_left = radius
	sb.corner_radius_bottom_right = radius
	sb.shadow_color = Color(0.04, 0.06, 0.13, 0.50)
	sb.shadow_size = 3
	sb.shadow_offset = Vector2(0.0, 3.0)
	sb.content_margin_left = 12.0
	sb.content_margin_right = 12.0
	sb.content_margin_top = top_pad
	sb.content_margin_bottom = bottom_pad
	return sb


static func style_button(
	btn: Button,
	fill: Color,
	font_size: int = 18,
	with_gloss: bool = false
) -> void:
	if btn == null:
		return
	var normal_sb: StyleBoxFlat = _make_button_box(fill, ArtPalette.OUTLINE, 6, 7.0, 10.0, 14)
	var hover_sb: StyleBoxFlat = _make_button_box(ArtPalette.lighten(fill, 0.12), ArtPalette.OUTLINE, 6, 7.0, 10.0, 14)
	var pressed_sb: StyleBoxFlat = _make_button_box(ArtPalette.darken(fill, 0.14), ArtPalette.OUTLINE, 3, 10.0, 7.0, 14)
	pressed_sb.shadow_offset = Vector2(0.0, 1.0)
	var disabled_sb: StyleBoxFlat = _make_button_box(Color("#475569"), ArtPalette.OUTLINE, 4, 8.0, 9.0, 14)
	disabled_sb.shadow_color = Color(0.0, 0.0, 0.0, 0.20)
	var focus_sb := StyleBoxEmpty.new()

	btn.add_theme_stylebox_override("normal", normal_sb)
	btn.add_theme_stylebox_override("hover", hover_sb)
	btn.add_theme_stylebox_override("pressed", pressed_sb)
	btn.add_theme_stylebox_override("disabled", disabled_sb)
	btn.add_theme_stylebox_override("focus", focus_sb)

	btn.add_theme_font_override("font", _BOLD_FONT)
	btn.add_theme_font_size_override("font_size", font_size)
	btn.add_theme_color_override("font_color", ArtPalette.UI_TEXT)
	btn.add_theme_color_override("font_hover_color", Color.WHITE)
	btn.add_theme_color_override("font_pressed_color", Color("#E2E8F0"))
	btn.add_theme_color_override("font_disabled_color", Color("#94A3B8"))
	btn.add_theme_color_override("font_outline_color", ArtPalette.OUTLINE)
	btn.add_theme_constant_override("outline_size", 4)
	btn.focus_mode = Control.FOCUS_NONE

	if with_gloss:
		btn.material = create_gloss_material(0.75, 0.34)
	else:
		btn.material = null


static func style_button_preset(
	btn: Button,
	preset: String,
	font_size: int = 18,
	with_gloss: bool = false
) -> void:
	var col: Color = ArtPalette.BTN_BLUE
	match preset.to_lower():
		"blue":
			col = ArtPalette.BTN_BLUE
		"green":
			col = ArtPalette.BTN_GREEN
		"gold":
			col = ArtPalette.BTN_GOLD
		"red":
			col = ArtPalette.BTN_RED
		"purple":
			col = ArtPalette.BTN_PURPLE
		"cyan":
			col = ArtPalette.BTN_CYAN
		"gray", "grey":
			col = ArtPalette.BTN_GRAY
	style_button(btn, col, font_size, with_gloss)


static func style_label(
	lbl: Label,
	font_size: int = 16,
	color: Color = ArtPalette.UI_TEXT,
	outline_size: int = 4
) -> void:
	if lbl == null:
		return
	lbl.add_theme_font_override("font", _BOLD_FONT)
	lbl.add_theme_font_size_override("font_size", font_size)
	lbl.add_theme_color_override("font_color", color)
	lbl.add_theme_color_override("font_outline_color", ArtPalette.OUTLINE)
	lbl.add_theme_constant_override("outline_size", outline_size)
