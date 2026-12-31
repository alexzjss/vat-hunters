## O Maverick em movimento: quatro raios de suspensão, atrito por piso e motor. A
## frente é -Z e a origem fica no chão. Só simula em quem manda no carro (`driving`);
## nos outros segue as poses recebidas. As regras de assento, gasolina e atolamento
## ficam com o mundo.
extends RigidBody3D

## `at` é onde bateu, no espaço do carro.
signal crashed(force: float, at: Vector3)
signal shifted()

const World := preload("res://scripts/world/world_data.gd")
const HeroModel := preload("res://scripts/hero_model.gd")
const CarInterior := preload("res://scripts/car/car_interior.gd")
const Doors := preload("res://scripts/car/car_doors.gd")
const Wheels := preload("res://scripts/car/car_wheels.gd")
const Parts := preload("res://scripts/car/car_parts.gd")
const Dash := preload("res://scripts/car/car_dash.gd")
const Audio := preload("res://scripts/case_audio.gd")

const MASS := 1350.0
const TRACK := 0.76
const AXLES: Array[float] = [-1.4, 1.24]
const MOUNT := 0.78
const REACH := 0.25
const SPRING := 34000.0
const DAMPER := 3300.0
const GRAVITY := 9.8
## [aderência, velocidade de cruzeiro, freio de rolagem]
const GRIP := {
	World.Surface.ASPHALT: [1.05, 18.6, 0.25],
	World.Surface.DIRT: [0.7, 12.6, 0.5],
	World.Surface.SNOW: [0.46, 11.2, 0.5],
	World.Surface.GRASS: [0.58, 8.5, 1.1],
	World.Surface.FOREST: [0.55, 7.0, 1.4],
	World.Surface.WATER: [0.35, 3.0, 4.0],
	World.Surface.MUD: [0.4, 5.0, 1.9],
	World.Surface.DRIFT: [0.36, 5.0, 1.9],
}

## true em quem simula o carro neste computador.
var driving := true:
	set(value):
		driving = value
		freeze = not value
var throttle := 0.0
var brake := 0.0
## -1 esquerda, 1 direita.
var steer := 0.0
var handbrake := true
var engine_on := false
var held := false
var speed := 0.0
var steer_angle := 0.0
var surface := World.Surface.ASPHALT
var lights_on := false:
	set(value):
		lights_on = value
		for beam in beams:
			beam.visible = value and not _lights_ghost and not (dead_beam and beam == beams[0])
## Estrago de 0 a 1 e os amassados (x, y, z, fundura). Só aparência.
var wear := 0.0
var dents: Array[Vector4] = []
var grime := 0.0
var dead_beam := false
## Encontros: o motor morre ou os faróis se apagam por um instante.
var _engine_ghost := false
var _lights_ghost := false
var dash: Dash
var steering: Node3D
var trunk_lid: Node3D
## 0 fechado, 1 aberto. A B3 chama `open_trunk`.
var trunk_open := 0.0
var beams: Array[SpotLight3D] = []
var shell: Node3D
var doors: Array[Node3D] = []
var wheels: Array[Node3D] = []
## Onde a B3 monta o porta-malas (berços, mochila e quadro).
var trunk_point: Marker3D
var rock := 0.0

var _spin := [0.0, 0.0, 0.0, 0.0]
var _drop := [0.0, 0.0, 0.0, 0.0]
var _last_velocity := Vector3.ZERO
var _target := Transform3D.IDENTITY
var _target_speed := 0.0
var _engine: AudioStreamPlayer3D
var _roll: AudioStreamPlayer3D
var _knock: AudioStreamPlayer3D
var _revs := 0.0
var _gear := 1
var _skin: ShaderMaterial
var _trunk_goal := 0.0
var _horn_player: AudioStreamPlayer3D


func _ready() -> void:
	mass = MASS
	center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	center_of_mass = Vector3(0, 0.42, 0.02)
	collision_layer = 1
	collision_mask = 1
	can_sleep = false
	freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
	linear_damp = 0.0
	angular_damp = 0.6
	contact_monitor = true
	max_contacts_reported = 4
	var slick := PhysicsMaterial.new()
	slick.friction = 0.25
	physics_material_override = slick
	for part: Array in [[Vector3(1.72, 0.55, 4.45), Vector3(0, 0.74, 0)], [Vector3(1.3, 0.5, 2.0), Vector3(0, 1.23, 0.25)]]:
		var holder := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = part[0]
		holder.shape = box
		holder.position = part[1]
		add_child(holder)
	shell = Node3D.new()
	add_child(shell)
	var model := HeroModel.load_model("vehicles/maverick_v8_gt")
	if model != null and HeroModel.fit(model, PI / 2.0, Vector3.AXIS_Z, 4.6, Vector3.ZERO):
		shell.add_child(model)
		CarInterior.apply(shell, model)
		doors = Doors.split(shell, model)
		wheels = Wheels.split(shell, model)
		steering = Parts.steering_wheel(shell, model)
		trunk_lid = Parts.trunk(shell, model)
		_skin = (model.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).material_override as ShaderMaterial
	dash = Dash.new()
	shell.add_child(dash)
	trunk_point = Marker3D.new()
	trunk_point.name = "TrunkPoint"
	trunk_point.position = Vector3(0, 0.64, 1.71)
	shell.add_child(trunk_point)
	for side: float in [-1.0, 1.0]:
		var beam := SpotLight3D.new()
		beam.position = Vector3(side * 0.66, 0.78, -2.45)
		beam.rotation_degrees = Vector3(-2.6, -side * 2.4, 0)
		beam.light_color = Color("#ffe2bc")
		beam.light_energy = 95.0
		beam.light_volumetric_fog_energy = 0.5
		beam.spot_range = 85.0
		beam.spot_angle = 41.0
		beam.spot_angle_attenuation = 1.6
		beam.spot_attenuation = 0.7
		beam.visible = lights_on
		shell.add_child(beam)
		beams.append(beam)
	_engine = Audio.spatial(self, Audio.loop(Audio.clip("res://assets/audio/menu_engine.ogg")), -80.0, 90.0, Vector3(0, 0.8, -1.4))
	_roll = Audio.spatial(self, Audio.loop(Audio.clip("res://assets/audio/car_gravel.ogg")), -80.0, 45.0, Vector3(0, 0.2, 0))
	_knock = Audio.spatial(self, Audio.clip("res://assets/audio/car_slam.ogg"), -4.0, 60.0, Vector3(0, 0.8, -1.5))
	_target = global_transform


func place(at: Transform3D) -> void:
	global_transform = at
	_target = at
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	_last_velocity = Vector3.ZERO
	speed = 0.0


func tipped() -> bool:
	return global_basis.y.y < 0.35


## Pose recebida de quem dirige.
func follow(at: Transform3D, now_speed: float, wheel: float, gas: float) -> void:
	if _target.origin.distance_to(at.origin) > 12.0:
		global_transform = at
	_target = at
	_target_speed = now_speed
	steer_angle = wheel
	throttle = gas


func _physics_process(delta: float) -> void:
	surface = World.surface_at(global_position.x, global_position.z)
	if not driving:
		# Entre uma pose e outra, avança com a velocidade informada.
		_target.origin -= _target.basis.z * _target_speed * delta
		global_transform = global_transform.interpolate_with(_target, 1.0 - exp(-14.0 * delta))
		speed = _target_speed
		return
	var change := (linear_velocity - _last_velocity).length()
	if change > 3.2 and get_contact_count() > 0:
		var toward := (global_basis.inverse() * (_last_velocity - linear_velocity)).normalized()
		crashed.emit(change, Vector3(clampf(toward.x * 1.6, -0.85, 0.85), 0.72, clampf(toward.z * 2.6, -2.2, 2.2)))
	_last_velocity = linear_velocity
	speed = -global_basis.z.dot(linear_velocity)
	var lock := lerpf(0.56, 0.13, clampf(absf(speed) / 17.0, 0.0, 1.0))
	steer_angle = move_toward(steer_angle, -clampf(steer, -1.0, 1.0) * lock, delta * lerpf(1.7, 0.7, clampf(absf(speed) / 17.0, 0.0, 1.0)))
	if held:
		# Atolado: as rodas giram, o carro não sai.
		linear_velocity *= 1.0 - minf(1.0, delta * 6.0)
	var space := get_world_3d().direct_space_state
	var touching := 0
	for i in range(4):
		if _wheel(i, space, delta):
			touching += 1
	if touching > 0:
		var flat: float = GRIP[surface][2]
		var rolling := linear_velocity * Vector3(1, 0, 1)
		if rolling.length() > 0.2:
			apply_central_force(-rolling.normalized() * flat * MASS * (1.0 if throttle < 0.05 or surface >= World.Surface.WATER else 0.35))


func _wheel(i: int, space: PhysicsDirectSpaceState3D, delta: float) -> bool:
	var front := i < 2
	var mount := global_transform * Vector3(TRACK * (-1.0 if i % 2 == 0 else 1.0), MOUNT, AXLES[i / 2])
	var down := -global_basis.y
	var length := REACH + Wheels.RADIUS + 0.25
	var query := PhysicsRayQueryParameters3D.create(mount, mount + down * length, 1, [get_rid()])
	var hit := space.intersect_ray(query)
	if hit.is_empty():
		_drop[i] = 0.12
		return false
	var gap: float = mount.distance_to(hit.position)
	var arm: Vector3 = hit.position - global_position
	var velocity := linear_velocity + angular_velocity.cross(arm - global_basis * center_of_mass)
	var normal: Vector3 = hit.normal
	var squeeze := length - gap
	_drop[i] = clampf(MOUNT - Wheels.HEIGHT - (gap - Wheels.RADIUS), -0.16, 0.12)
	var load_force := maxf(0.0, SPRING * squeeze - DAMPER * velocity.dot(normal))
	apply_force(normal * load_force, arm)
	var angle := steer_angle if front else 0.0
	var ahead := (-global_basis.z).rotated(global_basis.y, angle).slide(normal).normalized()
	var side := ahead.cross(normal).normalized()
	var ground: World.Surface = World.surface_at(hit.position.x, hit.position.z)
	var feel: Array = GRIP[ground]
	var limit: float = load_force * feel[0]
	if not front and handbrake and absf(speed) > 1.0:
		limit *= 0.6
	var along := velocity.dot(ahead)
	var share := MASS * 0.25 / delta
	var wanted := 0.0
	var reverse := brake > 0.05 and speed < 0.6 and throttle < 0.05
	if engine_on and not held and not _engine_ghost:
		# Tração traseira, com um pouco na frente para subir a serra sem drama.
		var pull := 0.36 if not front else 0.14
		if reverse:
			wanted -= brake * 4200.0 * pull * clampf(1.0 + speed / 4.5, 0.0, 1.0)
		elif throttle > 0.0:
			var top: float = feel[1]
			wanted += throttle * minf(8600.0, 74000.0 / maxf(3.0, along)) * pull * clampf((top - along) / 2.2, 0.0, 1.0)
	if brake > 0.05 and not reverse:
		wanted -= clampf(along * share, -1.0, 1.0) * brake * 3400.0 * (1.15 if front else 0.85)
	if handbrake and (not front or absf(speed) < 0.5):
		wanted = -clampf(along * share * 0.5, -4200.0, 4200.0)
	elif throttle < 0.05 and brake < 0.05 and absf(speed) < 0.4:
		wanted = -along * share * 0.3
	var slide := -velocity.dot(side) * share * 0.55
	var push := Vector2(wanted, slide)
	if push.length() > limit:
		push = push.normalized() * limit
	# Aplicado um pouco acima do chão, para inclinar sem capotar à toa.
	apply_force(ahead * push.x + side * push.y, arm + global_basis.y * 0.16)
	_spin[i] = along if absf(wanted) < limit * 1.4 else along + signf(wanted) * 6.0
	return true


func _process(delta: float) -> void:
	for i in range(wheels.size()):
		var turn: float = _spin[i] if driving else speed
		if held and i > 1:
			turn = throttle * 9.0
		wheels[i].rotation.x -= turn / Wheels.RADIUS * delta
		var rest := Wheels.HEIGHT
		wheels[i].position.y = lerpf(wheels[i].position.y, rest - (_drop[i] if driving else 0.0), 1.0 - exp(-20.0 * delta))
		if i < 2:
			wheels[i].rotation.y = steer_angle
	if steering != null:
		steering.basis = Basis(Parts.axis(), wheel_turn())
	if trunk_lid != null:
		trunk_open = move_toward(trunk_open, _trunk_goal, delta * 1.6)
		trunk_lid.rotation.x = -Parts.TRUNK_OPEN * smoothstep(0.0, 1.0, trunk_open)
	if absf(speed) > 3.0 and surface in [World.Surface.DIRT, World.Surface.MUD]:
		grime = minf(1.0, grime + delta * (0.05 if surface == World.Surface.MUD else 0.0022))
		if _skin != null:
			_skin.set_shader_parameter("grime", grime)
	shell.position.z = lerpf(shell.position.z, rock * 0.11, 1.0 - exp(-9.0 * delta))
	shell.rotation.x = lerpf(shell.rotation.x, rock * 0.012, 1.0 - exp(-9.0 * delta))
	_sounds(delta)


func _sounds(delta: float) -> void:
	# Três marchas de mentira: o giro cai a cada troca.
	var pace := absf(speed)
	# Sobe e desce em velocidades diferentes, para não ficar trocando no limite.
	var gear := _gear
	if (gear == 1 and pace > 5.8) or (gear == 2 and pace > 11.8):
		gear += 1
	elif (gear == 2 and pace < 4.6) or (gear == 3 and pace < 10.2):
		gear -= 1
	if gear != _gear:
		_gear = gear
		shifted.emit()
	var band: Array = [[0.0, 5.5], [3.0, 11.5], [7.0, 20.0]][gear - 1]
	var wanted := 0.25 + 0.75 * clampf((pace - band[0]) / (band[1] - band[0]), 0.0, 1.0)
	wanted = maxf(wanted * (0.7 + 0.3 * throttle), throttle * 0.95 if held else 0.0)
	_revs = lerpf(_revs, wanted if engine_on and not _engine_ghost else 0.0, 1.0 - exp(-7.0 * delta))
	if _engine.stream != null:
		_set_playing(_engine, (engine_on and not _engine_ghost) or _revs > 0.05)
		_engine.pitch_scale = 0.55 + _revs * 0.95
		_engine.volume_db = lerpf(-17.0, -5.0, _revs) if engine_on and not _engine_ghost else linear_to_db(maxf(0.0001, _revs))
	if _roll.stream != null:
		_set_playing(_roll, pace > 0.6)
		_roll.pitch_scale = 0.7 + pace * 0.03
		_roll.volume_db = lerpf(-34.0, -9.0 if surface != World.Surface.ASPHALT else -19.0, clampf(pace / 13.0, 0.0, 1.0))


func _set_playing(player: AudioStreamPlayer3D, on: bool) -> void:
	if player.playing != on:
		player.playing = on


## Giro do volante em radianos, anti-horário visto por quem dirige.
func wheel_turn() -> float:
	return steer_angle * 2.2


func haunt_engine(on: bool) -> void:
	if _engine_ghost and not on and engine_on:
		var start := Audio.spatial(self, Audio.clip("res://assets/audio/car_starter.ogg"), -6.0, 40.0, Vector3(0, 0.8, -1.4))
		start.finished.connect(start.queue_free)
		if start.stream != null:
			start.play()
	_engine_ghost = on


func haunt_lights(on: bool) -> void:
	_lights_ghost = on
	lights_on = lights_on


func open_trunk(open: bool) -> void:
	_trunk_goal = 1.0 if open else 0.0


## Aplica o estrago decidido pelo anfitrião.
func show_damage(amount: float, marks: Array[Vector4]) -> void:
	wear = amount
	dents = marks
	dead_beam = wear > 0.55
	lights_on = lights_on
	if dash != null:
		dash.set_cracks(wear)
	if wear <= 0.0:
		grime = 0.0
	if _skin == null:
		return
	var padded := PackedVector4Array()
	for mark in marks:
		padded.append(mark)
	padded.resize(8)
	_skin.set_shader_parameter("dents", padded)
	_skin.set_shader_parameter("grime", grime)


## Giro do motor de 0 a 1, para o ponteiro.
func revs() -> float:
	return _revs


func horn() -> void:
	if _horn_player == null:
		_horn_player = Audio.spatial(self, _horn_tone(), 0.0, 220.0, Vector3(0, 0.8, -2.0))
	_horn_player.play()


## Duas notas graves de corneta, geradas aqui até entrar a buzina definitiva.
static func _horn_tone() -> AudioStreamWAV:
	var rate := 22050
	var data := PackedByteArray()
	data.resize(rate * 2 * 7 / 10)
	for i in range(data.size() / 2):
		var t := float(i) / rate
		var shape := minf(1.0, minf(t * 40.0, (0.7 - t) * 18.0))
		var tone := 0.0
		for pitch: float in [349.0, 440.0]:
			for k in range(1, 6):
				tone += sin(TAU * pitch * k * t) / k
		data.encode_s16(i * 2, int(clampf(tone * 0.22 * shape, -1.0, 1.0) * 22000.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.data = data
	return wav


func knock() -> void:
	if _knock.stream != null:
		_knock.play()
