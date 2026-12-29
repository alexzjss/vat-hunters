extends Control

## O quadro de casos: um mapa rodoviário velho com as fotos presas. O barbante liga cada
## caso resolvido ao próximo, que só então deixa de ser uma silhueta.

const UI := preload("res://scripts/ui_theme.gd")
const Dossier := preload("res://scripts/ui/dossier.gd")
const Sign := preload("res://scripts/ui/road_sign.gd")
const Difficulty := preload("res://scripts/cases/difficulty.gd")

const PAPER := Color("#D9C9A3")
const PAPER_EDGE := Color("#B39E74")
const ROAD := Color("#8C4A32")
const BACK_ROAD := Color("#7A6A4B")
const RIVER := Color("#5E7F8A")
const STRING := Color("#B3231C")
const PHOTO := Vector2(190, 122)
const STRING_SECONDS := 1.4
const MODES := ["solo", "host", "guest"]

signal case_chosen(index: int)
signal difficulty_chosen(level: int)
signal start_requested
signal back_requested

var mode := "solo"
var selected := 0
var difficulty := Difficulty.CACADA

var _cases: Array = []
## Resumo por caso (Progress.summary) do anfitrião.
var _progress: Dictionary = {}
var _map: Control
var _pins: Array[Control] = []
var _sheet: VBoxContainer
var _title: Label
var _levels: Array[Button] = []
var _blurb: Label
var _start: Button
var _waiting: Label
var _string := 1.0
## Viagem em curso: índice do destino (-1 sem viagem) e quanto da rota foi desenhado.
var _route_to := -1
var _route := 0.0
var _page: Control


func build(cases: Array) -> void:
	_cases = cases
	var frame := MarginContainer.new()
	add_child(frame)
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		frame.add_theme_constant_override("margin_" + side, 26)
	var columns := UI.row(frame, 18)

	_map = Control.new()
	_map.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_map.clip_contents = true
	_map.draw.connect(_draw_map)
	_map.resized.connect(_place_pins)
	columns.add_child(_map)

	var page := Dossier.sheet(columns, Dossier.SHEET_TINT, 20, 28)
	_page = page
	page.custom_minimum_size.x = 372
	var side := Dossier.body(page, 10)
	_title = UI.label(side, "", 14, UI.FADED_INK)
	_sheet = UI.stack(side, 8)
	_sheet.size_flags_vertical = Control.SIZE_EXPAND_FILL
	UI.label(side, "DIFICULDADE", 14, UI.FADED_INK)
	var row := UI.row(side, 6)
	for level in range(Difficulty.NAMES.size()):
		var button := UI.button(row, Difficulty.NAMES[level], func() -> void: difficulty_chosen.emit(level))
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.add_theme_font_size_override("font_size", 14)
		_levels.append(button)
	_blurb = UI.label(side, "", 14, UI.FADED_INK)
	_blurb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_blurb.custom_minimum_size.y = 36
	_start = UI.button(side, "Começar caçada", func() -> void: start_requested.emit(), &"PrimaryButton")
	_waiting = UI.label(side, "O anfitrião está escolhendo o caso…", 13, UI.STAMP_RED, true)
	UI.button(side, "‹ Voltar", func() -> void: back_requested.emit())


## Abre o quadro. `progress` é o do anfitrião: é ele que libera os casos.
func open(new_mode: String, progress: Dictionary) -> void:
	assert(new_mode in MODES)
	mode = new_mode
	_progress = progress
	selected = clampi(selected, 0, _cases.size() - 1)
	while selected > 0 and not unlocked(selected):
		selected -= 1
	_end_route()
	_rebuild_pins()
	_string = 0.0
	show()
	refresh()
	if mode != "guest":
		_start.grab_focus()


## Mostra só o mapa, para a rota até o caso ser traçada.
func show_route(index: int) -> void:
	_route_to = index
	_route = 0.0
	_page.hide()
	show()


func set_route(drawn: float, dive: float) -> void:
	_route = drawn
	var target := _anchor(_route_to) + Vector2(0, PHOTO.y * 0.5)
	_map.pivot_offset = target
	_map.scale = Vector2.ONE * (1.0 + dive * dive * 3.0)
	_map.queue_redraw()


func _end_route() -> void:
	_route_to = -1
	_page.show()
	_map.scale = Vector2.ONE


func unlocked(index: int) -> bool:
	return index == 0 or _cases[index].get("open", false) or _progress.has(_cases[index - 1].id)


func select(index: int) -> void:
	if index >= 0 and index < _cases.size() and unlocked(index):
		selected = index
		refresh()


func set_difficulty(level: int) -> void:
	difficulty = Difficulty.clamped(level)
	refresh()


func refresh() -> void:
	if _sheet == null:
		return
	var guest := mode == "guest"
	_title.text = {"solo": "CAÇADA SOLO  /  1 CAÇADOR", "host": "COOPERATIVO  /  VOCÊ DIRIGE",
		"guest": "COOPERATIVO  /  NO PASSAGEIRO"}[mode]
	for level in range(_levels.size()):
		_levels[level].disabled = guest
		_levels[level].theme_type_variation = &"PrimaryButton" if level == difficulty else &""
	_blurb.text = Difficulty.BLURBS[difficulty]
	_start.visible = not guest
	_waiting.visible = guest
	_write_sheet()
	for i in range(_pins.size()):
		_pins[i].modulate = Color.WHITE if i == selected else Color(0.86, 0.84, 0.8)
		_pins[i].scale = Vector2.ONE * (1.06 if i == selected else 1.0)
	_map.queue_redraw()


func _write_sheet() -> void:
	for child in _sheet.get_children():
		_sheet.remove_child(child)
		child.queue_free()
	var entry: Dictionary = _cases[selected]
	var number := "Caso piloto" if selected == 0 else "Caso %d" % (selected + 1)
	_wrap(UI.label(_sheet, "%s: %s • %s" % [number, entry.title, entry.location], 15, UI.INK, true))
	match entry.format:
		"manchete":
			UI.label(_sheet, "— GAZETA DA RODOVIA —", 14, UI.FADED_INK)
			var head := _wrap(UI.label(_sheet, String(entry.headline).to_upper(), 24, UI.INK))
			head.add_theme_font_override("font", _serif(700))
			_sheet.add_child(HSeparator.new())
			_wrap(UI.label(_sheet, entry.text, 18, UI.INK)).add_theme_font_override("font", _serif(400))
		"radio":
			UI.label(_sheet, "▮▮▮ TRANSMISSÃO CAPTADA", 14, UI.STAMP_RED, true)
			_wrap(UI.label(_sheet, "“%s”" % entry.text, 17, UI.INK))
		_:
			UI.label(_sheet, "Bilhete do informante", 14, UI.FADED_INK)
			var note := _wrap(UI.label(_sheet, entry.text, 19, UI.STAMP_BLUE))
			note.add_theme_font_override("font", _serif(400, true))
	var result: Dictionary = _progress.get(entry.id, {})
	if not result.is_empty():
		var seconds := int(result.best_seconds)
		_sheet.add_child(HSeparator.new())
		_wrap(UI.label(_sheet, "Melhor nota %s (%s) • %d:%02d • %d queda(s)" % [result.grade,
			Difficulty.NAMES[int(result.difficulty)], seconds / 60, seconds % 60, int(result.fewest_falls)], 15, UI.STAMP_RED, true))


func _wrap(label: Label) -> Label:
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label


static func _serif(weight: int, italic := false) -> SystemFont:
	var font := SystemFont.new()
	font.font_names = PackedStringArray(["Georgia", "Liberation Serif", "DejaVu Serif", "serif"])
	font.font_weight = weight
	font.font_italic = italic
	return font


func _rebuild_pins() -> void:
	for pin in _pins:
		_map.remove_child(pin)
		pin.queue_free()
	_pins.clear()
	for i in range(_cases.size()):
		var pin := Pin.new()
		pin.index = i
		pin.entry = _cases[i]
		pin.image = _photo(_cases[i].photo)
		pin.locked = not unlocked(i)
		pin.result = _progress.get(_cases[i].id, {})
		pin.size = PHOTO + Vector2(18, 48)
		pin.pivot_offset = pin.size * 0.5
		pin.rotation = [-0.045, 0.035, -0.02, 0.05][i % 4]
		pin.disabled = pin.locked
		pin.pressed.connect(func() -> void:
			if mode != "guest":
				case_chosen.emit(i))
		_map.add_child(pin)
		_pins.append(pin)
	_place_pins()


## Sem o cache do editor o JPEG é lido direto do arquivo.
static func _photo(path: String) -> Texture2D:
	# No jogo exportado só existe o recurso importado, sem o JPEG de origem.
	if ResourceLoader.exists(path) and (not FileAccess.file_exists(path) or DirAccess.dir_exists_absolute("res://.godot/imported")):
		return load(path)
	return ImageTexture.create_from_image(Image.load_from_file(path))


func _place_pins() -> void:
	for i in range(_pins.size()):
		_pins[i].position = _anchor(i) - Vector2(_pins[i].size.x * 0.5, 12)
	_map.queue_redraw()


## Onde o alfinete entra no papel.
func _anchor(index: int) -> Vector2:
	var at: Vector2 = _cases[index].map
	# Nenhuma foto sobe em cima do título do mapa.
	return Vector2(at.x * _map.size.x, maxf(at.y * _map.size.y - PHOTO.y * 0.5, 100.0))


func _process(delta: float) -> void:
	if visible and _string < 1.0:
		_string = minf(1.0, _string + delta / STRING_SECONDS)
		_map.queue_redraw()
		for pin in _pins:
			pin.queue_redraw()


func _draw_map() -> void:
	var area := Rect2(Vector2.ZERO, _map.size)
	_map.draw_texture_rect(load("res://assets/ui/car/paper.png"), area, false)
	var rng := RandomNumberGenerator.new()
	rng.seed = 17
	# Dobras do mapa e quadrícula.
	for i in range(1, 8):
		var x := area.size.x * i / 8.0
		_map.draw_line(Vector2(x, 10), Vector2(x, area.size.y - 10), Color(PAPER_EDGE, 0.35 if i % 2 else 0.8), 1.0)
	for i in range(1, 6):
		var y := area.size.y * i / 6.0
		_map.draw_line(Vector2(10, y), Vector2(area.size.x - 10, y), Color(PAPER_EDGE, 0.35), 1.0)
	_map.draw_polyline(_wander(rng, Vector2(0.62, 0), Vector2(0.9, 1), 26, 0.035), Color(RIVER, 0.8), 5.0, true)
	for track: Array in [[Vector2(0, 0.72), Vector2(1, 0.3)], [Vector2(0.18, 0), Vector2(0.46, 1)]]:
		var line := _wander(rng, track[0], track[1], 18, 0.022)
		_map.draw_polyline(line, Color(PAPER_EDGE, 0.9), 9.0, true)
		_map.draw_polyline(line, ROAD, 4.0, true)
	for track: Array in [[Vector2(0, 0.2), Vector2(0.55, 0.45)], [Vector2(0.3, 0.6), Vector2(0.75, 1)],
			[Vector2(0.5, 0), Vector2(1, 0.75)], [Vector2(0.05, 1), Vector2(0.34, 0.56)]]:
		_map.draw_polyline(_wander(rng, track[0], track[1], 14, 0.018), BACK_ROAD, 1.5, true)
	var font := UI.title_font()
	for town: Array in [["Santa Rita", Vector2(0.1, 0.18)], ["Passo Fundo do Sul", Vector2(0.55, 0.16)],
			["Três Cruzes", Vector2(0.77, 0.24)], ["Água Parada", Vector2(0.14, 0.88)], ["Cerro Alto", Vector2(0.55, 0.9)]]:
		var at: Vector2 = town[1] * _map.size
		_map.draw_circle(at, 4.0, UI.INK)
		_map.draw_string(font, at + Vector2(9, 5), town[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color(UI.INK, 0.8))
	_map.draw_string(font, Vector2(28, 44), "MAPA RODOVIÁRIO  •  VALES DO SUL", HORIZONTAL_ALIGNMENT_LEFT, -1, 27, UI.INK)
	var rose := Vector2(_map.size.x - 64, _map.size.y - 70)
	_map.draw_arc(rose, 30, 0, TAU, 40, Color(UI.INK, 0.6), 1.5, true)
	_map.draw_colored_polygon(PackedVector2Array([rose + Vector2(0, -36), rose + Vector2(7, 0), rose + Vector2(-7, 0)]), ROAD)
	_map.draw_string(font, rose + Vector2(-5, -42), "N", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, UI.INK)
	# Barbante: só sai de um caso resolvido.
	for i in range(1, _cases.size()):
		if not unlocked(i):
			continue
		var from := _anchor(i - 1)
		var to := _anchor(i)
		var points := PackedVector2Array()
		for step in range(25):
			var t := step / 24.0 * _string
			points.append(from.lerp(to, t) + Vector2(0, sin(t * PI) * 34.0))
		_map.draw_polyline(points, Color(0, 0, 0, 0.25), 4.0, true)
		_map.draw_polyline(points, STRING, 2.5, true)
	if _route_to >= 0:
		_draw_route(font)


## De onde estamos até o pino do destino, em tracejado.
func _draw_route(font: Font) -> void:
	var from := Vector2(0.06, 0.9) * _map.size
	var to := _anchor(_route_to) + Vector2(0, PHOTO.y * 0.5 + 34.0)
	var bend := Vector2(lerpf(from.x, to.x, 0.75), lerpf(from.y, to.y, 0.2))
	var previous := from
	for step in range(1, 41):
		var t := step / 40.0
		if t > _route:
			break
		var point := from.lerp(bend, t).lerp(bend.lerp(to, t), t)
		if step % 2 == 1:
			_map.draw_line(previous, point, STRING, 5.0, true)
		previous = point
	_map.draw_circle(from, 8.0, UI.STAMP_BLUE)
	_map.draw_string(font, from + Vector2(-20, 26), "VOCÊS ESTÃO AQUI", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, UI.STAMP_BLUE)


func _wander(rng: RandomNumberGenerator, from: Vector2, to: Vector2, steps: int, sway: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	var drift := 0.0
	var side := (to - from).orthogonal().normalized()
	for i in range(steps + 1):
		drift = clampf(drift + rng.randf_range(-sway, sway), -sway * 3.0, sway * 3.0)
		points.append((from.lerp(to, float(i) / steps) + side * drift) * _map.size)
	return points


## Uma foto presa com alfinete; trancada vira silhueta.
class Pin extends Button:
	var index := 0
	var entry: Dictionary
	var locked := false
	var result: Dictionary = {}
	## Guardada aqui: a textura precisa viver enquanto a foto estiver na tela.
	var image: Texture2D

	func _init() -> void:
		focus_mode = Control.FOCUS_ALL
		for state in ["normal", "hover", "pressed", "disabled", "focus", "hover_pressed"]:
			add_theme_stylebox_override(state, StyleBoxEmpty.new())

	func _draw() -> void:
		var font := UI.title_font()
		draw_rect(Rect2(Vector2(5, 8), size), Color(0, 0, 0, 0.3))
		draw_rect(Rect2(Vector2.ZERO, size), Color("#EDE6D6"))
		var photo := Rect2(Vector2(9, 9), PHOTO)
		if locked:
			draw_rect(photo, Color("#2B2823"))
			draw_string(font, photo.get_center() + Vector2(-12, 18), "?", HORIZONTAL_ALIGNMENT_LEFT, -1, 52, Color("#776F60"))
		else:
			if image != null:
				draw_texture_rect(image, photo, false)
		var caption: String = "Em investigação" if locked else entry.location
		draw_string(font, Vector2(9, PHOTO.y + 32), caption, HORIZONTAL_ALIGNMENT_CENTER, PHOTO.x, 17, UI.INK)
		draw_circle(Vector2(size.x * 0.5 + 2, 14), 8, Color(0, 0, 0, 0.3))
		draw_circle(Vector2(size.x * 0.5, 11), 8, STRING)
		draw_circle(Vector2(size.x * 0.5 - 2, 9), 2.5, Color(1, 1, 1, 0.6))
		if result.is_empty():
			return
		# Carimbo, rabisco e recorte dos casos já resolvidos.
		var middle := photo.get_center()
		draw_set_transform(middle, -0.22)
		draw_rect(Rect2(-78, -19, 156, 38), Color("#EDE6D6E6"))
		draw_rect(Rect2(-78, -19, 156, 38), Color(UI.STAMP_RED, 0.95), false, 3.0)
		draw_string(font, Vector2(-70, 8), "RESOLVIDO %s" % result.grade, HORIZONTAL_ALIGNMENT_CENTER, 140, 21, UI.STAMP_RED)
		draw_set_transform(Vector2(size.x - 8, size.y + 4), 0.05)
		var seconds := int(result.best_seconds)
		draw_string(font, Vector2(-150, 14), "%d:%02d, sem choro ✓" % [seconds / 60, seconds % 60] if int(result.fewest_falls) == 0
			else "%d:%02d, apanhamos ✗" % [seconds / 60, seconds % 60], HORIZONTAL_ALIGNMENT_RIGHT, 150, 13, UI.STAMP_BLUE)
		draw_set_transform(Vector2(-22, size.y + 34), -0.04)
		draw_rect(Rect2(0, 0, 214, 30), Color("#E4DCC4"))
		draw_string(font, Vector2(6, 20), entry.clipping, HORIZONTAL_ALIGNMENT_LEFT, 204, 12, UI.INK)
		draw_set_transform(Vector2.ZERO)
