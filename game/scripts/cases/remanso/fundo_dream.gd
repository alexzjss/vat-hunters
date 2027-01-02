## A estrada dela: quem cai no rio ou é alcançado acorda ao volante de outro carro, vinte anos atrás.
## Nas bifurcações as placas dizem 2 KM; uma diz 3, e é por ela que se sai. Errar sobe a água. Só no
## computador de quem foi pego; o anfitrião recebe o resultado.
extends Node3D

signal turned(right: bool)

const Builder := preload("res://scripts/world/builder.gd")
const DEEP := -420.0
## Metros entre uma bifurcação e a outra, e a velocidade.
const LEG := 62.0
const PACE := 8.0

var forks := 3
var clue := ""
var water := 0.0
var at := 0
var _rng := RandomNumberGenerator.new()
var _sides: Array[bool] = []
var _metres := 0.0
var _choice := 0
var _eye: Camera3D
var _cabin: Node3D
var _pool: MeshInstance3D
var _legs: Node3D


func build(seed_value: int, many: int, hint: String) -> void:
	_rng.seed = seed_value
	forks = many
	clue = hint
	position = Vector3(0, DEEP, 0)
	_cabin = Node3D.new()
	add_child(_cabin)
	_eye = Camera3D.new()
	_eye.fov = 70.0
	_eye.position = Vector3(-0.37, 1.28, 0.1)
	var night := Environment.new()
	night.background_mode = Environment.BG_COLOR
	night.background_color = Color("#2b3a4d")
	night.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	night.ambient_light_color = Color("#7f93ad")
	night.ambient_light_energy = 1.1
	night.fog_enabled = true
	night.fog_light_color = Color("#2b3a4d")
	night.fog_density = 0.006
	_eye.environment = night
	_cabin.add_child(_eye)
	# O outro carro, o de vinte anos atrás, e ela ao lado, calada.
	var b := Builder.new(_cabin)
	b.box(Vector3(1.6, 0.22, 0.4), Vector3(0, 0.82, -0.75), "tar", false)
	b.box(Vector3(1.66, 0.06, 1.5), Vector3(0, 0.74, -1.75), "paint_cream", false)
	b.tube(0.19, 0.03, Vector3(-0.37, 0.92, -0.5), "black", false, Vector3(1.15, 0, 0), -1.0, 18)
	for side: float in [-1.0, 1.0]:
		b.box(Vector3(0.06, 0.8, 0.06), Vector3(side * 0.78, 1.35, -0.7), "tar", false, Vector3(-0.5, 0, 0))
		b.box(Vector3(0.06, 0.5, 2.0), Vector3(side * 0.82, 0.75, 0.2), "tar", false)
	b.box(Vector3(1.5, 0.05, 1.6), Vector3(0, 1.7, 0.3), "tar", false)
	b.tube(0.17, 0.6, Vector3(0.42, 0.95, 0.2), "paint_cream", false, Vector3.ZERO, 0.12)
	b.rock(Vector3(0.18, 0.25, 0.2), Vector3(0.42, 1.38, 0.16), 4, "paint_cream", false)
	b.finish()
	_pool = MeshInstance3D.new()
	var sheet := BoxMesh.new()
	sheet.size = Vector3(1.55, 0.02, 2.4)
	_pool.mesh = sheet
	_pool.material_override = preload("res://scripts/world/art.gd").skin("glass")
	_cabin.add_child(_pool)
	var beam := SpotLight3D.new()
	beam.position = Vector3(0, 1.0, -2.8)
	beam.rotation.x = 0.01
	beam.spot_range = 90.0
	beam.spot_angle = 34.0
	beam.light_energy = 14.0
	beam.light_color = Color("#ffe2b0")
	_cabin.add_child(beam)
	_legs = Node3D.new()
	add_child(_legs)
	for i in range(12):
		_sides.append(_rng.randf() < 0.5)
	_lay()


## Um trecho reto e a bifurcação no fim dele. `_sides`: a saída é à direita.
func _lay() -> void:
	for child in _legs.get_children():
		child.queue_free()
	var b := Builder.new(_legs)
	b.box(Vector3(60, 0.1, LEG + 60), Vector3(0, -0.06, -LEG * 0.5 - 10), "dirt", false)
	b.box(Vector3(5.2, 0.04, LEG + 24), Vector3(0, 0.0, -LEG * 0.5 + 9), "asphalt", false)
	for side: float in [-1.0, 1.0]:
		b.box(Vector3(4.6, 0.04, 40), Vector3(side * 11.0, 0.01, -LEG - 15), "asphalt", false, Vector3(0, -side * 0.6, 0))
		for i in range(12):
			b.tube(0.35, 9.0, Vector3(side * (6.5 + 2.0 * absf(sin(i * 3.1))), 4.4, 4.0 - i * 6.4), "wood_dark", false, Vector3.ZERO, 0.12, 7)
	b.finish()
	for right: bool in [false, true]:
		var out: bool = right == _sides[at]
		var side := 1.0 if right else -1.0
		var sign_ := Builder.new(_legs, Transform3D(Basis.IDENTITY, Vector3(side * 5.0, 0, -LEG + 3.0)))
		for x: float in [-1.2, 1.2]:
			sign_.tube(0.06, 3.0, Vector3(x, 1.5, 0), "wood_dark")
		sign_.box(Vector3(5.2, 1.5, 0.07), Vector3(0, 2.4, 0), "planks", false)
		sign_.text("REMANSO FUNDO  %d KM" % (3 if out else 2), Vector3(0, 2.6, 0.06), 0.0, 72)
		if out and clue != "":
			sign_.text(clue, Vector3(0, 2.0, 0.06), 0.0, 48, Color("#d8b27a"))
		sign_.finish()


func take_over() -> void:
	_eye.make_current()


## -1 esquerda, 1 direita.
func choose(side: int) -> void:
	_choice = side


func advance(delta: float) -> void:
	_metres += PACE * delta
	# A água só sobe até o peito: daí em diante o resto é com o relógio do anfitrião.
	_pool.position = Vector3(0, lerpf(_pool.position.y if _pool.position.y > 0.1 else 0.3, 0.3 + water * 0.75, minf(1.0, delta)), 0.2)
	var late := maxf(0.0, _metres - LEG + 12.0)
	_cabin.position = Vector3(_choice * late * 0.6, 0, -_metres)
	_cabin.rotation.y = -_choice * minf(0.6, late * 0.06)
	if _metres >= LEG + 4.0:
		# Quem não escolhe vai pela da direita, como o carro iria.
		var right := _choice > 0 if _choice != 0 else true
		_metres = 0.0
		_choice = 0
		turned.emit(right)


## Resposta do anfitrião: certo avança, errado sobe a água e recomeça a contagem.
func result(done: int, level: float) -> void:
	at = (at + 1) % _sides.size()
	water = level
	if done < forks:
		_lay()


func right_way() -> bool:
	return _sides[at]
