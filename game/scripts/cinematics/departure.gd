extends Node

## Partida: o Maverick acelera e some depois da placa do caso; corte para o mapa, a
## rota se desenha e a câmera mergulha no pino. Vive dentro do menu.

const HoldSkip := preload("res://scripts/cinematics/hold_skip.gd")
const Boarding := preload("res://scripts/cinematics/boarding.gd")
const Cases := preload("res://scripts/cases/case_catalog.gd")
## Instante do roteiro em que o carro já está longe e o nome do lugar entra.
const CARD_AT := 10.85

const ROAD_SECONDS := 17.1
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
var _card: VBoxContainer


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
		skip.set_note("os dois")
	skip.held.connect(func() -> void: skip_held.emit())
	board.hide()
	_build_card()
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
	# O lugar e a dica entram sobre a estrada e voltam no escuro, enquanto o caso carrega.
	var from := road * (Boarding.TALK + CARD_AT) / (Boarding.TALK + Boarding.TOTAL)
	var over_road := clampf((elapsed - from) / 0.5, 0.0, 1.0) * clampf((road - 0.2 - elapsed) / 0.3, 0.0, 1.0)
	var in_dark := clampf((elapsed - road - route - dive * 0.6) / (dive * 0.4), 0.0, 1.0)
	_card.modulate.a = maxf(over_road, in_dark)
	if elapsed >= road + route + dive:
		finish()


func finish() -> void:
	if _ended:
		return
	_ended = true
	_fade.color.a = 1.0
	_card.modulate.a = 1.0
	finished.emit()


## Nome do lugar e o resumo do caso, no terço de baixo.
func _build_card() -> void:
	var tip := ""
	for entry: Dictionary in Cases.CASES:
		if entry.location == sign_text:
			tip = entry.briefing
	_card = VBoxContainer.new()
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card.modulate.a = 0.0
	_layer.add_child(_card)
	_card.set_anchors_preset(Control.PRESET_FULL_RECT)
	_card.anchor_left = 0.16
	_card.anchor_right = 0.84
	_card.anchor_top = 0.62
	_card.anchor_bottom = 0.88
	_card.offset_left = 0.0
	_card.offset_right = 0.0
	_card.offset_top = 0.0
	_card.offset_bottom = 0.0
	_card.add_theme_constant_override("separation", 10)
	for spec: Array in [[sign_text.to_upper(), 46, Color("#f1e2c4")], [tip, 20, Color("#d9d2c4")]]:
		var label := Label.new()
		label.text = spec[0]
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.add_theme_font_size_override("font_size", spec[1])
		label.add_theme_color_override("font_color", spec[2])
		label.add_theme_color_override("font_outline_color", Color(0.04, 0.03, 0.04, 0.85))
		label.add_theme_constant_override("outline_size", 8)
		_card.add_child(label)

