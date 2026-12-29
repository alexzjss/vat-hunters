## Passeio pelo mapa do Caso 5, sem jogo de caso. Rodar:
##   godot4 --path game res://scenes/remanso_preview.tscn
## WASD anda, Shift corre, F lanterna, 1–6 teleportam, P derruba a parede do
## quarto de costura, G mostra ou some a mulher de branco, Esc solta o mouse.
extends Node3D

const RemansoMap := preload("res://scripts/cases/remanso_map.gd")
const Hunter := preload("res://scripts/hunter.gd")
const Figures := preload("res://scripts/creatures/remanso_figures.gd")
const Audio := preload("res://scripts/case_audio.gd")

const STOPS: Array = [
	[Vector3(8, 0.05, 92), 0.0, "Estrada"],
	[Vector3(-2.2, 0.05, 23), 0.9, "Carro"],
	[Vector3(-12, 0.05, 15), PI * 0.5, "Casarão"],
	[Vector3(0, 0.05, -56), 0.0, "Entrada da cidade"],
	[Vector3(0, 0.05, -118), 0.9, "Praça e capela"],
	[Vector3(-22.5, 3.4, 15), PI * 0.5, "Andar de cima"],
]

var map: RemansoMap
var hunter: Hunter
var woman: Node3D
var _wall_open := false


func _ready() -> void:
	Audio.ensure_buses()
	map = RemansoMap.new()
	add_child(map)
	hunter = Hunter.new()
	hunter.is_local = true
	hunter.avatar_asset = "characters/hunter_1"
	hunter.position = STOPS[1][0]
	hunter.rotation.y = STOPS[1][1]
	add_child(hunter)
	hunter.equipment_view.visible = false
	hunter.lamp.visible = true
	woman = Figures.build("mulher")
	woman.position = RemansoMap.APPARITION_AT
	woman.rotation.y = PI
	add_child(woman)
	var help := Label.new()
	help.position = Vector2(16, 12)
	help.text = "Remanso Fundo (passeio) · WASD · Shift · F lanterna · 1–6 locais · P parede · G aparição · Esc"
	var layer := CanvasLayer.new()
	layer.add_child(help)
	add_child(layer)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if event.is_action_pressed("ui_cancel"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if event.is_action_pressed("flashlight"):
		hunter.lamp.visible = not hunter.lamp.visible
	if event is InputEventKey and event.pressed and not event.echo:
		var index: int = event.physical_keycode - KEY_1
		if index >= 0 and index < STOPS.size():
			hunter.position = STOPS[index][0]
			hunter.rotation.y = STOPS[index][1]
			hunter.velocity = Vector3.ZERO
		elif event.physical_keycode == KEY_P:
			_wall_open = not _wall_open
			map.open_sewing_room(_wall_open)
		elif event.physical_keycode == KEY_G:
			woman.visible = not woman.visible
