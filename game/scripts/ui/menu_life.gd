extends Node3D

## A vida da cena parada do menu, num ciclo de `PERIOD` segundos: o rádio do carro dá
## as notícias, um irmão limpa a faca, o outro abre o diário, os dois conversam e
## reagem ao que se mexe na mata. Fica como filho do carro.

const Posed := preload("res://scripts/cinematics/posed_hunter.gd")
const HeroModel := preload("res://scripts/hero_model.gd")

const PERIOD := 34.0
## Onde aparecem os olhos, no espaço do mundo.
const EYES_AT: Array[Vector3] = [Vector3(8.6, 1.55, 2.9), Vector3(9.8, 1.75, 4.6)]
## Falas: [começo, duração, quem, texto]. Uma lista por volta do ciclo.
const LINES: Array[Array] = [
	[[2.0, 4.2, "RÁDIO", "…terceiro caminhoneiro desaparecido na Rota VF-17 este mês."],
		[6.4, 3.8, "RÁDIO", "A polícia fala em fuga. As famílias, em luzes na mata."],
		[14.0, 2.4, "", "— Viu aquilo?"], [16.8, 2.8, "", "— Vi. Não encara."],
		[22.0, 3.0, "", "— O pai anotou essa estrada. Duas vezes."], [25.6, 2.6, "", "— Então não é caminhoneiro fugindo."]],
	[[2.0, 4.0, "RÁDIO", "Geada fora de época em Vale Frio. Criadores acham o gado intacto, sem sangue."],
		[6.2, 3.6, "RÁDIO", "Em Remanso Fundo, motoristas juram dar carona a uma noiva."],
		[14.0, 2.4, "", "— De novo, ali."], [16.8, 2.8, "", "— Se chegar perto, o problema é dele."],
		[22.0, 3.0, "", "— Três noites. O diário diz que ela volta na terceira."], [25.6, 2.6, "", "— Hoje é a segunda. Ainda dá tempo."]],
]

var caption: Label
var _hunters: Array[RefCounted] = []
var _base: Array[Dictionary] = []
## Pose mostrada agora, de onde a partida começa.
var current: Array[Dictionary] = [{}, {}]
var _knife: Node3D
var _cloth: Node3D
var _journal: Node3D
var _eyes: Node3D
var _figure: Node3D
var _static: AudioStreamPlayer
var _clock := 0.0


func build(hunters: Array[RefCounted]) -> void:
	_hunters = hunters
	for hunter in _hunters:
		_base.append(hunter.idle)
	_build_props()
	_build_woods()
	caption = Label.new()
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	caption.offset_top = -74.0
	caption.offset_bottom = -34.0
	caption.add_theme_font_size_override("font_size", 22)
	caption.add_theme_color_override("font_color", Color("#efe6d2"))
	caption.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	caption.add_theme_constant_override("outline_size", 7)
	_static = AudioStreamPlayer.new()
	_static.stream = load("res://assets/audio/radio_am.ogg")
	_static.bus = &"SFX"
	_static.volume_db = -22.0
	add_child(_static)


## Guarda tudo: os dois vão embora.
func stop() -> void:
	set_process(false)
	for node: Node3D in [_knife, _cloth, _journal, _eyes, _figure]:
		if node != null:
			node.hide()
	caption.hide()
	_static.stop()


## `outside` é falso quando a câmera está dentro do carro.
func step(delta: float, outside: bool) -> void:
	_clock += delta
	var t := fmod(_clock, PERIOD)
	var round_index := int(_clock / PERIOD) % LINES.size()
	_say(t, round_index, outside)
	var eyes_at := EYES_AT[round_index]
	_eyes.position = get_parent().to_local(eyes_at)
	# Os olhos acendem, piscam duas vezes e somem.
	var open := smoothstep(11.5, 12.6, t) - smoothstep(17.6, 17.8, t)
	var blink := 1.0 - (1.0 if absf(t - 13.9) < 0.09 or absf(t - 15.8) < 0.09 else 0.0)
	_eyes.visible = open * blink > 0.02
	_eyes.scale = Vector3(1.0, maxf(open * blink, 0.05), 1.0)
	# Um vulto atravessa ao longe.
	var walk := clampf((t - 27.5) / 5.0, 0.0, 1.0)
	_figure.visible = walk > 0.0 and walk < 1.0
	_figure.position = get_parent().to_local(Vector3(7.4, 0.15, 5.6).lerp(Vector3(11.4, 0.55, 2.4), walk)
		+ Vector3(0, 0.04 * sin(t * 7.0), 0))
	if _hunters.size() == 2:
		_brothers(t, eyes_at)


func _say(t: float, round_index: int, outside: bool) -> void:
	var text := ""
	var radio := false
	for line: Array in LINES[round_index]:
		if t >= float(line[0]) and t < float(line[0]) + float(line[1]):
			radio = not String(line[2]).is_empty()
			text = "%s: %s" % [line[2], line[3]] if radio else String(line[3])
	caption.text = text
	caption.visible = outside and not text.is_empty()
	if radio and outside and not _static.playing:
		_static.play()
	elif (not radio or not outside) and _static.playing:
		_static.stop()


func _brothers(t: float, eyes_at: Vector3) -> void:
	var alert := smoothstep(12.8, 13.6, t) - smoothstep(19.0, 20.0, t)
	var reading := smoothstep(19.6, 21.0, t) - smoothstep(29.0, 30.4, t)
	var talking := smoothstep(21.6, 22.4, t) - smoothstep(28.0, 29.0, t)
	for i in range(2):
		var hunter: RefCounted = _hunters[i]
		var pose: Dictionary = _base[i]
		if i == 0:
			pose = Posed.blend(pose, _reading(hunter), reading)
		else:
			pose = Posed.blend(pose, _cleaning(hunter, t), 1.0 - 0.6 * alert)
		current[i] = pose
		hunter.apply(pose)
		# Olhar: estrada, o outro, o que apareceu na mata ou o que têm nas mãos.
		var glance := sin(_clock * 0.23 + i * 2.0) * 0.18
		var nod := 0.0
		if i == 0:
			glance = lerpf(glance, 0.0, reading)
			nod = 0.34 * reading
		else:
			nod = 0.26 * (1.0 - talking) * (1.0 - smoothstep(0.6, 0.9, sin(_clock * 0.37)))
		glance = lerpf(glance, -0.75 if i == 0 else 0.7, talking * (0.5 + 0.5 * sin(_clock * 1.1 + i * 3.0)))
		var toward: Vector3 = get_parent().to_local(eyes_at) - (pose.hips as Vector3)
		var yaw := wrapf(atan2(-toward.x, -toward.z) - float(pose.yaw), -PI, PI)
		glance = lerpf(glance, clampf(yaw, -1.3, 1.3), alert)
		hunter.breathe(_clock, i * 1.9, glance, nod * (1.0 - alert))
	_hold_props(reading, alert, t)


## Encostado, o diário aberto nas duas mãos.
func _reading(hunter: RefCounted) -> Dictionary:
	var pose: Dictionary = hunter.idle.duplicate()
	var page := sin(clampf(fmod(_clock, 4.5) / 0.9, 0.0, 1.0) * PI)
	pose.merge({"wrist_l": hunter.point(Vector3(-0.13, 0.25, 0.27)), "hand_l": hunter.turn(Vector3(0.45, 0.35, 0.8)),
		"palm_l": hunter.turn(Vector3(0.45, 0.85, -0.25)), "elbow_l": hunter.turn(Vector3(-1.0, -0.8, -0.1)),
		"wrist_r": hunter.point(Vector3(0.13, 0.25 + 0.05 * page, 0.27)), "hand_r": hunter.turn(Vector3(-0.45, 0.35, 0.8)),
		"palm_r": hunter.turn(Vector3(-0.45, 0.85, -0.25)), "elbow_r": hunter.turn(Vector3(1.0, -0.8, -0.1)), "curl": 0.3}, true)
	return pose


## No capô, passando o pano na lâmina; de vez em quando ergue para olhar o fio.
func _cleaning(hunter: RefCounted, t: float) -> Dictionary:
	var pose: Dictionary = hunter.idle.duplicate()
	var inspect := smoothstep(7.0, 8.0, t) - smoothstep(9.6, 10.6, t)
	var stroke := 0.5 + 0.5 * sin(_clock * 3.1)
	var grip: Vector3 = hunter.point(Vector3(0.16, 0.34 + 0.14 * inspect, 0.3))
	var blade: Vector3 = hunter.turn(Vector3(-0.85, 0.2 + 0.35 * inspect, 0.3)).normalized()
	pose.merge({"wrist_r": grip, "hand_r": hunter.turn(Vector3(-0.3, 0.1, 1.0)), "palm_r": hunter.turn(Vector3(-1.0, 0.0, -0.2)),
		"elbow_r": hunter.turn(Vector3(0.9, -1.0, -0.2)), "curl": 0.85,
		"wrist_l": grip + blade * lerpf(0.13 + 0.14 * stroke, 0.3, inspect) + hunter.turn(Vector3(-0.02, -0.03, -0.07)),
		"hand_l": hunter.turn(Vector3(0.2, 0.0, 1.0)), "palm_l": hunter.turn(Vector3(0.3, 1.0, 0.0)),
		"elbow_l": hunter.turn(Vector3(-1.0, -0.8, 0.0))}, true)
	return pose


func _hold_props(reading: float, alert: float, _t: float) -> void:
	var reader: RefCounted = _hunters[0]
	var cleaner: RefCounted = _hunters[1]
	_journal.visible = reading > 0.35
	if _journal.visible:
		var left: Vector3 = reader.hand("Left")
		var right: Vector3 = reader.hand("Right")
		_journal.transform = Transform3D(Basis(Vector3.UP, float(current[0].yaw) + PI) * Basis(Vector3.RIGHT, 0.75),
			(left + right) * 0.5 + Vector3(0, 0.035, 0))
	var hilt: Vector3 = cleaner.hand("Right")
	var tip: Vector3 = hilt + cleaner.turn(Vector3(-0.85, 0.25, 0.3)).normalized()
	_knife.visible = true
	_knife.position = hilt
	_knife.look_at_from_position(get_parent().to_global(hilt), get_parent().to_global(tip))
	_cloth.visible = alert < 0.3
	_cloth.position = cleaner.hand("Left")


func _build_props() -> void:
	var steel := _material(Color("#3d424b"), 0.3, 0.75)
	var grip := _material(Color("#2a1a10"), 0.6, 0.0)
	var cover := _material(Color("#4a2a17"), 0.7, 0.0)
	var paper := _material(Color("#d8ccab"), 0.95, 0.0)
	_knife = Node3D.new()
	add_child(_knife)
	_box(_knife, Vector3(0.005, 0.028, 0.17), Vector3(0, 0.01, -0.15), steel)
	_box(_knife, Vector3(0.022, 0.06, 0.012), Vector3(0, 0.01, -0.06), steel)
	_box(_knife, Vector3(0.024, 0.03, 0.11), Vector3(0, 0.01, 0.0), grip)
	_cloth = Node3D.new()
	add_child(_cloth)
	_box(_cloth, Vector3(0.09, 0.025, 0.07), Vector3(0.0, 0.035, 0.0), _material(Color("#8d8270"), 1.0, 0.0))
	_journal = Node3D.new()
	add_child(_journal)
	for side: float in [-1.0, 1.0]:
		var leaf := Node3D.new()
		leaf.rotation.z = side * 0.16
		_journal.add_child(leaf)
		_box(leaf, Vector3(0.15, 0.012, 0.21), Vector3(side * 0.076, 0.0, 0.0), cover)
		_box(leaf, Vector3(0.137, 0.01, 0.196), Vector3(side * 0.072, 0.01, 0.0), paper)
		for line in range(7):
			_box(leaf, Vector3(0.1 - 0.02 * (line % 3), 0.002, 0.004), Vector3(side * 0.072, 0.0155, -0.07 + line * 0.022), grip)
	for node: Node3D in [_knife, _cloth, _journal]:
		node.hide()


func _build_woods() -> void:
	_eyes = Node3D.new()
	add_child(_eyes)
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = Color(5.0, 2.9, 0.7)
	glow.disable_fog = true
	for side: float in [-1.0, 1.0]:
		var eye := MeshInstance3D.new()
		var ball := SphereMesh.new()
		ball.radius = 0.045
		ball.height = 0.06
		eye.mesh = ball
		eye.material_override = glow
		eye.position = Vector3(side * 0.11, 0, side * -0.06)
		_eyes.add_child(eye)
	_eyes.hide()
	_figure = Node3D.new()
	add_child(_figure)
	var shade := StandardMaterial3D.new()
	shade.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	shade.albedo_color = Color("#07060a")
	var ghost := HeroModel.load_model("characters/vengeful_ghost")
	if ghost != null and HeroModel.fit(ghost, PI / 2.0, Vector3.AXIS_Y, 2.3, Vector3.ZERO):
		_figure.add_child(ghost)
		for node: Node in ghost.find_children("*", "MeshInstance3D", true, false):
			(node as MeshInstance3D).material_override = shade
	_figure.hide()


static func _material(colour: Color, rough: float, metal: float) -> StandardMaterial3D:
	var skin := StandardMaterial3D.new()
	skin.albedo_color = colour
	skin.roughness = rough
	skin.metallic = metal
	return skin


static func _box(parent: Node3D, size: Vector3, at: Vector3, material: Material) -> void:
	var node := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	node.mesh = box
	node.material_override = material
	node.position = at
	parent.add_child(node)
