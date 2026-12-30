## O mapa de papel: estradas e nomes, sem dizer onde a dupla está. Botão esquerdo
## risca a lápis, o direito apaga. A B2 prende bilhetes e marca casos perdidos.
extends Control

signal stroke_drawn(points: PackedVector2Array)
signal erased_at(point: Vector2)

const World := preload("res://scripts/world/world_data.gd")
const Signs := preload("res://scripts/world/signs.gd")
const PAPER := Color("#d8cba8")
const INK := Color("#3a3226")
const PENCIL := Color(0.17, 0.17, 0.2, 0.85)
const RUB := 0.02

## Riscos em coordenadas de 0 a 1.
var strokes: Array[PackedVector2Array] = []
var visited: Dictionary = {}
var lost: Dictionary = {}
var notes: Dictionary = {}
var _now := PackedVector2Array()


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP


func add_note(case_id: String, text: String) -> void:
	notes[case_id] = text
	queue_redraw()


func mark_lost(case_id: String) -> void:
	lost[case_id] = true
	queue_redraw()


func mark_visited(place: String) -> void:
	visited[place] = true
	queue_redraw()


func add_stroke(points: PackedVector2Array) -> void:
	if points.size() > 1 and points.size() < 2000 and strokes.size() < 400:
		strokes.append(points)
		queue_redraw()


func rub(point: Vector2) -> void:
	strokes = strokes.filter(func(line: PackedVector2Array) -> bool:
		for p in line:
			if p.distance_to(point) < RUB:
				return false
		return true)
	queue_redraw()


func _sheet() -> Rect2:
	var side := minf(size.x, size.y) * 0.94
	return Rect2((size - Vector2(side, side)) * 0.5, Vector2(side, side))


func _spot(point: Vector3) -> Vector2:
	var box := _sheet()
	return box.position + (Vector2(point.x, point.z) / (World.HALF * 2.0) + Vector2(0.5, 0.5)) * box.size


func _gui_input(event: InputEvent) -> void:
	var box := _sheet()
	if event is InputEventMouseButton:
		var at: Vector2 = (event.position - box.position) / box.size
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				_now = PackedVector2Array([at])
			elif _now.size() > 1:
				add_stroke(_now)
				stroke_drawn.emit(_now)
				_now = PackedVector2Array()
		elif event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
			rub(at)
			erased_at.emit(at)
	elif event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT and not _now.is_empty():
		var at: Vector2 = (event.position - box.position) / box.size
		if at.distance_to(_now[-1]) > 0.003:
			_now.append(at)
			queue_redraw()


func _draw() -> void:
	var box := _sheet()
	draw_rect(box.grow(6), Color(0, 0, 0, 0.4))
	draw_rect(box, PAPER)
	for i in range(1, 4):
		var x := box.position.x + box.size.x * i / 4.0
		var y := box.position.y + box.size.y * i / 4.0
		draw_line(Vector2(x, box.position.y), Vector2(x, box.end.y), Color(INK, 0.12), 2.0)
		draw_line(Vector2(box.position.x, y), Vector2(box.end.x, y), Color(INK, 0.12), 2.0)
	var stream := PackedVector2Array()
	for p in World.river:
		stream.append(_spot(p))
	draw_polyline(stream, Color("#7d98a0"), 6.0, true)
	for road: Dictionary in World.roads:
		var line := PackedVector2Array()
		for i in range(0, road.points.size(), 4):
			line.append(_spot(road.points[i]))
		line.append(_spot(road.points[road.points.size() - 1]))
		var paved: bool = (road.surface as String).contains("a")
		draw_polyline(line, INK, 5.0 if paved else 3.0, true)
		if paved:
			draw_polyline(line, PAPER.lightened(0.2), 2.0, true)
	var font := ThemeDB.fallback_font
	var unit := box.size.x / 900.0
	for place: Dictionary in World.layout.places:
		var at := _spot(Vector3(place.center[0], 0, place.center[1]))
		draw_circle(at, 6.0 * unit, INK)
		var wide := font.get_string_size(place.name, HORIZONTAL_ALIGNMENT_LEFT, -1, int(17 * unit)).x
		var left := at.x + wide + 14.0 * unit > box.end.x
		draw_string(font, at + Vector2(-wide - 10.0 * unit if left else 10.0 * unit, 5.0 * unit), place.name, HORIZONTAL_ALIGNMENT_LEFT, -1, int(17 * unit), INK)
		if lost.has(place.id):
			draw_line(at - Vector2(13, 13) * unit, at + Vector2(13, 13) * unit, Color("#8e2a1c"), 4.0 * unit)
			draw_line(at + Vector2(-13, 13) * unit, at + Vector2(13, -13) * unit, Color("#8e2a1c"), 4.0 * unit)
		elif visited.has(place.id):
			draw_arc(at, 13.0 * unit, 0.3, TAU + 0.1, 24, PENCIL, 2.0 * unit, true)
	for place: Dictionary in World.layout.poi:
		# Só aparece no papel depois de visitado: explorar é que descobre.
		if visited.has(place.id):
			var at := _spot(Vector3(place.at[0], 0, place.at[1]))
			draw_arc(at, 7.0 * unit, 0.3, TAU, 16, PENCIL, 2.0 * unit, true)
			draw_string(font, at + Vector2(10, 4) * unit, place.name, HORIZONTAL_ALIGNMENT_LEFT, -1, int(13 * unit), PENCIL)
	draw_string(font, box.position + Vector2(24, 44) * unit, (World.layout.region as String).to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, int(30 * unit), INK)
	draw_string(font, _spot(Vector3(-350, 0, 1740)), World.layout.river_name, HORIZONTAL_ALIGNMENT_LEFT, -1, int(15 * unit), Color("#4c6a74"))
	var row := 0
	for id: String in notes:
		var paper := Rect2(box.end.x - 250 * unit, box.position.y + (20 + row * 92) * unit, 230 * unit, 82 * unit)
		draw_rect(paper, Color("#efe7cf"))
		draw_multiline_string(font, paper.position + Vector2(10, 20) * unit, notes[id], HORIZONTAL_ALIGNMENT_LEFT, paper.size.x - 20 * unit, int(13 * unit), 4, INK)
		row += 1
	for line: PackedVector2Array in strokes + ([_now] if _now.size() > 1 else []):
		var drawn := PackedVector2Array()
		for p in line:
			drawn.append(box.position + p * box.size)
		draw_polyline(drawn, PENCIL, 2.6 * unit, true)
