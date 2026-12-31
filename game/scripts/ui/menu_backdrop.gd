extends SubViewportContainer

## Cena viva atrás do menu: o Maverick encostado na beira da estrada ao entardecer,
## os dois do lado de fora e a câmera parada. Só na partida o carro sai.

const Farm := preload("res://scripts/farm.gd")
const Art := preload("res://scripts/world/art.gd")
const Atmosphere := preload("res://scripts/farm_atmosphere.gd")
const HeroModel := preload("res://scripts/hero_model.gd")
const Seated := preload("res://scripts/cinematics/seated_hunter.gd")
const Cabin := preload("res://scripts/ui/car_cabin.gd")
const CarInterior := preload("res://scripts/car/car_interior.gd")
const Settings := preload("res://scripts/game_settings.gd")
const Boarding := preload("res://scripts/cinematics/boarding.gd")
const Doors := preload("res://scripts/car/car_doors.gd")
const Wheels := preload("res://scripts/car/car_wheels.gd")
const Cases := preload("res://scripts/cases/case_catalog.gd")
const Life := preload("res://scripts/ui/menu_life.gd")
const HunterSkin := preload("res://scripts/cinematics/hunter_skin.gd")
const Posed := preload("res://scripts/cinematics/posed_hunter.gd")
const PuffShader := preload("res://shaders/menu_smoke_puff.gdshader")
const MistShader := preload("res://shaders/menu_mist.gdshader")
const ShaftShader := preload("res://shaders/menu_shaft.gdshader")
const FilmShader := preload("res://shaders/menu_film.gdshader")
const Signs3D := preload("res://scripts/ui/menu_signs3d.gd")
const Audio := preload("res://scripts/case_audio.gd")
const Scenery := preload("res://scripts/ui/menu_scenery.gd")
const Sky3D := preload("res://shaders/menu_sky.gdshader")
const RoadShader := preload("res://shaders/menu_road.gdshader")
const RidgeShader := preload("res://shaders/menu_ridge.gdshader")
const GrassShader := preload("res://shaders/menu_grass.gdshader")

## Velocidade de cruzeiro do carro quando parte.
const SPEED := 21.0
## Metade na faixa, metade no acostamento.
const CAR_AT := Vector3(3.6, 0.0, 0.0)
## O take parado: à frente e ao lado do carro, que fica à direita do quadro.
const EYE := Vector3(0.0, 1.05, -5.0)
const LOOK := Vector3(4.6, 1.12, -1.14)
const OPTIONS := ["Jogar solo", "Multijogador", "Opções", "Sair do jogo"]
const CAMPAIGN_OPTIONS := ["Continuar", "Campanha", "Multijogador", "Opções", "Sair do jogo"]
const BELT := 64.0
const OUT_FOV := 45.0
const MOVE_SECONDS := 1.1
const LIGHTS_OUT_SECONDS := 1.6
const SIGNS := ["FAZENDA VALE FRIO  12", "VALES DO SUL  80"]

var still := false
var signs: Signs3D
var options: Array = OPTIONS
## Quem dirige (0 Renato, 1 Anderson); se vale antes de a cena ser montada.
var driver := 0
## Na partida solo o outro fica na beira da estrada.
var alone := false
var cabin: Cabin
## "title" é do lado de fora; "map", "radio", "options" e "quit", dentro do carro.
var view := "title"

var _blend := 1.0
var _from := Transform3D.IDENTITY
var _from_fov := OUT_FOV
var _dome: OmniLight3D
var _backdrop_instant := false
var _lamps: Array[Light3D] = []
var _lamp_energy := PackedFloat32Array()
var _lights_out := 0.0
var _viewport: SubViewport

var _leaving := 0.0
var _leave_seconds := 0.0
var _leave_sign: Node3D
var _road_signs: Array[Node3D] = []

var _camera: Camera3D
## Os dois do lado de fora e os mesmos dois nos bancos, que só aparecem na partida.
var _outdoors: Array[RefCounted] = []
var _seated: Array[Node3D] = []
var _engine: AudioStreamPlayer
var _doors: Array[Node3D] = []
var _driver_bones: Skeleton3D
var _life: Life
var _wheels: Array[Node3D] = []
var _talk: Array = []
var _last_t := -1.0
var _rolled := 0.0
var _burst: CPUParticles3D
var _exhaust: CPUParticles3D
var _tyre_smoke: CPUParticles3D
var _wheel_rest: Array[Vector3] = []
var _talk_seconds := 0.0
var _boarding: Boarding
var _stage: Array[Light3D] = []
var _stage_energy := PackedFloat32Array()
var _film: ShaderMaterial
var _car: Node3D
var _scrolled: Array[ShaderMaterial] = []
var _belts: Array[Dictionary] = []
var _ridges: Array[Dictionary] = []
var _travel := 0.0
var _clock := 0.0


func _ready() -> void:
	stretch = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_viewport = SubViewport.new()
	_viewport.own_world_3d = true
	_viewport.size_2d_override_stretch = true
	Settings.smooth(_viewport)
	add_child(_viewport)
	_fit_resolution()
	var world := Node3D.new()
	_viewport.add_child(world)
	_build_air(world)
	_build_ground(world)
	_build_ridges(world)
	_build_trees(world)
	_build_roadside(world)
	_build_signs(world)
	_build_car(world)
	_build_sound()
	_build_billboard(world)
	_build_pebbles(world)
	_build_smoke(world)
	_build_haze(world)
	_build_stage(world)
	_build_film()
	_camera = Camera3D.new()
	_camera.fov = OUT_FOV
	_camera.far = 700.0
	world.add_child(_camera)
	_camera.look_at_from_position(EYE, LOOK)
	_from = _car.global_transform.affine_inverse() * _camera.global_transform
	_camera.make_current()


## A cena 3D é desenhada nos pixels reais da janela (antes saía em 720p, esticada);
## mouse e setas continuam nas coordenadas do menu.
func _fit_resolution() -> void:
	var root := get_tree().root
	var logical := root.get_visible_rect().size
	var factor := 1.0 if DisplayServer.get_name() == "headless" else root.get_final_transform().get_scale().x
	var pixels := Vector2i((logical * factor).round())
	_viewport.scaling_3d_scale = root.scaling_3d_scale
	if pixels == _viewport.size and Vector2i(logical) == _viewport.size_2d_override:
		return
	_viewport.size = pixels
	_viewport.size_2d_override = Vector2i(logical)
	scale = Vector2.ONE / factor


func _build_billboard(world: Node3D) -> void:
	signs = Signs3D.new()
	world.add_child(signs)
	signs.build(options, Vector3(10.6, 0.0, -0.55), Vector3(5.4, 0.0, -3.6), EYE, Scenery.height)


## O carro acelera estrada adiante e passa por uma placa com o nome do destino.
func depart(destination: String, seconds: float, talk: Variant = null) -> void:
	still = false
	_leaving = 0.0001
	_leave_seconds = seconds
	cabin.stow_map()
	# A partida começa da pose em que os dois estiverem.
	_life.stop()
	for i in range(_outdoors.size()):
		if not _life.current[i].is_empty():
			_outdoors[i].idle = _life.current[i]
	var case_id := ""
	for entry: Dictionary in Cases.CASES:
		if entry.location == destination:
			case_id = entry.id
	_talk = Boarding.LINES.get(case_id, Boarding.LINES_DEFAULT) if talk == null else talk
	_talk_seconds = Boarding.TALK if _talk.size() == 2 else 0.0
	_last_t = -1.0
	_boarding = Boarding.new()
	_boarding.alone = alone
	if alone and _outdoors.size() == 2:
		var ground := Node3D.new()
		_car.get_parent().add_child(ground)
		ground.position = CAR_AT
		_outdoors[1].stay(ground)
	_boarding.setup(_car, _doors, _outdoors, _seated, _driver_bones)
	signs.light(-1)
	# Só a placa do destino fica na beira da estrada.
	for sign: Node3D in _road_signs:
		sign.hide()
	_leave_sign = Node3D.new()
	_car.get_parent().add_child(_leave_sign)
	var green := _flat(Color("#14513a"), 0.45)
	var steel := _flat(Color("#6c6862"), 0.4, 0.6)
	for x: float in [-1.6, 1.6]:
		_box(_leave_sign, Vector3(0.14, 3.0, 0.14), Vector3(x, 1.5, -0.08), steel)
	_box(_leave_sign, Vector3(4.6, 1.3, 0.05), Vector3(0, 3.3, -0.03), _flat(Color("#d8d8cc"), 0.45))
	_box(_leave_sign, Vector3(4.42, 1.14, 0.06), Vector3(0, 3.3, -0.015), green)
	var text := Label3D.new()
	text.text = destination.to_upper()
	text.font_size = 80
	text.pixel_size = 0.0037
	text.modulate = Color("#f2f2e6")
	text.position = Vector3(0, 3.3, 0.03)
	_leave_sign.add_child(text)
	_leave_sign.position = Vector3(7.0, 0, -48.0)


func _process(delta: float) -> void:
	_clock += delta
	_fit_resolution()
	for material in _scrolled:
		material.set_shader_parameter("travel", _travel)
	for belt: Dictionary in _belts:
		(belt.node as Node3D).position.z = float(belt.offset) + fposmod(_travel, float(belt.length))
	# Parado, o carro só treme de leve com o motor esfriando.
	_car.position = CAR_AT
	_car.rotation = Vector3.ZERO
	if _wheel_rest.is_empty():
		for wheel in _wheels:
			_wheel_rest.append(wheel.position)
	if _leaving > 0.0:
		_depart_step(delta)
		return
	_life.step(delta, view == "title")
	_update_lamps(delta)
	_move_camera(delta)


## A partida: o roteiro move os dois, as portas, o carro e a câmera.
func _depart_step(delta: float) -> void:
	_leaving += delta
	var raw := clampf(_leaving / _leave_seconds, 0.0, 1.0) * (_talk_seconds + _boarding.length())
	var t := _boarding.story(maxf(raw - _talk_seconds, 0.0))
	var talking := raw < _talk_seconds
	_boarding.pose(t, _clock)
	_say(raw)
	if talking:
		# Os dois se viram um para o outro enquanto falam.
		for i in range(_outdoors.size()):
			var turn := smoothstep(0.1, 0.7, raw) - smoothstep(Boarding.TALK - 0.5, Boarding.TALK, raw)
			_outdoors[i].breathe(_clock, i * 1.9, (-0.9 if i == 0 else 0.8) * turn, 0.05 * turn * sin(raw * 6.0 + i))
	_play_sounds(t if not talking else -1.0)
	if _engine != null and t >= Boarding.IGNITION and not _engine.playing:
		_engine.play()
	# Os faróis só acendem quando o motor pega, com um tranco.
	var lit := smoothstep(Boarding.IGNITION, Boarding.IGNITION + 0.25, t)
	for i in range(_lamps.size()):
		var headlight := _lamps[i] is SpotLight3D
		_lamps[i].light_energy = _lamp_energy[i] * (lerpf(0.15, 1.6, lit) if headlight else 1.0)
	var shake := (smoothstep(Boarding.IGNITION, Boarding.IGNITION + 0.1, t) - smoothstep(Boarding.IGNITION + 0.3, Boarding.IGNITION + 0.9, t)) * 0.012
	shake += 0.002 * lit
	var away := clampf((t - Boarding.PULL_AWAY) / (Boarding.TOTAL - Boarding.PULL_AWAY), 0.0, 1.0)
	_car.position.z = CAR_AT.z - pow(away, 2.0) * 75.0
	_car.position.x = lerpf(CAR_AT.x, 1.75, smoothstep(0.0, 0.5, away))
	_car.position.y = sin(_clock * 63.0) * shake
	# A suspensão cede quando cada um senta.
	for sit: float in [Boarding.DRIVER_SIT] if alone else [Boarding.DRIVER_SIT, Boarding.PASSENGER_SIT]:
		var sat := t - sit
		if sat > 0.0 and sat < 0.9:
			_car.position.y -= 0.024 * sin(sat * 11.0) * exp(-sat * 4.5)
	# Embica para a pista e endireita.
	_car.rotation.y = sin(clampf(away / 0.5, 0.0, 1.0) * PI) * 0.2
	# Cada porta que bate balança o carro.
	for shut: float in [Boarding.DRIVER_SHUT] if alone else [Boarding.DRIVER_SHUT, Boarding.PASSENGER_SHUT]:
		var since := t - shut
		if since > 0.0 and since < 0.7:
			_car.rotation.z = sin(since * 22.0) * 0.011 * exp(-since * 7.0) * (1.0 if shut == Boarding.DRIVER_SHUT else -1.0)
	# Na arrancada a traseira afunda e o bico levanta; depois balança e assenta.
	var since_go := t - Boarding.PULL_AWAY
	var pitch := 0.0
	if since_go > 0.0:
		pitch = 0.038 * smoothstep(0.0, 0.3, since_go) * (1.0 - smoothstep(0.7, 1.7, since_go))
		if since_go > 1.2:
			pitch -= 0.011 * sin((since_go - 1.2) * 7.0) * exp(-(since_go - 1.2) * 2.2)
	_car.rotation.x = pitch
	# As rodas giram com o caminho andado; as traseiras patinam na saída.
	_rolled = CAR_AT.z - _car.position.z
	var spin := 16.0 * smoothstep(0.0, 0.8, since_go)
	for i in range(_wheels.size()):
		var rest := _wheel_rest[i]
		_wheels[i].rotation.x = -_rolled / Wheels.RADIUS - (spin if rest.z > 0.0 else 0.0)
		# A carroceria se mexe na suspensão; as rodas ficam no chão.
		_wheels[i].position.y = rest.y - (_car.position.y - CAR_AT.y) + rest.z * sin(pitch)
	_burst.emitting = away > 0.0 and away < 0.35
	_tyre_smoke.emitting = since_go > 0.0 and since_go < 0.9
	_exhaust.emitting = t >= Boarding.IGNITION
	_exhaust.position = _car.transform * Vector3(0.52, 0.34, 2.42)
	# Uma baforada quando o motor pega e outra na aceleração.
	var rev := 1.0 if t < Boarding.IGNITION + 0.6 or (since_go > 0.0 and since_go < 1.2) else 0.45
	_exhaust.scale_amount_max = 0.55 * rev
	var view_now: Array = _boarding.shot(t)
	var eye: Vector3 = CAR_AT + view_now[0]
	var at: Vector3 = CAR_AT + view_now[1]
	if t >= Boarding.PULL_AWAY:
		at = at.lerp(_car.position + Vector3(0, 0.9, 0), smoothstep(0.0, 0.45, away))
	_camera.near = 0.03
	# Perto do para-brisa a luz principal estouraria os rostos.
	_stage[0].light_energy = _stage_energy[0] * (1.0 - 0.8 * (smoothstep(8.0, 8.15, t) - smoothstep(9.7, 9.85, t)))
	_film.set_shader_parameter("bars", 0.085 * smoothstep(0.0, 1.2, raw))
	_camera.fov = view_now[2]
	if talking:
		var close: Array = Boarding.TALK_SHOT
		var k := smoothstep(0.0, 1.0, raw / Boarding.TALK)
		eye = CAR_AT + (close[0] as Vector3).lerp(close[1], k)
		at = CAR_AT + (close[2] as Vector3)
		_camera.fov = close[3]
	if alone and t >= Boarding.MIRROR_AT:
		eye = _car.transform * (Boarding.MIRROR[0] as Vector3)
		at = _car.transform * (Boarding.MIRROR[1] as Vector3)
		_camera.fov = Boarding.MIRROR[2]
	_camera.look_at_from_position(eye, at)


## Leva a câmera para outro ponto de vista.
func go(to: String, instant := false) -> void:
	if to == view and not instant:
		return
	_from = _car.global_transform.affine_inverse() * _camera.global_transform
	_from_fov = _camera.fov
	view = to
	# Os faróis só começam a apagar quando a câmera chega ao botão.
	_lights_out = -MOVE_SECONDS if to == "quit" else 0.0
	_blend = 1.0 if instant else 0.0
	cabin.open(to, instant)
	if instant:
		_backdrop_instant = true
		_move_camera(0.0)


func settled() -> bool:
	return _blend >= 1.0


## A passagem por dentro da lataria é coberta por um piscar escuro.
func crossing_dark() -> float:
	if _blend >= 1.0 or view != "title" and _from.origin.z < 1.2 and _from.origin.x > -1.2:
		return 0.0
	var outside_before := _from.origin.z > 2.5 or _from.origin.y > 2.0 or absf(_from.origin.x) > 1.2
	if (view == "title") == outside_before:
		return 0.0
	return clampf(1.0 - absf(_blend - 0.5) * 4.0, 0.0, 1.0)


func dark() -> float:
	return clampf((_lights_out - LIGHTS_OUT_SECONDS * 0.45) / (LIGHTS_OUT_SECONDS * 0.55), 0.0, 1.0)


## Ponto da tela de um objeto sob o mouse, de (0,0) a (1,1).
func surface_uv(id: String, mouse: Vector2) -> Vector2:
	return cabin.surface_uv(id, _camera.project_ray_origin(mouse), _camera.project_ray_normal(mouse))


## Onde a câmera quer estar, no espaço do carro, e com que abertura.
func _goal() -> Array:
	if view == "quit":
		# Pelos olhos do motorista: o botão das luzes à mão e a estrada para ver apagar.
		return [_look(Vector3(-0.4, 1.42, 0.13), Vector3(-0.48, 1.08, -0.45)), 68.0]
	if Cabin.SURFACES.has(view):
		var surface: Dictionary = Cabin.SURFACES[view]
		var quad := cabin.screen_size(view)
		var aspect := maxf(size.x, 1.0) / maxf(size.y, 1.0)
		var fov: float = surface.fov
		# A folga deixa ver em volta: o objeto é parte do carro.
		var room := 1.14 if view == "map" else 1.42
		var away := maxf(quad.y, quad.x * 1.3 / aspect) * room * 0.5 / tan(deg_to_rad(fov) * 0.5)
		# O mapa é visto de cima; o rádio e o painel, de frente.
		var from := Vector3(-0.05, 0.78, 0.62) if view == "map" else Vector3(0.5 if view == "radio" else -0.12, 0.24, 1.0)
		return [_look(surface.at + from.normalized() * away, surface.at), fov]
	return []


func _look(eye: Vector3, at: Vector3) -> Transform3D:
	return Transform3D(Basis.IDENTITY, eye).looking_at(at)


func _move_camera(delta: float) -> void:
	_blend = minf(1.0, _blend + delta / MOVE_SECONDS)
	var goal := _goal()
	var to: Transform3D
	var fov := OUT_FOV
	if goal.is_empty():
		var at := _outside()
		to = Transform3D(Basis.IDENTITY, at[0] - CAR_AT).looking_at(at[1] - CAR_AT)
	else:
		to = goal[0]
		fov = goal[1]
	var t := smoothstep(0.0, 1.0, _blend)
	_camera.near = 0.02 if view != "title" else 0.05
	# As luzes de set só valem do lado de fora.
	for i in range(_stage.size()):
		_stage[i].light_energy = _stage_energy[i] * (1.0 if view == "title" else 0.25)
	_camera.fov = lerpf(_from_fov, fov, t)
	_camera.global_transform = (_car.global_transform if view != "title" else Transform3D(Basis.IDENTITY, CAR_AT)) * _from.interpolate_with(to, t)
	var lit := 0.0 if view == "title" or view == "quit" else (0.2 if view == "map" else 0.45)
	_dome.light_energy = lit if _backdrop_instant else move_toward(_dome.light_energy, lit, delta * 1.2)
	_backdrop_instant = false


## As falas antes de se mexerem.
func _say(raw: float) -> void:
	var line := 0 if raw < Boarding.TALK * 0.5 else 1
	_life.caption.visible = raw > 0.25 and raw < Boarding.TALK and _talk.size() == 2
	if _life.caption.visible:
		_life.caption.text = _talk[line]


## Toca os sons do roteiro que ficaram para trás neste quadro.
func _play_sounds(t: float) -> void:
	var cues: Array = Boarding.SOUNDS
	if alone:
		# Sem os sons do lado do carona, e com os dois tapas no teto.
		cues = cues.filter(func(cue: Array) -> bool: return float(cue[0]) < Boarding.ALONE_CUT or float(cue[0]) > Boarding.ALONE_CUT + Boarding.ALONE_JUMP)
		for tap: float in Boarding.TAPS:
			cues.append([tap, "knock", -7.0])
	for cue: Array in cues:
		if float(cue[0]) > _last_t and float(cue[0]) <= t:
			var player := AudioStreamPlayer.new()
			player.stream = Audio.clip("res://assets/audio/%s.ogg" % cue[1])
			if player.stream == null:
				player.free()
				continue
			player.bus = &"SFX"
			player.volume_db = cue[2]
			add_child(player)
			player.finished.connect(player.queue_free)
			player.play()
	_last_t = maxf(_last_t, t)


## Cascalho solto do acostamento, em pedra de verdade, e o que voa na arrancada.
func _build_pebbles(world: Node3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 41
	var stone := SphereMesh.new()
	stone.radius = 1.0
	stone.height = 1.6
	stone.radial_segments = 5
	stone.rings = 2
	var rock := _flat(Color("#5a4d43"), 0.85)
	rock.albedo_texture = Art.texture("res://assets/ui/car/h_carpet.png")
	rock.uv1_triplanar = true
	stone.material = rock
	var all: Array = []
	for i in range(3200):
		var near := i < 2000
		var side := 1.0 if near or rng.randf() < 0.5 else -1.0
		var x := side * rng.randf_range(3.62, 4.9 if rng.randf() < 0.85 else 3.8)
		var z := rng.randf_range(-9.0, 9.0) if near else rng.randf_range(-40.0, 30.0)
		var size := rng.randf_range(0.008, 0.03) * (2.0 if rng.randf() < 0.04 else 1.0)
		var turn := Basis.from_euler(Vector3(rng.randf() * TAU, rng.randf() * TAU, rng.randf() * TAU))
		all.append(Transform3D(turn.scaled(Vector3(size, size * 0.7, size)), Vector3(x, Scenery.height(x, z) + size * 0.3, z)))
	_add_multi(world, _multi(stone, all), false)
	_burst = CPUParticles3D.new()
	_burst.emitting = false
	_burst.amount = 140
	_burst.lifetime = 0.8
	_burst.position = CAR_AT + Vector3(0.0, 0.06, 1.6)
	_burst.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_burst.emission_box_extents = Vector3(0.95, 0.02, 0.2)
	_burst.direction = Vector3(0.0, 0.6, 1.0)
	_burst.spread = 28.0
	_burst.initial_velocity_min = 1.5
	_burst.initial_velocity_max = 4.5
	_burst.scale_amount_min = 0.006
	_burst.scale_amount_max = 0.022
	_burst.mesh = stone
	world.add_child(_burst)


## Fumaça do escapamento e a do pneu que patina.
func _build_smoke(world: Node3D) -> void:
	var puff := ShaderMaterial.new()
	puff.shader = PuffShader
	var quad := QuadMesh.new()
	quad.material = puff
	var thin := Gradient.new()
	thin.set_color(0, Color(0.62, 0.55, 0.58, 0.34))
	thin.set_color(1, Color(0.55, 0.5, 0.56, 0.0))
	var grow := Curve.new()
	grow.add_point(Vector2(0.0, 0.25))
	grow.add_point(Vector2(1.0, 1.0))
	for i in range(2):
		var smoke := CPUParticles3D.new()
		smoke.emitting = false
		smoke.local_coords = false
		smoke.mesh = quad
		smoke.color_ramp = thin
		smoke.scale_amount_curve = grow
		smoke.gravity = Vector3(0, 0.35, 0)
		smoke.spread = 16.0
		if i == 0:
			_exhaust = smoke
			smoke.amount = 40
			smoke.lifetime = 1.4
			smoke.direction = Vector3(0.1, 0.05, 1.0)
			smoke.initial_velocity_min = 0.5
			smoke.initial_velocity_max = 1.0
			smoke.scale_amount_min = 0.25
			smoke.scale_amount_max = 0.55
		else:
			_tyre_smoke = smoke
			smoke.amount = 60
			smoke.lifetime = 1.6
			smoke.position = CAR_AT + Vector3(0.0, 0.12, 1.55)
			smoke.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
			smoke.emission_box_extents = Vector3(0.9, 0.04, 0.2)
			smoke.direction = Vector3(0.0, 0.35, 1.0)
			smoke.initial_velocity_min = 0.4
			smoke.initial_velocity_max = 1.6
			smoke.scale_amount_min = 0.5
			smoke.scale_amount_max = 1.1
		world.add_child(smoke)


## Névoa baixa entre os pinheiros e réstias de sol que atravessam a copa.
func _build_haze(world: Node3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	for spec: Array in [[14.0, 5.0, 0.2], [18.0, 12.0, 0.26], [24.0, 6.0, 0.3], [12.0, 17.0, 0.24], [9.0, 25.0, 0.28], [27.0, 17.0, 0.34], [-11.0, 8.0, 0.2]]:
		var card := MeshInstance3D.new()
		var quad := QuadMesh.new()
		quad.size = Vector2(rng.randf_range(12.0, 18.0), rng.randf_range(2.6, 3.6))
		card.mesh = quad
		card.material_override = _shader(MistShader, {"strength": spec[2], "seed": rng.randf() * 20.0})
		card.position = Vector3(spec[0], 1.3, spec[1])
		card.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		world.add_child(card)
	for i in range(5):
		var beam := MeshInstance3D.new()
		var quad := QuadMesh.new()
		quad.size = Vector2(rng.randf_range(0.7, 1.6), 13.0)
		beam.mesh = quad
		beam.material_override = _shader(ShaftShader, {"strength": rng.randf_range(0.05, 0.1), "seed": float(i) * 3.7})
		beam.position = Vector3(10.0 + i * 2.6, 4.6, 14.0 - i * 2.9)
		beam.rotation = Vector3(0.0, atan2(-4.6, -3.86), 0.6)
		beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		world.add_child(beam)


## A câmera do lado de fora não sai do lugar, só respira um pouco.
func _outside() -> Array:
	return [EYE + Vector3(sin(_clock * 0.19) * 0.015, sin(_clock * 0.27) * 0.008, 0), LOOK]


func _update_lamps(delta: float) -> void:
	if view != "quit":
		return
	_lights_out += delta
	var left := 1.0 - clampf(_lights_out / (LIGHTS_OUT_SECONDS * 0.6), 0.0, 1.0)
	for i in range(_lamps.size()):
		_lamps[i].light_energy = _lamp_energy[i] * left


func _build_air(world: Node3D) -> void:
	var sky_material := ShaderMaterial.new()
	sky_material.shader = Sky3D
	var sky := Sky.new()
	sky.sky_material = sky_material
	var environment := Environment.new()
	environment.background_mode = Environment.BG_SKY
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	# Sombra fria contra o sol laranja: é o contraste que dá volume.
	environment.ambient_light_color = Color("#6a76a4")
	environment.ambient_light_energy = 1.15
	environment.tonemap_mode = Environment.TONE_MAPPER_ACES
	environment.tonemap_exposure = 1.14
	environment.tonemap_white = 1.6
	environment.adjustment_enabled = true
	environment.adjustment_contrast = 1.0
	environment.adjustment_saturation = 1.06
	# Sombra de contato: é o que assenta as peças e os dois no carro.
	environment.ssao_enabled = true
	environment.ssao_radius = 0.22
	environment.ssao_intensity = 2.6
	environment.ssao_power = 1.6
	environment.fog_enabled = true
	environment.fog_mode = Environment.FOG_MODE_DEPTH
	environment.fog_light_color = Color("#8a4a3a")
	environment.fog_depth_begin = 35.0
	environment.fog_depth_end = 240.0
	environment.fog_density = 0.85
	environment.fog_sky_affect = 0.0
	# O asfalto molhado reflete o carro e o céu.
	if Atmosphere.forward_effects():
		environment.ssr_enabled = true
		environment.ssr_max_steps = 48
		environment.ssr_fade_in = 0.1
	environment.glow_enabled = true
	environment.glow_intensity = 0.45
	environment.glow_bloom = 0.04
	if Atmosphere.forward_effects():
		environment.volumetric_fog_enabled = true
		environment.volumetric_fog_density = 0.008
		environment.volumetric_fog_albedo = Color("#c08a6a")
		environment.volumetric_fog_length = 60.0
		environment.volumetric_fog_sky_affect = 0.0
	var air := WorldEnvironment.new()
	air.environment = environment
	world.add_child(air)
	var sun := DirectionalLight3D.new()
	sun.light_color = Color("#ff8c42")
	sun.light_energy = 1.7
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 140.0
	sun.directional_shadow_blend_splits = true
	sun.shadow_bias = 0.08
	sun.shadow_normal_bias = 2.0
	world.add_child(sun)
	sun.look_at_from_position(Vector3(-0.55, 0.22, -0.8) * 20.0, Vector3.ZERO)
	var fill := DirectionalLight3D.new()
	fill.light_color = Color("#6f7fb8")
	fill.light_energy = 0.45
	world.add_child(fill)
	fill.look_at_from_position(Vector3(0.5, 0.5, 0.7) * 20.0, Vector3.ZERO)


## A luz da cena parada, como num set: principal quente, recorte atrás e um
## rebatido frio; mais folhas caindo e poeira no ar.
func _build_stage(world: Node3D) -> void:
	for spec: Array in [
			# onde, para onde, cor, força, alcance, abertura, sombra
			[Vector3(-1.2, 2.9, -3.2), Vector3(3.0, 0.9, -0.5), Color("#ffd0a0"), 2.3, 9.0, 34.0, true],
			[Vector3(6.6, 2.7, 1.9), Vector3(2.6, 1.0, -0.4), Color("#ff7a30"), 4.5, 9.0, 34.0, true],
			[Vector3(0.6, 1.6, 2.8), Vector3(3.0, 1.0, 0.0), Color("#6c84c8"), 1.6, 7.0, 40.0, false],
			[Vector3(8.0, 2.4, -2.6), Vector3(4.4, 0.9, 0.0), Color("#8496cc"), 2.4, 9.0, 42.0, false]]:
		var lamp := SpotLight3D.new()
		lamp.light_color = spec[2]
		lamp.light_energy = spec[3]
		lamp.spot_range = spec[4]
		lamp.spot_angle = spec[5]
		lamp.spot_angle_attenuation = 1.6
		lamp.shadow_enabled = spec[6]
		lamp.shadow_blur = 1.6
		world.add_child(lamp)
		lamp.look_at_from_position(spec[0], spec[1])
		_stage.append(lamp)
		_stage_energy.append(lamp.light_energy)
	_particles(world, 34, Vector3(8.0, 2.6, -0.5), Vector3(4.0, 0.5, 6.0), Vector2(0.055, 0.03), Color("#8a4a18"), Vector3(-0.35, -0.42, 0.12), 7.0, false)
	_particles(world, 90, Vector3(3.2, 1.3, -1.0), Vector3(3.0, 1.1, 4.0), Vector2(0.007, 0.007), Color(1.0, 0.8, 0.5, 0.4), Vector3(-0.04, 0.015, 0.02), 8.0, true)


func _particles(world: Node3D, amount: int, at: Vector3, box: Vector3, size: Vector2, colour: Color, wind: Vector3,
		life: float, glow: bool) -> void:
	var items := CPUParticles3D.new()
	items.amount = amount
	items.lifetime = life
	items.preprocess = life
	items.position = at
	items.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	items.emission_box_extents = box
	items.direction = wind.normalized()
	items.spread = 25.0
	items.initial_velocity_min = wind.length() * 0.6
	items.initial_velocity_max = wind.length() * 1.4
	items.gravity = Vector3.ZERO
	items.angle_min = -180.0
	items.angle_max = 180.0
	items.angular_velocity_min = -90.0 if not glow else 0.0
	items.angular_velocity_max = 90.0 if not glow else 0.0
	items.particle_flag_rotate_y = not glow
	var quad := QuadMesh.new()
	quad.size = size
	var skin := StandardMaterial3D.new()
	skin.albedo_color = colour
	skin.albedo_texture = _speck(glow)
	skin.cull_mode = BaseMaterial3D.CULL_DISABLED
	skin.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if glow:
		skin.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		skin.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	quad.material = skin
	items.mesh = quad
	items.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.add_child(items)


## Poeira redonda e macia; folha em formato de folha.
func _speck(round_one: bool) -> ImageTexture:
	var image := Image.create(32, 32, false, Image.FORMAT_RGBA8)
	for y in range(32):
		for x in range(32):
			var at := Vector2(x - 15.5, y - 15.5) / 15.5
			var alpha := clampf(1.0 - at.length(), 0.0, 1.0)
			if not round_one:
				alpha = 1.0 if absf(at.y) < (1.0 - at.x * at.x) * 0.75 else 0.0
			image.set_pixel(x, y, Color(1, 1, 1, alpha))
	return ImageTexture.create_from_image(image)


## Vinheta, grão e faixas de cinema.
func _build_film() -> void:
	var film := ColorRect.new()
	film.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_film = _shader(FilmShader)
	film.material = _film
	var layer := Control.new()
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_viewport.add_child(layer)
	layer.add_child(film)
	film.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(_life.caption)


func _shader(shader: Shader, parameters := {}) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = shader
	for key: String in parameters:
		material.set_shader_parameter(key, parameters[key])
	return material


func _plane(world: Node3D, size: Vector2, at: Vector3, material: Material) -> void:
	var mesh := PlaneMesh.new()
	mesh.size = size
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = at
	node.material_override = material
	world.add_child(node)


func _build_ground(world: Node3D) -> void:
	_scrolled.append(Scenery.ground(world))
	var road := _shader(RoadShader, {"gravel": Art.texture("res://assets/textures/gravel_normal.jpg")})
	_scrolled.append(road)
	_plane(world, Vector2(7.4, 420), Vector3(0, 0, -170), road)


func _build_ridges(world: Node3D) -> void:
	for layer: Array in [[-330.0, 52.0, 0.016, "#4a2740", 1.4], [-260.0, 26.0, 0.034, "#2a1826", 3.2]]:
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		const STEPS := 160
		for i in range(STEPS):
			var a := -420.0 + 840.0 * i / STEPS
			var b := -420.0 + 840.0 * (i + 1) / STEPS
			for point: Vector2 in [Vector2(a, -2), Vector2(a, 1), Vector2(b, 1), Vector2(a, -2), Vector2(b, 1), Vector2(b, -2)]:
				tool.add_vertex(Vector3(point.x, point.y, 0))
		var material := _shader(RidgeShader, {"tint": Color(layer[3]), "height": layer[1], "grain": layer[2]})
		var ridge := MeshInstance3D.new()
		ridge.mesh = tool.commit()
		ridge.material_override = material
		ridge.position.z = layer[0]
		ridge.extra_cull_margin = 100.0
		world.add_child(ridge)
		_ridges.append({"material": material, "speed": float(layer[4])})


## Repete um trecho de BELT metros à frente e atrás da câmera.
func _belt(world: Node3D, build: Callable, length := BELT, ahead := 4) -> void:
	for k in range(-1, ahead):
		var node := Node3D.new()
		world.add_child(node)
		build.call(node)
		_belts.append({"node": node, "offset": -length * k - length, "length": length})


func _multi(mesh: Mesh, transforms: Array) -> MultiMesh:
	var instances := MultiMesh.new()
	instances.transform_format = MultiMesh.TRANSFORM_3D
	instances.mesh = mesh
	instances.instance_count = transforms.size()
	for i in range(transforms.size()):
		instances.set_instance_transform(i, transforms[i])
	return instances


func _add_multi(parent: Node3D, instances: MultiMesh, shadows := true) -> void:
	var node := MultiMeshInstance3D.new()
	node.multimesh = instances
	if not shadows:
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)


func _build_trees(world: Node3D) -> void:
	var layers := Scenery.layers()
	var batches: Array[Array] = []
	for layer: Array in layers:
		batches.append([_multi(layer[0], layer[1]), layer[2], layer[3]])
	_belt(world, func(node: Node3D) -> void:
		for batch in batches:
			var item := MultiMeshInstance3D.new()
			item.multimesh = batch[0]
			if not batch[1]:
				item.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if batch[2] > 0.0:
				# O alcance conta a partir do centro do trecho.
				item.visibility_range_end = batch[2] + BELT * 0.5
			node.add_child(item))


func _build_roadside(world: Node3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 88
	var tuft := Scenery.tuft()
	tuft.surface_set_material(0, _shader(GrassShader))
	var tufts: Array = []
	for i in range(2200):
		var side := -1.0 if rng.randf() < 0.5 else 1.0
		var basis := Basis(Vector3.UP, rng.randf_range(-0.9, 0.9)).scaled(Vector3.ONE * rng.randf_range(0.6, 1.4))
		var x := side * (4.4 + pow(rng.randf(), 1.6) * 8.0)
		var z := rng.randf() * BELT
		tufts.append(Transform3D(basis, Vector3(x, Scenery.height(x, z) - 0.05, z)))
	var grass := _multi(tuft, tufts)
	var wood := _flat(Color("#2b1c12"), 0.95)
	var wire := _flat(Color("#0c0a0a"), 0.6)
	var steel := _flat(Color("#8a8580"), 0.35, 0.7)
	var amber := _flat(Color("#ffb347"), 0.3)
	amber.emission_enabled = true
	amber.emission = Color("#ff8a1e")
	amber.emission_energy_multiplier = 1.4
	_belt(world, func(node: Node3D) -> void:
		_add_multi(node, grass, false)
		for i in range(2):
			var z := i * BELT * 0.5
			_box(node, Vector3(0.24, 9.2, 0.24), Vector3(-6.4, 4.0, z), wood)
			_box(node, Vector3(1.9, 0.14, 0.14), Vector3(-6.4, 8.0, z), wood)
			for x: float in [-7.2, -5.6]:
				_box(node, Vector3(0.025, 0.025, BELT * 0.5), Vector3(x, 8.1, z + BELT * 0.25), wire)
		for i in range(16):
			var z := i * BELT / 16.0
			# Nenhum balizador na frente das setas nem atravessando o carro.
			if z > 56.0 or z < 5.0:
				continue
			_box(node, Vector3(0.09, 0.75, 0.09), Vector3(4.55, 0.37, z), steel)
			_box(node, Vector3(0.05, 0.1, 0.02), Vector3(4.55, 0.66, z + 0.06), amber))


func _flat(color: Color, roughness: float, metallic := 0.0) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	material.metallic = metallic
	return material


func _box(parent: Node3D, size: Vector3, at: Vector3, material: Material) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = at
	node.material_override = material
	parent.add_child(node)


func _build_signs(world: Node3D) -> void:
	var green := _flat(Color("#14513a"), 0.45)
	var white := _flat(Color("#d8d8cc"), 0.45)
	var steel := _flat(Color("#6c6862"), 0.4, 0.6)
	# Uma placa a cada 150 m, com os destinos em rodízio.
	const GAP := 150.0
	for i in range(SIGNS.size()):
		var node := Node3D.new()
		world.add_child(node)
		_road_signs.append(node)
		var holder := Node3D.new()
		holder.position = Vector3(6.4, 0, 0)
		holder.rotation.y = -0.12
		node.add_child(holder)
		for x: float in [-1.1, 1.1]:
			_box(holder, Vector3(0.12, 3.2, 0.12), Vector3(x, 1.0, -0.08), steel)
		_box(holder, Vector3(3.6, 1.0, 0.05), Vector3(0, 2.9, -0.03), white)
		_box(holder, Vector3(3.46, 0.86, 0.06), Vector3(0, 2.9, -0.015), green)
		var text := Label3D.new()
		text.double_sided = false
		text.text = SIGNS[i]
		text.font_size = 72
		text.pixel_size = 0.0033
		text.modulate = Color("#e9e9dc")
		text.position = Vector3(0, 2.9, 0.03)
		holder.add_child(text)
		# De longe os postes somem antes do letreiro: a placa só entra inteira.
		for part: Node in holder.find_children("*", "", true, false):
			(part as GeometryInstance3D).visibility_range_end = 85.0
		_belts.append({"node": node, "offset": -GAP * i - 60.0, "length": GAP * SIGNS.size()})


func _build_car(world: Node3D) -> void:
	_car = Node3D.new()
	_car.position = CAR_AT
	world.add_child(_car)
	var model := HeroModel.load_model("vehicles/maverick_v8_gt")
	if model != null:
		if HeroModel.fit(model, PI / 2.0, Vector3.AXIS_Z, 4.6, Vector3.ZERO):
			_car.add_child(model)
			CarInterior.apply(_car, model)
			_doors = Doors.split(_car, model)
			_wheels = Wheels.split(_car, model)
		else:
			model.free()
	for number: int in [1, 2]:
		var skeleton := Seated.seat(_car, number if driver == 0 else 3 - number, Seated.DRIVER_HIPS if number == 1 else Seated.PASSENGER_HIPS, number == 1)
		if skeleton == null:
			continue
		var body: Node = skeleton
		while body.get_parent() != _car:
			body = body.get_parent()
		HunterSkin.apply(body as Node3D)
		(body as Node3D).hide()
		_seated.append(body)
		if number == 1:
			_driver_bones = skeleton
	for hunter: RefCounted in [Posed.leaning(_car, 1 + driver), Posed.sitting(_car, 2 - driver)]:
		if hunter != null:
			HunterSkin.apply(hunter.holder)
			_outdoors.append(hunter)
	_life = Life.new()
	_car.add_child(_life)
	_life.build(_outdoors)
	for side: float in [-1.0, 1.0]:
		var beam := SpotLight3D.new()
		beam.position = Vector3(side * 0.66, 0.74, -2.35)
		beam.rotation_degrees = Vector3(-4, 0, 0)
		beam.light_color = Color("#ffdfae")
		beam.light_energy = 3.0
		beam.spot_range = 32.0
		beam.spot_angle = 22.0
		_car.add_child(beam)
		_lamps.append(beam)
		var tail := OmniLight3D.new()
		tail.light_color = Color("#ff2a1a")
		tail.light_energy = 1.1
		tail.omni_range = 2.2
		tail.position = Vector3(side * 0.62, 0.72, 2.55)
		_car.add_child(tail)
		_lamps.append(tail)
		var lens := _flat(Color(1.0, 0.1, 0.05, 0.55), 0.3)
		lens.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		lens.emission_enabled = true
		lens.emission = Color("#ff2414")
		lens.emission_energy_multiplier = 2.4
		_box(_car, Vector3(0.36, 0.09, 0.01), Vector3(side * 0.6, 0.755, 2.305), lens)
	var dash := OmniLight3D.new()
	dash.light_color = Color("#ffb060")
	dash.light_energy = 0.35
	dash.omni_range = 1.2
	dash.position = Vector3(0, 1.05, -0.35)
	_car.add_child(dash)
	_lamps.append(dash)
	for lamp in _lamps:
		_lamp_energy.append(lamp.light_energy)
	cabin = Cabin.new()
	_car.add_child(cabin)
	# A luz de teto, que acende quando a câmera entra.
	_dome = OmniLight3D.new()
	_dome.position = Vector3(0.16, 1.46, 0.06)
	_dome.light_color = Color("#ffdcae")
	_dome.omni_range = 1.1
	_dome.light_energy = 0.0
	_dome.shadow_enabled = true
	_dome.shadow_bias = 0.02
	_dome.light_size = 0.04
	_dome.shadow_blur = 1.5
	# O sol baixo entrando pelo para-brisa, que dá volume aos bancos e aos dois.
	var low_sun := SpotLight3D.new()
	low_sun.position = Vector3(0.75, 1.5, -1.25)
	low_sun.light_color = Color("#ffb27a")
	low_sun.light_energy = 0.85
	low_sun.spot_range = 3.2
	low_sun.spot_angle = 38.0
	low_sun.shadow_enabled = true
	low_sun.shadow_bias = 0.015
	low_sun.shadow_blur = 1.2
	_car.add_child(low_sun)
	low_sun.transform = Transform3D(Basis.IDENTITY, low_sun.position).looking_at(Vector3(-0.15, 0.85, 0.1))
	_car.add_child(_dome)


func _build_sound() -> void:
	for track: Array in [["menu_engine", &"SFX", -14.0], ["menu_radio", &"Music", -13.0], ["menu_theme", &"Music", -12.0], ["wind", &"Ambience", -20.0]]:
		var stream := Audio.loop(Audio.clip("res://assets/audio/%s.ogg" % track[0]))
		if stream == null:
			continue
		var player := AudioStreamPlayer.new()
		player.stream = stream
		player.bus = track[1]
		player.volume_db = track[2]
		add_child(player)
		if track[0] == "menu_engine":
			# O carro está desligado até a partida.
			_engine = player
		else:
			player.play()
