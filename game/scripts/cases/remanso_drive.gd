## A volta de carro em primeira pessoa, sobre o Maverick do mapa. Só a cena: as
## regras ficam em remanso_drive_rules.gd. Ainda não há rede: um motorista local.
extends Node3D

signal finished(escaped: bool)

const Rules := preload("res://scripts/cases/remanso_drive_rules.gd")
const RemansoMap := preload("res://scripts/cases/remanso_map.gd")
const Figures := preload("res://scripts/creatures/remanso_figures.gd")
const Seated := preload("res://scripts/cinematics/seated_hunter.gd")
const Audio := preload("res://scripts/case_audio.gd")
const Sign := preload("res://scripts/ui/road_sign.gd")

## Medidas na cabine: -Z é a frente, como na chegada.
const DRIVER_SEAT := Vector3(-0.40, 0.56, 0.30)
const RADIO_AT := Vector3(-0.01, 1.07, -0.3)
const MIRROR_AT := Vector3(0.02, 1.42, -0.3)
const DOOR_AT := Vector3(-0.70, 1.03, 0.13)
const WOMAN_AT := Vector3(0.36, -0.4, 0.14)
const REACH_ANGLE := 0.3
## Centro do volante do Maverick e o raio do aro.
const WHEEL_AT := Vector3(-0.40, 0.93, -0.22)
const WHEEL_RADIUS := 0.17

const PROMPTS := {
	Rules.Step.WHEEL: "Segure o volante: vire contra o puxão (%s)",
	Rules.Step.RADIO: "Olhe para o rádio e aperte [E]",
	Rules.Step.MIRROR: "Olhe para o retrovisor e aperte [E]",
	Rules.Step.DOOR: "Olhe para a porta e bata com [E] (%d/%d)",
}

var rules := Rules.new()
var camera: Camera3D
var woman: Node3D
## Para testes: {"throttle", "brake", "steer"} no lugar do teclado.
var test_input := {}

var _map: RemansoMap
var _cabin: Node3D
var _look := Vector2(0, -0.12)
var _prompt: Label
var _caption: Label
var _will: ProgressBar
var _trance: ColorRect
var _radio_light: MeshInstance3D
var _mirror: MeshInstance3D
var _engine: AudioStreamPlayer
var _radio: AudioStreamPlayer
var _shake := 0.0
var _done := false


func start(map: RemansoMap) -> void:
	_map = map
	_cabin = Node3D.new()
	_cabin.rotation.y = PI
	map.car.add_child(_cabin)
	_place_car()
	var eye := Vector3(DRIVER_SEAT.x, 1.32, 0.24)
	var skeleton := Seated.seat(_cabin, 1, DRIVER_SEAT, true)
	if skeleton != null:
		var head := Seated.bone(skeleton, "Head")
		if head >= 0:
			eye = Seated.relative(skeleton, _cabin) * skeleton.get_bone_global_pose(head).origin + Vector3(0, 0.16, -0.06)
			skeleton.set_bone_pose_scale(head, Vector3.ONE * 0.01)
		for side: float in [-1.0, 1.0]:
			_reach(skeleton, "Left" if side < 0.0 else "Right", WHEEL_AT + Vector3(side * WHEEL_RADIUS, 0.03, 0.02), side)
	camera = Camera3D.new()
	camera.fov = 75.0
	camera.near = 0.04
	camera.position = eye
	_cabin.add_child(camera)
	camera.make_current()
	woman = Figures.build("mulher")
	woman.position = WOMAN_AT
	woman.rotation.y = 0.35
	woman.hide()
	_cabin.add_child(woman)
	_build_controls()
	_build_hud()
	_engine = _sound("menu_engine", -12.0)
	_radio = _sound("radio_am", -40.0)
	_apply()


## Leva a mão até `target` (espaço da cabine), com o cotovelo para baixo e para fora.
func _reach(skeleton: Skeleton3D, prefix: String, target: Vector3, side: float) -> void:
	var at := []
	for part: String in ["Arm", "ForeArm", "Hand"]:
		var bone := Seated.bone(skeleton, prefix + part)
		if bone < 0:
			return
		at.append(Seated.relative(skeleton, _cabin) * skeleton.get_bone_global_pose(bone).origin)
	var upper: float = (at[1] as Vector3).distance_to(at[0])
	var lower: float = (at[2] as Vector3).distance_to(at[1])
	var shoulder: Vector3 = at[0]
	var to := target - shoulder
	var gap := clampf(to.length(), 0.01, upper + lower - 0.005)
	var along := to.normalized()
	var bend := clampf((upper * upper + gap * gap - lower * lower) / (2.0 * upper * gap), -1.0, 1.0)
	var hint := Vector3(side * 0.5, -1.0, 0.2)
	var out := (hint - along * hint.dot(along)).normalized()
	var elbow := shoulder + (along * bend + out * sqrt(1.0 - bend * bend)) * upper
	Seated.aim(_cabin, skeleton, prefix + "Arm", prefix + "ForeArm", elbow - shoulder)
	Seated.aim(_cabin, skeleton, prefix + "ForeArm", prefix + "Hand", target - elbow)


func _build_controls() -> void:
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color("#16181b")
	dark.roughness = 0.35
	dark.metallic = 0.5
	_block(RADIO_AT, Vector3(0.22, 0.085, 0.05), dark)
	var amber := dark.duplicate() as StandardMaterial3D
	amber.albedo_color = Color("#c97a1c")
	amber.emission_enabled = true
	amber.emission = Color("#c97a1c")
	_radio_light = _block(RADIO_AT + Vector3(0, 0.012, 0.028), Vector3(0.12, 0.028, 0.004), amber)
	var glass := dark.duplicate() as StandardMaterial3D
	glass.albedo_color = Color("#8e9aa8")
	glass.metallic = 0.95
	glass.roughness = 0.06
	_mirror = _block(MIRROR_AT, Vector3(0.22, 0.075, 0.025), glass)
	_block(MIRROR_AT + Vector3(0, 0, -0.018), Vector3(0.24, 0.095, 0.012), dark)
	_block(DOOR_AT, Vector3(0.03, 0.035, 0.15), glass)
	for lamp: Array in [["#ffb060", 0.6, Vector3(-0.4, 1.0, -0.42)], ["#7f95c8", 0.45, Vector3(0.0, 1.5, 0.1)]]:
		var glow := OmniLight3D.new()
		glow.light_color = Color(lamp[0])
		glow.light_energy = lamp[1]
		glow.omni_range = 1.4
		glow.position = lamp[2]
		_cabin.add_child(glow)


func _block(at: Vector3, size: Vector3, material: Material) -> MeshInstance3D:
	var box := BoxMesh.new()
	box.size = size
	var node := MeshInstance3D.new()
	node.mesh = box
	node.material_override = material
	node.position = at
	_cabin.add_child(node)
	return node


func _build_hud() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 8
	add_child(layer)
	_trance = ColorRect.new()
	_trance.color = Color(0.55, 0.6, 0.75, 0.0)
	_trance.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_trance)
	_trance.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var words := VBoxContainer.new()
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(words)
	words.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	words.offset_top = -150
	words.offset_bottom = -24
	words.offset_left = 220
	words.offset_right = -220
	words.alignment = BoxContainer.ALIGNMENT_END
	_caption = Sign.text(words, "", 22)
	_prompt = Sign.text(words, "", 16, Sign.AMBER)
	for label: Label in [_caption, _prompt]:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.add_theme_color_override("font_outline_color", Color.BLACK)
		label.add_theme_constant_override("outline_size", 8)
	_will = ProgressBar.new()
	_will.max_value = Rules.RESIST_SECONDS
	_will.show_percentage = false
	_will.custom_minimum_size = Vector2(0, 6)
	_will.hide()
	words.add_child(_will)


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


func _unhandled_input(event: InputEvent) -> void:
	if _done:
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_look.x = clampf(_look.x - event.relative.x * 0.0022, -1.9, 1.9)
		_look.y = clampf(_look.y - event.relative.y * 0.0022, -0.8, 0.6)
	elif event is InputEventMouseButton and event.pressed:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif event.is_action_pressed("interact"):
		interact()


## Usa o que estiver na mira.
func interact() -> void:
	for pair: Array in [[Rules.Step.RADIO, RADIO_AT], [Rules.Step.MIRROR, MIRROR_AT], [Rules.Step.DOOR, DOOR_AT]]:
		if aims_at(pair[1]) and rules.use(pair[0]):
			_react(pair[0])
			return


func aims_at(local: Vector3) -> bool:
	var offset := _cabin.to_global(local) - camera.global_position
	return (-camera.global_basis.z).angle_to(offset.normalized()) < REACH_ANGLE


## Vira a cabeça para um ponto da cabine (testes e capturas).
func look_toward(local: Vector3) -> void:
	var offset := local - camera.position
	_look = Vector2(atan2(-offset.x, -offset.z), atan2(offset.y, Vector2(offset.x, offset.z).length()))
	camera.rotation = Vector3(_look.y, _look.x, 0)


func _react(target: Rules.Step) -> void:
	match target:
		Rules.Step.RADIO:
			(_radio_light.material_override as StandardMaterial3D).emission_enabled = false
			if _radio != null:
				_radio.stop()
		Rules.Step.MIRROR:
			_mirror.rotation = Vector3(0.5, 0.9, 0)
		Rules.Step.DOOR:
			_shake = 0.25


func _input_value(key: String, keyboard: float) -> float:
	return float(test_input.get(key, keyboard))


func _physics_process(delta: float) -> void:
	if camera == null or _done:
		return
	rules.advance(delta,
		_input_value("throttle", Input.get_action_strength("move_forward")),
		_input_value("brake", Input.get_action_strength("move_back")),
		_input_value("steer", Input.get_axis("move_left", "move_right")))
	if rules.bumped:
		_shake = 0.3
	_shake = maxf(0.0, _shake - delta)
	_place_car()
	_apply()
	if not rules.running():
		_done = true
		finished.emit(rules.stage == Rules.Stage.ESCAPED)


func _place_car() -> void:
	var jolt := sin(rules.z * 9.0) * 0.004 + (sin(Time.get_ticks_msec() * 0.06) * _shake * 0.09)
	# No mapa o carro olha para +z: é o sentido da volta.
	_map.set_car(Vector3(rules.x, jolt, rules.z), 0.0, true)


func _apply() -> void:
	camera.rotation = Vector3(_look.y, _look.x, 0)
	var haunted := rules.stage != Rules.Stage.DRIVING
	woman.visible = haunted
	_caption.text = rules.line
	_trance.color.a = rules.grip() * 0.11
	_will.visible = rules.stage == Rules.Stage.RESIST
	_will.value = rules.will
	match rules.stage:
		Rules.Stage.DRIVING:
			_prompt.text = "W acelera · S freia · A/D volante · mouse olha"
		Rules.Stage.HAUNTED:
			_prompt.text = "O carro não está obedecendo."
		Rules.Stage.RESIST:
			var text: String = PROMPTS[rules.step]
			if rules.step == Rules.Step.WHEEL:
				text = text % ("A" if rules.pull > 0.0 else "D")
			elif rules.step == Rules.Step.DOOR:
				text = text % [rules.door_blows, Rules.DOOR_BLOWS]
			_prompt.text = text
		_:
			_prompt.text = ""
	if _engine != null:
		_engine.pitch_scale = 0.6 + rules.speed / Rules.MAX_SPEED * 0.6
	if _radio != null and _radio.playing:
		_radio.volume_db = -40.0 if not haunted else lerpf(-22.0, -8.0, rules.grip())


## Desmonta a cabine; o carro fica onde parou.
func finish() -> void:
	if _cabin != null:
		_cabin.queue_free()
		_cabin = null
	queue_free()
