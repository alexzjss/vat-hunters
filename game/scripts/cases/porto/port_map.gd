## Porto Amaro em blocos: a praça a oeste, o porto a leste e o canal no meio. Dezesseis
## prédios, nove em que se entra. A planta aprovada está em docs/secoes/C4_planta.jpg; aqui x
## cresce para leste e z para o sul, a partir do centro do caso. O chão vem sempre da B1.
extends Node3D

const World := preload("res://scripts/world/world_data.gd")
const Builder := preload("res://scripts/world/builder.gd")
const Art := preload("res://scripts/world/art.gd")
const FarmMap := preload("res://scripts/cases/fazenda/farm_map.gd")
const Folk := preload("res://scripts/cases/porto/port_folk.gd")
const Fit := preload("res://scripts/cases/porto/port_fit.gd")
const Dressing := preload("res://scripts/cases/porto/port_dressing.gd")

const PLACE := "case_04_porto_amaro"
const POND := "canal_porto"
## Nível do canal de dia, com a lama à vista, e na maré da noite.
const LOW := 0.4
const HIGH := 2.8
## Prédio -> [x da fachada, z do meio, para que lado olha (1 leste), molde, parede, entra-se].
## O molde é onde se escrevem as posições; o tamanho construído é menor (port_fit.gd).
const BUILDINGS := {
	"lanchonete": [-44.0, -16.2, -1.0, Vector3(13, 3.0, 12), "siding", true], "farmacia": [-44.0, -28.6, -1.0, Vector3(13, 3.0, 10), "plaster_green", true],
	"delegacia": [-56.0, -16.0, 1.0, Vector3(13, 3.0, 11), "brick", true], "cinema": [-44.0, 6.6, -1.0, Vector3(17, 5.4, 24), "plaster", true],
	"jonas": [-56.0, 18.0, 1.0, Vector3(13, 2.75, 10), "siding_pale", true], "nico": [-56.0, 30.5, 1.0, Vector3(12, 2.7, 9), "planks", true],
	"vilma": [-44.0, -41.0, -1.0, Vector3(9, 2.8, 7.5), "siding_pale", false], "rosalia": [-56.0, -41.0, 1.0, Vector3(9, 2.8, 7.5), "whitewash", false],
	"fechada_1": [-44.0, 21.0, -1.0, Vector3(9, 2.8, 7.5), "siding", false],
	"icehouse": [68.2, -20.0, -1.0, Vector3(18, 4.8, 28), "red_iron", true], "studio": [68.2, 1.0, -1.0, Vector3(14, 3.1, 18), "wood_dark", true],
	"galpao": [57.4, 12.0, 1.0, Vector3(12, 3.4, 15), "planks", true], "donato": [57.4, -36.0, 1.0, Vector3(9, 2.8, 7.5), "planks", false],
	"fechada_2": [68.2, -34.0, -1.0, Vector3(9, 2.8, 7.5), "iron", false], "fechada_3": [57.4, -22.0, 1.0, Vector3(9, 2.8, 7.5), "siding", false],
	"fechada_4": [68.2, 14.0, -1.0, Vector3(9, 2.8, 7.5), "iron", false],
}
## Os três lugares em que ele pode ter montado o estúdio: sempre a sala do fundo.
const LAIRS := ["studio", "icehouse", "cinema"]
const BACK := 9.0
## Morador -> [prédio, x, z, giro], no espaço do prédio; a frente do prédio é +Z.
const HOMES := {
	"lurdes": ["lanchonete", -0.6, -2.5, 0.0], "moraes": ["delegacia", 0.4, -1.6, 0.0], "otavio": ["farmacia", 0.6, -1.7, 0.0],
	"evaristo": ["galpao", -2.4, -2.2, 0.5], "irene": ["jonas", 3.6, -2.4, -0.6], "nico": ["nico", 2.6, -1.0, -0.5],
	"rosalia": ["rosalia", 1.7, 4.55, 0.0], "vilma": ["vilma", -1.7, 4.55, 0.0], "graca": ["icehouse", -3.0, 6.0, 0.4],
	"donato": ["donato", 1.7, 4.55, 0.0], "celso": ["cinema", 5.4, 9.6, 0.3], "zeca": ["", 0.0, 0.0, 0.0],
}
const GRAVES := Vector2(-84, 8)
const CAR := Vector2(-58, 3)
## Meio do canal: z -> x.
const CHANNEL := [[-112.0, 18.0], [-70.0, 22.0], [-30.0, 20.0], [10.0, 24.0], [50.0, 34.0], [96.0, 62.0], [136.0, 104.0], [160.0, 150.0]]
## Retratos da vitrine, da esquerda para a direita de quem olha.
const WINDOW := ["lurdes", "moraes", "otavio"]

## Prédio -> {pose: Transform3D no mundo, floor, size: molde, real: o que foi construído}.
var places: Dictionary = {}
var people: Dictionary = {}
## Um dos três, ou "" antes do sorteio.
var copy := ""
var built_in := 0
## Folha da sala do fundo de cada covil.
var back_doors: Dictionary = {}
## O recheio de cada prédio, que some para quem está na sala do fundo de outro.
var _inner: Dictionary = {}
var _frames: Dictionary = {}
var _set: Node3D
var _prisoner: Array[Node3D] = []
var _steady: Dictionary = {}


func build() -> void:
	var start := Time.get_ticks_msec()
	_skins()
	Dressing.load_skins()
	for id: String in BUILDINGS:
		_building(id)
	_waterfront()
	_square()
	for who: String in HOMES:
		_person(who, false)
	built_in = Time.get_ticks_msec() - start


# --- contas de lugar ---

func spot(x: float, z: float, lift := 0.0) -> Vector3:
	var g := global_position
	return Vector3(g.x + x, World.height_at(g.x + x, g.z + z) + lift, g.z + z)


func channel(z: float) -> float:
	for i in range(CHANNEL.size() - 1):
		if z <= CHANNEL[i + 1][0]:
			return remap(z, CHANNEL[i][0], CHANNEL[i + 1][0], CHANNEL[i][1], CHANNEL[i + 1][1])
	return CHANNEL[-1][1]


## Ponto de um prédio, em medidas do molde.
func at(building: String, x: float, lift: float, z: float) -> Vector3:
	var spot := Fit.place(building, places[building].size, Vector3(x, 0, z))
	return (places[building].pose as Transform3D) * Vector3(spot.x, places[building].floor + lift, spot.z)


func turn(building: String) -> float:
	return (places[building].pose as Transform3D).basis.get_euler().y


func inside(point: Vector3) -> String:
	for id: String in places:
		var p: Vector3 = (places[id].pose as Transform3D).affine_inverse() * point
		var size: Vector3 = places[id].real
		if absf(p.x) < size.x * 0.5 and absf(p.z) < size.z * 0.5 and p.y > -1.0 and p.y < size.y + 1.0:
			return id
	return ""


# --- prédios ---

func _building(id: String) -> void:
	var entry: Array = BUILDINGS[id]
	var mold: Vector3 = entry[3]
	var size := Fit.real(id, mold)
	var side: float = entry[2]
	var x: float = entry[0] - side * size.z * 0.5
	var here := spot(x, entry[1])
	var pose := Transform3D(Basis(Vector3.UP, side * PI * 0.5), here - global_position)
	var b := _fitted(id, pose, mold)
	b.reach = 420.0
	var enter: bool = entry[5]
	var gap := Fit.place(id, mold, Vector3(mold.x * 0.3, 0, 0)).x
	# Os vãos das casas abertas levam vidro de verdade (port_dressing.gd).
	var kind := "open" if enter else "window"
	var wide := 2.6 if id in ["icehouse", "galpao"] else (1.9 if id == "cinema" else 1.25)
	var look := {"wall": Dressing.wall_skin(id, entry[4]), "trim": "c4_trim", "base": "concrete", "roof": "iron" if id in ["icehouse", "galpao", "fechada_2"] else "shingles",
		"front": [{"x": -gap, "w": 1.3, "y": 0.9, "h": 1.2, "kind": kind, "trim": "c4_trim"}, {"x": 0.0, "w": wide, "y": 0.0, "h": 2.6 if wide > 2.0 else 2.15, "kind": "open" if enter else "door", "trim": "c4_trim"},
			{"x": gap, "w": 1.3, "y": 0.9, "h": 1.2, "kind": kind, "trim": "c4_trim"}]}
	if id in LAIRS:
		# A grade e a fresta da sala do fundo, do lado de fora.
		look.back = [{"x": 2.0, "w": 0.34, "y": 1.1, "h": 0.8, "kind": "open"}]
	if id == "studio":
		look.front[0] = {"x": -gap, "w": 3.4, "y": 0.8, "h": 1.7, "kind": "dark", "trim": "c4_ember"}
		look.trim = "c4_ember"
		look.roof = "tar"
	if id in ["lanchonete", "nico"]:
		b.box(Vector3(0.7, 1.9, 0.7), Vector3(size.x * 0.3, 0, 0) + Vector3(0, here.y - global_position.y - pose.origin.y + size.y + 2.3, -size.z * 0.2), "brick", false)
	look.floor = {"lanchonete": "c4_lino", "farmacia": "c4_lino", "icehouse": "concrete", "studio": "c4_ember"}.get(id, "floor")
	b.house(size, Vector3.ZERO, look)
	var high := -INF
	for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1), Vector2.ZERO]:
		high = maxf(high, b.ground(corner.x * size.x * 0.5, corner.y * size.z * 0.5))
	var y := high + 0.09
	places[id] = {"pose": global_transform * pose, "floor": y, "size": mold, "real": size}
	var foot := b.ground(0.0, size.z * 0.5 + 1.6)
	var drop := maxf(y - foot, 0.02)
	b.box(Vector3(wide + 0.6, 0.1, sqrt(2.56 + drop * drop)), Vector3(0, foot + drop * 0.5 - 0.05, size.z * 0.5 + 0.8), "concrete", true, Vector3(atan2(drop, 1.6), 0, 0))
	if id in LAIRS:
		b.on = true
		_back_room(b, id, y, mold)
		b.on = false
	if enter:
		# O forro esconde o telhado por dentro.
		b.box(Vector3(size.x - 0.1, 0.06, size.z - 0.1), Vector3(0, y + size.y - 0.05, 0), "tar" if id == "studio" else "c4_board", false)
		b.on = true
		call("_fill_" + id, b, y, mold)
		b.on = false
		for i: int in [0, 2]:
			if look.front[i].kind == "open":
				Dressing.window(b, look.front[i], y, size.z * 0.5, "" if id in ["icehouse", "galpao"] else "c4_lace", not id in ["icehouse", "galpao", "studio"], "c4_ember" if id == "studio" else "c4_trim")
	Dressing.outside(b, id, y, size)
	b.finish()
	Dressing.weather(b.root, id, global_position.y + pose.origin.y + y)
	if enter:
		# O recheio some de longe; as paredes, não.
		var inner := _fitted(id, pose, mold)
		inner.on = true
		Dressing.inside(inner, id, y, mold, look.front)
		inner.finish()
		Dressing.weather(inner.root, id, global_position.y + pose.origin.y + y)
		Dressing.reach(inner, Dressing.NEAR)
		_inner[id] = inner.root


func _fitted(id: String, pose: Transform3D, mold: Vector3) -> Fit:
	var b := Fit.new(self, pose)
	b.id = id
	b.mold = mold
	return b


func _sign(b: Fit, text: String, y: float, mold: Vector3, high := 0.5) -> void:
	var size := Fit.real(b.id, mold)
	b.on = false
	b.box(Vector3(minf(size.x * 0.6, text.length() * 0.42 + 0.8), 0.62, 0.08), Vector3(0, y + size.y - high, size.z * 0.5 + 0.16), "wood_dark", false)
	b.text(text, Vector3(0, y + size.y - high, size.z * 0.5 + 0.22), 0.0, 90, Color("#d8c9a4"), 0.0045)
	b.on = true


## A divisória da sala do fundo, com a porta fechada de dia.
func _back_room(b: Fit, id: String, y: float, size: Vector3) -> void:
	var z := -size.z * 0.5 + BACK
	var skin := "tar" if id == "studio" else "planks"
	b.wall(size.x - 0.2, size.y - 0.1, Transform3D(Basis.IDENTITY, Vector3(0, y, z)), skin, [{"x": size.x * 0.28, "w": 1.1, "y": 0.0, "h": 2.1, "kind": "open"}])
	var hinge := AnimatableBody3D.new()
	hinge.sync_to_physics = false
	b.root.add_child(hinge)
	hinge.position = b.fit(Vector3(size.x * 0.28 - 0.55, y, z))
	var leaf := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(1.1, 2.1, 0.07)
	leaf.mesh = mesh
	leaf.position = Vector3(0.55, 1.05, 0)
	leaf.material_override = Art.skin("own:wood_dark")
	hinge.add_child(leaf)
	var holder := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = mesh.size
	holder.shape = shape
	holder.position = leaf.position
	hinge.add_child(holder)
	back_doors[id] = hinge
	# Grade de ventilação ao lado da fresta.
	for i in range(6):
		b.box(Vector3(0.9, 0.03, 0.05), Vector3(-0.8, y + 0.5 + i * 0.09, -size.z * 0.5 - 0.11), "rust", false)
	b.box(Vector3(1.0, 0.6, 0.02), Vector3(-0.8, y + 0.72, -size.z * 0.5 - 0.09), "black", false)


func open_back(id: String, open: bool) -> void:
	(back_doors[id] as Node3D).rotation.y = 1.9 if open else 0.0


func _fill_lanchonete(b: Fit, y: float, size: Vector3) -> void:
	b.box(Vector3(7.0, 1.02, 0.62), Vector3(-1.2, y + 0.51, -1.5), "paint_cream")
	b.box(Vector3(7.2, 0.05, 0.8), Vector3(-1.2, y + 1.05, -1.5), "wood_dark", false)
	b.box(Vector3(0.44, 0.3, 0.36), Vector3(1.6, y + 1.22, -1.55), "metal", false)
	b.box(Vector3(6.4, 0.9, 0.6), Vector3(-1.2, y + 0.45, -5.5), "wood_dark")
	b.tube(0.13, 0.34, Vector3(-2.6, y + 1.07, -5.5), "chrome")
	for i in range(8):
		b.tube(0.04, 0.09, Vector3(-1.4 + i * 0.2, y + 0.95, -5.5), "white", false, Vector3.ZERO, 0.048, 9)
	for x: float in [-4.4, 0.0, 4.4]:
		b.box(Vector3(1.2, 0.05, 0.8), Vector3(x, y + 0.75, 3.0), "wood")
		b.box(Vector3(0.12, 0.74, 0.12), Vector3(x, y + 0.37, 3.0), "metal", false)
		for side: float in [-1.0, 1.0]:
			b.box(Vector3(1.2, 0.46, 0.36), Vector3(x, y + 0.23, 3.0 + side * 0.85), "paint_red")
	_sign(b, "LANCHONETE", y, size)
	b.lamp(Vector3(-1, y + 2.8, -1.0), Color("#ffb566"), 4.1, 10.5)
	b.lamp(Vector3(0, y + 2.8, 3.4), Color("#ffb566"), 3.1, 9.5)


func _fill_farmacia(b: Fit, y: float, size: Vector3) -> void:
	b.box(Vector3(6.0, 1.0, 0.6), Vector3(0, y + 0.5, -0.8), "white")
	b.box(Vector3(6.2, 0.05, 0.75), Vector3(0, y + 1.02, -0.8), "wood_dark", false)
	for h: float in [0.5, 1.1, 1.7, 2.3]:
		b.box(Vector3(9.0, 0.05, 0.36), Vector3(0, y + h, -4.6), "wood", h == 1.1)
		for i in range(18):
			b.tube(0.05, 0.16 + 0.04 * (i % 3), Vector3(-4.2 + i * 0.5, y + h + 0.11, -4.6), ["white", "paint_green", "paint_cream", "rust"][(i + int(h * 3)) % 4], false, Vector3.ZERO, -1.0, 8)
	b.box(Vector3(0.5, 1.5, 0.5), Vector3(4.6, y + 0.75, 3.0), "paint_cream")
	_sign(b, "FARMÁCIA", y, size)
	b.lamp(Vector3(0, y + 2.8, 0.6), Color("#ffd9a0"), 4.1, 10.5)


func _fill_delegacia(b: Fit, y: float, size: Vector3) -> void:
	b.box(Vector3(1.9, 0.05, 0.9), Vector3(0.4, y + 0.77, -0.6), "wood_dark")
	for x: float in [-0.45, 1.25]:
		b.box(Vector3(0.1, 0.75, 0.8), Vector3(x, y + 0.37, -0.6), "wood_dark", false)
	# A cela, à esquerda de quem entra pela porta.
	for i in range(16):
		b.tube(0.018, 2.9, Vector3(-2.6, y + 1.45, -5.2 + i * 0.24), "metal", false, Vector3.ZERO, -1.0, 7)
	b.block(Vector3(0.08, 2.9, 3.7), Transform3D(Basis.IDENTITY, Vector3(-2.6, y + 1.45, -3.4)))
	b.wall(3.8, 2.95, Transform3D(Basis.IDENTITY, Vector3(-4.5, y, -1.5)), "brick")
	b.box(Vector3(1.9, 0.42, 0.7), Vector3(-5.0, y + 0.21, -4.9), "concrete")
	# O armário de provas.
	b.box(Vector3(1.7, 0.9, 0.5), Vector3(4.6, y + 0.45, -4.6), "metal")
	for x: float in [3.78, 5.42]:
		b.box(Vector3(0.05, 1.9, 0.5), Vector3(x, y + 0.95, -4.6), "metal", false)
	b.box(Vector3(1.7, 0.05, 0.5), Vector3(4.6, y + 1.9, -4.6), "metal", false)
	for side: float in [-0.12, 0.12]:
		b.box(Vector3(0.12, 0.3, 0.13), Vector3(4.2 + side, y + 1.07, -4.55), "tar", false)
	b.box(Vector3(0.5, 0.08, 0.34), Vector3(4.95, y + 0.95, -4.55), "cloth", false)
	_sign(b, "DELEGACIA", y, size)
	b.lamp(Vector3(1.2, y + 2.7, -1.0), Color("#ffe0b0"), 4.1, 10.5)


func _fill_cinema(b: Fit, y: float, size: Vector3) -> void:
	# Saguão e bilheteria; a plateia é curta, e o resto é a sala do fundo.
	b.box(Vector3(2.6, 1.05, 1.4), Vector3(2.8, y + 0.52, 9.9), "paint_red")
	b.wall(size.x - 0.2, 3.4, Transform3D(Basis.IDENTITY, Vector3(0, y, 7.0)), "plaster", [{"x": -3.6, "w": 1.8, "y": 0.0, "h": 2.2, "kind": "open"}])
	for row in range(4):
		for x: float in [-4.6, 3.4]:
			b.box(Vector3(5.4, 0.44, 0.5), Vector3(x, y + 0.22, 5.2 - row * 1.5), "c4_velvet")
			b.box(Vector3(5.4, 0.55, 0.1), Vector3(x, y + 0.7, 5.44 - row * 1.5), "c4_velvet", false)
	b.box(Vector3(6.4, 3.0, 0.06), Vector3(-2.6, y + 2.6, -2.8), "white", false)
	_sign(b, "CINE AMARO", y, size, 1.4)
	b.lamp(Vector3(0, y + 3.0, 9.0), Color("#ffb566"), 3.7, 9.5)
	b.lamp(Vector3(0, y + 4.6, 2.4), Color("#ffb566"), 2.0, 11.5)


func _fill_jonas(b: Fit, y: float, _size: Vector3) -> void:
	b.box(Vector3(1.9, 0.06, 1.15), Vector3(-1.0, y + 0.76, -0.6), "wood")
	for x: float in [-1.8, -0.2]:
		for z: float in [-1.05, -0.15]:
			b.box(Vector3(0.08, 0.74, 0.08), Vector3(x, y + 0.37, z), "wood_dark", false)
	# Três lugares postos: prato raso, colher à direita.
	for seat: Array in [[-1.45, -0.22, 0.0], [-0.55, -0.22, 0.0], [-1.0, -0.98, PI]]:
		b.tube(0.12, 0.02, Vector3(seat[0], y + 0.8, seat[1]), "white", false, Vector3.ZERO, 0.13, 16)
		b.box(Vector3(0.025, 0.008, 0.17), Vector3(seat[0] + (0.19 if seat[2] == 0.0 else -0.19), y + 0.795, seat[1]), "chrome", false)
	# Marca redonda no pó da mesa, onde faltava um prato, e quatro pés no assoalho.
	b.tube(0.13, 0.004, Vector3(-0.2, y + 0.793, -0.6), "paint_cream", false, Vector3.ZERO, -1.0, 18)
	for x: float in [0.26, 0.64]:
		for z: float in [-0.79, -0.41]:
			b.box(Vector3(0.07, 0.006, 0.07), Vector3(x, y + 0.034, z), "tar", false)
	b.box(Vector3(2.4, 0.9, 0.6), Vector3(4.4, y + 0.45, -4.5), "paint_cream")
	b.prop("barrel_stove", Vector3(-4.6, y, -3.8), 0.0, 1.0, Vector3(0.6, 1.0, 0.6))
	b.prop("vila/old_bed_frame", Vector3(-5.0, y, 2.6), 0.0, 1.0, Vector3(1.1, 0.6, 1.9))
	b.box(Vector3(0.7, 0.26, 0.45), Vector3(5.6, y + 0.13, 3.6), "wood_dark")
	# O vestido, no prego da parede.
	Dressing.gown(b, Vector3(6.2, y + 1.85, -0.9), -PI * 0.5, "c4_floral")
	b.box(Vector3(1.3, 0.012, 0.5), Vector3(0, y + 0.035, 4.6), "paint_cream", false)
	b.lamp(Vector3(-0.8, y + 2.5, -0.4), Color("#ffb566"), 4.1, 10.0)


func _fill_nico(b: Fit, y: float, _size: Vector3) -> void:
	# O quarto escuro é metade da casa: uma porta com cortina, luz vermelha.
	b.wall(8.8, 2.65, Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(-1.0, y, 0)), "planks", [{"x": -1.4, "w": 1.1, "y": 0.0, "h": 2.1, "kind": "open"}])
	b.box(Vector3(3.6, 0.06, 0.7), Vector3(-3.6, y + 0.86, -3.8), "wood_dark")
	for x: float in [-5.3, -1.9]:
		b.box(Vector3(0.08, 0.85, 0.6), Vector3(x, y + 0.42, -3.8), "wood_dark", false)
	for i in range(3):
		b.box(Vector3(0.62, 0.02, 0.46), Vector3(-4.7 + i * 1.1, y + 0.9, -3.8), ["white", "paint_cream", "white"][i], false)
		for side: float in [-1.0, 1.0]:
			b.box(Vector3(0.62, 0.07, 0.02), Vector3(-4.7 + i * 1.1, y + 0.93, -3.8 + side * 0.23), "white", false)
			b.box(Vector3(0.02, 0.07, 0.46), Vector3(-4.7 + i * 1.1 + side * 0.31, y + 0.93, -3.8), "white", false)
	b.box(Vector3(3.8, 0.01, 0.01), Vector3(-3.6, y + 1.9, -3.2), "tar", false)
	var red := b.lamp(Vector3(-3.6, y + 2.3, -2.6), Color("#c8261a"), 2.6, 5.5)
	red.shadow_enabled = false
	b.box(Vector3(0.9, 1.5, 0.05), Vector3(-5.8, y + 1.3, 0.6), "cloth", false, Vector3(0, PI * 0.5, 0))
	b.box(Vector3(1.0, 0.8, 0.5), Vector3(-4.9, y + 0.4, 3.6), "wood")
	b.prop("vila/old_bed_frame", Vector3(4.6, y, -2.6), 0.0, 1.0, Vector3(1.1, 0.6, 1.9))
	b.box(Vector3(1.0, 0.06, 0.7), Vector3(2.0, y + 0.76, 2.6), "wood")
	b.box(Vector3(0.7, 0.74, 0.4), Vector3(2.0, y + 0.37, 2.6), "wood_dark")
	b.lamp(Vector3(2.6, y + 2.3, 0.4), Color("#ffb566"), 3.1, 8.5)


func _fill_icehouse(b: Fit, y: float, size: Vector3) -> void:
	for i in range(4):
		b.box(Vector3(1.5, 0.8, 1.0), Vector3(6.6, y + 0.4, 11.0 - i * 2.2), "white")
		b.box(Vector3(1.4, 0.04, 0.9), Vector3(6.6, y + 0.82, 11.0 - i * 2.2), "glass", false)
	b.box(Vector3(3.2, 0.9, 1.1), Vector3(-5.4, y + 0.45, 5.0), "metal")
	for i in range(7):
		b.box(Vector3(0.03, 1.1, 0.03), Vector3(-5.5 + i * 1.5, y + 3.9, 0.0), "metal", false)
	b.box(Vector3(12.0, 0.1, 0.1), Vector3(-1.0, y + 4.45, 0.0), "metal", false)
	for i in range(5):
		b.box(Vector3(0.9, 0.5, 0.6), Vector3(-7.0 + (i % 2) * 1.0, y + 0.25 + 0.5 * (i / 2), -2.4), "planks")
	_sign(b, "FRIGORÍFICO", y, size, 1.0)
	b.lamp(Vector3(0, y + 4.0, 8.0), Color("#dfe8ea"), 3.7, 12.5)
	b.lamp(Vector3(0, y + 4.0, -1.0), Color("#dfe8ea"), 2.4, 11.5)


func _fill_studio(b: Fit, y: float, size: Vector3) -> void:
	# A placa caída para um lado, a vitrine e o quarto escuro, tudo queimado.
	b.box(Vector3(3.6, 0.7, 0.07), Vector3(1.2, y + 2.6, size.z * 0.5 + 0.2), "tar", false, Vector3(0, 0, 0.09))
	b.wall(5.0, 3.05, Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(-2.0, y, 2.6)), "tar", [{"x": 1.2, "w": 1.0, "y": 0.0, "h": 2.1, "kind": "open"}])
	# A folha do quarto escuro, encostada na parede, com a maçaneta derretida.
	b.box(Vector3(0.95, 2.05, 0.06), Vector3(-1.5, y + 1.02, 2.1), "wood_dark", true, Vector3(0, 0.5, 0))
	b.tube(0.045, 0.1, Vector3(-1.2, y + 1.0, 2.02), "rust", false, Vector3(PI * 0.5, 0, 0))
	b.box(Vector3(2.0, 0.35, 1.0), Vector3(-5.4, y + 0.18, 1.2), "tar")
	b.box(Vector3(1.5, 0.02, 0.4), Vector3(-5.4, y + 0.37, 1.2), "paint_cream", false, Vector3(0, 0.1, 0))
	for i in range(7):
		b.box(Vector3(0.12, 0.1, 1.2 + 0.4 * (i % 3)), Vector3(0.6 + (i % 4) * 1.5, y + 0.06, 2.0 + 1.3 * (i / 2)), "tar", false, Vector3(0.05, i * 1.1, 0))
	b.box(Vector3(3.2, 0.9, 0.4), Vector3(-4.2, y + 0.45, 8.3), "tar")
	b.lamp(Vector3(3.0, y + 2.7, 5.0), Color("#ffb566"), 1.5, 10.5)


func _fill_galpao(b: Fit, y: float, size: Vector3) -> void:
	b.block(Vector3(2.0, 0.6, 1.4), Transform3D(Basis.IDENTITY, Vector3(-3.6, y + 0.3, -3.6)))
	b.box(Vector3(0.5, 0.45, 0.5), Vector3(-2.4, y + 0.22, -3.0), "planks")
	b.box(Vector3(3.0, 0.9, 0.7), Vector3(3.6, y + 0.45, -6.4), "wood_dark")
	b.tube(0.02, 1.5, Vector3(5.6, y + 1.5, -2.0), "wood", false, Vector3(0.12, 0, 0))
	b.tube(0.012, 0.22, Vector3(5.6, y + 2.28, -1.86), "metal", false, Vector3(1.0, 0, 0))
	for i in range(2):
		b.prop("world/barrel_03", Vector3(4.6, y, 0.3 + i * 1.0), i, 0.95, Vector3(0.6, 0.95, 0.6))
	b.lamp(Vector3(-1.0, y + 3.0, -1.0), Color("#ffb566"), 3.7, 10.5)
	_sign(b, "REDES", y, size)


# --- fora dos prédios ---

## Lama no fundo do canal e muro de arrimo nos barrancos, menos na rua baixa.
func _channel(b: Builder) -> void:
	var g := global_position
	var z := -108.0
	while z < 112.0:
		var next := z + 4.0
		var a := channel(z)
		var c := channel(next)
		var low := World.height_at(g.x + a, g.z + z) - g.y + 0.03
		var end := World.height_at(g.x + c, g.z + next) - g.y + 0.03
		if absf(z + 6.0) > 7.0:
			b.quad(Vector3(a - 9.2, low, z), Vector3(a + 9.2, low, z), Vector3(c + 9.2, end, next), Vector3(c - 9.2, end, next), "c4_mud")
			for side: float in [-1.0, 1.0]:
				var x := (a + c) * 0.5 + side * 9.0
				var top := World.height_at(g.x + x + side * 4.0, g.z + z + 2.0) - g.y
				if top - low > 1.0 and absf(z + 58.0) > 3.0:
					b.box(Vector3(0.5, top - low + 0.5, 4.15), Vector3(x, (top + low) * 0.5, z + 2.0), "concrete_dark", true, Vector3(0, atan2(c - a, 4.0), 0))
		z = next


static func _skins() -> void:
	if not Art._skins.has("c4_mud"):
		var mud := Art.skin("dirt").duplicate() as StandardMaterial3D
		mud.albedo_color = Color("#8a7862")
		mud.albedo_texture = Art.map("ground")
		mud.uv1_triplanar = true
		mud.uv1_world_triplanar = true
		mud.uv1_scale = Vector3.ONE / 3.0
		mud.roughness = 0.8
		mud.cull_mode = BaseMaterial3D.CULL_DISABLED
		Art._skins["c4_mud"] = mud


func _waterfront() -> void:
	var b := Builder.new(self)
	b.reach = 420.0
	var g := global_position
	_channel(b)
	# Passarela: do alto da praça ao porto, com portão do lado de lá.
	# Um trecho plano sobre o barranco, e depois a descida.
	var a := spot(9.0, -56.0, 0.02) - g
	a.x = 14.0
	b.box(Vector3(5.4, 0.12, 1.9), a + Vector3(-2.6, 0, 0), "planks")
	var c := spot(32.5, -56.0, 0.0) - g
	var long := a.distance_to(c)
	b.box(Vector3(long, 0.12, 1.9), (a + c) * 0.5, "planks", true, Vector3(0, 0, atan2(c.y - a.y, c.x - a.x)))
	for side: float in [-0.95, 0.95]:
		b.box(Vector3(long, 0.07, 0.07), (a + c) * 0.5 + Vector3(0, 1.0, side), "wood_dark", false, Vector3(0, 0, atan2(c.y - a.y, c.x - a.x)))
		b.block(Vector3(long, 1.2, 0.08), Transform3D(Basis(Vector3.BACK, atan2(c.y - a.y, c.x - a.x)), (a + c) * 0.5 + Vector3(0, 0.6, side)))
		for i in range(13):
			b.box(Vector3(0.07, 1.05, 0.07), a.lerp(c, i / 12.0) + Vector3(0, 0.5, side), "wood_dark", false)
	# Balsa: dois postes e a prancha, encostada do lado da praça.
	var near := spot(channel(50.0) - 15.0, 50.0) - g
	var far := spot(channel(50.0) + 15.0, 50.0) - g
	for end: Vector3 in [near, far]:
		b.tube(0.11, 1.5, end + Vector3(0, 0.75, 0), "wood_dark", true)
	b.box(Vector3(near.distance_to(far), 0.03, 0.03), (near + far) * 0.5 + Vector3(0, 1.3, 0), "tar", false, Vector3(0, 0, atan2(far.y - near.y, far.x - near.x)))
	_raft_and_gate(near, far, c)
	# Cais: uma esplanada na beira e três braços.
	var deck := spot(97.0, -22.0).y - g.y + 0.16
	b.box(Vector3(6.0, 0.24, 92.0), Vector3(104, deck - 0.06, -22), "planks")
	b.paved(Vector2(6.0, 92.0), Vector3(104, 0, -22))
	for z: float in [-54.0, -20.0, 12.0]:
		b.box(Vector3(32.0, 0.22, 3.0), Vector3(122, deck - 0.06, z), "planks")
		for i in range(5):
			for side: float in [-1.3, 1.3]:
				b.tube(0.14, 6.0, Vector3(110.0 + i * 6.5, deck - 2.4, z + side), "wood_dark", false, Vector3.ZERO, -1.0, 8)
		b.prop("world/barrel_03", Vector3(108.5, deck + 0.06, z - 1.0), z, 0.95, Vector3(0.6, 0.95, 0.6))
	# Cabeços e barcos, todos amarrados do mesmo lado.
	for z: float in [-54.0, -20.0, 12.0]:
		for i in range(3):
			Dressing.bollard(b, Vector3(112.0 + i * 9.0, deck + 0.05, z + 1.2))
	b.finish()
	var fleet := Builder.new(self)
	for i in range(3):
		var z: float = [-54.0, -20.0, 12.0][i]
		Dressing.boat(fleet, Vector3(123.0, 0.15 - g.y, z + 3.1), 0.0, ["c4_hull", "paint_blue", "paint_red"][i], i)
	fleet.finish()
	Dressing.reach(fleet, 260.0)


## O portão da passarela, do lado do porto, e a balsa: os dois se mexem à noite.
var gate: AnimatableBody3D
var raft: Node3D
## Os dois encostos da balsa, no mundo: praça e porto.
var landings: Array[Vector3] = []


func _raft_and_gate(near: Vector3, far: Vector3, end: Vector3) -> void:
	gate = AnimatableBody3D.new()
	gate.sync_to_physics = false
	add_child(gate)
	gate.position = end + Vector3(-0.6, 0.06, -0.95)
	var leaf := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.07, 1.9, 1.9)
	leaf.mesh = mesh
	leaf.position = Vector3(0, 0.95, 0.95)
	leaf.material_override = Art.skin("own:wood_dark")
	gate.add_child(leaf)
	var holder := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(0.12, 2.6, 2.0)
	holder.shape = shape
	holder.position = Vector3(0, 1.3, 0.95)
	gate.add_child(holder)
	open_gate(true)
	raft = Node3D.new()
	add_child(raft)
	var b := Builder.new(raft)
	b.box(Vector3(2.4, 0.22, 2.0), Vector3(0, -0.11, 0), "planks", false)
	b.finish()
	# Na altura da maré, e o convés um palmo acima.
	landings = [global_position + Vector3(near.x + 7.2, HIGH + 0.25, near.z), global_position + Vector3(far.x - 7.2, HIGH + 0.25, far.z)]
	raft_at(0.0)


## Altura do piso da passarela: um trecho plano e a descida.
func bridge_height(x: float) -> float:
	var high := spot(9.0, -56.0).y + 0.08
	var low := spot(32.5, -56.0).y + 0.06
	return clampf(remap(x, 14.0, 32.5, high, low), low, high)


func open_gate(open: bool) -> void:
	gate.rotation.y = -1.6 if open else 0.0


## 0 na praça, 1 no porto. De dia ela descansa na lama.
func raft_at(share: float, floating := false) -> void:
	var at_raft := landings[0].lerp(landings[1], share)
	if not floating:
		at_raft.y = World.height_at(at_raft.x, at_raft.z) + 0.25
	raft.global_position = at_raft


func gate_handle() -> Vector3:
	return gate.global_position + Vector3(0, 1.0, 1.0)


func _square() -> void:
	var b := Builder.new(self)
	b.reach = 420.0
	var g := global_position
	Dressing.street(b, -50.0, -78.0, 66.0, 7.0)
	Dressing.street(b, 62.5, -88.0, 44.0, 6.0)
	for a: Array in [[Vector3(-58, 0, -50), Vector3(-58, 0, -58)], [Vector3(-71, 0, 40), Vector3(-79, 0, 40)], [Vector3(46, 0, -44), Vector3(46, 0, -52)]]:
		Dressing.washing(b, a[0], a[1], int(a[0].z))
	Dressing.lamps(b, -45.6, -66.0, 54.0, 1.0)
	Dressing.lamps(b, 66.4, -74.0, 26.0, 1.0)
	b.paved(Vector2(7.4, 144.0), Vector3(-50, 0, -6))
	b.paved(Vector2(6.4, 132.0), Vector3(62.5, 0, -22))
	for side: float in [-1.0, 1.0]:
		for span: Vector2 in [Vector2(-100, -62), Vector2(-50, -16), Vector2(4, 44)]:
			var path := []
			var z := span.x
			while z <= span.y:
				var x := channel(z) + side * 11.6
				path.append(Vector3(x, b.ground(x, z), z))
				z += 4.0
			Dressing.chain(b, path)
	for z: float in [-7.0, 9.5]:
		b.prop("vila/painted_wooden_bench", spot(-57.0, z) - g, PI * 0.5, 1.5, Vector3(1.6, 0.5, 0.5))
	# O cemitério: muro baixo e lápides sem leitura de longe.
	for i in range(11):
		var at_grave := spot(GRAVES.x - 8.0 + (i % 4) * 4.6, GRAVES.y - 7.0 + (i / 4) * 5.4) - g
		b.box(Vector3(0.6, 0.85, 0.14), at_grave + Vector3(0, 0.4, 0), "stone", true, Vector3(0.03 * (i % 3), 0.06 * (i % 5), 0))
	for side: float in [-1.0, 1.0]:
		var mid := spot(GRAVES.x, GRAVES.y + side * 11.0) - g
		b.box(Vector3(22.0, 1.0, 0.3), mid + Vector3(0, 0.4, 0), "rubble")
	# A cova nova, de terra mexida.
	var fresh := jonas_grave() - g
	b.box(Vector3(0.95, 0.2, 2.0), fresh + Vector3(0, 0.05, 0), "dirt", false)
	b.box(Vector3(0.5, 0.7, 0.05), fresh + Vector3(0, 0.35, -1.15), "planks", false)
	b.text("JONAS", fresh + Vector3(0, 0.5, -1.12), 0.0, 40, Color("#1c1712"), 0.004)
	# A caixa de ferramentas do coveiro.
	b.box(Vector3(0.6, 0.35, 0.35), shed() - g + Vector3(0, 0.17, 0), "wood_dark")
	b.finish()


func jonas_grave() -> Vector3:
	return spot(GRAVES.x + 7.4, GRAVES.y + 5.6)


func shed() -> Vector3:
	return spot(GRAVES.x + 9.4, GRAVES.y - 1.0)


## A lápide sem nome, onde Otávio lê o jornal.
func nameless() -> Vector3:
	return spot(GRAVES.x - 8.0 + 2 * 4.6, GRAVES.y - 7.0 + 5.4)


# --- gente ---

func _person(who: String, mirrored: bool) -> void:
	if people.has(who):
		(people[who] as Node3D).queue_free()
	var figure := Folk.figure(who, mirrored)
	add_child(figure)
	people[who] = figure
	send_home(who)


func send_home(who: String) -> void:
	var home: Array = HOMES[who]
	var figure: Node3D = people[who]
	var flip := figure.scale.x < 0.0
	var yaw := PI * 0.5
	if who == "zeca":
		figure.position = spot(GRAVES.x + 8.0, GRAVES.y + 1.4) - global_position
		yaw = -PI * 0.5
	else:
		figure.position = at(home[0], home[1], 0.03, home[2]) - global_position
		# A frente do modelo é -Z; a do prédio, +Z.
		yaw = turn(home[0]) + PI + float(home[3])
	if home[0] in ["rosalia", "vilma", "donato"]:
		# Na soleira, do lado de fora: o pé vai no chão da rua.
		figure.position.y = World.height_at(figure.global_position.x, figure.global_position.z) - global_position.y
	figure.basis = Basis(Vector3.UP, yaw) * Basis.from_scale(Vector3(-1.0 if flip else 1.0, 1, 1))


## O sorteio desta campanha, igual nos dois computadores.
func arrange(new_copy: String, lair: String, flipped: String) -> void:
	if new_copy != copy:
		var before := copy
		copy = new_copy
		for who: String in [before, copy]:
			if who != "":
				_person(who, who == copy)
	_hang_portraits(flipped)
	_stage(lair)


# --- retratos ---

static func portrait(who: String) -> Texture2D:
	return Art.texture("res://assets/textures/porto/retrato_%s.jpg" % who)


## Quadro de parede; a frente é +Z da pose dada.
func frame(id: String, who: String, pose: Transform3D, tall: float, flipped := false) -> void:
	if _frames.has(id):
		(_frames[id] as Node3D).queue_free()
	var node := Node3D.new()
	add_child(node)
	node.global_transform = pose
	_frames[id] = node
	var wide := tall * 0.78
	var border := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(wide + 0.06, tall + 0.06, 0.025)
	border.mesh = box
	border.material_override = Art.skin("wood_dark")
	node.add_child(border)
	var print_node := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(wide, tall)
	print_node.mesh = quad
	print_node.position.z = 0.016
	var paint := StandardMaterial3D.new()
	paint.albedo_texture = portrait(who)
	paint.roughness = 0.7
	if flipped:
		paint.uv1_scale.x = -1.0
		paint.uv1_offset.x = 1.0
	print_node.material_override = paint
	node.add_child(print_node)


func frame_at(who: String) -> Transform3D:
	# Na parede do fundo de quem atende, virado para a porta.
	var house: String = {"lurdes": "lanchonete", "moraes": "delegacia", "otavio": "farmacia"}[who]
	var wall: Array = {"lurdes": [3.9, -5.84], "moraes": [1.8, -5.34], "otavio": [5.3, -4.84]}[who]
	return Transform3D(Basis(Vector3.UP, turn(house)), at(house, wall[0], 1.62, wall[1]))


func window_at(i: int) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, turn("studio")), at("studio", -5.2 + i * 1.0, 1.65, 9.14))


func _hang_portraits(flipped: String) -> void:
	for who: String in WINDOW:
		frame("home_" + who, who, frame_at(who), 0.62)
	for i in range(WINDOW.size()):
		frame("window_%d" % i, WINDOW[i], window_at(i), 0.72, WINDOW[i] == flipped)


# --- o estúdio montado no covil ---

func _stage(lair: String) -> void:
	if _set != null:
		_set.queue_free()
	_set = Node3D.new()
	_set.transform = Transform3D(Basis(Vector3.UP, turn(lair)), (places[lair].pose as Transform3D) * Vector3(0, places[lair].floor, 0) - global_position)
	add_child(_set)
	var size: Vector3 = places[lair].real
	# Encostado na divisória, de frente para a fresta do fundo.
	var z := -size.z * 0.5 + BACK - 0.5
	var b := Builder.new(_set)
	b.reach = 60.0
	b.box(Vector3(6.4, 2.5, 0.05), Vector3(0.2, 1.3, z), "paint_blue", false)
	b.box(Vector3(6.4, 0.9, 0.06), Vector3(0.2, 0.5, z - 0.005), "paint_green", false)
	for i in range(9):
		b.box(Vector3(1.3, 0.03, 0.07), Vector3(-2.4 + (i % 5) * 1.25, 0.25 + 0.16 * (i % 4), z - 0.01), "paint_cream", false, Vector3(0, 0, 0.04 * (i % 3 - 1)))
	for i in range(5):
		FarmMap.worn(b.prop("painted_wooden_chair_01", Vector3(-1.9 + i * 1.0, 0, z - 1.1), PI, 0.95))
	b.lamp(Vector3(-1.5, 2.2, z - 2.6), Color("#ffcf8a"), 2.6, 5.5)
	b.finish()
	# Quem ele copiou, de costas para a cadeira, com a máscara lisa.
	var held := Folk.figure(copy if copy != "" else "lurdes")
	held.position = Vector3(-1.9, 0, z - 1.55)
	_set.add_child(held)
	held.get_meta(&"rig").animate(1.0, 0.0)
	var mask := MeshInstance3D.new()
	var ball := SphereMesh.new()
	ball.radius = 0.125
	ball.height = 0.29
	mask.mesh = ball
	mask.material_override = Art.skin("paint_cream")
	var tall: float = Folk.FACES[copy if copy != "" else "lurdes"][1]
	mask.position = held.position + Vector3(0, tall - 0.12, -0.015)
	_set.add_child(mask)
	_prisoner = [held, mask]


## À noite quem está nas cadeiras é da noite (port_night.gd).
func show_prisoner(on: bool) -> void:
	for node in _prisoner:
		if is_instance_valid(node):
			node.visible = on


## A luz do estúdio montado, que apaga entre um flash e outro.
func light_set(on: bool) -> void:
	for lamp: Node in _set.find_children("*", "Light3D", true, false):
		(lamp as Light3D).visible = on


## A fresta do fundo de um covil, por fora, e o ponto que se fotografa lá dentro.
func crack(id: String, inward: float) -> Vector3:
	var size: Vector3 = places[id].size
	# A parede do fundo é girada: o vão em x = 2 fica em x = -2 do prédio.
	return at(id, -2.0, 1.5, -size.z * 0.5 + inward)


func grate(id: String) -> Vector3:
	return at(id, -0.8, 0.72, -(places[id].size as Vector3).z * 0.5 - 0.12)


# --- quadro a quadro ---

func set_tide(high: bool) -> void:
	if World.ponds.has(POND):
		get_parent().world.set_pond(POND, HIGH if high else LOW)


## A cópia, encarada de perto por um tempo, fica em pose: nem o peito se mexe.
const STARE := 5.0


## Quem outro arquivo está movendo agora (port_night.gd): aqui não se anima.
var led: Array = []


func _process(delta: float) -> void:
	var eye := get_viewport().get_camera_3d()
	if eye == null or eye.global_position.distance_to(global_position) > 260.0:
		return
	var den := _den(eye.global_position)
	for id: String in _inner:
		(_inner[id] as Node3D).visible = den == "" or den == id
	for who: String in people:
		var person: Node3D = people[who]
		if who in led or not person.has_meta(&"rig") or not person.is_visible_in_tree():
			continue
		var to_eye := eye.global_position - person.global_position
		var far := to_eye.length()
		if far > 45.0:
			continue
		var rig: RefCounted = person.get_meta(&"rig")
		if who == copy:
			var face := person.global_position + Vector3.UP * 1.55 - eye.global_position
			var stared := far < 3.0 and face.normalized().dot(-eye.global_basis.z) > 0.94
			_steady[who] = minf(float(_steady.get(who, 0.0)) + delta, STARE + 1.5) if stared else maxf(0.0, float(_steady.get(who, 0.0)) - delta * 2.0)
			if _steady[who] >= STARE:
				continue
		var to := person.to_local(eye.global_position)
		rig.glance = atan2(-to.x, -to.z) if far < 5.0 and to.z < 0.4 else 0.0
		rig.animate(delta, 0.0)


## O covil em cuja sala do fundo está este ponto, ou "". De lá não se vê dentro de nenhuma outra casa.
func _den(point: Vector3) -> String:
	for id: String in LAIRS:
		var p: Vector3 = (places[id].pose as Transform3D).affine_inverse() * point
		var size: Vector3 = places[id].real
		if absf(p.x) < size.x * 0.5 and p.z > -size.z * 0.5 and p.z < -size.z * 0.5 + BACK:
			return id
	return ""


func posing(who: String) -> bool:
	return float(_steady.get(who, 0.0)) >= STARE
