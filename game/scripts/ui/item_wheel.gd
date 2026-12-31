extends Control

## Roda de equipamento: segurar [Q], mover o mouse e soltar. Cada item é uma
## etiqueta de evidência presa ao redor da mira; fora disso nada fica na tela.

const UI := preload("res://scripts/ui_theme.gd")
const ItemPreview := preload("res://scripts/ui_item_preview.gd")

const NAMES := [
	"Leitor EMF", "Espingarda de sal", "Barra de ferro", "Sal ritual", "Gasolina e isqueiro",
	"Lanterna", "Lanterna UV", "Giz ritual", "Sinalizador", "Gravador de fita",
	"Pistola sinalizadora", "Coquetel incendiário",
	"Arma de choque", "Cabo de força", "Fusíveis",
	"Lâmina de prata", "Câmera instantânea", "Foice",
	"Termômetro", "Kit de amostras", "Armadilhas de vigília", "Isqueiro",
]
const EMPTY_HINT := "Mãos vazias.\nPeguem os itens no porta-malas."
const TAG_SIZE := Vector2(138, 104)
const DEADZONE := 26.0
const REACH := 90.0

## Cada entrada: {"slot": int, "note": String}.
var entries: Array = []
var selected := -1
var current_slot := 0
var _pointer := Vector2.ZERO
var _tags: Array[Control] = []
var _previews: Dictionary = {}
var _name: Label
var _note: Label
var _hint: Label


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_name = UI.label(self, "", 19, UI.PAPER, true)
	_note = UI.label(self, "", 14, UI.LIGHT_AMBER)
	_hint = UI.label(self, "", 12, UI.MUTED)
	for text: Label in [_name, _note, _hint]:
		text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		text.add_theme_color_override("font_shadow_color", UI.NIGHT)
		text.add_theme_constant_override("shadow_offset_y", 2)
	hide()


func open(list: Array, current: int) -> void:
	entries = list
	current_slot = current
	selected = -1
	for i in range(entries.size()):
		if entries[i].slot == current:
			selected = i
	_pointer = Vector2.ZERO
	_rebuild()
	show()


## Acumula o movimento do mouse capturado e escolhe o setor apontado.
func point(motion: Vector2) -> void:
	if entries.is_empty():
		return
	_pointer = (_pointer + motion).limit_length(REACH)
	if _pointer.length() < DEADZONE:
		return
	var turn := fposmod(_pointer.angle() + PI * 0.5 + PI / entries.size(), TAU)
	var index := int(turn / TAU * entries.size()) % entries.size()
	if index != selected:
		selected = index
		_refresh()


func selected_slot() -> int:
	return entries[selected].slot if selected >= 0 and selected < entries.size() else 0


func _radius() -> float:
	return clampf(size.y * 0.29, 190.0, 232.0) + maxf(0.0, entries.size() - 6) * 8.0


func _rebuild() -> void:
	for tag: Control in _tags:
		remove_child(tag)
		tag.queue_free()
	_tags.clear()
	for entry: Dictionary in entries:
		var tag := Control.new()
		tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tag.size = TAG_SIZE
		tag.pivot_offset = TAG_SIZE * 0.5
		add_child(tag)
		tag.draw.connect(_draw_tag.bind(tag, _tags.size()))
		var preview := _preview(entry.slot)
		tag.add_child(preview)
		preview.position = Vector2(9, 16)
		preview.size = Vector2(120, 62)
		var number := UI.label(tag, str(entry.get("key", entry.slot % 10)), 13, UI.STAMP_RED, true)
		number.position = Vector2(8, 3)
		var title := UI.label(tag, NAMES[entry.slot - 1], 11)
		title.position = Vector2(2, 80)
		title.size = Vector2(TAG_SIZE.x - 4, 18)
		title.clip_text = true
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_tags.append(tag)
	_layout()
	_refresh()


func _preview(slot: int) -> TextureRect:
	if not _previews.has(slot):
		var preview := ItemPreview.new()
		preview.build(slot - 1)
		_previews[slot] = preview
	var item: TextureRect = _previews[slot]
	if item.get_parent() != null:
		item.get_parent().remove_child(item)
	return item


func _layout() -> void:
	var center := size * 0.5
	for i in range(_tags.size()):
		var angle := -PI * 0.5 + TAU * i / _tags.size()
		_tags[i].position = center + Vector2.from_angle(angle) * _radius() - TAG_SIZE * 0.5
	_name.position = center + Vector2(-190, -34)
	_name.size = Vector2(380, 26)
	_note.position = center + Vector2(-190, -4)
	_note.size = Vector2(380, 44)
	_hint.position = center + Vector2(-190, 40)
	_hint.size = Vector2(380, 18)


func _refresh() -> void:
	for i in range(_tags.size()):
		var active := i == selected
		_tags[i].scale = Vector2.ONE * (1.12 if active else 0.96)
		_tags[i].modulate = Color.WHITE if active else Color(0.72, 0.74, 0.78, 0.92)
		_tags[i].queue_redraw()
	if entries.is_empty():
		_name.text = ""
		_note.text = EMPTY_HINT
	elif selected >= 0:
		_name.text = NAMES[entries[selected].slot - 1]
		_note.text = entries[selected].note
	else:
		_name.text = "Equipamento"
		_note.text = ""
	_hint.visible = not entries.is_empty()
	queue_redraw()


func _draw_tag(tag: Control, index: int) -> void:
	var active := index == selected
	var area := Rect2(Vector2.ZERO, TAG_SIZE)
	tag.draw_rect(Rect2(Vector2(4, 6), TAG_SIZE), Color(0, 0, 0, 0.45))
	tag.draw_rect(area, UI.PAPER if active else UI.PAPER_DARK)
	tag.draw_rect(area.grow(-3), Color(UI.INK, 0.28), false, 1.0)
	if index < entries.size() and entries[index].slot == current_slot:
		tag.draw_rect(Rect2(TAG_SIZE.x - 30, -5, 22, 12), Color(UI.AMBER, 0.85))
	if active:
		tag.draw_rect(area.grow(2), UI.STAMP_RED, false, 3.0)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.04, 0.06, 0.55))
	var center := size * 0.5
	draw_arc(center, _radius() - 84.0, 0, TAU, 96, Color(UI.PAPER, 0.18), 1.5, true)
	if selected >= 0 and not entries.is_empty():
		var angle := -PI * 0.5 + TAU * selected / entries.size()
		var half := PI / maxf(entries.size(), 3.0) * 0.6
		draw_arc(center, _radius() - 84.0, angle - half, angle + half, 24, UI.LIGHT_AMBER, 4.0, true)


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED and is_node_ready():
		_layout()
		queue_redraw()
