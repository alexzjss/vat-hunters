## As cenas de estrada do Caso 6, no Maverick: a chegada a Barro Preto (algo
## atravessa o farol) e a saída ao amanhecer, curada a pessoa ou morta.
extends "res://scripts/cinematics/arrival.gd"

const Figures := preload("res://scripts/creatures/curtume_figures.gd")
const Dawn := preload("res://scripts/cinematics/dawn_return.gd")

enum Kind { ARRIVAL, CURED, KILLED }

const SECONDS := 16.0
const WAY_IN: Array[Vector2] = [Vector2(0.8, 84), Vector2(0.8, 52), Vector2(-0.4, 36), Vector2(-3.0, 24), Vector2(-3.0, 16.5)]
const WAY_OUT: Array[Vector2] = [Vector2(-1.2, 18), Vector2(-1.2, 40), Vector2(-0.6, 56), Vector2(0.4, 80)]
const LINES := {
	Kind.ARRIVAL: [
		[1.0, "PARCEIRO", "Ninguém dessa vila atende o telefone há três dias."],
		[6.4, "PARCEIRO", "Viu isso? Atravessou na frente da gente."],
		[9.8, "PARCEIRO", "Cachorro não corre em duas pernas."],
	],
	Kind.CURED: [
		[1.6, "RÁDIO", "“…previsão de céu limpo em todo o vale.”"],
		[7.6, "PARCEIRO", "Olha lá. Está acenando. Nem lembra."],
	],
	Kind.KILLED: [
		[1.6, "PARCEIRO", "A gente atirou em quem não tinha culpa."],
		[8.4, "PARCEIRO", "E quem mordeu vai esperar a próxima lua."],
	],
}

var kind := Kind.ARRIVAL
## Quem foi mordido: aparece na saída.
var bitten := ""


func duration() -> float:
	return SECONDS


func _path() -> Array[Vector2]:
	return WAY_IN if kind == Kind.ARRIVAL else WAY_OUT


func _build_extras() -> void:
	figure = Node3D.new()
	add_child(figure)
	if kind == Kind.ARRIVAL:
		figure.add_child(Figures.wolf())
		figure.hide()
	else:
		# Na beira da estrada: a pessoa curada, ou os que ficaram sem ela.
		var cast: Array = [bitten] if kind == Kind.CURED else ["zulmira", "nicanor", "cecilia"]
		for i in range(cast.size()):
			var one := Figures.build(cast[i] if cast[i] != "" else "nena")
			one.position = Vector3(3.6 + i * 0.7, 0, 58.0 - i * 0.6)
			one.rotation.y = 0.0
			figure.add_child(one)
		var glow := OmniLight3D.new()
		glow.light_color = Color("#ffd2a0")
		glow.light_energy = 0.9
		glow.omni_range = 7.0
		glow.position = Vector3(3.0, 2.4, 57)
		figure.add_child(glow)


## Amanhece sobre o mapa do caso.
func light(map: Node3D) -> void:
	var dawn := Dawn.new()
	dawn.light(map)
	dawn.free()


func advance(at: float) -> void:
	elapsed = at
	var t := clampf(elapsed / (SECONDS - 2.0), 0.0, 1.0)
	_place_car(smoothstep(0.0, 1.0, t) * _lengths[_lengths.size() - 1])
	for beam in _beams:
		beam.light_energy = BEAM_ENERGY * (1.0 if kind == Kind.ARRIVAL else 0.15)
	var target: Vector3
	var gaze: float
	if kind == Kind.ARRIVAL:
		# A fera cruza o farol, da direita para a esquerda, curvada e rápida.
		var cross := clampf((elapsed - 5.2) / 1.5, 0.0, 1.0)
		figure.visible = cross > 0.0 and cross < 1.0
		figure.position = Vector3(lerpf(9.0, -11.0, cross), 0.1 * absf(sin(cross * 22.0)), 34.0)
		figure.rotation.y = PI * 0.5
		target = figure.position + Vector3.UP * 1.3 if figure.visible else Vector3(-9, 1.3, 34)
		gaze = smoothstep(5.2, 5.8, elapsed) - smoothstep(8.6, 10.2, elapsed)
	else:
		if kind == Kind.CURED:
			(figure.get_child(0) as Node3D).rotation.z = sin(elapsed * 4.0) * 0.08
		target = Vector3(3.8, 1.3, 57.5)
		gaze = smoothstep(5.8, 7.2, elapsed) - smoothstep(11.0, 12.4, elapsed)
	if _engine != null:
		_engine.pitch_scale = 0.9
		_engine.volume_db = -10.0
	if _static != null:
		_static.volume_db = -14.0 if kind == Kind.CURED else -60.0
	_watch(target, gaze)
	_subtitle(LINES[kind], 3.2)
	_fade_edges()


func _place_car(distance: float) -> void:
	var path := _path()
	var i := 1
	while i < path.size() - 1 and _lengths[i] < distance:
		i += 1
	var from := path[i - 1]
	var to := path[i]
	var at := from.lerp(to, clampf(inverse_lerp(_lengths[i - 1], _lengths[i], distance), 0.0, 1.0))
	var heading := (to - from).normalized()
	car.position = Vector3(at.x, 0.02 + sin(elapsed * 17.0) * 0.004, at.y)
	var yaw := atan2(-heading.x, -heading.y)
	car.rotation.y = yaw if elapsed <= 0.0 else lerp_angle(car.rotation.y, yaw, 0.08)
