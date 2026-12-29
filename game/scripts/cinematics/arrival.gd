extends Node3D

## Chegada em primeira pessoa: o Maverick desce a estrada até a fazenda, o rádio chia,
## o motor falha, há alguém na estrada e, quando o farol volta, não há mais.

const Terrain := preload("res://scripts/farm_terrain.gd")
const HeroModel := preload("res://scripts/hero_model.gd")
const Audio := preload("res://scripts/case_audio.gd")
const CarInterior := preload("res://scripts/car/car_interior.gd")
const Seated := preload("res://scripts/cinematics/seated_hunter.gd")
const HoldSkip := preload("res://scripts/cinematics/hold_skip.gd")
const Lines := preload("res://scripts/cinematics/arrival_lines.gd")
const Sign := preload("res://scripts/ui/road_sign.gd")

## Trecho da estrada percorrido, da ponte até a entrada da fazenda (x, z).
const PATH: Array[Vector2] = [
	Vector2(3.4, 56), Vector2(6.6, 53), Vector2(6.6, 43), Vector2(5.1, 36),
	Vector2(1.2, 30), Vector2(0.65, 22),
]
const FIGURE_AT := Vector2(0.2, 13.0)
const BEAM_ENERGY := 14.0
const SEATS := [Seated.DRIVER_HIPS, Seated.PASSENGER_HIPS]

var short := false
## Falso na cena de derrota: os bancos ficam vazios.
var manned := true
## 0 dirige (anfitrião ou solo); 1 vai no passageiro.
var seat_index := 0
var elapsed := 0.0
var skip: HoldSkip
var camera: Camera3D
var car: Node3D
var caption: Label
var speaker: Label
var figure: Node3D
var model: Node3D
var _beams: Array[SpotLight3D] = []
var _layer: CanvasLayer
var _fade: ColorRect
var _engine: AudioStreamPlayer
var _static: AudioStreamPlayer
var _lengths := PackedFloat32Array()
## Os dois no carro: {skeleton, rest}, o motorista primeiro.
var _riders: Array[Dictionary] = []
var _camera_rest := Vector3.ZERO


func duration() -> float:
	return Lines.SHORT_SECONDS if short else Lines.FULL_SECONDS


func build(as_short: bool, seat_number: int, coop: bool) -> void:
	short = as_short
	seat_index = seat_number
	var total := 0.0
	var path := _path()
	for i in range(path.size()):
		if i > 0:
			total += path[i].distance_to(path[i - 1])
		_lengths.append(total)
	_build_car()
	_build_extras()
	_build_overlay(coop)
	_engine = _sound("menu_engine", -10.0)
	_static = _sound("radio_am", -60.0)
	advance(0.0)
	camera.make_current()


func _path() -> Array[Vector2]:
	return PATH


func _build_extras() -> void:
	_build_figure()


## Mostra a fala do instante atual; cada fala fica `hold` segundos.
func _subtitle(script: Array, hold := 3.2) -> void:
	var line := ["", ""]
	for entry: Array in script:
		if elapsed >= entry[0] and elapsed < entry[0] + hold:
			line = [entry[1], entry[2]]
	# Legenda é só para fala: narração ("" como quem) fica por conta do som.
	speaker.text = line[0]
	caption.text = line[1] if not (line[0] as String).is_empty() else ""


func _fade_edges() -> void:
	var length := duration()
	_fade.color.a = maxf(1.0 - elapsed / 1.2, clampf((elapsed - length + 1.2) / 1.2, 0.0, 1.0))


## Posiciona tudo no instante `at` da cena.
func advance(at: float) -> void:
	elapsed = at
	var length := duration()
	var drive := clampf(elapsed / (length - 3.0), 0.0, 1.0)
	_place_car(sin(drive * PI * 0.5) * _lengths[_lengths.size() - 1])
	var omen := elapsed - (Lines.SHORT_OMEN if short else Lines.FULL_OMEN)
	# Depois do chiado o motor falha e o farol pisca; o vulto some no escuro.
	var trouble := omen > 0.8 and omen < 5.2
	var pulse := 1.0
	if trouble and omen > 3.4:
		pulse = clampf(absf(sin(omen * 21.0) * sin(omen * 7.3)) * 1.8 - 0.4, 0.0, 1.0)
	for beam in _beams:
		beam.light_energy = BEAM_ENERGY * pulse
	figure.visible = omen > 2.0 and omen < 4.6 and pulse > 0.05
	if _engine != null:
		_engine.pitch_scale = 0.55 + 0.12 * sin(omen * 17.0) if trouble else lerpf(1.0, 0.7, drive)
	if _static != null:
		_static.volume_db = -8.0 if omen > 0.0 and omen < 5.2 else -60.0
	_watch(figure.global_position + Vector3.UP * 0.4, smoothstep(1.9, 2.6, omen) - smoothstep(4.8, 5.8, omen))
	_subtitle(Lines.SHORT if short else Lines.FULL)
	_fade_edges()


## Os dois olham para o que acontece: a câmera de quem joga e a cabeça dos dois bonecos.
func _watch(target: Vector3, amount: float) -> void:
	var spot := car.to_local(target)
	var to := spot - camera.position
	camera.rotation.y = lerp_angle(_camera_rest.y, clampf(atan2(-to.x, -to.z), -2.6, 2.6), amount)
	camera.rotation.x = lerpf(_camera_rest.x, clampf(atan2(to.y, Vector2(to.x, to.z).length()), -0.3, 0.3), amount)
	for rider: Dictionary in _riders:
		var skeleton: Skeleton3D = rider.skeleton
		var head := Seated.bone(skeleton, "Head")
		if head < 0:
			continue
		var from := spot - Seated.at_car(car, skeleton, head)
		var yaw := clampf(atan2(-from.x, -from.z), -1.3, 1.3)
		# Quem vai de carona se inclina para ver melhor.
		var lean := 0.0 if rider.driver else -0.25
		Seated.gaze(car, skeleton, rider.rest, yaw * amount, lean * amount, not rider.driver)


func _place_car(distance: float) -> void:
	var path := _path()
	var i := 1
	while i < path.size() - 1 and _lengths[i] < distance:
		i += 1
	var from := path[i - 1]
	var to := path[i]
	var at := from.lerp(to, clampf(inverse_lerp(_lengths[i - 1], _lengths[i], distance), 0.0, 1.0))
	var heading := (to - from).normalized()
	car.position = Vector3(at.x, Terrain.height_at(at.x, at.y) + 0.02 + sin(elapsed * 17.0) * 0.004, at.y)
	# A frente do carro é -Z; o giro suaviza as curvas.
	var yaw := atan2(-heading.x, -heading.y)
	car.rotation.y = yaw if elapsed <= 0.0 else lerp_angle(car.rotation.y, yaw, 0.08)


func _build_car() -> void:
	car = Node3D.new()
	add_child(car)
	model = HeroModel.load_model("vehicles/maverick_v8_gt")
	if model != null:
		if HeroModel.fit(model, PI / 2.0, Vector3.AXIS_Z, 4.6, Vector3.ZERO):
			car.add_child(model)
			CarInterior.apply(car, model)
		else:
			model.free()
			model = null
	var eye := Vector3(0.40 if seat_index == 1 else -0.40, 1.32, 0.24)
	for number in range(2):
		if not manned:
			break
		var skeleton := Seated.seat(car, number + 1, SEATS[number], number == 0)
		if skeleton != null:
			_riders.append({"skeleton": skeleton, "rest": Seated.gaze_rest(skeleton), "driver": number == 0})
		if skeleton == null or number != seat_index:
			continue
		var neck := Seated.bone(skeleton, "Neck")
		var head := Seated.bone(skeleton, "Head")
		if neck >= 0 and head >= 0:
			eye = Seated.relative(skeleton, car) * skeleton.get_bone_global_pose(head).origin + Vector3(0, 0.15, 0.03)
			# A própria cabeça e o pescoço ficariam na frente da câmera.
			skeleton.set_bone_pose_scale(neck, Vector3.ONE * 0.001)
	camera = Camera3D.new()
	camera.fov = 72.0
	camera.near = 0.04
	camera.position = eye
	car.add_child(camera)
	camera.rotation = Vector3(-0.17, 0.0 if seat_index == 0 else 0.14, 0)
	_camera_rest = camera.rotation
	for side: float in [-1.0, 1.0]:
		var beam := SpotLight3D.new()
		beam.position = Vector3(side * 0.66, 0.78, -2.45)
		beam.rotation_degrees = Vector3(-7, 0, 0)
		beam.light_color = Color("#ffe2bc")
		beam.light_energy = BEAM_ENERGY
		beam.light_volumetric_fog_energy = 2.0
		beam.spot_range = 34.0
		beam.spot_angle = 30.0
		beam.spot_attenuation = 0.6
		car.add_child(beam)
		_beams.append(beam)
	# Painel aceso e um resto de luar, para o interior e as mãos se lerem.
	for lamp: Array in [["#ffb060", 0.55, Vector3(-0.4, 1.0, -0.42)], ["#7f95c8", 0.35, Vector3(0.0, 1.5, 0.1)]]:
		var glow := OmniLight3D.new()
		glow.light_color = Color(lamp[0])
		glow.light_energy = lamp[1]
		glow.omni_range = 1.3
		glow.position = lamp[2]
		car.add_child(glow)


func _build_figure() -> void:
	figure = Node3D.new()
	figure.position = Vector3(FIGURE_AT.x, Terrain.height_at(FIGURE_AT.x, FIGURE_AT.y) + 1.2, FIGURE_AT.y)
	figure.hide()
	add_child(figure)
	var ghost := HeroModel.load_model("characters/vengeful_ghost")
	if ghost != null:
		if HeroModel.fit(ghost, PI / 2.0, Vector3.AXIS_Y, 1.88, Vector3.DOWN * 1.2):
			figure.add_child(ghost)
			# De frente para quem chega (+Z).
			figure.rotation.y = PI
			# Braços caídos: parado na estrada, não de braços abertos.
			for found: Node in ghost.find_children("*", "Skeleton3D", true, false):
				for side: float in [-1.0, 1.0]:
					var prefix := "Left" if side < 0.0 else "Right"
					Seated.aim(figure, found as Skeleton3D, prefix + "Arm", prefix + "ForeArm", Vector3(-side * 0.12, -1.0, 0.0))
					Seated.aim(figure, found as Skeleton3D, prefix + "ForeArm", prefix + "Hand", Vector3(-side * 0.06, -1.0, 0.0))
		else:
			ghost.free()


func _build_overlay(coop: bool) -> void:
	_layer = CanvasLayer.new()
	_layer.layer = 8
	add_child(_layer)
	_fade = ColorRect.new()
	_fade.color = Color(0, 0, 0, 1)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(_fade)
	_fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for top in [true, false]:
		var bar := ColorRect.new()
		bar.color = Color.BLACK
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_layer.add_child(bar)
		bar.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE if top else Control.PRESET_BOTTOM_WIDE)
		if top:
			bar.offset_bottom = 34
		else:
			bar.offset_top = -44
	var words := VBoxContainer.new()
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(words)
	words.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	# Acima do botão de pular, que fica embaixo no centro.
	words.offset_top = -180
	words.offset_bottom = -96
	words.offset_left = 160
	words.offset_right = -160
	words.alignment = BoxContainer.ALIGNMENT_END
	speaker = Sign.text(words, "", 13, Sign.AMBER)
	caption = Sign.text(words, "", 21)
	for label: Label in [speaker, caption]:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.add_theme_color_override("font_outline_color", Color.BLACK)
		label.add_theme_constant_override("outline_size", 8)
	skip = HoldSkip.new()
	_layer.add_child(skip)
	if coop:
		skip.set_note("os dois")


func _sound(clip: String, volume: float) -> AudioStreamPlayer:
	var stream := Audio.loop(Audio.clip("res://assets/audio/%s.ogg" % clip))
	if stream == null:
		return null
	var player := AudioStreamPlayer.new()
	player.stream = stream
	player.bus = &"SFX"
	player.volume_db = volume
	add_child(player)
	player.play()
	return player
