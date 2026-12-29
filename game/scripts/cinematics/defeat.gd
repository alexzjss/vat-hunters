extends "res://scripts/cinematics/arrival.gd"

## A derrota, igual em todos os casos: o Maverick parado onde ficou, os bancos
## vazios e o rádio chamando sem resposta. Só o fundo muda, porque é o do caso.

signal finished

const SECONDS := 17.0
const CALLS := [
	[1.6, "RÁDIO", "“Maverick, na escuta?”"],
	[6.2, "RÁDIO", "“Maverick, responda.”"],
	[11.0, "RÁDIO", "“...tem alguém aí?”"],
]
## Os faróis começam a morrer e apagam de vez.
const DYING_FROM := 9.0
const DEAD_AT := 14.5

var _hidden: Array[Node3D] = []
var _hud: CanvasLayer
var _previous: Camera3D
var _over := false


## Cobre o caso de `owner` com a cena. `hidden` sai de vista (o carro estacionado,
## os caçadores) e volta no fim, junto com o HUD e a câmera de antes.
func play(owner_case: Node, hud: CanvasLayer, hidden: Array, at: Vector3, yaw: float) -> void:
	manned = false
	name = "DefeatScene"
	_hud = hud
	_previous = owner_case.get_viewport().get_camera_3d()
	for node: Node3D in hidden:
		if node != null and node.visible:
			node.hide()
			_hidden.append(node)
	owner_case.add_child(self)
	hud.hide()
	build(false, 0, false)
	car.position = at
	car.rotation.y = yaw
	skip.held.connect(end)
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN


func duration() -> float:
	return SECONDS


func _build_extras() -> void:
	figure = Node3D.new()
	add_child(figure)


func advance(at: float) -> void:
	elapsed = at
	# Do banco vazio ao lado até a estrada, devagar.
	var turn := smoothstep(3.0, 9.0, elapsed)
	camera.rotation.y = lerpf(-1.05, 0.06, turn)
	camera.rotation.x = lerpf(-0.42, -0.14, turn)
	var left := 1.0 - smoothstep(DYING_FROM, DEAD_AT, elapsed)
	var flicker := 1.0 if elapsed < DYING_FROM else clampf(absf(sin(elapsed * 19.0) * sin(elapsed * 6.1)) * 2.2, 0.0, 1.0)
	for beam in _beams:
		beam.light_energy = BEAM_ENERGY * 0.25 * left * flicker
	if _engine != null:
		_engine.volume_db = -60.0
	if _static != null:
		_static.volume_db = -12.0 if elapsed > 1.0 else -60.0
	_subtitle(CALLS)
	_fade_edges()


func end() -> void:
	if _over:
		return
	_over = true
	for node in _hidden:
		if is_instance_valid(node):
			node.show()
	_hud.show()
	if is_instance_valid(_previous):
		_previous.make_current()
	finished.emit()
	queue_free()


func _process(delta: float) -> void:
	if _over:
		return
	advance(minf(SECONDS, elapsed + delta))
	if elapsed >= SECONDS:
		end()


## Enquanto a cena roda, nada de diário, roda ou interação.
func _input(event: InputEvent) -> void:
	if event is InputEventKey or event is InputEventMouseButton:
		get_viewport().set_input_as_handled()
