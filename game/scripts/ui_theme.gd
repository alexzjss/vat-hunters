extends RefCounted

const SLATE := Color("#0D131A")
const METAL := Color("#121A24")
const RAISED := Color("#182330")
const BORDER := Color("#344657")
const PAPER := Color("#D8D2C5")
const INK := Color("#22221F")
const MUTED := Color("#A8B6C3")
const AMBER := Color("#C89B54")
const LIGHT_AMBER := Color("#E0B978")
const CRIMSON := Color("#8F2D2D")

static var _theme: Theme
static var _serif: SystemFont


static func title_font() -> SystemFont:
	if _serif == null:
		_serif = SystemFont.new()
		_serif.font_names = PackedStringArray(["Courier Prime", "Liberation Mono", "DejaVu Serif", "Georgia", "serif"])
	return _serif


static func shared() -> Theme:
	if _theme != null:
		return _theme
	_theme = Theme.new()
	var sans := SystemFont.new()
	sans.font_names = PackedStringArray(["Barlow Condensed", "DejaVu Sans Condensed", "Liberation Sans", "Arial", "sans-serif"])
	_theme.default_font = sans
	_theme.default_font_size = 16
	_theme.set_color("font_color", "Label", PAPER)
	_theme.set_stylebox("panel", "PanelContainer", box(METAL, BORDER, 20, 16))
	_theme.set_type_variation("Paper", "PanelContainer")
	_theme.set_stylebox("panel", "Paper", box(PAPER, AMBER, 18, 14))
	_theme.set_stylebox("separator", "HSeparator", box(BORDER))
	_theme.set_constant("separation", "HSeparator", 1)
	for type in ["Button", "PrimaryButton", "DangerButton"]:
		if type != "Button":
			_theme.set_type_variation(type, "Button")
		var fill := AMBER if type == "PrimaryButton" else CRIMSON if type == "DangerButton" else RAISED
		var edge := fill if type != "Button" else BORDER
		var text_color := SLATE if type == "PrimaryButton" else PAPER
		for state in ["normal", "hover", "pressed"]:
			var surface := fill.lightened(0.12) if state == "hover" else fill.darkened(0.09) if state == "pressed" else fill
			_theme.set_stylebox(state, type, box(surface, edge, 14, 8))
		for role in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
			_theme.set_color(role, type, text_color)
	var focus := box(Color.TRANSPARENT, LIGHT_AMBER)
	focus.set_border_width_all(2)
	_theme.set_stylebox("focus", "Button", focus)
	_theme.set_stylebox("focus", "LineEdit", focus)
	_theme.set_stylebox("focus", "TabContainer", focus)
	_theme.set_stylebox("normal", "LineEdit", box(SLATE, BORDER, 10, 8))
	_theme.set_stylebox("read_only", "LineEdit", box(SLATE, AMBER, 10, 8))
	_theme.set_color("font_color", "LineEdit", PAPER)
	_theme.set_color("font_uneditable_color", "LineEdit", LIGHT_AMBER)
	_theme.set_color("font_placeholder_color", "LineEdit", MUTED)
	_theme.set_stylebox("panel", "TabContainer", box(METAL, BORDER, 14, 12))
	_theme.set_stylebox("tab_selected", "TabContainer", box(RAISED, AMBER, 13, 7))
	_theme.set_stylebox("tab_unselected", "TabContainer", box(SLATE, BORDER, 13, 7))
	_theme.set_stylebox("tab_hovered", "TabContainer", box(RAISED, LIGHT_AMBER, 13, 7))
	_theme.set_color("font_selected_color", "TabContainer", LIGHT_AMBER)
	_theme.set_color("font_unselected_color", "TabContainer", MUTED)
	_theme.set_color("font_hovered_color", "TabContainer", PAPER)
	_theme.set_stylebox("slider", "HSlider", track(BORDER, 4.0))
	_theme.set_stylebox("grabber_area", "HSlider", track(AMBER, 4.0))
	_theme.set_stylebox("grabber_area_highlight", "HSlider", track(LIGHT_AMBER, 6.0))
	_theme.set_icon("grabber", "HSlider", _tick(AMBER))
	_theme.set_icon("grabber_highlight", "HSlider", _tick(LIGHT_AMBER))
	_theme.set_stylebox("background", "ProgressBar", track(BORDER, 5.0))
	_theme.set_stylebox("fill", "ProgressBar", track(AMBER, 5.0))
	return _theme


static func box(fill: Color, edge := Color.TRANSPARENT, pad_x := 0, pad_y := 0) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = edge
	style.set_border_width_all(0 if edge.a == 0.0 else 1)
	style.set_corner_radius_all(3)
	style.content_margin_left = float(pad_x)
	style.content_margin_right = float(pad_x)
	style.content_margin_top = float(pad_y)
	style.content_margin_bottom = float(pad_y)
	return style


static func track(color: Color, height: float) -> StyleBoxFlat:
	var style := box(color)
	style.set_content_margin_all(0.0)
	style.content_margin_top = height * 0.5
	style.content_margin_bottom = height * 0.5
	return style


static func _tick(color: Color) -> ImageTexture:
	var source := Image.create_empty(8, 16, false, Image.FORMAT_RGBA8)
	source.fill(color)
	return ImageTexture.create_from_image(source)


static func label(parent: Control, value: String, size_px := 16, tint := PAPER, serif := false) -> Label:
	var item := Label.new()
	item.text = value
	item.add_theme_font_size_override("font_size", size_px)
	item.add_theme_color_override("font_color", tint)
	if serif:
		item.add_theme_font_override("font", title_font())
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
	item.add_theme_constant_override("separation", spacing)
	parent.add_child(item)
	return item
