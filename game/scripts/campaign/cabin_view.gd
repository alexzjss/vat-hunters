extends Node3D

## As passagens vistas de dentro do Maverick parado: ao anoitecer as mãos conferem a
## lanterna; depois de uma noite perdida, acorda-se com o vidro marcado por fora.
## Só imagem e som: o tempo, as falas e o fim são de phase_scene.gd.

const HeroModel := preload("res://scripts/hero_model.gd")
const CarInterior := preload("res://scripts/car/car_interior.gd")
const Seated := preload("res://scripts/cinematics/seated_hunter.gd")
const HandPose := preload("res://scripts/cinematics/hand_pose.gd")
const Audio := preload("res://scripts/case_audio.gd")
const Glass := preload("res://shaders/campaign_glass.gdshader")
const Grime := preload("res://shaders/campaign_grime.gdshader")

## Onde a lanterna espera, em cima do painel, e onde é conferida, na frente do peito.
const REST_AT := Vector3(0.0, 1.12, -0.36)
const CHECK := Vector3(0.13, -0.15, -0.36)
## Sons do anoitecer e do amanhecer: [segundo, arquivo, volume].
const DUSK_CUES := [[2.3, "items/pickup", -10.0], [5.4, "items/flash_click", -8.0], [6.6, "items/flash_slap", -9.0],
	[7.3, "items/flash_click", -8.0], [14.6, "items/flash_click", -5.0]]
const DAWN_CUES := [[1.6, "car_seat", -10.0], [4.2, "creak", -20.0], [11.8, "car_latch", -8.0]]

var car: Node3D
var camera: Camera3D
var kind := ""
var _cycle: Node
var _night := 1
var _driver := true
var _eye := Vector3.ZERO
var _riders: Array[Dictionary] = []
var _me := -1
var _torch: Node3D
var _beam: SpotLight3D
var _glass: ShaderMaterial
var _grime: ShaderMaterial
var _dash: OmniLight3D
## Um resto da luz do céu dentro da cabine, na medida da hora.
var _sky_fill: OmniLight3D
var _previous: Camera3D
var _last := -1.0
var _bones := {}


## `hunter`: quem está ao volante (0 Renato, 1 Anderson). `seat`: 0 dirige, 1 carona.
func build(scene_kind: String, at: Transform3D, cycle: Node, hunter: int, seat: int, both: bool, night: int) -> void:
	kind = scene_kind
	_cycle = cycle
	_night = night
	_driver = seat == 0
	car = Node3D.new()
	add_child(car)
	car.global_transform = at
	var model := HeroModel.load_model("vehicles/maverick_v8_gt")
	if model != null:
		if HeroModel.fit(model, PI / 2.0, Vector3.AXIS_Z, 4.6, Vector3.ZERO):
			car.add_child(model)
			CarInterior.apply(car, model)
		else:
			model.free()
	_eye = Vector3(-0.40 if _driver else 0.40, 1.32, 0.24)
	# Na derrota os bancos ficam vazios.
	for place in range(2):
		if kind == "lost" or (place == 1 and not both):
			continue
		_seat(place, hunter if place == 0 else 1 - hunter, place == seat)
	_previous = get_viewport().get_camera_3d()
	camera = Camera3D.new()
	camera.fov = 70.0
	camera.near = 0.04
	camera.far = 400.0
	camera.position = _eye
	car.add_child(camera)
	camera.make_current()
	_build_torch()
	_build_glass()
	_dash = OmniLight3D.new()
	_dash.light_color = Color("#ffb060")
	_dash.omni_range = 1.4
	_dash.position = Vector3(-0.38, 1.0, -0.36)
	car.add_child(_dash)
	_sky_fill = OmniLight3D.new()
	_sky_fill.omni_range = 1.8
	_sky_fill.light_specular = 0.0
	_sky_fill.position = Vector3(0, 1.25, 0.3)
	car.add_child(_sky_fill)
	step(0.0, 1.0)


func _seat(place: int, hunter: int, mine: bool) -> void:
	var skeleton := Seated.seat(car, hunter + 1, Seated.DRIVER_HIPS if place == 0 else Seated.PASSENGER_HIPS, place == 0)
	if skeleton == null:
		return
	_riders.append({"skeleton": skeleton, "rest": Seated.gaze_rest(skeleton), "driver": place == 0})
	if not mine:
		return
	_me = _riders.size() - 1
	var neck := Seated.bone(skeleton, "Neck")
	var head := Seated.bone(skeleton, "Head")
	if neck >= 0 and head >= 0:
		_eye = Seated.at_car(car, skeleton, head) + Vector3(0, 0.15, 0.03)
		# A própria cabeça ficaria na frente da câmera.
		skeleton.set_bone_pose_scale(neck, Vector3.ONE * 0.001)
	for i in range(skeleton.get_bone_count()):
		_bones[i] = skeleton.get_bone_pose_rotation(i)
	_grime = ShaderMaterial.new()
	_grime.shader = Grime
	for mesh: MeshInstance3D in skeleton.find_children("*", "MeshInstance3D", true, false):
		mesh.material_overlay = _grime


func _build_torch() -> void:
	_torch = Node3D.new()
	car.add_child(_torch)
	var model := HeroModel.load_model("equipment/flashlight")
	if model != null:
		if HeroModel.fit(model, 0.0, Vector3.AXIS_Z, 0.2, Vector3(0, -0.02, 0)):
			_torch.add_child(model)
		else:
			model.free()
	_beam = SpotLight3D.new()
	_beam.light_color = Color("#ffd6a2")
	_beam.spot_range = 24.0
	_beam.spot_angle = 27.0
	_beam.shadow_enabled = true
	_beam.position = Vector3(0, 0, -0.13)
	_beam.light_energy = 0.0
	_torch.add_child(_beam)
	_torch.visible = kind != "lost"


func _build_glass() -> void:
	var pane := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(1.38, 0.68)
	pane.mesh = quad
	_glass = ShaderMaterial.new()
	_glass.shader = Glass
	_glass.render_priority = 3
	pane.material_override = _glass
	pane.position = Vector3(0, 1.286, -0.603)
	pane.rotation.x = 1.06
	car.add_child(pane)


## Quem olha está no segundo `at` de uma cena de `length` segundos.
func step(at: float, length: float) -> void:
	# O mundo pode trocar a câmera no meio (alguém saiu do banco): vale a da cena.
	if not camera.is_current():
		_previous = get_viewport().get_camera_3d()
		camera.make_current()
	match kind:
		"dusk": _dusk(at, length)
		"dawn": _dawn(at, length)
		"lost": _lost(at, length)
	_glass.set_shader_parameter(&"tint", _cycle.mist_tint())
	var air: Environment = _cycle.environment
	_sky_fill.light_color = air.ambient_light_color
	_sky_fill.light_energy = 0.6 * air.ambient_light_energy
	for cue: Array in DUSK_CUES if kind == "dusk" else (DAWN_CUES if kind == "dawn" else []):
		if float(cue[0]) > _last and float(cue[0]) <= at:
			_sound(cue[1], cue[2])
	_last = at


## Pega a lanterna do painel, testa, bate nela, e espera no escuro até acender.
func _dusk(at: float, length: float) -> void:
	var take := smoothstep(1.3, 2.4, at)
	var lift := smoothstep(2.5, 4.4, at)
	var lower := smoothstep(8.3, 10.0, at)
	var ready := smoothstep(13.4, 14.5, at)
	var hand := REST_AT.lerp(_eye + CHECK, lift)
	hand += Vector3(0.04, -0.2, 0.05) * lower * (1.0 - ready) + Vector3(0.04, -0.06, -0.04) * ready
	# O tapa na lanterna que falhou.
	hand.y -= 0.02 * sin(clampf((at - 6.55) / 0.28, 0.0, 1.0) * PI)
	var point := Vector3(0.05, -0.02, -1.0).lerp(Vector3(-0.72, 0.16, -0.62), lift * (1.0 - lower)).normalized()
	_hold(hand, point, take)
	var on := 0.0
	if at > 5.4 and at < 6.6:
		on = 0.55 * float(sin(at * 47.0) * sin(at * 19.0) > -0.1)
	elif at >= 7.3 and at < 8.0:
		on = 1.0
	elif at >= 14.6:
		on = 1.0
	_beam.light_energy = 12.0 * on
	_dash.light_energy = lerpf(0.0, 0.32, smoothstep(6.0, 11.0, at)) * (1.0 - smoothstep(12.2, 12.6, at))
	_glass.set_shader_parameter(&"creep", smoothstep(4.0, length - 1.5, at) * 0.85)
	var down := smoothstep(1.0, 2.0, at) - smoothstep(8.6, 10.2, at)
	_look(lerpf(0.0, -0.22 if _driver else 0.2, down), lerpf(-0.04, -0.3, down) + 0.008 * sin(at * 1.6))
	for i in range(_riders.size()):
		if i != _me:
			var glance := smoothstep(6.4, 7.0, at) - smoothstep(8.4, 9.2, at)
			Seated.gaze(car, _riders[i].skeleton, _riders[i].rest, (0.7 if _riders[i].driver else -0.7) * -glance, -0.12 * (1.0 - glance), not _riders[i].driver)


## Acorda caído para a frente, olha a mão, ouve o grito e procura de onde veio.
func _dawn(at: float, _length: float) -> void:
	var wake := smoothstep(0.6, 3.0, at)
	var see := smoothstep(3.4, 4.8, at) - smoothstep(7.4, 8.6, at)
	var seek := smoothstep(8.9, 10.2, at)
	_glass.set_shader_parameter(&"breath", lerpf(1.0, 0.78, smoothstep(5.0, 14.0, at)))
	_glass.set_shader_parameter(&"claws", _night)
	_dash.light_energy = 0.0
	_torch.position = REST_AT + Vector3(0.12, -0.02, 0.0)
	_torch.rotation = Vector3(0, 1.1, 0)
	_look(lerpf(0.0, 0.5 if _driver else -0.5, seek) + 0.15 * see * (1.0 if _driver else -1.0),
		lerpf(-0.75, -0.06, wake) - 0.3 * see, lerpf(0.22, 0.0, wake))
	var side := -1.0
	_restore()
	if _me >= 0:
		var tool := HandPose.new(car, _riders[_me].skeleton)
		var wrist := tool.bone("LeftHand")
		if wrist >= 0 and see > 0.001:
			var up := Vector3(0.18, 0.95, -0.35)
			# Palma e depois as costas da mão.
			var palm := Vector3(0.2, 0.1, 1.0).rotated(up.normalized(), 1.5 * smoothstep(5.6, 6.6, at))
			var from := tool.at(wrist)
			tool.place("Left", side, from.lerp(_eye + Vector3(-0.03, -0.235, -0.27), see), up, palm, Vector3(-1, -0.8, 0.3))
			tool.curl("Left", side, up, palm, [0.16, 0.26, 0.2])
	_dirty(0.4 + 0.15 * _night)


## Ninguém nos bancos; o vidro fecha de vez.
func _lost(at: float, length: float) -> void:
	_glass.set_shader_parameter(&"breath", 0.35)
	_glass.set_shader_parameter(&"claws", 3)
	_glass.set_shader_parameter(&"creep", smoothstep(2.0, length, at))
	_dash.light_energy = 0.25 * (1.0 - smoothstep(8.0, 11.0, at)) * absf(sin(at * 9.0) * sin(at * 3.1) + 0.4)
	var turn := smoothstep(3.0, 9.0, at)
	_look(lerpf(-1.05 if _driver else 1.05, 0.0, turn), lerpf(-0.42, -0.08, turn))


func _look(yaw: float, pitch: float, roll := 0.0) -> void:
	camera.position = _eye
	camera.rotation = Vector3(pitch, yaw, roll)


func _restore() -> void:
	if _me < 0:
		return
	var skeleton: Skeleton3D = _riders[_me].skeleton
	for i: int in _bones:
		skeleton.set_bone_pose_rotation(i, _bones[i])


## A mão direita em volta da lanterna; `amount` 0 deixa a mão onde estava.
func _hold(at: Vector3, point: Vector3, amount: float) -> void:
	_restore()
	var level := Basis.looking_at(point, Vector3.UP)
	_torch.transform = Transform3D(level, at)
	if _me < 0 or amount <= 0.001:
		return
	var tool := HandPose.new(car, _riders[_me].skeleton)
	var wrist := tool.bone("RightHand")
	if wrist < 0:
		return
	# Por cima do cabo: dedos para a esquerda, palma para baixo.
	var fingers := (-level.x + level.y * 0.1 - level.z * 0.15).normalized()
	var palm := -level.y
	var grip := at + level.y * 0.034 + level.x * 0.07 + level.z * 0.03
	tool.place("Right", 1.0, tool.at(wrist).lerp(grip, amount), fingers, palm, Vector3(1, -1, 0.3))
	tool.curl("Right", 1.0, fingers, palm, [0.75 * amount, 1.15 * amount, 0.8 * amount])


func _dirty(amount: float) -> void:
	if _grime == null or _me < 0:
		return
	var skeleton: Skeleton3D = _riders[_me].skeleton
	_grime.set_shader_parameter(&"amount", clampf(amount, 0.0, 1.0))
	for pair: Array in [["LeftHandMiddle1", &"hand_a"], ["RightHandMiddle1", &"hand_b"]]:
		var joint := Seated.bone(skeleton, pair[0])
		if joint >= 0:
			_grime.set_shader_parameter(pair[1], car.global_transform * Seated.at_car(car, skeleton, joint))


func _sound(file: String, volume: float) -> void:
	var player := AudioStreamPlayer.new()
	player.stream = Audio.clip("res://assets/audio/%s.ogg" % file)
	player.bus = &"SFX"
	player.volume_db = volume
	add_child(player)
	if player.stream != null:
		player.play()


func close() -> void:
	if is_instance_valid(_previous):
		_previous.make_current()
	queue_free()
