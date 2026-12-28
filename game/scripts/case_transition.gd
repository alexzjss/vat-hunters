extends Node3D

## Cinematic inter-case transition: the Maverick driving a dark wet forest road
## toward the next valley, with skippable camera cuts synced in co-op.

const HeroModel := preload("res://scripts/hero_model.gd")
const Atmosphere := preload("res://scripts/farm_atmosphere.gd")
const Audio := preload("res://scripts/case_audio.gd")
const UI := preload("res://scripts/ui_theme.gd")
const PaperShader := preload("res://shaders/journal_paper.gdshader")

signal finished
signal skip_requested

const VALLEYS: Array[Dictionary] = [
	{"id": "fazenda_vale_frio", "title": "Fazenda Vale Frio", "case": "Caso 01 — O Peão Sem Nome"},
	{"id": "vale_do_corvo", "title": "Vale do Corvo", "case": "Caso 02 — A Galeria Fechada"},
	{"id": "sao_lazaro", "title": "Hospital São Lázaro", "case": "Caso 03 — O Cabeça-Crua"},
	{"id": "vale_do_motel", "title": "Vale do Motel", "case": "Caso 04 — VF-17"},
]

const DURATION := 24.0
const ROAD_WIDTH := 7.4
const ROAD_START := 30.0
const ROAD_END := -250.0
const CAR_SPEED := 12.0
const CAR_SLOW_AT := 18.0
const CAR_STOP_Z := -178.0
const HEADLIGHT_ENERGY := 13.0
const HEADLIGHT_FOG_ENERGY := 3.4
const SKIP_HINT := "[Espaço] Pular  »"

## Camera cuts: start/end time, camera drift, height, lateral offset and chase mode.
const SHOTS: Array[Dictionary] = [
	{"t0": 0.0, "t1": 5.0, "kind": "wide", "from": Vector3(5.4, 6.2, -34.0), "to": Vector3(4.8, 5.2, -34.5)},
	{"t0": 5.0, "t1": 9.5, "kind": "low_front", "from": Vector3(-4.9, 0.72, -72.0), "to": Vector3(-4.5, 0.66, -72.6)},
	{"t0": 9.5, "t1": 14.0, "kind": "side", "from": Vector3(-4.6, 1.35, 0.0), "to": Vector3(-4.2, 1.15, 0.0)},
	{"t0": 14.0, "t1": 18.5, "kind": "chase", "from": Vector3(0.7, 1.9, 7.4), "to": Vector3(0.4, 1.7, 7.0)},
	{"t0": 18.5, "t1": DURATION, "kind": "arrival", "from": Vector3(4.6, 1.65, -170.0), "to": Vector3(4.1, 1.5, -172.0)},
]

var valley := 1
var elapsed := 0.0
var playing := false
var ended := false
var camera: Camera3D
var car: Node3D
var car_body: Node3D
var headlights: Array[SpotLight3D] = []
var taillight_material: StandardMaterial3D
var rain: GPUParticles3D
var layer: CanvasLayer
var card: Label
var card_backdrop: ColorRect
var skip_label: Label
var letterbox_top: ColorRect
var letterbox_bottom: ColorRect
var fade: ColorRect
var rain_sound: AudioStreamPlayer
var wind_sound: AudioStreamPlayer
var engine_sound: AudioStreamPlayer3D
var _letterbox_ratio := 0.0
var _sway := 0.0


static func valley_after(index: int) -> int:
	return clampi(index + 1, 0, VALLEYS.size() - 1)


func _init(target_valley := 1) -> void:
	valley = clampi(target_valley, 0, VALLEYS.size() - 1)


func play() -> void:
	_build_world()
	_build_car()
	_build_hunters_and_sign()
	_build_overlay()
	playing = true
	elapsed = 0.0


func finish_now() -> void:
	if ended:
		return
	ended = true
	playing = false
	finished.emit()


func _process(delta: float) -> void:
	if not playing or ended:
		return
	elapsed = minf(elapsed + delta, DURATION)
	_update_car(delta)
	_update_camera()
	_update_overlay(delta)
	if rain != null and camera != null:
		rain.global_position = camera.global_position + Vector3(0, 6, -6)


func _unhandled_input(event: InputEvent) -> void:
	if not playing or ended:
		return
	if event.is_action_pressed("ui_accept") or (event is InputEventKey and event.pressed and event.keycode == KEY_SPACE):
		skip_requested.emit()
		get_viewport().set_input_as_handled()


func car_z(at: float) -> float:
	var cruise_end := 15.0
	var z := ROAD_START - CAR_SPEED * minf(at, cruise_end)
	if at <= cruise_end:
		return z
	var k := clampf((at - cruise_end) / 4.0, 0.0, 1.0)
	return z - 28.0 * k * k * (3.0 - 2.0 * k)


func _update_car(delta: float) -> void:
	_sway += delta
	var z := car_z(elapsed)
	car.position = Vector3(0.0, 0.02 + 0.012 * sin(_sway * 9.0), z)
	car.rotation.y = 0.015 * sin(_sway * 1.7)
	var braking := elapsed > CAR_SLOW_AT
	for beam in headlights:
		beam.light_energy = HEADLIGHT_ENERGY * (1.0 + 0.05 * sin(_sway * 23.0))
	taillight_material.emission_energy_multiplier = 6.5 if braking and z > CAR_STOP_Z + 0.5 else 2.6
	if engine_sound != null:
		var speed_ratio := clampf((car_z(elapsed) - car_z(elapsed + 0.12)) / (0.12 * CAR_SPEED), 0.0, 1.0)
		engine_sound.pitch_scale = 0.82 + 0.30 * speed_ratio


func _update_camera() -> void:
	var shot: Dictionary = SHOTS[SHOTS.size() - 1]
	for candidate: Dictionary in SHOTS:
		if elapsed >= candidate["t0"] and elapsed < candidate["t1"]:
			shot = candidate
			break
	var span: float = shot["t1"] - shot["t0"]
	var k := clampf((elapsed - shot["t0"]) / span, 0.0, 1.0)
	var base: Vector3 = shot["from"].lerp(shot["to"], k)
	var target := car.global_position + Vector3(0, 1.0, 0)
	match String(shot["kind"]):
		"side", "chase":
			base.z += car.position.z
		"arrival":
			target = Vector3(-1.6, 1.25, CAR_STOP_Z - 2.0)
		"low_front":
			target = car.global_position + Vector3(0, 0.8, 0)
	camera.global_position = base
	camera.look_at(target, Vector3.UP)


func _update_overlay(delta: float) -> void:
	_letterbox_ratio = move_toward(_letterbox_ratio, 1.0, delta * 2.4)
	var height := get_viewport().get_visible_rect().size.y
	var bar := height * 0.105 * minf(_letterbox_ratio, 1.0)
	letterbox_top.size.y = bar
	letterbox_bottom.size.y = bar
	letterbox_bottom.position.y = height - bar
	var card_window := elapsed - 19.6
	var fade_out := clampf((elapsed - (DURATION - 1.1)) / 1.1, 0.0, 1.0)
	if card_window > 0.0:
		card.modulate.a = minf(clampf(card_window / 1.6, 0.0, 1.0), 1.0 - fade_out)
		card_backdrop.modulate.a = card.modulate.a
	fade.color.a = fade_out


func _build_world() -> void:
	var world := WorldEnvironment.new()
	var environment := Environment.new()
	world.environment = environment
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color("#05080d")
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("#42546b")
	environment.ambient_light_energy = 0.2
	environment.tonemap_mode = Environment.TONE_MAPPER_ACES
	environment.adjustment_enabled = true
	environment.adjustment_saturation = 0.88
	environment.fog_enabled = true
	environment.fog_light_color = Color("#2c3a4c")
	environment.fog_light_energy = 0.95
	environment.fog_density = 0.55
	environment.fog_depth_begin = 12.0
	environment.fog_depth_end = 66.0
	environment.fog_depth_curve = 1.2
	if Atmosphere.forward_effects():
		environment.volumetric_fog_enabled = true
		environment.volumetric_fog_density = 0.028
		environment.volumetric_fog_albedo = Color("#74889d")
		environment.volumetric_fog_emission = Color("#0a1018")
		environment.volumetric_fog_emission_energy = 0.3
		environment.volumetric_fog_anisotropy = 0.55
		environment.volumetric_fog_length = 52.0
		environment.volumetric_fog_gi_inject = 0.0
		environment.glow_enabled = true
		environment.glow_normalized = true
		environment.glow_intensity = 0.35
		environment.ssr_enabled = true
		environment.ssr_max_steps = 32
	add_child(world)

	var moon := DirectionalLight3D.new()
	moon.light_color = Color("#5d7290")
	moon.light_energy = 0.38
	moon.shadow_enabled = true
	moon.rotation_degrees = Vector3(-52, -24, 0)
	add_child(moon)

	_build_road()
	_build_forest()
	_build_rain()

	camera = Camera3D.new()
	camera.current = true
	camera.far = 220.0
	camera.fov = 58.0
	add_child(camera)

	rain_sound = _loop("rain", -9.0)
	wind_sound = _loop("wind", -13.0)


func _loop(clip_name: String, volume: float) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	var stream := Audio.clip("res://assets/audio/%s.ogg" % clip_name)
	player.stream = Audio.loop(stream)
	player.bus = &"Ambience"
	player.volume_db = volume
	add_child(player)
	if player.stream != null:
		player.play()
	return player


func _build_road() -> void:
	var asphalt := StandardMaterial3D.new()
	asphalt.albedo_color = Color("#17191d")
	asphalt.roughness = 0.22
	asphalt.metallic = 0.0
	asphalt.metallic_specular = 0.85
	var length := ROAD_START - ROAD_END + 60.0
	var road := MeshInstance3D.new()
	var strip := PlaneMesh.new()
	strip.size = Vector2(ROAD_WIDTH, length)
	road.mesh = strip
	road.material_override = asphalt
	road.position = Vector3(0, 0, ROAD_START - length / 2.0 + 20.0)
	add_child(road)
	var ground_material := StandardMaterial3D.new()
	ground_material.albedo_color = Color("#0d120d")
	ground_material.roughness = 0.9
	for side: float in [-1.0, 1.0]:
		var shoulder := MeshInstance3D.new()
		var ground := PlaneMesh.new()
		ground.size = Vector2(40.0, length)
		shoulder.mesh = ground
		shoulder.material_override = ground_material
		shoulder.position = Vector3(side * (ROAD_WIDTH / 2.0 + 19.5), -0.03, road.position.z)
		add_child(shoulder)
	var line_material := StandardMaterial3D.new()
	line_material.albedo_color = Color("#8f7a2f")
	line_material.roughness = 0.45
	line_material.emission_enabled = true
	line_material.emission = Color("#544614")
	line_material.emission_energy_multiplier = 0.25
	var edge_material := StandardMaterial3D.new()
	edge_material.albedo_color = Color("#5c6165")
	edge_material.roughness = 0.4
	var z := ROAD_START + 18.0
	while z > ROAD_END - 20.0:
		var dash := MeshInstance3D.new()
		var paint := BoxMesh.new()
		paint.size = Vector3(0.14, 0.012, 2.6)
		dash.mesh = paint
		dash.material_override = line_material
		dash.position = Vector3(0, 0.008, z)
		add_child(dash)
		z -= 7.2
	for side: float in [-1.0, 1.0]:
		var edge := MeshInstance3D.new()
		var paint := BoxMesh.new()
		paint.size = Vector3(0.11, 0.01, length)
		edge.mesh = paint
		edge.material_override = edge_material
		edge.position = Vector3(side * (ROAD_WIDTH / 2.0 - 0.35), 0.006, road.position.z)
		add_child(edge)
	# Wet sheen patches mirroring the puddles of the farm.
	var puddle_material := StandardMaterial3D.new()
	puddle_material.albedo_color = Color(0.05, 0.07, 0.09, 0.55)
	puddle_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	puddle_material.roughness = 0.05
	puddle_material.metallic_specular = 1.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 1717
	for i in range(26):
		var puddle := MeshInstance3D.new()
		var sheet := PlaneMesh.new()
		sheet.size = Vector2(rng.randf_range(0.7, 2.4), rng.randf_range(1.4, 4.2))
		puddle.mesh = sheet
		puddle.material_override = puddle_material
		puddle.position = Vector3(rng.randf_range(-2.6, 2.6), 0.012, rng.randf_range(ROAD_END, ROAD_START))
		add_child(puddle)


func _build_forest() -> void:
	var trunk_material := StandardMaterial3D.new()
	trunk_material.albedo_color = Color("#221a13")
	trunk_material.roughness = 0.95
	var needle_material := StandardMaterial3D.new()
	needle_material.albedo_color = Color("#0e1c14")
	needle_material.roughness = 0.9
	var rng := RandomNumberGenerator.new()
	rng.seed = 4113
	var positions: Array[Vector3] = []
	var scales: Array[float] = []
	for side: float in [-1.0, 1.0]:
		var z := ROAD_START + 26.0
		while z > ROAD_END - 24.0:
			for row in range(2):
				var depth := 8.6 + row * rng.randf_range(5.5, 9.5) + rng.randf_range(0.0, 3.5)
				positions.append(Vector3(side * depth, 0, z + rng.randf_range(-2.4, 2.4)))
				scales.append(rng.randf_range(0.8, 1.45))
			z -= rng.randf_range(3.4, 5.6)
	var trunk_mesh := CylinderMesh.new()
	trunk_mesh.bottom_radius = 0.17
	trunk_mesh.top_radius = 0.11
	trunk_mesh.height = 2.6
	trunk_mesh.radial_segments = 7
	var trunks := MultiMeshInstance3D.new()
	var trunk_multi := MultiMesh.new()
	trunk_multi.transform_format = MultiMesh.TRANSFORM_3D
	trunk_multi.mesh = trunk_mesh
	trunk_multi.instance_count = positions.size()
	trunks.multimesh = trunk_multi
	trunks.material_override = trunk_material
	add_child(trunks)
	var foliage_mesh := CylinderMesh.new()
	foliage_mesh.bottom_radius = 1.55
	foliage_mesh.top_radius = 0.02
	foliage_mesh.height = 5.6
	foliage_mesh.radial_segments = 8
	var foliage := MultiMeshInstance3D.new()
	var foliage_multi := MultiMesh.new()
	foliage_multi.transform_format = MultiMesh.TRANSFORM_3D
	foliage_multi.mesh = foliage_mesh
	foliage_multi.instance_count = positions.size() * 2
	foliage.multimesh = foliage_multi
	foliage.material_override = needle_material
	add_child(foliage)
	for i in range(positions.size()):
		var scale_factor: float = scales[i]
		var base := positions[i]
		trunk_multi.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ONE * scale_factor), base + Vector3(0, 1.3 * scale_factor, 0)))
		foliage_multi.set_instance_transform(i * 2, Transform3D(Basis().scaled(Vector3.ONE * scale_factor), base + Vector3(0, (2.2 + 2.8) * scale_factor, 0)))
		foliage_multi.set_instance_transform(i * 2 + 1, Transform3D(Basis().scaled(Vector3(0.72, 0.8, 0.72) * scale_factor), base + Vector3(0, (4.4 + 2.2) * scale_factor, 0)))


func _build_rain() -> void:
	rain = GPUParticles3D.new()
	rain.amount = 1700
	rain.lifetime = 0.62
	rain.visibility_aabb = AABB(Vector3(-16, -12, -16), Vector3(32, 24, 32))
	rain.explosiveness = 0.0
	rain.fixed_fps = 0
	var process := ParticleProcessMaterial.new()
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	process.emission_box_extents = Vector3(14, 4, 14)
	process.direction = Vector3(0.12, -1, 0.02)
	process.initial_velocity_min = 17.0
	process.initial_velocity_max = 21.0
	process.gravity = Vector3(0, -9.8, 0)
	process.particle_flag_align_y = true
	process.scale_min = 0.75
	process.scale_max = 1.2
	process.color = Color(0.62, 0.72, 0.84, 0.5)
	rain.process_material = process
	var drop_mesh := BoxMesh.new()
	drop_mesh.size = Vector3(0.012, 0.5, 0.012)
	var pass_material := StandardMaterial3D.new()
	pass_material.albedo_color = Color(0.62, 0.72, 0.84, 0.5)
	pass_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pass_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pass_material.billboard_mode = BaseMaterial3D.BILLBOARD_DISABLED
	var drops := MeshInstance3D.new()
	drops.mesh = drop_mesh
	drops.material_override = pass_material
	rain.draw_pass_1 = drop_mesh
	rain.material_override = pass_material
	rain.position = Vector3(0, 6, -20)
	add_child(rain)
	rain.emitting = true
	drops.free()


func _build_car() -> void:
	car = Node3D.new()
	car.name = "MaverickTransition"
	car.position = Vector3(0, 0.02, ROAD_START)
	add_child(car)
	car_body = HeroModel.load_model("vehicles/maverick_v8_gt")
	if car_body != null:
		if not HeroModel.fit(car_body, PI / 2.0, Vector3.AXIS_Z, 4.6, Vector3(0, 0, 0)):
			car_body.free()
			car_body = null
		else:
			car.add_child(car_body)
	if car_body == null:
		var shell := MeshInstance3D.new()
		var body := BoxMesh.new()
		body.size = Vector3(1.9, 1.25, 4.5)
		shell.mesh = body
		var paint := StandardMaterial3D.new()
		paint.albedo_color = Color("#1c1e24")
		paint.roughness = 0.24
		paint.metallic = 0.4
		shell.material_override = paint
		shell.position.y = 0.72
		car.add_child(shell)
		car_body = shell
	for side: float in [-1.0, 1.0]:
		var beam := SpotLight3D.new()
		beam.position = Vector3(side * 0.66, 0.78, -2.1)
		beam.rotation_degrees = Vector3(-5, 0, 0)
		beam.light_color = Color("#ffdfae")
		beam.light_energy = HEADLIGHT_ENERGY
		beam.light_volumetric_fog_energy = HEADLIGHT_FOG_ENERGY
		beam.spot_range = 34
		beam.spot_angle = 19
		beam.shadow_enabled = false
		Atmosphere.fade_light(beam, 30.0)
		car.add_child(beam)
		headlights.append(beam)
		Atmosphere.add_beam(beam, 13.0, 0.1)
		var lens := MeshInstance3D.new()
		var bulb := BoxMesh.new()
		bulb.size = Vector3(0.34, 0.12, 0.05)
		lens.mesh = bulb
		var glow := StandardMaterial3D.new()
		glow.albedo_color = Color("#ffe9c4")
		glow.emission_enabled = true
		glow.emission = Color("#ffd9a0")
		glow.emission_energy_multiplier = 5.0
		lens.material_override = glow
		lens.position = Vector3(side * 0.66, 0.78, -2.24)
		car.add_child(lens)
	taillight_material = StandardMaterial3D.new()
	taillight_material.albedo_color = Color("#5c0f0d")
	taillight_material.emission_enabled = true
	taillight_material.emission = Color("#c2231b")
	taillight_material.emission_energy_multiplier = 2.6
	for side: float in [-1.0, 1.0]:
		var tail := MeshInstance3D.new()
		var lens := BoxMesh.new()
		lens.size = Vector3(0.42, 0.1, 0.05)
		tail.mesh = lens
		tail.material_override = taillight_material
		tail.position = Vector3(side * 0.62, 0.86, 2.26)
		car.add_child(tail)
	var tail_light := OmniLight3D.new()
	tail_light.light_color = Color("#c2231b")
	tail_light.light_energy = 0.5
	tail_light.omni_range = 4.5
	tail_light.position = Vector3(0, 0.9, 2.6)
	car.add_child(tail_light)
	engine_sound = AudioStreamPlayer3D.new()
	engine_sound.stream = Audio.loop(Audio.clip("res://assets/audio/power_hum.ogg"))
	engine_sound.bus = &"SFX"
	engine_sound.volume_db = -7.0
	engine_sound.max_distance = 60.0
	engine_sound.unit_size = 6.0
	car.add_child(engine_sound)
	if engine_sound.stream != null:
		engine_sound.play()


func _build_hunters_and_sign() -> void:
	# Roadside sign and the two hunters waiting at the valley entrance.
	var post_material := StandardMaterial3D.new()
	post_material.albedo_color = Color("#2e2418")
	post_material.roughness = 0.92
	var post := MeshInstance3D.new()
	var timber := BoxMesh.new()
	timber.size = Vector3(0.14, 2.3, 0.14)
	post.mesh = timber
	post.material_override = post_material
	post.position = Vector3(-5.6, 1.15, CAR_STOP_Z - 5.2)
	add_child(post)
	var board := MeshInstance3D.new()
	var plank := BoxMesh.new()
	plank.size = Vector3(2.4, 0.62, 0.07)
	board.mesh = plank
	board.material_override = post_material
	board.position = Vector3(-5.6, 2.06, CAR_STOP_Z - 5.2)
	board.rotation.y = 0.35
	add_child(board)
	var text := Label3D.new()
	text.text = VALLEYS[valley]["title"].to_upper()
	text.font_size = 88
	text.pixel_size = 0.006
	text.modulate = Color("#cdb98a")
	text.outline_modulate = Color(0, 0, 0, 0.8)
	text.outline_size = 12
	text.position = Vector3(-5.58, 2.07, CAR_STOP_Z - 5.2)
	text.rotation.y = 0.35
	add_child(text)
	var lamp := OmniLight3D.new()
	lamp.light_color = Color("#ffb769")
	lamp.light_energy = 3.2
	lamp.omni_range = 11.0
	lamp.position = Vector3(-5.4, 2.5, CAR_STOP_Z - 5.0)
	add_child(lamp)
	for i in range(2):
		var hunter := HeroModel.load_model("characters/hunter_%d" % (i + 1))
		if hunter == null:
			continue
		if HeroModel.fit(hunter, 0.0, Vector3.AXIS_Y, 1.8, Vector3(1.7 + i * 1.1, 0, CAR_STOP_Z - 2.4 - i * 1.0)):
			hunter.rotation.y = PI + 0.3 - i * 0.4
			add_child(hunter)
		else:
			hunter.free()
	# Cold lamp glow over the waiting pair.
	var waiting := OmniLight3D.new()
	waiting.light_color = Color("#ffc98c")
	waiting.light_energy = 1.6
	waiting.omni_range = 13.0
	waiting.position = Vector3(2.0, 2.4, CAR_STOP_Z - 2.2)
	add_child(waiting)


func _build_overlay() -> void:
	layer = CanvasLayer.new()
	layer.layer = 30
	add_child(layer)
	var viewport_size := get_viewport().get_visible_rect().size
	letterbox_top = ColorRect.new()
	letterbox_top.color = Color.BLACK
	letterbox_top.anchor_right = 1.0
	layer.add_child(letterbox_top)
	letterbox_bottom = ColorRect.new()
	letterbox_bottom.color = Color.BLACK
	letterbox_bottom.anchor_right = 1.0
	layer.add_child(letterbox_bottom)
	card_backdrop = ColorRect.new()
	var paper := ShaderMaterial.new()
	paper.shader = PaperShader
	card_backdrop.material = paper
	card_backdrop.modulate.a = 0.0
	card_backdrop.size = Vector2(560, 120)
	card_backdrop.position = (viewport_size - card_backdrop.size) / 2.0
	layer.add_child(card_backdrop)
	card = Label.new()
	card.text = "%s\n%s" % [VALLEYS[valley]["title"].to_upper(), String(VALLEYS[valley]["case"])]
	card.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	card.modulate.a = 0.0
	card.add_theme_font_size_override("font_size", 30)
	card.add_theme_font_override("font", UI.title_font())
	card.add_theme_color_override("font_color", UI.INK)
	card.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	card.size = Vector2(560, 104)
	card.position = (viewport_size - card.size) / 2.0
	layer.add_child(card)
	skip_label = Label.new()
	skip_label.text = SKIP_HINT
	skip_label.add_theme_font_override("font", UI.title_font())
	skip_label.add_theme_font_size_override("font_size", 14)
	skip_label.add_theme_color_override("font_color", Color(0.85, 0.82, 0.75, 0.65))
	skip_label.position = Vector2(viewport_size.x - 210, viewport_size.y - 42)
	layer.add_child(skip_label)
	fade = ColorRect.new()
	fade.color = Color(0, 0, 0, 0)
	fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(fade)
