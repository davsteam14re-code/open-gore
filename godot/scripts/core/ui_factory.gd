class_name UIFactory
extends RefCounted
## Tema e widgets compartilhados por todos os menus/HUD.
## Visual: dark glass com acento vermelho-laranja, tipografia grande e legivel.

const ACCENT := Color("ff5a3c")
const ACCENT_DARK := Color("a3251c")
const BG := Color("0b0a0e")
const PANEL_BG := Color(0.055, 0.05, 0.065, 0.92)
const PANEL_SOFT := Color(0.09, 0.085, 0.1, 0.85)
const TEXT := Color("ece6e0")
const MUTED := Color("9a929a")
const DANGER := Color("d94040")
const GOOD := Color("5fbf8a")


static func build_theme() -> Theme:
	var t := Theme.new()
	t.default_font_size = 17

	t.set_color("font_color", "Label", TEXT)

	# Buttons ------------------------------------------------------------
	t.set_stylebox("normal", "Button", _sb(Color(0.10, 0.095, 0.115, 0.82), Color(1, 1, 1, 0.07), 8, 1, 14))
	t.set_stylebox("hover", "Button", _sb(Color(0.30, 0.09, 0.06, 0.9), ACCENT, 8, 1, 14))
	t.set_stylebox("pressed", "Button", _sb(Color(0.45, 0.11, 0.07, 0.95), ACCENT, 8, 1, 14))
	t.set_stylebox("disabled", "Button", _sb(Color(0.08, 0.08, 0.09, 0.6), Color(1, 1, 1, 0.04), 8, 1, 14))
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	t.set_color("font_color", "Button", TEXT)
	t.set_color("font_hover_color", "Button", Color.WHITE)
	t.set_color("font_pressed_color", "Button", Color.WHITE)
	t.set_color("font_disabled_color", "Button", MUTED)
	t.set_font_size("font_size", "Button", 19)
	t.set_constant("outline_size", "Button", 0)

	# Panels -------------------------------------------------------------
	t.set_stylebox("panel", "PanelContainer", _sb(PANEL_BG, Color(1, 1, 1, 0.08), 12, 1, 18))

	# Line edits ---------------------------------------------------------
	t.set_stylebox("normal", "LineEdit", _sb(Color(0.06, 0.06, 0.07, 0.9), Color(1, 1, 1, 0.08), 6, 1, 10))
	t.set_color("font_color", "LineEdit", TEXT)
	t.set_color("caret_color", "LineEdit", ACCENT)

	# Sliders ------------------------------------------------------------
	var track := _sb(Color(0.16, 0.15, 0.17, 1.0), Color(1, 1, 1, 0.05), 3, 0, 0)
	track.content_margin_top = 3.0
	track.content_margin_bottom = 3.0
	t.set_stylebox("slider", "HSlider", track)
	var fill := _sb(ACCENT, ACCENT, 3, 0, 0)
	fill.content_margin_top = 3.0
	fill.content_margin_bottom = 3.0
	t.set_stylebox("grabber_area", "HSlider", fill)
	t.set_stylebox("grabber_area_highlight", "HSlider", fill)

	# Progress bars ------------------------------------------------------
	t.set_stylebox("background", "ProgressBar", _sb(Color(0.12, 0.11, 0.13, 1), Color(0, 0, 0, 0), 4, 0, 0))
	t.set_stylebox("fill", "ProgressBar", _sb(ACCENT, ACCENT, 4, 0, 0))
	t.set_color("font_color", "ProgressBar", TEXT)

	# Check boxes ---------------------------------------------------------
	t.set_color("font_color", "CheckButton", TEXT)
	t.set_color("font_hover_color", "CheckButton", Color.WHITE)

	# Option buttons -------------------------------------------------------
	t.set_stylebox("normal", "OptionButton", _sb(Color(0.10, 0.095, 0.115, 0.82), Color(1, 1, 1, 0.07), 8, 1, 12))
	t.set_stylebox("hover", "OptionButton", _sb(Color(0.30, 0.09, 0.06, 0.9), ACCENT, 8, 1, 12))
	t.set_stylebox("pressed", "OptionButton", _sb(Color(0.45, 0.11, 0.07, 0.95), ACCENT, 8, 1, 12))
	t.set_color("font_color", "OptionButton", TEXT)
	t.set_font_size("font_size", "OptionButton", 17)

	# Scroll containers ----------------------------------------------------
	t.set_stylebox("panel", "ScrollContainer", StyleBoxEmpty.new())

	return t


static func _sb(bg: Color, border: Color, radius: int, border_w: int, margin: int) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(radius)
	sb.set_content_margin_all(margin)
	sb.anti_aliasing = true
	return sb


# ------------------------------------------------------------------ widgets

static func button(text: String, min_w: float = 0.0) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_ALL
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.custom_minimum_size = Vector2(min_w, 46)
	return b


static func label(text: String, size: int = 17, color: Color = TEXT) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l


static func title(text: String, size: int = 54) -> Label:
	var l := label(text.to_upper(), size, TEXT)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.6))
	l.add_theme_constant_override("shadow_offset_x", 0)
	l.add_theme_constant_override("shadow_offset_y", 3)
	l.add_theme_constant_override("shadow_outline_size", 10)
	return l


static func accent_label(text: String, size: int = 14) -> Label:
	var l := label(text.to_upper(), size, ACCENT)
	return l


static func panel(margin: int = 18) -> PanelContainer:
	var p := PanelContainer.new()
	if margin != 18:
		var sb: StyleBoxFlat = build_theme().get_stylebox("panel", "PanelContainer").duplicate()
		sb.set_content_margin_all(margin)
		p.add_theme_stylebox_override("panel", sb)
	return p


static func separator(height: float = 14.0) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(0, height)
	return c


static func hseparator(width: float = 14.0) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(width, 0)
	return c


static func hline(color: Color = Color(1, 1, 1, 0.08)) -> ColorRect:
	var r := ColorRect.new()
	r.color = color
	r.custom_minimum_size = Vector2(0, 1)
	return r


static func slider(value: float, min_v: float, max_v: float, step: float = 0.01) -> HSlider:
	var s := HSlider.new()
	s.min_value = min_v
	s.max_value = max_v
	s.step = step
	s.value = value
	s.custom_minimum_size = Vector2(120, 28)
	return s


static func check(text: String, pressed: bool) -> CheckButton:
	var c := CheckButton.new()
	c.text = text
	c.button_pressed = pressed
	return c


static func option(items: Array, selected: int = 0) -> OptionButton:
	var o := OptionButton.new()
	for it in items:
		o.add_item(str(it))
	if selected >= 0 and selected < items.size():
		o.select(selected)
	return o


static func stat_bar(label_text: String, value: float, max_value: float, color: Color = ACCENT) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	var l := label(label_text, 14, MUTED)
	l.custom_minimum_size = Vector2(90, 0)
	row.add_child(l)
	var bar := ProgressBar.new()
	bar.max_value = max_value
	bar.value = value
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(180, 12)
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var sb := StyleBoxFlat.new()
	sb.bg_color = color
	sb.set_corner_radius_all(4)
	bar.add_theme_stylebox_override("fill", sb)
	row.add_child(bar)
	return row
