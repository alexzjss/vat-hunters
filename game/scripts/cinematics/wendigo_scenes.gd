extends "res://scripts/cinematics/case_scene.gd"

## Cenas do Caso 2. Abertura, "a voz no rádio": a estrada na neve, um pedido de
## socorro que se repete idêntico e algo pulando entre as copas. Final, "Nora no
## banco": amanhece no carro ainda parado, a mina fumega e ela cantarola o que um dos mortos cantava.
## Se ela não saiu viva, só o casaco no banco.

const WendigoBody := preload("res://scripts/creatures/wendigo_body.gd")
const Nora := preload("res://scripts/creatures/nora_figure.gd")
const Dawn := preload("res://scripts/cinematics/dawn_return.gd")
const Clips := preload("res://scripts/case_audio.gd")

enum Kind { ARRIVAL, SAVED, EMPTY }

const WAY_IN: Array[Vector2] = [Vector2(-1.0, 52), Vector2(-1.0, 31), Vector2(-3.0, 17)]
## No final o Maverick fica parado, de frente para a mina.
const WAY_OUT: Array[Vector2] = [Vector2(-3.0, 17.01), Vector2(-3.0, 17.0)]
const BACK_SEAT := Vector3(0.3, 0.66, 0.98)
const CALL := "“...alguém? Por favor... tá muito frio aqui...”"
const LINES := {
	Kind.ARRIVAL: [
		[1.0, "PARCEIRO", "Neve em cima de neve. Tem certeza que é por aqui?"],
		[4.6, "RÁDIO", CALL],
		[8.2, "PARCEIRO", "Escuta. Tem alguém pedindo ajuda."],
		[11.2, "RÁDIO", CALL],
		[14.4, "PARCEIRO", "De novo. Igualzinho. A mesma respiração, tudo."],
		[18.8, "PARCEIRO", "O que foi aquilo em cima das árvores?"],
	],
	Kind.SAVED: [
		[1.2, "PARCEIRO", "Olha lá. A mina ainda tá soltando fumaça."],
		[5.4, "PARCEIRO", "Ela não para de tremer. Aumenta o aquecedor."],
		[9.6, "NORA", "(cantarola baixinho)"],
		[14.2, "PARCEIRO", "Que música é essa?"],
		[17.6, "NORA", "O Davi cantava. Toda noite, no alojamento."],
	],
	Kind.EMPTY: [
		[1.2, "PARCEIRO", "Olha lá. A mina ainda tá soltando fumaça."],
		[6.4, "PARCEIRO", "O casaco dela ficou aí no banco."],
		[14.0, "PARCEIRO", "Dirige. Só dirige."],
	],
}
const SECONDS := {Kind.ARRIVAL: 23.0, Kind.SAVED: 23.0, Kind.EMPTY: 19.0}
const LEAP_AT := 17.0
const LEAP_SECONDS := 0.9
const SNOW_AT := 17.9

var kind := Kind.ARRIVAL
var _beast: Node3D
var _leap_from := Vector3.ZERO
var _leap_to := Vector3.ZERO
var _dump: CPUParticles3D
var _clumps: Node3D
var _hum: AudioStreamPlayer
var _nora: Node3D
var _seat := Vector3.ZERO
var _forward_yaw := 0.0


func duration() -> float:
	return SECONDS[kind]


func _path() -> Array[Vector2]:
	return WAY_IN if kind == Kind.ARRIVAL else WAY_OUT


func _build_extras() -> void:
	figure = Node3D.new()
	add_child(figure)
	_seat = camera.position
	_forward_yaw = camera.rotation.y
	if kind == Kind.ARRIVAL:
		_build_arrival()
	else:
		_build_ending()


func _build_arrival() -> void:
	map.road_block.hide()
	_beast = WendigoBody.new()
	_beast.hide()
	add_child(_beast)
	_dump = _puff(Color("#dfe6f0"), 0.07, 160, 0.9)
	_dump.one_shot = true
	_dump.emitting = false
	_dump.explosiveness = 0.85
	_dump.emission_box_extents = Vector3(0.7, 0.2, 0.5)
	_dump.gravity = Vector3(0, -7.0, 0)
	_dump.position = Vector3(0.0, 2.7, -1.6)
	car.add_child(_dump)
	_clumps = Node3D.new()
	_clumps.hide()
	car.add_child(_clumps)
	var snow := StandardMaterial3D.new()
	snow.albedo_color = Color("#c3ccd8")
	snow.roughness = 0.8
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	for i in range(26):
		var lump := MeshInstance3D.new()
		var ball := SphereMesh.new()
		ball.radius = rng.randf_range(0.03, 0.11)
		ball.height = ball.radius * 0.7
		lump.mesh = ball
		lump.material_override = snow
		lump.position = Vector3(rng.randf_range(-0.65, 0.65), 1.09, rng.randf_range(-2.0, -1.05))
		_clumps.add_child(lump)


func _build_ending() -> void:
	map.road_block.hide()
	map.snow.emitting = false
	map.snow.hide()
	var smoke := _puff(Color(0.07, 0.06, 0.07, 0.85), 3.2, 90, 14.0)
	(smoke.mesh.surface_get_material(0) as StandardMaterial3D).disable_fog = true
	smoke.preprocess = 14.0
	smoke.emission_box_extents = Vector3(2.0, 0.5, 1.0)
	smoke.direction = Vector3(0.25, 1.0, 0.0)
	smoke.spread = 9.0
	smoke.gravity = Vector3(0.12, 0.05, 0)
	smoke.initial_velocity_min = 1.6
	smoke.initial_velocity_max = 2.4
	smoke.position = Vector3(0, 8.0, map.MINE_MOUTH_Z - 2.0)
	add_child(smoke)
	if kind == Kind.SAVED:
		_nora = Nora.seated(car, BACK_SEAT)
		var wrap := Nora.blanket()
		wrap.position = BACK_SEAT
		car.add_child(wrap)
		_hum = AudioStreamPlayer.new()
		_hum.stream = Clips.clip("res://assets/audio/nora_hum.ogg")
		_hum.bus = &"SFX"
		add_child(_hum)
	else:
		var coat := Nora.coat()
		coat.position = BACK_SEAT + Vector3(0.02, 0.22, -0.08)
		coat.rotation = Vector3(0.5, 0.5, 0)
		car.add_child(coat)
	var warm := OmniLight3D.new()
	warm.light_color = Color("#ffb47a")
	warm.light_energy = 0.5
	warm.omni_range = 1.6
	warm.position = Vector3(0.0, 1.5, 0.75)
	car.add_child(warm)


## Nuvem de partículas redondas e macias (neve caindo, fumaça).
func _puff(color: Color, radius: float, amount: int, life: float) -> CPUParticles3D:
	var fade := Gradient.new()
	fade.set_color(0, Color(1, 1, 1, 1))
	fade.set_color(1, Color(1, 1, 1, 0))
	var disc := GradientTexture2D.new()
	disc.gradient = fade
	disc.fill = GradientTexture2D.FILL_RADIAL
	disc.fill_from = Vector2(0.5, 0.5)
	disc.fill_to = Vector2(1.0, 0.5)
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.albedo_texture = disc
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	material.billboard_keep_scale = true
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * radius * 2.0
	quad.material = material
	var particles := CPUParticles3D.new()
	particles.mesh = quad
	particles.amount = amount
	particles.lifetime = life
	particles.local_coords = false
	particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	particles.scale_amount_min = 0.6
	particles.scale_amount_max = 1.5
	particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return particles


## Amanhece sobre o vale.
func light(world: Node3D) -> void:
	var dawn := Dawn.new()
	dawn.light(world)
	dawn.free()


func build(as_short: bool, seat_number: int, with_partner: bool) -> void:
	if kind != Kind.ARRIVAL:
		light(map)
	super(as_short, seat_number, with_partner)


func advance(at: float) -> void:
	elapsed = at
	var length := duration()
	if kind == Kind.ARRIVAL:
		_advance_arrival(clampf(elapsed / (length - 2.0), 0.0, 1.0))
	else:
		_advance_ending(clampf(elapsed / length, 0.0, 1.0))
	_subtitle(LINES[kind], 3.2)
	_fade_edges()


func _advance_arrival(t: float) -> void:
	_travelled(sin(t * PI * 0.5))
	map.follow(camera.global_position)
	for beam in _beams:
		beam.light_energy = BEAM_ENERGY * 0.15
	if _engine != null:
		_engine.pitch_scale = lerpf(1.0, 0.7, t)
	var on_air := (elapsed > 4.2 and elapsed < 7.8) or (elapsed > 10.8 and elapsed < 14.4)
	if _static != null:
		_static.volume_db = -7.0 if on_air else -60.0
	var leap := (elapsed - LEAP_AT) / LEAP_SECONDS
	if leap >= 0.0 and leap <= 1.0:
		if not _beast.visible:
			# Decola à frente, de um lado da estrada, e cruza por cima dela.
			_leap_from = Vector3(car.position.x - 7.0, 1.4, car.position.z - 17.0)
			_leap_to = Vector3(car.position.x + 7.0, 1.6, car.position.z - 15.0)
			_beast.show()
		_beast.position = _leap_from.lerp(_leap_to, leap) + Vector3.UP * sin(leap * PI) * 0.8
		_beast.rotation.y = -PI / 2.0
		_beast.animate(get_process_delta_time(), 4.0, &"leap")
	else:
		_beast.hide()
	if elapsed >= SNOW_AT and not _clumps.visible:
		_dump.emitting = true
		_clumps.show()
	# Os dois acompanham o salto sem erguer a câmera: o teto taparia o que passa.
	var spot := Vector3(car.position.x, 1.9, car.position.z - 15.0)
	if _beast.visible:
		spot = Vector3(_beast.position.x, 1.9, _beast.position.z)
	_watch(spot, smoothstep(LEAP_AT, LEAP_AT + 0.3, elapsed) - smoothstep(19.6, 21.0, elapsed))


func _advance_ending(t: float) -> void:
	_travelled(0.0)
	for beam in _beams:
		beam.light_energy = BEAM_ENERGY * 0.1
	if _engine != null:
		_engine.pitch_scale = lerpf(0.55, 0.8, t)
	# Primeiro a fumaça, pelo para-brisa; depois, por entre os bancos, quem vai atrás.
	var back := smoothstep(4.4, 6.2, elapsed) - smoothstep(duration() - 4.0, duration() - 2.4, elapsed)
	var eye := Vector3(0.0, _seat.y + 0.14, 0.42)
	var to := BACK_SEAT + Vector3(0, 0.4 if kind == Kind.SAVED else 0.1, 0) - eye
	camera.position = _seat.lerp(eye, back)
	camera.rotation.y = lerp_angle(_forward_yaw, atan2(-to.x, -to.z), back)
	camera.rotation.x = lerpf(0.02, atan2(to.y, Vector2(to.x, to.z).length()), back)
	if _hum != null and elapsed >= 9.4 and not _hum.playing and elapsed < 12.0:
		_hum.play()
