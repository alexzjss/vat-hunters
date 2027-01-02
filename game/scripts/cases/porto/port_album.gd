## Duas imagens lado a lado: a foto de hoje e o retrato de estúdio. O jogo só as põe na mesma
## página; achar a diferença é de quem olha. Serve também para ver um quadro da parede de perto.
extends CanvasLayer

const UI := preload("res://scripts/ui_theme.gd")
const Map := preload("res://scripts/cases/porto/port_map.gd")
const Townsfolk := preload("res://scripts/creatures/townsfolk.gd")
const SIZE := Vector2i(420, 540)

signal closed

var showing := ""
## Pessoa -> foto de hoje, tirada neste computador.
var today: Dictionary = {}
var _base: Control
var _row: HBoxContainer
var _view: SubViewport
var _eye: Camera3D


func _ready() -> void:
	layer = 5
	_base = Control.new()
	_base.theme = UI.shared()
	add_child(_base)
	_base.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dark := ColorRect.new()
	dark.color = Color(UI.NIGHT, 0.82)
	dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_base.add_child(dark)
	dark.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_row = HBoxContainer.new()
	_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_row.add_theme_constant_override("separation", 54)
	_base.add_child(_row)
	_row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_base.hide()
	_view = SubViewport.new()
	_view.size = SIZE
	_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_view.world_3d = get_viewport().world_3d
	add_child(_view)
	_eye = Camera3D.new()
	_eye.fov = 34.0
	_eye.cull_mask &= ~(1 << 1)
	_view.add_child(_eye)
	var flash := OmniLight3D.new()
	flash.light_energy = 0.55
	flash.omni_range = 5.0
	flash.light_color = Color("#eef2ff")
	flash.position = Vector3(0.2, 0.25, 0)
	flash.name = "Flash"
	flash.hide()
	_eye.add_child(flash)


## A foto de perto, sempre de frente: o enquadramento de quem clicou não decide o caso.
func take(who: String, person: Node3D, tall: float) -> void:
	if DisplayServer.get_name() == "headless":
		today[who] = null
		return
	var front := -person.global_basis.z.normalized()
	var face := person.global_position + Vector3.UP * (tall - 0.3)
	_eye.look_at_from_position(face + front * 1.25, face + Vector3.DOWN * 0.01)
	var flash: OmniLight3D = _eye.get_node("Flash")
	flash.show()
	_view.render_target_update_mode = SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	flash.hide()
	var image := _view.get_texture().get_image()
	if image != null:
		today[who] = ImageTexture.create_from_image(image)


## `pages`: [[textura, legenda, invertida], …]; textura nula fica em branco.
func show_pages(key: String, pages: Array) -> void:
	for child in _row.get_children():
		_row.remove_child(child)
		child.queue_free()
	for page: Array in pages:
		var card := PanelContainer.new()
		card.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var paper := UI.box(Color("#e9e4d6"), Color("#b8b09c"), 14, 14)
		card.add_theme_stylebox_override(&"panel", paper)
		_row.add_child(card)
		var column := VBoxContainer.new()
		column.add_theme_constant_override("separation", 10)
		card.add_child(column)
		var picture := TextureRect.new()
		picture.custom_minimum_size = Vector2(SIZE) * 0.95
		picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		picture.texture = page[0]
		picture.flip_h = page[2]
		if page[0] == null:
			picture.texture = PlaceholderTexture2D.new()
			picture.modulate = Color(0.25, 0.23, 0.2)
		column.add_child(picture)
		var caption := UI.label(column, page[1], 18, UI.INK, true)
		caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	showing = key
	_base.show()


func close() -> void:
	if showing != "":
		showing = ""
		_base.hide()
		closed.emit()
