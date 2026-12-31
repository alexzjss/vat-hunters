## A tela do mundo aberto: a tecla da ação, o mapa de papel e o papel aberto na mão.
## Nada de velocímetro nem medidor: isso está no painel do carro.
extends CanvasLayer

const OpenWorld := preload("res://scripts/world/open_world.gd")
const KeyPrompt := preload("res://scripts/ui/key_prompt.gd")
const PaperMap := preload("res://scripts/car/paper_map.gd")
const Art := preload("res://scripts/world/art.gd")

var world: OpenWorld
var map: PaperMap
var prompt: KeyPrompt
var _sheet: Control
var _title: Label
var _body: Label


func build(on: OpenWorld) -> void:
	world = on
	map = PaperMap.new()
	map.hide()
	add_child(map)
	prompt = KeyPrompt.new()
	prompt.hide()
	add_child(prompt)
	prompt.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	prompt.offset_left = -95
	prompt.offset_right = 95
	prompt.offset_top = -104
	prompt.offset_bottom = -38
	_build_sheet()
	map.stroke_drawn.connect(world.share_stroke)
	map.erased_at.connect(world.share_rub)
	world.paper_opened.connect(open_paper)
	world.state_changed.connect(refresh)
	refresh()


func _build_sheet() -> void:
	_sheet = Control.new()
	_sheet.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sheet.hide()
	add_child(_sheet)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.45)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sheet.add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var paper := PanelContainer.new()
	var look := StyleBoxTexture.new()
	look.texture = Art.texture("res://assets/ui/car/paper.png")
	look.modulate_color = Color("#dccfae")
	look.set_content_margin_all(44)
	paper.add_theme_stylebox_override("panel", look)
	_sheet.add_child(paper)
	paper.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	paper.custom_minimum_size = Vector2(520, 380)
	paper.grow_horizontal = Control.GROW_DIRECTION_BOTH
	paper.grow_vertical = Control.GROW_DIRECTION_BOTH
	paper.rotation = -0.012
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 18)
	paper.add_child(column)
	_title = Label.new()
	_title.add_theme_font_size_override("font_size", 24)
	_title.add_theme_color_override("font_color", Color("#3a2a1c"))
	column.add_child(_title)
	_body = Label.new()
	_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body.custom_minimum_size.x = 430
	_body.add_theme_font_size_override("font_size", 18)
	_body.add_theme_constant_override("line_spacing", 5)
	_body.add_theme_color_override("font_color", Color("#2a211a"))
	column.add_child(_body)


func refresh() -> void:
	for id: String in world.visited:
		map.visited[id] = true
	map.strokes.assign(world.strokes)
	map.queue_redraw()


func open_paper(title: String, text: String) -> void:
	_title.text = title
	_body.text = text
	_sheet.show()
	world.busy = true


func close() -> bool:
	if _sheet.visible:
		_sheet.hide()
		world.busy = false
		return true
	if map.visible:
		toggle_map()
		return true
	return false


func toggle_map() -> void:
	if not map.visible and (not world.can_open_map() or _sheet.visible):
		return
	map.visible = not map.visible
	world.busy = map.visible
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if map.visible else Input.MOUSE_MODE_CAPTURED


func _process(delta: float) -> void:
	if world == null or world.car == null:
		return
	var stick := Input.get_vector("look_left", "look_right", "look_up", "look_down")
	if stick.length() > 0.02 and not world.busy:
		world.look(stick * delta * 2.2)
	var text: String = world.offer.get("text", "")
	if text == "" or not prompt.read(text, world.hold_progress):
		prompt.hide()
	if map.visible and not world.can_open_map():
		toggle_map()


func _unhandled_input(event: InputEvent) -> void:
	if world == null or world.car == null:
		return
	if _sheet.visible and (event.is_action_pressed("interact") or event.is_action_pressed("ui_cancel")):
		close()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("paper_map"):
		toggle_map()
	elif event.is_action_pressed("ui_cancel"):
		if not close():
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif event is InputEventMouseButton and event.pressed and not map.visible:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
