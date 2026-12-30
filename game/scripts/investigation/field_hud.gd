## Telas da investigação por cima da HUD: teclas da bancada, lista de escolha,
## conversa, visor da câmera e a foto que sai dela.
extends CanvasLayer

const UI := preload("res://scripts/ui_theme.gd")

var _base: Control
var _keys: HBoxContainer
var _list: VBoxContainer
var _list_box: PanelContainer
var _talk: VBoxContainer
var _tag: Label
var _finder: Control
var _print: PanelContainer
var _picture: TextureRect
var _print_tween: Tween
var _keys_shown := []
var _topics_shown := []


func _ready() -> void:
	layer = 4
	_base = Control.new()
	_base.theme = UI.shared()
	_base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_base)
	_base.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_finder = Control.new()
	_finder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_base.add_child(_finder)
	_finder.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_finder.draw.connect(_draw_finder)
	_finder.hide()
	_keys = HBoxContainer.new()
	_keys.alignment = BoxContainer.ALIGNMENT_CENTER
	_keys.add_theme_constant_override("separation", 22)
	_base.add_child(_keys)
	_keys.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_keys.offset_top = -56
	_keys.offset_bottom = -20
	_tag = UI.label(_base, "", 17, UI.PAPER, true)
	_tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tag.add_theme_color_override("font_outline_color", UI.NIGHT)
	_tag.add_theme_constant_override("outline_size", 5)
	_tag.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_tag.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_tag.offset_top = -168
	_tag.offset_bottom = -124
	_talk = VBoxContainer.new()
	_talk.add_theme_constant_override("separation", 7)
	_base.add_child(_talk)
	_talk.set_anchors_preset(Control.PRESET_CENTER_LEFT)
	_talk.position = Vector2(40, 250)
	_talk.custom_minimum_size.x = 290
	_talk.hide()
	_list_box = PanelContainer.new()
	_list_box.add_theme_stylebox_override(&"panel", UI.box(UI.PAPER, UI.INK, 16, 14))
	_base.add_child(_list_box)
	_list_box.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	_list = VBoxContainer.new()
	_list.custom_minimum_size.x = 300
	_list.add_theme_constant_override("separation", 6)
	_list_box.add_child(_list)
	_list_box.hide()
	_print = PanelContainer.new()
	var paper := UI.box(Color("#e9e4d6"), Color("#b8b09c"), 10, 10)
	paper.content_margin_bottom = 38
	_print.add_theme_stylebox_override(&"panel", paper)
	_print.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_base.add_child(_print)
	_picture = TextureRect.new()
	_picture.custom_minimum_size = Vector2(300, 225)
	_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_print.add_child(_picture)
	_print.rotation = 0.05
	_print.hide()


## [[tecla, o que faz], …]
func show_keys(list: Array) -> void:
	if list == _keys_shown:
		return
	_keys_shown = list.duplicate(true)
	_clear(_keys)
	for pair: Array in list:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 7)
		_keys.add_child(row)
		var cap := PanelContainer.new()
		cap.add_theme_stylebox_override(&"panel", UI.box(Color(UI.NIGHT, 0.85), UI.PAPER, 9, 3))
		row.add_child(cap)
		UI.label(cap, pair[0], 14, UI.PAPER, true)
		var what := UI.label(row, pair[1], 14, UI.PAPER)
		what.add_theme_color_override("font_outline_color", UI.NIGHT)
		what.add_theme_constant_override("outline_size", 5)


func set_tag(text: String) -> void:
	_tag.text = text


func choosing() -> bool:
	return _list_box.visible


## Lista de papel no lado direito. options: [[texto, valor], …]
func choose(title: String, options: Array, picked: Callable) -> void:
	hide_print()
	_clear(_list)
	UI.label(_list, title, 17, UI.STAMP_RED, true)
	if options.is_empty():
		UI.label(_list, "Nada ainda.", 15)
	for option: Array in options:
		var button := UI.button(_list, option[0], func() -> void:
			close_list()
			picked.call(option[1]))
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	UI.button(_list, "Voltar", close_list)
	_list_box.show()
	_place_list.call_deferred()


func _place_list() -> void:
	_list_box.reset_size()
	var view := _base.size
	_list_box.position = Vector2(view.x - _list_box.size.x - 44, maxf(20, (view.y - _list_box.size.y) * 0.5))


func close_list() -> void:
	_list_box.hide()


## Assuntos: [[texto, valor], …]; o último valor "show" abre as provas.
func show_talk(topics: Array, picked: Callable) -> void:
	_talk.show()
	if topics == _topics_shown and _talk.get_child_count() > 0:
		return
	_topics_shown = topics.duplicate(true)
	_clear(_talk)
	for topic: Array in topics:
		var button := UI.button(_talk, topic[0], func() -> void: picked.call(topic[1]))
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		for state: String in ["normal", "hover", "pressed"]:
			button.add_theme_stylebox_override(state, UI.box(UI.PAPER if state != "normal" else UI.SLATE, UI.PAPER, 14, 9))
		button.add_theme_color_override("font_color", UI.PAPER)
		button.add_theme_color_override("font_hover_color", UI.INK)
		button.add_theme_color_override("font_pressed_color", UI.INK)
		button.add_theme_font_size_override("font_size", 17)


func close_talk() -> void:
	_talk.hide()
	_clear(_talk)
	_topics_shown = []


func show_finder(on: bool) -> void:
	_finder.visible = on


func hide_print() -> void:
	if _print_tween != null:
		_print_tween.kill()
	_print.hide()


func _draw_finder() -> void:
	var size := _finder.size
	var frame := Rect2(size * Vector2(0.16, 0.12), size * Vector2(0.68, 0.74))
	var shade := Color(0, 0, 0, 0.72)
	_finder.draw_rect(Rect2(0, 0, size.x, frame.position.y), shade)
	_finder.draw_rect(Rect2(0, frame.end.y, size.x, size.y - frame.end.y), shade)
	_finder.draw_rect(Rect2(0, frame.position.y, frame.position.x, frame.size.y), shade)
	_finder.draw_rect(Rect2(frame.end.x, frame.position.y, size.x - frame.end.x, frame.size.y), shade)
	var arm := 42.0
	for corner: Array in [[frame.position, Vector2(1, 1)], [Vector2(frame.end.x, frame.position.y), Vector2(-1, 1)],
			[Vector2(frame.position.x, frame.end.y), Vector2(1, -1)], [frame.end, Vector2(-1, -1)]]:
		_finder.draw_line(corner[0], corner[0] + Vector2(arm * corner[1].x, 0), UI.PAPER, 3.0)
		_finder.draw_line(corner[0], corner[0] + Vector2(0, arm * corner[1].y), UI.PAPER, 3.0)


## A foto sai, revela em 5 s; sem alvo, cai fora da mão.
func show_print(picture: Texture2D, kept: bool) -> void:
	if _print_tween != null:
		_print_tween.kill()
	_picture.texture = picture
	_picture.modulate = Color(0.05, 0.05, 0.05)
	_print.reset_size()
	var rest := Vector2(_base.size.x - 390, _base.size.y - 350)
	_print.position = rest + Vector2(0, 380)
	_print.rotation = 0.05
	_print.show()
	_print_tween = create_tween()
	_print_tween.tween_property(_print, "position", rest, 0.6).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_print_tween.tween_property(_picture, "modulate", Color.WHITE, 5.0)
	_print_tween.tween_interval(1.6)
	if kept:
		_print_tween.tween_property(_print, "position", rest + Vector2(420, 0), 0.45).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	else:
		_print_tween.tween_property(_print, "position", rest + Vector2(-60, 420), 0.8).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		_print_tween.parallel().tween_property(_print, "rotation", -0.9, 0.8)
	_print_tween.tween_callback(_print.hide)


func _clear(box: Container) -> void:
	for child in box.get_children():
		box.remove_child(child)
		child.queue_free()
