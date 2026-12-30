## A lembrança do fantasma, só na tela de quem está preso: o mesmo lugar, sem cor e
## sem fundo, a outra forma dele à procura e trechos do crime parados no tempo.
extends RefCounted

const HeroModel := preload("res://scripts/hero_model.gd")
const Animator := preload("res://scripts/ai/creature_animator.gd")
## Prazo em que a lembrança começa a apertar.
const TIGHT := 60.0
const HAZE := 0.045
const GLOW := 0.3
const ECHO_POSE := 1.05

var inside := false
var _home: Node3D
var _env: Environment
var _before: Dictionary = {}
var _shade: Node3D
var _clips := Animator.new()
var _echoes: Dictionary = {}
var _moon: Array = []
var _lights: Array[Node3D] = []


func setup(home: Node3D, env: Environment) -> void:
	_home = home
	_env = env


func enter() -> void:
	if inside:
		return
	inside = true
	for key: String in ["background_color", "ambient_light_color", "ambient_light_energy", "fog_light_color", "fog_density",
			"adjustment_enabled", "adjustment_saturation", "adjustment_contrast"]:
		_before[key] = _env.get(key)
	_env.background_color = Color("#565a5c")
	_env.ambient_light_color = Color("#c9cdcc")
	_env.ambient_light_energy = GLOW
	_env.fog_light_color = Color("#565a5c")
	_env.fog_density = HAZE
	_env.adjustment_enabled = true
	_env.adjustment_saturation = 0.04
	_env.adjustment_contrast = 1.12
	for light: Light3D in _home.find_children("*", "OmniLight3D", true, false):
		if light.visible:
			_lights.append(light)
			light.hide()
	# Uma luz chapada, sem origem: dá contorno às coisas e tira a noite.
	var moon := _home.get_node_or_null("Moon") as DirectionalLight3D
	if moon != null:
		_moon = [moon.light_color, moon.light_energy]
		moon.light_color = Color.WHITE
		moon.light_energy = 0.75
	if _shade == null:
		_shade = _figure(Color(0.05, 0.05, 0.06), 1.0, _clips)
	_shade.show()
	_clips.play(&"creep", 0.0, 2.6)


func leave() -> void:
	if not inside:
		return
	inside = false
	for key: String in _before:
		_env.set(key, _before[key])
	var moon := _home.get_node_or_null("Moon") as DirectionalLight3D
	if moon != null:
		moon.light_color = _moon[0]
		moon.light_energy = _moon[1]
	for light in _lights:
		if is_instance_valid(light):
			light.show()
	_lights.clear()
	_shade.hide()
	for figure: Node3D in _echoes.values():
		figure.queue_free()
	_echoes.clear()


## "one": [fase, prazo, corpo, forma, giro, resgate], de hunt_sync.gd.
func tick(delta: float, one: Array) -> void:
	if not inside or one.is_empty():
		return
	var at: Vector3 = one[3]
	_shade.position = at if _shade.position.distance_to(at) > 2.0 else _shade.position.lerp(at, minf(1.0, delta * 10.0))
	_shade.rotation.y = lerp_angle(_shade.rotation.y, one[4], minf(1.0, delta * 6.0))
	# O prazo se vê: a névoa fecha e o claro vai embora.
	var close := 1.0 - clampf(float(one[1]) / TIGHT, 0.0, 1.0)
	_env.fog_density = lerpf(_env.fog_density, HAZE + close * 0.2, minf(1.0, delta))
	_env.ambient_light_energy = lerpf(_env.ambient_light_energy, GLOW - close * 0.24, minf(1.0, delta))
	for figure: Node3D in _echoes.values():
		var skin := figure.get_meta(&"skin") as StandardMaterial3D
		skin.albedo_color.a = minf(0.62, skin.albedo_color.a + delta * 0.5)


## Um trecho do crime aparece quando o preso chega perto.
func reveal(index: int) -> void:
	if not inside or _echoes.has(index):
		return
	var scene: Dictionary = _home.stage.echoes[index]
	var clips := Animator.new()
	var figure := _figure(Color(0.92, 0.94, 0.95), 0.0, clips)
	figure.position = scene.at
	var face: Vector3 = scene.face
	figure.rotation.y = atan2(-face.x, -face.z)
	if clips.has(scene.clip):
		clips.play(scene.clip, 0.0)
		clips.player.seek(ECHO_POSE, true)
		clips.player.pause()
	_echoes[index] = figure


func _figure(color: Color, alpha: float, clips: Animator) -> Node3D:
	var figure := Node3D.new()
	_home.add_child(figure)
	var skin := StandardMaterial3D.new()
	skin.albedo_color = Color(color, alpha)
	skin.roughness = 0.9
	if alpha < 1.0:
		skin.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		skin.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_ALWAYS
	figure.set_meta(&"skin", skin)
	var model := HeroModel.load_model("characters/vengeful_ghost")
	if model != null and HeroModel.fit(model, PI / 2.0, Vector3.AXIS_Y, 1.88, Vector3.ZERO):
		for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
			mesh.material_override = skin
		figure.add_child(model)
		clips.bind(model, "ghost", [&"creep"])
	return figure
