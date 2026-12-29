extends RefCounted

## Tema "Dossiê de Campo Federal": pasta kraft, fichas de arquivo, tinta e carimbos
## sobre uma noite azul-ardósia com âmbar pontual.

const NIGHT := Color("#070B10")
const SLATE := Color("#0D131A")
const PAPER := Color("#E6DCC3")
const PAPER_DARK := Color("#D3C4A2")
const KRAFT := Color("#A8865A")
const KRAFT_DARK := Color("#6F5536")
const INK := Color("#241C13")
const FADED_INK := Color("#403221")
const STAMP_RED := Color("#8F2D2D")
const STAMP_BLUE := Color("#2F4A66")
const MUTED := Color("#A8B6C3")
const AMBER := Color("#C89B54")
const LIGHT_AMBER := Color("#E0B978")

static var _theme: Theme
static var _type: SystemFont


## Máquina de escrever: a fonte de todo o dossiê.
static func title_font() -> SystemFont:
	if _type == null:
		_type = SystemFont.new()
		_type.font_names = PackedStringArray([
			"Courier Prime", "Courier New", "Courier", "Liberation Mono", "DejaVu Sans Mono", "monospace",
		])
		_type.allow_system_fallback = true
	return _type


static func shared() -> Theme:
	if _theme != null:
		return _theme
	_theme = Theme.new()
	_theme.default_font = title_font()
	_theme.default_font_size = 15
	_theme.set_color("font_color", "Label", INK)
	_theme.set_stylebox("panel", "PanelContainer", StyleBoxEmpty.new())
	_theme.set_stylebox("separator", "HSeparator", rule(Color(INK, 0.35)))
	_theme.set_constant("separation", "HSeparator", 6)
	_button_type("Button", Color(PAPER, 0.55), Color(INK, 0.55), INK)
	_button_type("PrimaryButton", INK, INK, PAPER)
	_button_type("DangerButton", STAMP_RED, STAMP_RED.darkened(0.3), PAPER)
	var focus := box(Color.TRANSPARENT, STAMP_RED)
	focus.set_border_width_all(2)
	focus.set_expand_margin_all(3.0)
	for type in ["Button", "LineEdit", "TabContainer", "TabBar"]:
		_theme.set_stylebox("focus", type, focus)
	_theme.set_stylebox("normal", "LineEdit", underline(Color("#F4ECD6B0"), INK))
	_theme.set_stylebox("read_only", "LineEdit", underline(Color("#F4ECD6"), STAMP_RED))
	_theme.set_color("font_color", "LineEdit", INK)
	_theme.set_color("font_uneditable_color", "LineEdit", STAMP_RED)
	_theme.set_color("font_placeholder_color", "LineEdit", Color(FADED_INK, 0.8))
	_theme.set_color("caret_color", "LineEdit", INK)
	_theme.set_color("selection_color", "LineEdit", Color(AMBER, 0.45))
	_theme.set_stylebox("panel", "TabContainer", box(Color("#F4ECD650"), Color(INK, 0.4), 12, 10))
	_theme.set_stylebox("tab_selected", "TabContainer", tab(Color("#F1E7CC"), INK))
	_theme.set_stylebox("tab_unselected", "TabContainer", tab(KRAFT.lightened(0.08), KRAFT_DARK))
	_theme.set_stylebox("tab_hovered", "TabContainer", tab(KRAFT.lightened(0.25), KRAFT_DARK))
	_theme.set_stylebox("tabbar_background", "TabContainer", StyleBoxEmpty.new())
	_theme.set_color("font_selected_color", "TabContainer", INK)
	_theme.set_color("font_unselected_color", "TabContainer", INK)
	_theme.set_color("font_hovered_color", "TabContainer", INK)
	_theme.set_stylebox("slider", "HSlider", track(Color(INK, 0.35), 3.0))
	_theme.set_stylebox("grabber_area", "HSlider", track(INK, 3.0))
	_theme.set_stylebox("grabber_area_highlight", "HSlider", track(STAMP_RED, 4.0))
	_theme.set_icon("grabber", "HSlider", _tick(INK))
	_theme.set_icon("grabber_highlight", "HSlider", _tick(STAMP_RED))
	_theme.set_stylebox("scroll", "VScrollBar", track(Color(INK, 0.1), 4.0))
	_theme.set_stylebox("grabber", "VScrollBar", box(Color(INK, 0.4), Color.TRANSPARENT, 3, 3))
	_theme.set_stylebox("panel", "TooltipPanel", box(PAPER, INK, 8, 5))
	_theme.set_color("font_color", "TooltipLabel", INK)
	return _theme


static func _button_type(type: String, fill: Color, edge: Color, text_color: Color) -> void:
	if type != "Button":
		_theme.set_type_variation(type, "Button")
	_theme.set_stylebox("normal", type, box(fill, edge, 14, 7))
	_theme.set_stylebox("hover", type, box(fill.lerp(AMBER, 0.30), STAMP_RED, 14, 7))
	_theme.set_stylebox("pressed", type, box(fill.lerp(KRAFT_DARK, 0.35), STAMP_RED, 14, 7))
	_theme.set_stylebox("disabled", type, box(Color(fill, fill.a * 0.35), Color(edge, 0.25), 14, 7))
	for role in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		_theme.set_color(role, type, text_color)
	_theme.set_color("font_disabled_color", type, Color(text_color, 0.5))


static func box(fill: Color, edge := Color.TRANSPARENT, pad_x := 0, pad_y := 0) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = edge
	style.set_border_width_all(0 if edge.a == 0.0 else 1)
	style.set_corner_radius_all(2)
	style.content_margin_left = float(pad_x)
	style.content_margin_right = float(pad_x)
	style.content_margin_top = float(pad_y)
	style.content_margin_bottom = float(pad_y)
	return style


## Aba de pasta: cantos arredondados só em cima.
static func tab(fill: Color, edge: Color) -> StyleBoxFlat:
	var style := box(fill, edge, 16, 6)
	style.corner_radius_top_left = 9
	style.corner_radius_top_right = 9
	style.corner_radius_bottom_left = 0
	style.corner_radius_bottom_right = 0
	style.border_width_bottom = 0
	return style


## Linha de formulário preenchida à máquina.
static func underline(fill: Color, edge: Color) -> StyleBoxFlat:
	var style := box(fill, edge, 9, 6)
	style.set_border_width_all(0)
	style.border_width_bottom = 2
	return style


static func rule(color: Color) -> StyleBoxLine:
	var style := StyleBoxLine.new()
	style.color = color
	style.thickness = 1
	return style


static func track(color: Color, height: float) -> StyleBoxFlat:
	var style := box(color)
	style.set_content_margin_all(0.0)
	style.content_margin_top = height * 0.5
	style.content_margin_bottom = height * 0.5
	return style


static func _tick(color: Color) -> ImageTexture:
	var source := Image.create_empty(7, 18, false, Image.FORMAT_RGBA8)
	source.fill(color)
	return ImageTexture.create_from_image(source)


static func label(parent: Control, value: String, size_px := 15, tint := INK, bold := false) -> Label:
	var item := Label.new()
	item.text = value
	item.add_theme_font_size_override("font_size", size_px)
	item.add_theme_color_override("font_color", tint)
	if bold:
		# Segunda passada da fita: engrossa o tipo sem depender de uma fonte bold instalada.
		item.add_theme_constant_override("outline_size", 1)
		item.add_theme_color_override("font_outline_color", Color(tint, 0.75))
	item.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(item)
	return item


static func button(parent: Control, value: String, callback: Callable, variant := &"Button") -> Button:
	var item := Button.new()
	item.text = value
	item.theme_type_variation = variant
	item.pressed.connect(callback)
	parent.add_child(item)
	return item


static func stack(parent: Control, spacing := 10) -> VBoxContainer:
	var item := VBoxContainer.new()
	item.mouse_filter = Control.MOUSE_FILTER_IGNORE
	item.add_theme_constant_override("separation", spacing)
	parent.add_child(item)
	return item


static func row(parent: Control, spacing := 10) -> HBoxContainer:
	var item := HBoxContainer.new()
	item.mouse_filter = Control.MOUSE_FILTER_IGNORE
	item.add_theme_constant_override("separation", spacing)
	parent.add_child(item)
	return item
