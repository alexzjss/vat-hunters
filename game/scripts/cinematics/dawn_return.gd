extends "res://scripts/cinematics/arrival.gd"

## Volta ao amanhecer, depois da vitória: de dentro do Maverick, a fazenda fica para
## trás, o rádio acha uma estação e traz um boato do próximo caso.

const DawnSky := preload("res://shaders/menu_sky.gdshader")

## A estrada da chegada, agora no sentido contrário: da fazenda até a ponte.
const WAY_OUT: Array[Vector2] = [
	Vector2(0.65, 22), Vector2(1.2, 30), Vector2(5.1, 36), Vector2(6.6, 43),
	Vector2(6.6, 53), Vector2(3.4, 56),
]
## Até aqui o olhar fica para trás, por cima do ombro.
const LOOK_BACK_UNTIL := 0.3

var hurt := false
var _radio: AudioStreamPlayer
var _forward_yaw := 0.0
var _seat_eye := Vector3.ZERO


func duration() -> float:
	return Lines.DAWN_SHORT_SECONDS if short else Lines.DAWN_SECONDS


func _path() -> Array[Vector2]:
	return WAY_OUT


## Sem vulto na estrada: a noite acabou.
func _build_extras() -> void:
	figure = Node3D.new()
	figure.hide()
	add_child(figure)
	_forward_yaw = camera.rotation.y
	_seat_eye = camera.position
	_radio = _sound("menu_radio", -60.0)


## Troca a noite da fazenda pelo nascer do sol.
func light(farm: Node3D) -> void:
	for world: WorldEnvironment in farm.find_children("*", "WorldEnvironment", true, false):
		var air := world.environment
		var material := ShaderMaterial.new()
		material.shader = DawnSky
		var sky := Sky.new()
		sky.sky_material = material
		air.sky = sky
		air.background_energy_multiplier = 0.9
		air.ambient_light_color = Color("#b08a90")
		air.ambient_light_energy = 0.55
		air.fog_light_color = Color("#c98a6a")
		air.fog_light_energy = 0.8
		air.fog_depth_begin = 18.0
		air.fog_depth_end = 110.0
		air.fog_sky_affect = 0.2
		if air.volumetric_fog_enabled:
			air.volumetric_fog_albedo = Color("#c8987a")
			air.volumetric_fog_density = 0.01
	for sun: DirectionalLight3D in farm.find_children("*", "DirectionalLight3D", true, false):
		# Baixo, atrás da fazenda (-Z), como o sol do menu.
		sun.rotation_degrees = Vector3(-10, 193, 0)
		sun.light_color = Color("#ffb06a")
		sun.light_energy = 1.5


func advance(at: float) -> void:
	elapsed = at
	var length := duration()
	var t := clampf(elapsed / length, 0.0, 1.0)
	_place_car(smoothstep(0.0, 1.0, t) * _lengths[_lengths.size() - 1])
	for beam in _beams:
		beam.light_energy = BEAM_ENERGY * 0.15
	var turn := smoothstep(LOOK_BACK_UNTIL, LOOK_BACK_UNTIL + 0.09, t)
	var over_shoulder := 2.95 if seat_index == 0 else -2.95
	# Vira o corpo para o meio do banco, para enxergar pelo vidro traseiro.
	camera.position = _seat_eye.lerp(Vector3(_seat_eye.x * 0.25, _seat_eye.y + 0.04, 0.75), 1.0 - turn)
	camera.rotation.y = lerp_angle(over_shoulder, _forward_yaw, turn)
	camera.rotation.x = lerpf(-0.04, -0.17, turn)
	# Os dois bonecos também se viram para a fazenda, cada um pelo meio do banco.
	for rider: Dictionary in _riders:
		var yaw := -1.3 if rider.driver else 2.1
		Seated.gaze(car, rider.skeleton, rider.rest, yaw * (1.0 - turn), 0.0, not rider.driver)
	var lines: Array = (Lines.DAWN_SHORT if short else Lines.DAWN).duplicate(true)
	lines[0][2] = Lines.DAWN_HURT if hurt else Lines.DAWN_CLEAN
	_subtitle(lines, 3.8)
	var on_air := float(lines[1][0] if short else lines[3][0])
	if _radio != null:
		_radio.volume_db = -14.0 if elapsed >= on_air else -60.0
	if _engine != null:
		_engine.pitch_scale = lerpf(0.75, 1.05, t)
	_fade_edges()
