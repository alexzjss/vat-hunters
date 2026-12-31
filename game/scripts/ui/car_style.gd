extends RefCounted

## O acabamento dos aparelhos do carro: metal, madeira, teclas cromadas e fita de rotulador.

const Sign := preload("res://scripts/ui/road_sign.gd")
const Art := preload("res://scripts/world/art.gd")

const INK := Color("#14120e")
const AMBER := Color("#FFB347")
const TAPE_INK := Color("#EDE9DA")


static func texture(name: String) -> Texture2D:
	return Art.texture("res://assets/ui/car/%s.png" % name)


static func skin(name: String, border := 9, pad_x := 16, pad_y := 8) -> StyleBoxTexture:
	var style := StyleBoxTexture.new()
	style.texture = texture(name)
	style.set_texture_margin_all(border)
	style.content_margin_left = pad_x
	style.content_margin_right = pad_x
	style.content_margin_top = pad_y
	style.content_margin_bottom = pad_y
	return style


## Tecla cromada com a letra gravada.
static func key(parent: Control, value: String, callback: Callable, size_px := 22, width := 0) -> Button:
	var item := Button.new()
	item.text = value
	item.custom_minimum_size.x = width
	item.add_theme_font_override("font", Sign.font())
	item.add_theme_font_size_override("font_size", size_px)
	for role in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		item.add_theme_color_override(role, INK)
	item.add_theme_stylebox_override("normal", skin("key"))
	item.add_theme_stylebox_override("hover", skin("key_lit"))
	item.add_theme_stylebox_override("pressed", skin("key_down"))
	item.add_theme_stylebox_override("focus", Sign.plate(Color.TRANSPARENT, AMBER, 3))
	item.mouse_entered.connect(item.grab_focus)
	item.pressed.connect(callback)
	parent.add_child(item)
	return item


## Etiqueta de fita colada no aparelho.
static func tape(parent: Control, value: String, size_px := 18) -> Label:
	var label := Sign.text(parent, value.to_upper(), size_px, TAPE_INK)
	label.add_theme_stylebox_override("normal", skin("tape", 6, 10, 2))
	label.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	return label


## Visor de vidro escuro com luz âmbar por trás.
static func window(field: LineEdit, size_px: int) -> void:
	field.alignment = HORIZONTAL_ALIGNMENT_CENTER
	field.add_theme_font_override("font", Sign.font())
	field.add_theme_font_size_override("font_size", size_px)
	for role in ["font_color", "font_uneditable_color", "caret_color"]:
		field.add_theme_color_override(role, AMBER)
	field.add_theme_color_override("font_placeholder_color", Color(AMBER, 0.45))
	var glass := Sign.plate(Color("#140e06"), Color("#9a9c9a"), 3, 12, 4)
	glass.shadow_size = 0
	field.add_theme_stylebox_override("normal", glass)
	field.add_theme_stylebox_override("read_only", glass)
	field.add_theme_stylebox_override("focus", Sign.plate(Color.TRANSPARENT, AMBER, 3))
