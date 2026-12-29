## As cenas de estrada do Caso 7, sobre o Maverick da chegada: o espantalho que
## aponta para trás, na beira do milharal, e a saída ao amanhecer.
extends "res://scripts/cinematics/arrival.gd"

const Figures := preload("res://scripts/creatures/vila_figures.gd")
const Dawn := preload("res://scripts/cinematics/dawn_return.gd")

enum Kind { ARRIVAL, DAWN }

const SECONDS := 16.0
const WAY_IN: Array[Vector2] = [Vector2(-3, 92), Vector2(-3, 60), Vector2(-3.2, 44), Vector2(-3, 24)]
const WAY_OUT: Array[Vector2] = [Vector2(-3, 22), Vector2(-2.8, 40), Vector2(-3, 62), Vector2(-3, 92)]
const LINES := {
	Kind.ARRIVAL: [
		[1.0, "PARCEIRO", "Ouve isso no rádio. Música de criança."],
		[5.0, "PARCEIRO", "Aquele espantalho está apontando para nós?"],
		[8.6, "PARCEIRO", "Não. Está apontando para trás."],
		[12.0, "PARCEIRO", "Olha lá a festa. Até que enfim gente."],
	],
	Kind.DAWN: [
		[2.0, "PARCEIRO", "Os postes. Estão todos vazios."],
		[7.4, "PARCEIRO", "Na beira da estrada. Ele está acenando."],
		[11.6, "PARCEIRO", "Vai descansar, Davi."],
	],
}

var kind := Kind.ARRIVAL


func duration() -> float:
	return SECONDS


func _path() -> Array[Vector2]:
	return WAY_IN if kind == Kind.ARRIVAL else WAY_OUT


func _build_extras() -> void:
	figure = Node3D.new()
	add_child(figure)
	var davi := Figures.build("davi")
	davi.position = Vector3(-6.2, 0.7, 38) if kind == Kind.ARRIVAL else Vector3(0.6, 0.3, 68)
	# Na chegada o braço aponta de volta pela estrada; na saída, de frente para o carro.
	davi.rotation.y = PI if kind == Kind.ARRIVAL else 0.0
	figure.add_child(davi)
	Figures.pose(davi, Figures.Pose.POINT if kind == Kind.ARRIVAL else Figures.Pose.WAVE)
	# A estaca em que ele está preso, na beira da pista.
	var stake := BoxMesh.new()
	stake.size = Vector3(0.13, 2.0, 0.13)
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color("#3a2c20")
	wood.roughness = 0.9
	var post := MeshInstance3D.new()
	post.mesh = stake
	post.material_override = wood
	post.position = davi.position + Vector3(0, 0.5, 0.14 if kind == Kind.DAWN else -0.14)
	figure.add_child(post)
	var glow := OmniLight3D.new()
	glow.light_color = Color("#cfd8ff")
	glow.light_energy = 1.4
	glow.omni_range = 6.0
	glow.position = davi.position + Vector3(-1.4, 2.4, 0)
	figure.add_child(glow)


## Amanhece sobre o mapa do caso.
func light(map: Node3D) -> void:
	var dawn := Dawn.new()
	dawn.light(map)
	dawn.free()


func advance(at: float) -> void:
	elapsed = at
	var t := clampf(elapsed / (SECONDS - 1.0), 0.0, 1.0)
	_place_car(smoothstep(0.0, 1.0, t) * _lengths[_lengths.size() - 1])
	for beam in _beams:
		beam.light_energy = BEAM_ENERGY * (1.0 if kind == Kind.ARRIVAL else 0.15)
	var davi := figure.get_child(0) as Node3D
	if kind == Kind.DAWN:
		Figures.pose(davi, Figures.Pose.WAVE, elapsed * 4.0)
	if _engine != null:
		_engine.pitch_scale = 0.9
	var gaze := smoothstep(3.8, 5.0, elapsed) - smoothstep(9.0, 10.2, elapsed)
	if kind == Kind.DAWN:
		gaze = smoothstep(6.2, 7.6, elapsed) - smoothstep(12.4, 13.6, elapsed)
	_watch(davi.global_position + Vector3.UP * 1.6, gaze)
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
