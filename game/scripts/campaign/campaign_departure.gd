extends Node

## A partida do menu para a campanha: o Maverick sai da beira da estrada e a tela escurece
## já com a cabine pronta. Em dupla os dois entram; no solo o outro irmão fica.

const HoldSkip := preload("res://scripts/cinematics/hold_skip.gd")
const Boarding := preload("res://scripts/cinematics/boarding.gd")
const ALONE_SECONDS := 10.0
const PAIR_SECONDS := 17.1
## Retomadas são mais curtas.
const SHORT_FACTOR := 0.6
const PLACE := "Vale de Alkor"
## Provisórias até o Alex revisar. Quem dirige fala primeiro.
const LINES := [["RENATO: Vale de Alkor.", "ANDERSON: Só ouvi falar mal."], ["ANDERSON: Vale de Alkor.", "RENATO: Só ouvi falar mal."]]

signal finished
signal skip_held

var elapsed := 0.0
var seconds := 0.0
var skip: HoldSkip
var _fade: ColorRect
var _ended := false


func start(backdrop: Control, driver: int, alone: bool, short: bool) -> void:
	seconds = (ALONE_SECONDS if alone else PAIR_SECONDS) * (SHORT_FACTOR if short else 1.0)
	var layer := CanvasLayer.new()
	layer.layer = 9
	add_child(layer)
	_fade = ColorRect.new()
	_fade.color = Color(0, 0, 0, 0)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_fade)
	_fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	skip = HoldSkip.new()
	layer.add_child(skip)
	if not alone:
		skip.set_note("os dois")
	skip.held.connect(func() -> void: skip_held.emit())
	backdrop.alone = alone
	backdrop.depart(PLACE, seconds, [] if alone else LINES[driver])


func _process(delta: float) -> void:
	if _ended:
		return
	elapsed += delta
	_fade.color.a = clampf((elapsed - seconds + 1.1) / 1.1, 0.0, 1.0)
	if elapsed >= seconds:
		finish()


func finish() -> void:
	if _ended:
		return
	_ended = true
	_fade.color.a = 1.0
	finished.emit()
