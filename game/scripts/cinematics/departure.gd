extends Node

## Partida: o Maverick acelera e some depois da placa do caso; corte para o mapa, a
## rota se desenha e a câmera mergulha no pino. Vive dentro do menu.

const HoldSkip := preload("res://scripts/cinematics/hold_skip.gd")

const ROAD_SECONDS := 4.0
const ROUTE_SECONDS := 1.8
const DIVE_SECONDS := 1.1
## Repetições são mais curtas.
const SHORT_FACTOR := 0.55

signal finished
signal skip_held

var backdrop: Control
var board: Control
var index := 0
var sign_text := ""
var elapsed := 0.0
var skip: HoldSkip
var _pace := 1.0
var _layer: CanvasLayer
var _fade: ColorRect
var _on_map := false
var _ended := false


func start(menu_backdrop: Control, case_board: Control, case_index: int, case_name: String, short: bool, coop: bool) -> void:
	backdrop = menu_backdrop
	board = case_board
	index = case_index
	sign_text = case_name
	_pace = SHORT_FACTOR if short else 1.0
	_layer = CanvasLayer.new()
	_layer.layer = 9
	add_child(_layer)
	_fade = ColorRect.new()
	_fade.color = Color(0, 0, 0, 0)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(_fade)
	_fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	skip = HoldSkip.new()
	_layer.add_child(skip)
	if coop:
		skip.set_note("Segurem [Espaço] para pular (os dois)")
	skip.held.connect(func() -> void: skip_held.emit())
	board.hide()
	if backdrop != null:
		backdrop.depart(sign_text, ROAD_SECONDS * _pace)


func _process(delta: float) -> void:
	if _ended:
		return
	elapsed += delta
	var road := ROAD_SECONDS * _pace
	var route := ROUTE_SECONDS * _pace
	var dive := DIVE_SECONDS * _pace
	if elapsed >= road and not _on_map:
		_on_map = true
		board.show_route(index)
	if _on_map:
		var on_map := elapsed - road
		board.set_route(clampf(on_map / route, 0.0, 1.0), clampf((on_map - route) / dive, 0.0, 1.0))
	# Escurece na virada para o mapa e no fim do mergulho.
	var cut := 1.0 - clampf(absf(elapsed - road) / 0.35, 0.0, 1.0)
	_fade.color.a = maxf(cut, clampf((elapsed - road - route - dive * 0.4) / (dive * 0.6), 0.0, 1.0))
	if elapsed >= road + route + dive:
		finish()


func finish() -> void:
	if _ended:
		return
	_ended = true
	_fade.color.a = 1.0
	finished.emit()
