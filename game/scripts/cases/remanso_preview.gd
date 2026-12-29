## Passeio pelo mapa do Caso 5, sem jogo de caso. Rodar:
##   godot4 --path game res://scenes/remanso_preview.tscn
## WASD anda, Shift corre, F lanterna, 1–6 teleportam, P derruba a parede do
## quarto de costura, G mostra ou some a mulher de branco, Esc solta o mouse.
## 7 faz o carro reaparecer ao norte da cidade; [E] junto dele começa a volta.
extends Node3D

const RemansoMap := preload("res://scripts/cases/remanso_map.gd")
const Hunter := preload("res://scripts/hunter.gd")
const Figures := preload("res://scripts/creatures/remanso_figures.gd")
const Audio := preload("res://scripts/case_audio.gd")
const Drive := preload("res://scripts/cases/remanso_drive.gd")
const Rules := preload("res://scripts/cases/remanso_drive_rules.gd")
const CAR_REACH := 3.6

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
var drive: Drive
var _wall_open := false
var _car_back := false
var _help: Label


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
	_help = Label.new()
	_help.position = Vector2(16, 12)
	_help.text = "Remanso Fundo (passeio) · WASD · Shift · F lanterna · 1–6 locais · 7 carro · P parede · G aparição · Esc"
	var layer := CanvasLayer.new()
	layer.add_child(_help)
	add_child(layer)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


## O carro volta ao norte da cidade, apontado para o casarão.
func bring_car_back() -> void:
	_car_back = true
	map.set_car(Vector3(0, 0, Rules.START_Z), 0.0, true)


func near_car() -> bool:
	return _car_back and drive == null and hunter.position.distance_to(map.car.position) < CAR_REACH


func start_drive() -> void:
	_car_back = false
	_set_hunter(false)
	woman.hide()
	_help.hide()
	drive = Drive.new()
	add_child(drive)
	drive.finished.connect(_end_drive)
	drive.start(map)


## Some com o caçador enquanto ele está no volante.
func _set_hunter(on: bool) -> void:
	hunter.visible = on
	hunter.process_mode = Node.PROCESS_MODE_INHERIT if on else Node.PROCESS_MODE_DISABLED
	for shape: CollisionShape3D in hunter.find_children("*", "CollisionShape3D", false, false):
		shape.set_deferred(&"disabled", not on)


func _end_drive(escaped: bool) -> void:
	_help.show()
	_set_hunter(true)
	# Fora do carro, do lado do casarão; se o transe venceu, já dentro dele.
	hunter.position = Vector3(-2.4, 0.05, Rules.STOP_Z) if escaped else Vector3(-20.5, 0.1, 15)
	hunter.rotation.y = PI * 0.5
	hunter.velocity = Vector3.ZERO
	hunter.camera.make_current()
	drive.finish()
	drive = null
	_help.text = "Você escapou do carro. Corra para dentro." if escaped else "O transe venceu: você acorda dentro do casarão."


func _unhandled_input(event: InputEvent) -> void:
	if drive != null:
		if event.is_action_pressed("ui_cancel"):
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		return
	if event.is_action_pressed("interact") and near_car():
		get_viewport().set_input_as_handled()
		start_drive()
		return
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
		elif event.physical_keycode == KEY_7:
			bring_car_back()
			hunter.position = Vector3(-2.6, 0.05, Rules.START_Z + 1.0)
			hunter.rotation.y = -PI * 0.5
		elif event.physical_keycode == KEY_P:
			_wall_open = not _wall_open
			map.open_sewing_room(_wall_open)
		elif event.physical_keycode == KEY_G:
			woman.visible = not woman.visible
