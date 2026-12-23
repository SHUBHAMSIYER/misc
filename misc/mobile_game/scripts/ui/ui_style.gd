class_name UiStyle
extends RefCounted
## Shared colors and "StyleBox" helpers so every screen looks the same.
##
## A StyleBox describes how a panel or button is drawn: background color,
## rounded corners, border. We build them in code so the prototype needs no
## image files. Later these can be replaced by a Godot Theme or real art.

const INK := Color("2b2340")
const PAPER := Color("fffaf0")
const BACKGROUND := Color("2d2350")
const PANEL := Color("41356e")
const ACCENT := Color("ffd23f")
const GOOD := Color("43c97a")
const WARNING := Color("ffa630")
const DANGER := Color("ff5a5f")
const MANAGER := Color("7b2cbf")
const CALM_BLUE := Color("3fa7ff")


## A flat rounded rectangle.
static func box(color: Color, radius: int = 18, border_width: int = 0,
		border_color: Color = Color.TRANSPARENT, padding: float = 12.0) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(radius)
	style.set_border_width_all(border_width)
	style.border_color = border_color
	style.set_content_margin_all(padding)
	return style


static func style_button(button: Button, color: Color, font_size: int = 36) -> void:
	button.add_theme_stylebox_override("normal", box(color, 22, 0, Color.TRANSPARENT, 14.0))
	button.add_theme_stylebox_override("hover", box(color.lightened(0.12), 22, 0, Color.TRANSPARENT, 14.0))
	button.add_theme_stylebox_override("pressed", box(color.darkened(0.2), 22, 0, Color.TRANSPARENT, 14.0))
	button.add_theme_stylebox_override("disabled", box(color.darkened(0.5), 22, 0, Color.TRANSPARENT, 14.0))
	button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	button.add_theme_font_size_override("font_size", font_size)
	for color_name in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		button.add_theme_color_override(color_name, Color.WHITE)
	button.add_theme_color_override("font_disabled_color", Color(1, 1, 1, 0.55))
	button.add_theme_color_override("font_outline_color", INK)
	button.add_theme_constant_override("outline_size", 6)


## A button that stays "on" when selected (used for the gender choice).
static func style_toggle_button(button: Button, on_color: Color, font_size: int = 32) -> void:
	style_button(button, PANEL.lightened(0.15), font_size)
	button.toggle_mode = true
	var selected := box(on_color, 22, 6, Color.WHITE, 14.0)
	button.add_theme_stylebox_override("pressed", selected)
	button.add_theme_stylebox_override("hover_pressed", selected)
	for color_name in ["font_pressed_color", "font_hover_pressed_color"]:
		button.add_theme_color_override(color_name, Color.WHITE)


static func style_progress_bar(bar: ProgressBar, fill_color: Color) -> void:
	bar.add_theme_stylebox_override("background", box(Color(0, 0, 0, 0.35), 12, 0, Color.TRANSPARENT, 0.0))
	bar.add_theme_stylebox_override("fill", box(fill_color, 12, 0, Color.TRANSPARENT, 0.0))


static func style_line_edit(edit: LineEdit, font_size: int = 34) -> void:
	edit.add_theme_stylebox_override("normal", box(PAPER, 18, 4, INK, 16.0))
	edit.add_theme_stylebox_override("focus", box(PAPER, 18, 5, ACCENT, 16.0))
	edit.add_theme_font_size_override("font_size", font_size)
	edit.add_theme_color_override("font_color", INK)
	edit.add_theme_color_override("caret_color", INK)
	edit.add_theme_color_override("font_placeholder_color", Color(INK, 0.4))
