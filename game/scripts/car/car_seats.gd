## Os dois bancos: quem está sentado, o corpo de cada um na cabine e a câmera de
## quem joga aqui. Quem senta onde é decisão do anfitrião.
extends Node3D

const Seated := preload("res://scripts/cinematics/seated_hunter.gd")
const Hands := preload("res://scripts/car/car_hands.gd")
const PlayerSettings := preload("res://scripts/player_settings.gd")

enum Seat { DRIVER, PASSENGER }

const HIPS := [Seated.DRIVER_HIPS, Seated.PASSENGER_HIPS]
const EYES := [Vector3(-0.38, 1.3, 0.09), Vector3(0.38, 1.3, 0.09)]
## Onde se fica de pé para entrar (e ao sair), por banco.
const DOORS := [Vector3(-1.55, 0, 0.1), Vector3(1.55, 0, 0.1)]
const LOOK_LIMIT := Vector2(2.3, 1.0)
const REST_AFTER := 1.1

var peers: Array[int] = [0, 0]
var camera: Camera3D
var lamp: SpotLight3D
## 0 fechada, 1 todo para fora (só o carona).
var lean := 0.0
var leaning := false
## Balanço da câmera, de 0 a 1 (opção para quem enjoa).
var sway := 1.0
var _bodies: Dictionary = {}
var _look := Vector2.ZERO
var _idle := 0.0
var _seat := -1
var _tilt := Vector3.ZERO


func build() -> void:
	camera = Camera3D.new()
	camera.fov = 76.0
	camera.near = 0.04
	camera.far = 2600.0
	add_child(camera)
	# Painel aceso e um resto de luz do céu, para o interior se ler.
	for glow: Array in [["#ffb060", 0.3, Vector3(-0.4, 1.0, -0.42)], ["#a9b8c8", 0.4, Vector3(0.0, 1.45, 0.1)]]:
		var light := OmniLight3D.new()
		light.light_color = Color(glow[0])
		light.light_energy = glow[1] * 0.45
		light.omni_range = 1.4
		light.position = glow[2]
		add_child(light)
	lamp = SpotLight3D.new()
	lamp.light_color = Color("#ffd6a2")
	lamp.light_energy = 12.0
	lamp.spot_range = 55.0
	lamp.spot_angle = 17.0
	lamp.light_volumetric_fog_energy = 1.6
	lamp.hide()
	add_child(lamp)


## Prepara o corpo de quem pode se sentar. `number` é o caçador, 1 ou 2.
func add_rider(peer: int, number: int) -> void:
	for seat in range(2):
		var before := get_child_count()
		var skeleton := Seated.seat(self, number, HIPS[seat], seat == Seat.DRIVER)
		if skeleton == null:
			continue
		var body := get_child(before) as Node3D
		body.hide()
		_bodies[Vector2i(peer, seat)] = {"body": body, "skeleton": skeleton, "hands": Hands.new(self, skeleton) if seat == Seat.DRIVER else null}


func remove_rider(peer: int) -> void:
	for seat in range(2):
		var key := Vector2i(peer, seat)
		if _bodies.has(key):
			(_bodies[key].body as Node).queue_free()
			_bodies.erase(key)


func seat_of(peer: int) -> int:
	return peers.find(peer) if peer != 0 else -1


## Aplica a ocupação decidida pelo anfitrião. `me` é o jogador deste computador.
func occupy(now: Array[int], me: int) -> void:
	peers = now
	for key: Vector2i in _bodies:
		var seated := peers[key.y] == key.x
		_bodies[key].body.visible = seated
		if seated and key.x == me:
			# A própria cabeça ficaria na frente da câmera.
			var skeleton: Skeleton3D = _bodies[key].skeleton
			var neck := Seated.bone(skeleton, "Neck")
			if neck >= 0:
				skeleton.set_bone_pose_scale(neck, Vector3.ONE * 0.001)
	var seat := seat_of(me)
	if seat != _seat:
		_seat = seat
		_look = Vector2(0, -0.1)
		leaning = false
		lean = 0.0
	if seat >= 0:
		camera.make_current()


func turn(motion: Vector2) -> void:
	_look.x = clampf(_look.x - motion.x, -LOOK_LIMIT.x, LOOK_LIMIT.x)
	_look.y = clampf(_look.y - motion.y, -LOOK_LIMIT.y, LOOK_LIMIT.y)
	_idle = 0.0


## Vira os olhos para os lados ao volante, com o carro andando.
func advance(delta: float, speed: float, steer_angle: float, jolt: float) -> void:
	if _seat < 0:
		lamp.visible = lamp.visible and leaning
		return
	_idle += delta
	if _seat == Seat.DRIVER and _idle > REST_AFTER and absf(speed) > 2.0:
		_look = _look.lerp(Vector2(steer_angle * 0.35, -0.09), 1.0 - exp(-1.6 * delta))
	lean = move_toward(lean, 1.0 if leaning and _seat == Seat.PASSENGER else 0.0, delta * 2.4)
	var shake := jolt * sway * clampf(absf(speed) / 12.0, 0.0, 1.0)
	var beat := Time.get_ticks_msec() * 0.001
	_tilt = _tilt.lerp(Vector3(0, 0, steer_angle * absf(speed) * 0.006 * sway), 1.0 - exp(-4.0 * delta))
	camera.position = EYES[_seat] + Vector3(0.5, 0.06, -0.12) * smoothstep(0.0, 1.0, lean)
	camera.position.y += (sin(beat * 23.0) + sin(beat * 37.0)) * 0.0035 * shake
	camera.rotation = Vector3(_look.y, _look.x, _tilt.z)


## As mãos de quem dirige, seja quem for.
func hands() -> Hands:
	var key := Vector2i(peers[0], Seat.DRIVER)
	return _bodies[key].hands if peers[0] != 0 and _bodies.has(key) else null


func wants_lamp() -> bool:
	return _seat == Seat.PASSENGER and lean > 0.6
