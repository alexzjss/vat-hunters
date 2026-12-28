extends RefCounted

## Placas de rodovia: o visual das opções e painéis do menu.

const GREEN := Color("#15503A")
const GREEN_LIT := Color("#22764F")
const WHITE := Color("#ECEBDD")
const AMBER := Color("#FFC45C")

static var _type: SystemFont


static func font() -> SystemFont:
	if _type == null:
		_type = SystemFont.new()
		_type.font_names = PackedStringArray([
			"Bahnschrift", "Roboto Condensed", "Arial Narrow", "Liberation Sans Narrow", "DejaVu Sans", "sans-serif",
		])
		_type.font_stretch = 85
		_type.font_weight = 700
		_type.allow_system_fallback = true
	return _type


static func plate(fill: Color, edge: Color, border := 3, pad_x := 22, pad_y := 10) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = edge
	style.set_border_width_all(border)
	style.set_corner_radius_all(10)
	style.content_margin_left = pad_x
	style.content_margin_right = pad_x
	style.content_margin_top = pad_y
	style.content_margin_bottom = pad_y
	# O filete verde por fora da borda branca é o que faz parecer placa.
	style.shadow_color = fill
	style.shadow_size = 4
	return style


static func text(parent: Control, value: String, size_px: int, tint := WHITE) -> Label:
	var item := Label.new()
	item.text = value
	item.add_theme_font_override("font", font())
	item.add_theme_font_size_override("font_size", size_px)
	item.add_theme_color_override("font_color", tint)
	item.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(item)
	return item


static func button(parent: Control, value: String, callback: Callable, size_px := 28, width := 0) -> Button:
	var item := Button.new()
	item.text = value
	item.alignment = HORIZONTAL_ALIGNMENT_LEFT
	item.custom_minimum_size.x = width
	item.add_theme_font_override("font", font())
	item.add_theme_font_size_override("font_size", size_px)
	for role in ["font_color", "font_pressed_color"]:
		item.add_theme_color_override(role, WHITE)
	for role in ["font_hover_color", "font_focus_color", "font_hover_pressed_color"]:
		item.add_theme_color_override(role, Color.WHITE)
	var rest := plate(GREEN, Color(WHITE, 0.75))
	var lit := plate(GREEN_LIT, AMBER, 4)
	item.add_theme_stylebox_override("normal", rest)
	item.add_theme_stylebox_override("hover", lit)
	item.add_theme_stylebox_override("pressed", lit)
	item.add_theme_stylebox_override("focus", plate(Color.TRANSPARENT, AMBER, 4))
	item.mouse_entered.connect(item.grab_focus)
	item.pressed.connect(callback)
	parent.add_child(item)
	return item
