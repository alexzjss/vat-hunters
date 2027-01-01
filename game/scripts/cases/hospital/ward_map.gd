## O Hospital São Lázaro: o prédio visto de fora, no pátio alagado da B1, e os três andares por
## dentro, montados embaixo dele. `inn(andar, x, altura, y)` usa as medidas da planta aprovada
## (x para leste, y para o norte): 0 é o subsolo, 1 o térreo, 2 o andar de cima.
extends Node3D

const World := preload("res://scripts/world/world_data.gd")
const Builder := preload("res://scripts/world/builder.gd")
const Art := preload("res://scripts/world/art.gd")
const HeroModel := preload("res://scripts/hero_model.gd")
const Rooms := preload("res://scripts/cases/hospital/ward_rooms.gd")
const Dressing := preload("res://scripts/cases/hospital/ward_dressing.gd")
const Shelter := preload("res://scripts/cases/hospital/ward_shelter.gd")
const Bedding := preload("res://scripts/cases/hospital/ward_bedding.gd")
const Rig := preload("res://scripts/cases/hospital/ward_rig.gd")
const Folk := preload("res://scripts/creatures/townsfolk.gd")

## Canto sudoeste da planta, no mundo.
const CORNER := Vector2(950, -644)
const LEVELS := [-40.0, -36.0, -32.0]
const STOREY := 4.0
const CEILING := 3.4
const SIZE := Vector2(58, 20)
## Lâmina d'água por andar, com a comporta aberta e com ela fechada.
const WATER := [0.9, 0.14]
const WATER_LOW := [0.35, -0.3]
## Camadas de luz: a lâmpada de um andar não atravessa o piso do outro.
const LAYERS := [1 << 11, 1 << 12, 1 << 13]
## Porta da frente, por fora e por dentro.
const DOOR_OUT := Vector3(979, 41.06, -642.2)
const DECK := 41.0
const DOOR_IN := Vector2(29, 1.3)
const TOWER := 8.5

## Cômodo -> [andar, x, y, largura, fundo, x da porta, ala, nome].
const ROOMS := {
	"children": [2, 0.0, 11.5, 11.0, 8.5, 5.5, "infantil"], "nurse": [2, 11.0, 11.5, 13.0, 8.5, 16.5, "infantil"],
	"old_ward": [2, 0.0, 0.0, 11.0, 8.5, 5.5, "infantil"], "bathroom": [2, 11.0, 0.0, 13.0, 8.5, 18.5, "infantil"],
	"waiting": [2, 24.0, 0.0, 14.0, 8.5, 31.0, "abrigo"], "big_ward": [2, 34.0, 11.5, 24.0, 8.5, 40.0, "abrigo"],
	"canteen": [2, 38.0, 0.0, 20.0, 8.5, 48.0, "abrigo"],
	"lab": [1, 0.0, 11.5, 11.0, 8.5, 5.5, "consultas"], "xray": [1, 11.0, 11.5, 13.0, 8.5, 16.5, "consultas"],
	"archive": [1, 0.0, 0.0, 11.0, 8.5, 5.5, "consultas"], "dressings": [1, 11.0, 0.0, 13.0, 8.5, 18.5, "consultas"],
	"lobby": [1, 24.0, 0.0, 10.0, 8.5, 29.0, "servico"], "kitchen": [1, 34.0, 11.5, 11.0, 8.5, 39.5, "servico"],
	"power": [1, 45.0, 11.5, 13.0, 8.5, 51.5, "servico"], "chapel": [1, 34.0, 0.0, 9.0, 8.5, 38.5, "servico"],
	"phones": [1, 43.0, 0.0, 15.0, 8.5, 50.5, "servico"],
	"laundry": [0, 0.0, 11.5, 11.0, 8.5, 5.5, "subsolo"], "linen": [0, 11.0, 11.5, 13.0, 8.5, 16.5, "subsolo"],
	"boiler": [0, 0.0, 0.0, 14.0, 8.5, 7.0, "subsolo"], "store": [0, 14.0, 0.0, 10.0, 8.5, 19.0, "subsolo"],
	"lockers": [0, 24.0, 0.0, 10.0, 8.5, 26.5, "subsolo"], "baths": [0, 34.0, 11.5, 24.0, 8.5, 46.0, "subsolo"],
	"gallery": [0, 34.0, 0.0, 14.0, 8.5, 41.0, "subsolo"], "cold": [0, 48.0, 0.0, 10.0, 8.5, 53.0, "subsolo"],
}
const WARDS := ["abrigo", "infantil", "consultas", "servico", "subsolo"]
const LAIRS := ["laundry", "linen", "boiler"]
## Prumada de cada cômodo do covil, em x e y.
const PIPES := {"laundry": Vector2(9.4, 12.1), "linen": Vector2(20.4, 12.1), "boiler": Vector2(13.0, 7.9)}
## Ralo do térreo ao pé de cada prumada.
const DRAINS := {"laundry": Vector2(8.0, 14.4), "linen": Vector2(19.0, 14.4), "boiler": Vector2(13.6, 5.4)}
const COUTO := Vector2(31.3, 9.35)
const GRAVE := Vector2(897, -654)
const BARN := Vector2(887, -641)
## Da beira seca à porta, no mundo.
const WALK := [Vector2(898, -624), Vector2(916, -630), Vector2(930, -624), Vector2(946, -634), Vector2(964, -630), Vector2(979, -641.5)]
const TUBS := [Vector2(38, 17.4), Vector2(43.5, 17.4), Vector2(49, 17.4), Vector2(38, 13.9), Vector2(43.5, 13.9), Vector2(49, 13.9)]
## Morador -> [modelo, altura, andar, x, y, giro].
const PEOPLE := {
	"dalva": ["c3_dalva", 1.62, 2, 15.0, 15.4, PI], "prates": ["c3_prates", 1.74, 1, 49.2, 15.6, PI], "ivone": ["c3_ivone", 1.68, 2, 37.4, 15.0, PI],
	"rubens": ["c3_rubens", 1.76, 2, 28.0, 4.2, 0.0], "amadeu": ["c3_amadeu", 1.72, 2, 53.6, 16.6, PI], "neide": ["c3_neide", 1.6, 2, 4.2, 4.2, 0.0],
	"lia": ["c3_lia", 1.3, 2, 2.4, 10.9, -PI * 0.5], "tino": ["c3_tino", 1.08, 2, 1.4, 9.1, -PI * 0.5],
}

var people: Dictionary = {}
var couto: Node3D
var gates: Node3D
## Lâmpadas por ala e o que brilha nelas.
var lamps: Dictionary = {}
var tubes: Dictionary = {}
var water: Array[MeshInstance3D] = []
var levels: Array = WATER.duplicate()
var floors: Array[Node3D] = []
var inside: Node3D
var fingers: Node3D
var pane: StandardMaterial3D
var daylight: Array[OmniLight3D] = []
var built_in := 0
## Cômodo cujas lâmpadas estão quebradas à noite.
var broken := ""
## Gente do abrigo que dorme de dia. Sai com as famílias.
var sleepers: Array[Node3D] = []
var _tub_water: Array[Node3D] = []
var _photo_arm: Node3D


func build() -> void:
	var began := Time.get_ticks_msec()
	_load_skins()
	inside = Node3D.new()
	inside.name = "Inside"
	add_child(inside)
	inside.global_position = Vector3(CORNER.x, 0, CORNER.y)
	for ward: String in WARDS:
		lamps[ward] = []
		tubes[ward] = _glow(Color("#dfe8d2"))
	for i in range(3):
		var level := Node3D.new()
		level.name = "Floor%d" % i
		level.position.y = LEVELS[i]
		inside.add_child(level)
		floors.append(level)
	for id: String in ROOMS:
		_room(id)
	for i in range(3):
		_corridor(i)
		_stairs(i, Transform3D(Basis.IDENTITY, Vector3(29, 0, -11.5)), 5.0, "abrigo" if i == 2 else ("servico" if i == 1 else "subsolo"))
		_stairs(i, Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(0, 0, -10)), 3.5, "infantil" if i == 2 else ("consultas" if i == 1 else "subsolo"))
	_gates()
	_waters()
	_columns()
	for id: String in PEOPLE:
		people[id] = _figure(PEOPLE[id][0], PEOPLE[id][1], id)
		floors[PEOPLE[id][2]].add_child(people[id])
		send_home(id)
	_couto()
	for i in range(3):
		_put_on_layer(floors[i], LAYERS[i])
	Dressing.weather(inside)
	_outside()
	light_wards(["abrigo", "servico"])
	built_in = Time.get_ticks_msec() - began


# --- medidas ---

func inn(level: int, x: float, lift: float, y: float) -> Vector3:
	return Vector3(CORNER.x + x, LEVELS[level] + lift, CORNER.y - y)


## Ponto de um cômodo, a partir do meio dele.
func at(room: String, x: float, lift: float, y: float) -> Vector3:
	var r: Array = ROOMS[room]
	return inn(r[0], r[1] + r[3] * 0.5 + x, lift, r[2] + r[4] * 0.5 + y)


## Andar em que o ponto está, ou -1 fora do prédio.
func level_at(point: Vector3) -> int:
	var x := point.x - CORNER.x
	var y := CORNER.y - point.z
	if point.y > LEVELS[2] + STOREY or point.y < LEVELS[0] - 1.0 or x < -TOWER - 0.5 or x > SIZE.x + 0.5 or y < -0.5 or y > SIZE.y + 0.5:
		return -1
	return clampi(int(floorf((point.y - LEVELS[0] + 0.4) / STOREY)), 0, 2)


## Cômodo, "corridor", "stairs", "tower" ou "" fora dele.
func room_at(point: Vector3) -> String:
	var level := level_at(point)
	if level < 0:
		return ""
	var x := point.x - CORNER.x
	var y := CORNER.y - point.z
	if x < 0.0:
		return "tower"
	if y > 8.5 and y < 11.5:
		return "corridor"
	for id: String in ROOMS:
		var r: Array = ROOMS[id]
		if r[0] == level and x >= r[1] and x < r[1] + r[3] and y >= r[2] and y <= r[2] + r[4]:
			return id
	return "stairs"


func center() -> Vector3:
	return inn(1, SIZE.x * 0.5, 1.0, SIZE.y * 0.5)


## Profundidade da água onde a pessoa pisa, por dentro.
func depth_at(point: Vector3) -> float:
	var level := level_at(point)
	return maxf(0.0, LEVELS[level] + levels[level] - point.y) if level in [0, 1] else 0.0


## O cano de uma prumada em um dos andares, à altura da mão.
func pipe_at(lair: String, level: int) -> Vector3:
	return inn(level, PIPES[lair].x, 1.25, PIPES[lair].y)


# --- materiais ---

const LOOKS := {
	"h_wall": ["hosp_wall", 2.4, "#b3b8a8", 0.95, 0.0], "h_tile": ["hosp_tile", 1.6, "#8fa39a", 0.5, 0.0], "h_floor": ["hosp_floor", 2.0, "#a8a598", 0.55, 0.0],
	"h_ceiling": ["hosp_ceiling", 2.0, "#a8a598", 1.0, 0.0], "h_concrete": ["hosp_concrete", 3.0, "#8d8b84", 0.8, 0.0], "h_rust": ["hosp_rust", 1.1, "#8f8478", 0.8, 0.3],
	"h_plank": ["hosp_plank", 1.2, "#8f8272", 0.9, 0.0], "h_linen": ["hosp_fabric", 0.5, "#c9b48c", 1.0, 0.0], "h_blanket": ["hosp_fabric", 0.5, "#7f8a88", 1.0, 0.0],
	"h_blanket_red": ["hosp_fabric", 0.5, "#a65a42", 1.0, 0.0], "h_gauze": ["hosp_fabric", 0.3, "#b3a282", 1.0, 0.0], "h_front": ["hosp_wall", 3.4, "#a9ab9e", 0.95, 0.0],
	"h_plaid": ["hosp_xadrez", 0.62, "#e2d0bb", 1.0, 0.0], "h_stripe": ["hosp_listra", 0.5, "#cdc0a6", 1.0, 0.0], "h_quilt": ["hosp_retalho", 0.7, "#dccdb6", 1.0, 0.0],
	"h_floral": ["hosp_flor", 0.6, "#cfbf9f", 1.0, 0.0], "h_wool": ["hosp_fabric", 0.35, "#a39461", 1.0, 0.0], "h_hair": ["hosp_fabric", 0.14, "#1c1613", 0.8, 0.0],
	"h_hair_gray": ["hosp_fabric", 0.14, "#8b877f", 0.8, 0.0], "h_hair_brown": ["hosp_fabric", 0.14, "#3d2a1d", 0.8, 0.0], "h_jug": ["hosp_wall", 3.0, "#5f7f92", 0.3, 0.0],
	"h_amber": ["hosp_wall", 3.0, "#5a3216", 0.2, 0.0], "h_boot": ["hosp_fabric", 0.3, "#3b2d22", 0.7, 0.0], "h_box": ["hosp_fabric", 0.9, "#9a6d3e", 0.95, 0.0], "h_orange": ["hosp_fabric", 0.5, "#d06a34", 0.95, 0.0],
}


## Panos estampados: a trama é a do linho.
const PRINTS := ["hosp_xadrez", "hosp_listra", "hosp_retalho", "hosp_flor"]


func _load_skins() -> void:
	for name: String in LOOKS:
		if Art._skins.has(name):
			continue
		var look: Array = LOOKS[name]
		var skin := StandardMaterial3D.new()
		skin.albedo_color = Color(look[2])
		skin.albedo_texture = Art.map(look[0])
		skin.normal_texture = Art.map("hosp_fabric" if look[0] in PRINTS else look[0], "normal")
		skin.normal_enabled = skin.normal_texture != null
		skin.roughness = look[3]
		skin.metallic = look[4]
		skin.uv1_triplanar = true
		skin.uv1_world_triplanar = true
		skin.uv1_scale = Vector3.ONE / float(look[1])
		skin.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		Art._skins[name] = skin
	pane = _glow(Color("#aeb9c0"))
	pane.roughness = 0.2


static func _glow(color: Color) -> StandardMaterial3D:
	var made := StandardMaterial3D.new()
	made.albedo_color = color
	made.emission_enabled = true
	made.emission = color
	made.emission_energy_multiplier = 1.0
	return made


## Prende os desenhos de um andar à camada da luz dele, sem tirá-los da lanterna.
func _put_on_layer(node: Node, bit: int) -> void:
	for piece: Node in node.find_children("*", "VisualInstance3D", true, false):
		if piece is Light3D:
			(piece as Light3D).light_cull_mask = bit
		elif (piece as VisualInstance3D).layers == 1:
			(piece as VisualInstance3D).layers = 1 | bit


# --- arquitetura ---

func _open(x: float, w := 1.3, h := 2.3) -> Dictionary:
	return {"x": x, "w": w, "y": 0.0, "h": h, "kind": "open", "trim": "h_rust"}


## Parede com barra de azulejo. `pose` leva o +X da parede ao comprimento.
func _lined(b: Builder, length: float, pose: Transform3D, holes: Array = [], thick := 0.2) -> void:
	b.wall(length, STOREY, pose, "h_wall", holes, thick)
	# A barra tem os mesmos vãos, cortados na altura dela.
	var cuts := []
	for hole: Dictionary in holes:
		if hole.y < 1.3:
			var cut := hole.duplicate()
			cut.h = minf(hole.h, 1.35 - hole.y)
			cuts.append(cut)
	var x := -length * 0.5
	cuts.sort_custom(func(p: Dictionary, q: Dictionary) -> bool: return p.x < q.x)
	for cut: Dictionary in cuts + [{"x": length * 0.5, "w": 0.0}]:
		var left: float = cut.x - cut.w * 0.5
		if left - x > 0.02:
			var size := Vector3(left - x, 1.35, thick + 0.05)
			b.add(b._board(size), pose * Transform3D(Basis.IDENTITY, Vector3((x + left) * 0.5, 0.675, 0)), "h_tile")
		x = cut.x + cut.w * 0.5


func _builder(level: int, pose := Transform3D.IDENTITY) -> Builder:
	var b := Builder.new(floors[level], pose)
	b.reach = 90.0
	return b


func _slab(b: Builder, x: float, y: float, w: float, d: float) -> void:
	b.box(Vector3(w, 0.2, d), Vector3(x + w * 0.5, -0.1, -(y + d * 0.5)), "h_floor")


func _roof(b: Builder, x: float, y: float, w: float, d: float) -> void:
	b.box(Vector3(w, 0.1, d), Vector3(x + w * 0.5, CEILING + 0.05, -(y + d * 0.5)), "h_ceiling", false)


func _room(id: String) -> void:
	var r: Array = ROOMS[id]
	var level: int = r[0]
	var b := _builder(level)
	var x: float = r[1]
	var y: float = r[2]
	var w: float = r[3]
	var d: float = r[4]
	var north := y > 10.0
	_slab(b, x, y, w, d)
	_roof(b, x, y, w, d)
	var mid := x + w * 0.5
	# Parede do corredor, com a porta.
	_lined(b, w, Transform3D(Basis.IDENTITY, Vector3(mid, 0, -(11.5 if north else 8.5))), [_open(float(r[5]) - mid, 1.3)])
	# Parede de fora, com janelas nos dois andares de cima.
	var holes := []
	if level > 0 and not id in ["lobby", "power"]:
		var count := int(w / 4.2)
		for i in range(count):
			holes.append({"x": (i + 0.5) * w / count - w * 0.5, "w": 1.5, "y": 1.36, "h": 1.5, "kind": "pane", "trim": "h_plank"})
	var outer := Transform3D(Basis.IDENTITY, Vector3(mid, 0, -(20.0 if north else 0.0)))
	_lined(b, w, outer, holes)
	for hole: Dictionary in holes:
		_pane(b, outer.origin + Vector3(hole.x, 2.11, 0))
	if not holes.is_empty():
		var sky := OmniLight3D.new()
		sky.light_color = Color("#aebbc6")
		sky.omni_range = 9.5
		sky.position = Vector3(mid, 2.0, -(18.2 if north else 1.8))
		b.root.add_child(sky)
		daylight.append(sky)
	# Divisória a leste de cada cômodo, e a oeste no primeiro.
	for side: float in ([x, x + w] if x == 0.0 else [x + w]):
		_lined(b, d, Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(side, 0, -(y + d * 0.5))))
	if id == "big_ward" or id == "kitchen" or id == "baths":
		_lined(b, d, Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(x, 0, -(y + d * 0.5))))
	for i in range(maxi(1, int(w / 9.0))):
		_fixture(b, Vector3(x + (i + 0.5) * w / maxi(1, int(w / 9.0)), CEILING, -(y + d * 0.5)), r[6])
	Rooms.furnish(id, b, Vector3(mid, 0, -(y + d * 0.5)))
	Dressing.dress(id, b, Vector3(mid, 0, -(y + d * 0.5)))
	Shelter.dress(id, b, Vector3(mid, 0, -(y + d * 0.5)))
	Dressing.near(b)
	b.finish()
	for spot: Array in Shelter.asleep(id):
		var c := Vector3(mid, 0, -(y + d * 0.5))
		sleepers.append(Bedding.sleeper(b.root, c + spot[0], spot[1], spot[2], spot[3], spot[4], spot[5], spot[6]))


func _pane(b: Builder, at_wall: Vector3) -> void:
	var sheet := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(1.5, 1.5, 0.04)
	sheet.mesh = mesh
	sheet.material_override = pane
	sheet.position = at_wall
	b.root.add_child(sheet)
	b.block(mesh.size, Transform3D(Basis.IDENTITY, at_wall))
	for bar: Array in [[Vector3(0.06, 1.5, 0.09), Vector3.ZERO], [Vector3(1.5, 0.06, 0.09), Vector3(0, 0.3, 0)], [Vector3(1.5, 0.06, 0.09), Vector3(0, -0.35, 0)]]:
		b.box(bar[0], at_wall + bar[1], "h_plank", false)


func _fixture(b: Builder, top: Vector3, ward: String) -> void:
	b.box(Vector3(1.3, 0.06, 0.24), top - Vector3(0, 0.05, 0), "metal", false)
	var tube := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(1.2, 0.04, 0.12)
	tube.mesh = mesh
	tube.material_override = tubes[ward]
	tube.position = top - Vector3(0, 0.1, 0)
	tube.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	b.root.add_child(tube)
	var light := b.lamp(top - Vector3(0, 0.55, 0), Color("#e4ecd0"), 1.9, 9.5)
	light.set_meta(&"tube", tube)
	lamps[ward].append(light)


func _corridor(level: int) -> void:
	for span: Array in [[0.0, 24.0, ["infantil", "consultas"]], [24.0, 34.0, []], [34.0, 58.0, ["abrigo", "servico"]]]:
		var b := _builder(level)
		var x: float = span[0]
		var w: float = span[1] - x
		_slab(b, x, 8.5, w, 3.0)
		_roof(b, x, 8.5, w, 3.0)
		var ward := "subsolo"
		if level > 0:
			ward = (["consultas", "infantil"] if x == 0.0 else ["servico", "abrigo"])[level - 1]
		for i in range(maxi(1, int(w / 9.0))):
			_fixture(b, Vector3(x + (i + 0.5) * w / maxi(1, int(w / 9.0)), CEILING, -10.0), ward)
		if span[1] == 58.0:
			_lined(b, 3.0, Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(58, 0, -10)))
		if x == 0.0:
			_lined(b, 3.0, Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(0, 0, -10)), [_open(0.0, 1.4)])
			# O pouco de dia que entra pelas portas dos cômodos.
		if level > 0:
			for i in range(maxi(1, int(w / 12.0))):
				var spill := OmniLight3D.new()
				spill.light_color = Color("#a3b0ba")
				spill.omni_range = 9.0
				spill.position = Vector3(x + (i + 0.5) * w / maxi(1, int(w / 12.0)), 1.6, -10)
				spill.set_meta(&"share", 0.8)
				b.root.add_child(spill)
				daylight.append(spill)
		Dressing.corridor(level, b, x, w)
		Dressing.near(b)
		# Canos que correm pelo teto e um corrimão de madeira.
		b.tube(0.07, w, Vector3(x + w * 0.5, 3.15, -11.2), "h_rust", false, Vector3(0, 0, PI * 0.5))
		b.tube(0.045, w, Vector3(x + w * 0.5, 3.0, -11.25), "h_rust", false, Vector3(0, 0, PI * 0.5))
		b.finish()


## Escada em dois lances, no espaço dela: entra-se olhando para -Z. O lance da esquerda sobe
## deste andar; o da direita chega do andar de baixo.
func _stairs(level: int, pose: Transform3D, half: float, ward: String) -> void:
	var b := _builder(level, pose)
	var deep := 8.5
	var strip := 1.6
	var run := 4.7
	var side := Basis(Vector3.UP, PI * 0.5)
	b.box(Vector3(half * 2.0, 0.2, strip if level > 0 else deep), Vector3(0, -0.1, -(strip if level > 0 else deep) * 0.5), "h_floor")
	_lined(b, half * 2.0, Transform3D(Basis.IDENTITY, Vector3(0, 0, -deep)))
	# As laterais da escada do meio são as paredes dos cômodos vizinhos.
	if half > 4.0:
		_lined(b, half * 2.0, Transform3D.IDENTITY, [_open(0.0, 7.6, 2.7)])
	else:
		for x: float in [-half, half]:
			_lined(b, deep, Transform3D(side, Vector3(x, 0, -deep * 0.5)))
	var inner := 0.35 if half > 4.0 else 0.15
	if level < 2:
		var low := -(strip + run)
		_flight(b, -half + 0.1, -inner, -strip, 0.0, low, STOREY * 0.5)
		b.box(Vector3(half * 2.0, 0.16, deep + low), Vector3(0, STOREY * 0.5 - 0.08, (low - deep) * 0.5), "h_concrete")
		_flight(b, inner, half - 0.1, low, STOREY * 0.5, -strip, STOREY)
		# O vão embaixo do segundo lance fica fechado.
		if level == 0:
			_lined(b, half - inner, Transform3D(Basis.IDENTITY, Vector3((half + inner) * 0.5, 0, -strip - 0.1)))
	else:
		b.box(Vector3(half * 2.0, 0.1, deep), Vector3(0, CEILING + 0.05, -deep * 0.5), "h_ceiling", false)
		b.box(Vector3(half - inner, 1.0, 0.1), Vector3(-(half + inner) * 0.5, 0.5, -strip), "h_rust")
	# Mureta entre os dois lances.
	b.box(Vector3(inner * 1.6, 5.0 if level < 2 else 1.0, run), Vector3(0, 2.0 if level < 2 else 0.5, -strip - run * 0.5), "h_wall")
	_fixture(b, Vector3(0, CEILING if level == 2 else CEILING, -0.9), ward)
	b.finish()


func _flight(b: Builder, x0: float, x1: float, z0: float, y0: float, z1: float, y1: float) -> void:
	b.mesh_solid(PackedVector3Array([Vector3(x0, y0, z0), Vector3(x1, y0, z0), Vector3(x1, y1, z1), Vector3(x0, y0, z0), Vector3(x1, y1, z1), Vector3(x0, y1, z1)]))
	var steps := 11
	for i in range(steps):
		var t := (i + 0.5) / steps
		var rise := absf(y1 - y0) / steps
		b.box(Vector3(x1 - x0, rise + 0.1, absf(z1 - z0) / steps + 0.03), Vector3((x0 + x1) * 0.5, lerpf(y0, y1, t) - rise * 0.5, lerpf(z0, z1, t)), "h_concrete", false)


## As duas grades do subsolo e a porta da escada oeste: só abrem à noite.
func _gates() -> void:
	gates = Node3D.new()
	floors[0].add_child(gates)
	var b := Builder.new(gates)
	b.reach = 90.0
	for x: float in [24.0, 34.0]:
		b.block(Vector3(0.1, 3.4, 3.0), Transform3D(Basis.IDENTITY, Vector3(x, 1.7, -10)))
		for i in range(15):
			b.box(Vector3(0.035, 3.4, 0.035), Vector3(x, 1.7, -8.6 - i * 0.2), "h_rust", false)
		for y: float in [0.5, 1.7, 2.9]:
			b.box(Vector3(0.05, 0.06, 3.0), Vector3(x, y, -10), "h_rust", false)
	b.box(Vector3(0.08, 2.3, 1.4), Vector3(0.12, 1.15, -10), "h_rust")
	b.finish()


## Desliga também a colisão: escondida, ela continuaria valendo.
func open_gates(on: bool) -> void:
	gates.visible = not on
	for shape: Node in gates.find_children("*", "CollisionShape3D", true, false):
		(shape as CollisionShape3D).disabled = on


func _waters() -> void:
	var noise := FastNoiseLite.new()
	noise.seed = 12
	noise.frequency = 0.02
	var normal := NoiseTexture2D.new()
	normal.seamless = true
	normal.as_normal_map = true
	normal.bump_strength = 2.0
	normal.noise = noise
	var skin := StandardMaterial3D.new()
	skin.albedo_color = Color(0.12, 0.125, 0.095, 0.74)
	skin.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	skin.roughness = 0.07
	skin.metallic = 0.3
	skin.normal_enabled = true
	skin.normal_texture = normal
	skin.uv1_triplanar = true
	skin.uv1_world_triplanar = true
	skin.uv1_scale = Vector3.ONE * 0.35
	for i in range(2):
		var sheet := MeshInstance3D.new()
		var mesh := PlaneMesh.new()
		mesh.size = Vector2(SIZE.x + TOWER, SIZE.y)
		sheet.mesh = mesh
		sheet.material_override = skin
		sheet.position = Vector3((SIZE.x - TOWER) * 0.5, WATER[i], -SIZE.y * 0.5)
		sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		floors[i].add_child(sheet)
		Dressing.flotsam(i, sheet, SIZE, TOWER)
		water.append(sheet)
	for i in range(6):
		(floors[0].find_child("TubWater%d" % i, true, false) as MeshInstance3D).material_override = skin


## A comporta fechada desce a água um pouco por quadro; `now` pula o caminho.
func sink(low: bool, delta: float, now := false) -> void:
	for i in range(2):
		var goal: float = WATER_LOW[i] if low else WATER[i]
		levels[i] = goal if now else move_toward(levels[i], goal, delta * 0.02)
		water[i].position.y = levels[i]
		water[i].visible = levels[i] > 0.0


## As três prumadas, com registro à mão em cada andar e um ralo no térreo.
func _columns() -> void:
	for lair: String in LAIRS:
		var p: Vector2 = PIPES[lair]
		for level in range(3):
			var b := _builder(level)
			b.tube(0.075, STOREY, Vector3(p.x, STOREY * 0.5, -p.y), "h_rust", true)
			for y: float in [0.3, 1.25, 2.6]:
				b.tube(0.11, 0.09, Vector3(p.x, y, -p.y), "h_rust")
			var south := 1.0 if p.y > 10.0 else -1.0
			b.tube(0.12, 0.03, Vector3(p.x, 1.25, -p.y - 0.17 * south), "red_iron", false, Vector3(PI * 0.5, 0, 0))
			if level == 1:
				_drain(b, DRAINS[lair])
			b.finish()
	for spot: Array in [[2, 6.0, 9.2], [2, 20.5, 3.4], [1, 38.0, 10.0], [1, 20.0, 10.0]]:
		var b := _builder(spot[0])
		_drain(b, Vector2(spot[1], spot[2]))
		b.finish()


func _drain(b: Builder, p: Vector2) -> void:
	b.tube(0.2, 0.02, Vector3(p.x, 0.012, -p.y), "black", false, Vector3.ZERO, -1.0, 18)
	b.tube(0.23, 0.012, Vector3(p.x, 0.008, -p.y), "h_rust", false, Vector3.ZERO, -1.0, 18)
	for i in range(5):
		b.box(Vector3(0.022, 0.02, 0.36), Vector3(p.x - 0.14 + i * 0.07, 0.024, -p.y), "h_rust", false)


## Liga e desliga as alas. O gerador só aguenta duas.
func light_wards(on: Array) -> void:
	for ward: String in WARDS:
		var lit := ward in on
		(tubes[ward] as StandardMaterial3D).emission_energy_multiplier = 1.5 if lit else 0.0
		(tubes[ward] as StandardMaterial3D).albedo_color = Color("#dfe8d2") if lit else Color("#4a4e48")
		for lamp: OmniLight3D in lamps[ward]:
			lamp.visible = lit and (broken.is_empty() or room_at(lamp.global_position) != broken)
			(lamp.get_meta(&"tube") as Node3D).visible = lamp.visible or not lit


## Só estas banheiras têm água; as outras ficam no azulejo seco.
func fill_tubs(full: Array) -> void:
	if _tub_water.is_empty():
		for i in range(6):
			_tub_water.append(floors[0].find_child("TubWater%d" % i, true, false))
	for i in range(6):
		_tub_water[i].visible = i in full


## Quanto de céu entra pelas janelas, de 0 a 1.
func set_sky(amount: float) -> void:
	pane.emission_energy_multiplier = 0.02 + 0.85 * amount
	pane.albedo_color = Color("#aeb9c0") * lerpf(0.12, 0.8, amount)
	for sky in daylight:
		sky.light_energy = 3.4 * amount * float(sky.get_meta(&"share", 1.0))
		sky.visible = amount > 0.02


# --- gente ---

func _figure(model_name: String, tall: float, who: String) -> Node3D:
	var figure := Node3D.new()
	var model := HeroModel.load_model("townsfolk/" + model_name)
	if model != null and HeroModel.fit(model, PI, Vector3.AXIS_Y, tall, Vector3.ZERO):
		figure.add_child(model)
		_dim(model)
		var rig := Rig.new()
		rig.who = who
		if rig.bind(model, figure, hash(who) % 7):
			rig.animate(1.0, 0.0)
			figure.set_meta(&"rig", rig)
	elif model != null:
		model.free()
	return figure


## A pele de fábrica do MakeHuman estoura na lanterna.
func _dim(model: Node) -> void:
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		for surface in range(mesh.mesh.get_surface_count()):
			var skin := mesh.get_active_material(surface) as BaseMaterial3D
			if skin != null:
				skin = skin.duplicate() as BaseMaterial3D
				skin.albedo_color *= Color(0.84, 0.81, 0.78)
				skin.roughness = maxf(skin.roughness, 0.75)
				mesh.set_surface_override_material(surface, skin)


func home(id: String) -> Vector3:
	var entry: Array = PEOPLE[id]
	return inn(entry[2], entry[3], 0.0 if id != "prates" else 0.3, entry[4])


## A frente do modelo é -Z, o norte da planta.
func send_home(id: String) -> void:
	people[id].global_position = home(id)
	people[id].global_rotation.y = PEOPLE[id][5]


## Couto, de pé, preso ao cano por faixas, com o dedo nos lábios.
func _couto() -> void:
	couto = _figure("c3_couto", 1.76, "couto")
	floors[0].add_child(couto)
	couto.global_position = inn(0, COUTO.x, 0.0, COUTO.y)
	var b := _builder(0)
	b.tube(0.08, STOREY, Vector3(COUTO.x, 2.0, -(COUTO.y - 0.36)), "h_rust")
	for i in range(13):
		var lift := 0.46 + i * 0.066 + 0.015 * sin(i * 3.0)
		Dressing.bandage(b, Vector3(COUTO.x, lift, -(COUTO.y - 0.045)), Vector2(0.235 + 0.012 * sin(lift * 7.0), 0.222), 0.062, Vector2(0.035 * sin(i * 2.1), 0.03 * cos(i * 1.7)), i)
	# As pontas que sobraram dos nós.
	for x: float in [0.1, 0.15]:
		b.box(Vector3(0.04, 0.2, 0.005), Vector3(COUTO.x + x, 0.98, -(COUTO.y + 0.19)), "h_gauze", false, Vector3(0.05, 0, 4.0 * (x - 0.125)))
	# A marca da água, acima da boca, na parede atrás dele.
	b.box(Vector3(3.4, 0.05, 0.02), Vector3(COUTO.x - 0.4, 1.66, -8.63), "tar", false)
	b.finish()
	# O braço que só a câmera vê.
	_photo_arm = Node3D.new()
	couto.add_child(_photo_arm)
	var arm := Builder.new(_photo_arm)
	arm.reach = 40.0
	arm.tube(0.055, 0.5, Vector3(0.1, 1.33, -0.2), "candle", false, Vector3(0, 0, PI * 0.5 - 0.25), 0.045)
	arm.tube(0.05, 0.3, Vector3(0.36, 1.27, -0.02), "candle", false, Vector3(PI * 0.5, 0.4, 0))
	for i in range(4):
		arm.box(Vector3(0.09, 0.02, 0.02), Vector3(-0.17, 1.34 + i * 0.027, -0.2), "candle", false, Vector3(0, 0, 0.2))
	arm.box(Vector3(0.012, 0.09, 0.006), Vector3(0.1, 1.33, -0.258), "tar", false)
	arm.box(Vector3(0.05, 0.012, 0.006), Vector3(0.1, 1.355, -0.258), "tar", false)
	for turn: float in [0.7, -0.7]:
		arm.box(Vector3(0.045, 0.012, 0.006), Vector3(0.1 - signf(turn) * 0.018, 1.294, -0.258), "tar", false, Vector3(0, 0, -turn))
	arm.finish()
	for piece: Node in _photo_arm.find_children("*", "VisualInstance3D", true, false):
		(piece as VisualInstance3D).layers = Folk.PHOTO_LAYER
	# Quatro dedos sem pele, guardados embaixo de um ralo.
	fingers = Node3D.new()
	floors[1].add_child(fingers)
	var hand := Builder.new(fingers)
	hand.reach = 30.0
	for i in range(4):
		hand.tube(0.013, 0.16, Vector3(-0.07 + i * 0.045, 0.0, 0), "paint_red", false, Vector3(0.2, 0, 0.1 - i * 0.07), 0.009, 9)
		hand.tube(0.011, 0.05, Vector3(-0.07 + i * 0.045, 0.09, -0.02), "candle", false, Vector3(0.7, 0, 0), 0.006, 9)
	hand.finish()
	fingers.hide()


## Assenta a pose de uma estátua, que ninguém mais anima.
func strike_pose(figure: Node3D) -> void:
	if figure.has_meta(&"rig"):
		for i in range(3):
			figure.get_meta(&"rig").animate(1.0, 0.0)


func couto_pose(other: bool) -> void:
	if couto.has_meta(&"rig"):
		couto.get_meta(&"rig").who = "couto_moved" if other else "couto"
		couto.get_meta(&"rig").animate(0.0, 0.0)


func _process(_delta: float) -> void:
	var eye := get_viewport().get_camera_3d()
	if eye == null or inside == null:
		return
	var level := level_at(eye.global_position)
	inside.visible = level >= 0
	_breathe(eye, _delta)
	if level < 0:
		return
	for i in range(3):
		floors[i].visible = absi(i - level) <= 1


## Quem está perto da câmera respira e olha, dentro ou fora do prédio.
func _breathe(eye: Camera3D, _delta: float) -> void:
	var here: bool = (people.lia as Node3D).visible and floors[2].is_ancestor_of(people.lia)
	for node in sleepers:
		node.visible = here
		if here and node.is_visible_in_tree():
			node.scale.y = 1.0 + 0.016 * sin(Time.get_ticks_msec() * 0.0014 * float(node.get_meta(&"beat")))
	for who: String in people:
		var person: Node3D = people[who]
		if person.visible and person.has_meta(&"rig") and not person.has_meta(&"walks") and eye.global_position.distance_to(person.global_position) < 16.0:
			var to := person.to_local(eye.global_position)
			person.get_meta(&"rig").glance = atan2(-to.x, -to.z) if Vector2(to.x, to.z).length() < 5.0 and to.z < 0.4 else 0.0
			person.get_meta(&"rig").animate(_delta, 0.0)


# --- por fora ---

func _outside() -> void:
	var out := Node3D.new()
	out.name = "Outside"
	add_child(out)
	out.global_position = Vector3(CORNER.x, 40.0, CORNER.y)
	var b := Builder.new(out)
	b.reach = 420.0
	b.paved(SIZE, Vector3(SIZE.x * 0.5, 0, -SIZE.y * 0.5))
	b.box(Vector3(SIZE.x, 9.4, SIZE.y), Vector3(29, 4.7, -10), "h_front")
	b.box(Vector3(TOWER, 10.6, 7), Vector3(-TOWER * 0.5, 5.3, -10), "h_front")
	for band: Array in [[0.4, 0.8, 0.14, "h_concrete"], [5.0, 0.22, 0.12, "h_concrete"], [9.35, 0.5, 0.5, "h_concrete"]]:
		b.box(Vector3(SIZE.x + band[2] * 2.0, band[1], SIZE.y + band[2] * 2.0), Vector3(29, band[0], -10), band[3], false)
	b.box(Vector3(TOWER + 0.6, 0.4, 7.6), Vector3(-TOWER * 0.5, 10.7, -10), "h_concrete", false)
	# Janelas: em cima, algumas acesas; embaixo, escuras e meio pregadas.
	for side: float in [0.0, 1.0]:
		for i in range(13):
			for story in range(2):
				var x := 2.6 + i * 4.4
				if story == 0 and side == 0.0 and absf(x - 29.0) < 2.6:
					continue
				var z := 0.05 if side == 0.0 else -SIZE.y - 0.05
				var lit := story == 1 and x > 24.0 and i % 3 != 1
				var c := Vector3(x, 2.5 + story * 4.2, z)
				b.box(Vector3(1.5, 1.8, 0.08), c, "glow:#c98f4a" if lit else "glass", false)
				for bar: Array in [[Vector3(1.8, 0.14, 0.24), Vector3(0, -0.95, 0)], [Vector3(1.7, 0.12, 0.16), Vector3(0, 0.95, 0)], [Vector3(0.07, 1.8, 0.14), Vector3.ZERO], [Vector3(1.5, 0.06, 0.14), Vector3(0, 0.3, 0)]]:
					b.box(bar[0], c + bar[1], "h_plank", false)
				if story == 0 and i % 4 == 2:
					for k in range(3):
						b.box(Vector3(1.9, 0.2, 0.05), c + Vector3(0, -0.5 + k * 0.5, 0.13 * (1.0 if side == 0.0 else -1.0)), "planks", false, Vector3(0, 0, 0.08 * sin(i + k * 2.0)))
	# Pórtico, porta dupla e letreiro.
	b.box(Vector3(6.4, 0.3, 3.0), Vector3(29, 4.35, 1.4), "h_concrete")
	b.box(Vector3(6.2, 0.75, 0.1), Vector3(29, 4.9, 2.84), "h_rust", false)
	for x: float in [26.2, 31.8]:
		b.tube(0.2, 4.2, Vector3(x, 2.1, 2.6), "h_front", true)
	b.box(Vector3(6.0, 0.5, 2.6), Vector3(29, 0.75, 1.3), "h_concrete")
	b.box(Vector3(2.4, 2.7, 0.12), Vector3(29, 2.35, 0.06), "h_rust", false)
	b.box(Vector3(0.05, 2.6, 0.16), Vector3(29, 2.35, 0.08), "black", false)
	for x: float in [28.5, 29.5]:
		b.box(Vector3(0.5, 0.7, 0.16), Vector3(x, 2.9, 0.08), "glass", false)
	b.text("HOSPITAL SÃO LÁZARO", Vector3(29, 4.92, 2.92), 0.0, 96, Color("#c9c7b8"), 0.0052)
	b.lamp(Vector3(29, 3.9, 1.8), Color("#ffc27a"), 1.6, 8.0)
	# Rampa de ambulâncias e a ambulância que a água alcançou.
	b.box(Vector3(9, 0.3, 5), Vector3(62.2, 0.1, -9), "h_concrete", true, Vector3(0, 0, -0.12))
	b.box(Vector3(5.0, 1.9, 2.1), Vector3(63.5, 1.1, -14.5), "white", true, Vector3(0.03, 0.4, 0.05))
	b.box(Vector3(5.05, 0.3, 2.15), Vector3(63.5, 1.2, -14.5), "paint_red", false, Vector3(0.03, 0.4, 0.05))
	# Barcos do abrigo, atrás.
	for i in range(3):
		var c := Vector3(46 + i * 4.5, 0.75, -26.0 - 2.0 * (i % 2))
		b.box(Vector3(3.2, 0.12, 1.2), c, "h_plank", false, Vector3(0, 0.3 * i, 0))
		for side: float in [-1.0, 1.0]:
			b.box(Vector3(3.3, 0.45, 0.07), c + Vector3(0, 0.25, 0.6 * side).rotated(Vector3.UP, 0.3 * i), "h_plank", false, Vector3(0.2 * side, 0.3 * i, 0))
	b.finish()
	Dressing.weather(out)
	_walkway()
	_shore()


## Tábuas sobre caixotes, da beira seca à porta.
func _walkway() -> void:
	var b := Builder.new(self, Transform3D(Basis.IDENTITY, -global_position))
	b.reach = 220.0
	var n := 0
	for i in range(WALK.size() - 1):
		var from: Vector2 = WALK[i]
		var to: Vector2 = WALK[i + 1]
		var pieces := int(ceil(from.distance_to(to) / 2.9))
		for k in range(pieces):
			var a := from.lerp(to, float(k) / pieces)
			var c := from.lerp(to, float(k + 1) / pieces)
			var ya := deck_at(a)
			var yc := deck_at(c)
			var mid := (a + c) * 0.5
			var long := Vector2(a.distance_to(c), yc - ya).length() + 0.25
			var way := (c - a).normalized()
			var turn := Vector3(0, atan2(-way.y, way.x), atan2(yc - ya, a.distance_to(c)))
			b.box(Vector3(long, 0.07, 1.25), Vector3(mid.x, (ya + yc) * 0.5 - 0.035, mid.y), "planks", true, turn)
			for side: float in [-0.42, 0.0, 0.42]:
				b.box(Vector3(long - 0.05, 0.03, 0.36), Vector3(mid.x - way.y * side, (ya + yc) * 0.5 + 0.012, mid.y + way.x * side), "planks", false, turn + Vector3(0, 0.012 * sin(n * 1.7), 0))
			var foot := World.height_at(c.x, c.y)
			if yc - foot > 0.3:
				b.box(Vector3(0.9, yc - foot - 0.06, 0.9), Vector3(c.x, (yc + foot) * 0.5 - 0.05, c.y), "h_plank", true, Vector3(0, n * 0.7, 0))
			n += 1
	b.box(Vector3(0.7, 0.46, 0.24), Vector3(945.2, deck_at(Vector2(945.2, -633.6)) + 0.25, -633.2), "cloth", false, Vector3(0, 0.6, 0))
	b.finish()


## Altura do tablado: rente ao chão na beira seca, e plano sobre a água.
func deck_at(p: Vector2) -> float:
	return maxf(World.height_at(p.x, p.y) + 0.09, DECK)


func _shore() -> void:
	var b := Builder.new(self, Transform3D(Basis.IDENTITY, Vector3(GRAVE.x, World.height_at(GRAVE.x, GRAVE.y), GRAVE.y) - global_position))
	b.reach = 220.0
	b.house(Vector3(3.4, 2.5, 4.0), Vector3.ZERO, {"wall": "whitewash", "roof": "tiles", "base": "rubble", "floor": "h_floor", "rise": 1.3,
		"front": [{"x": 0.0, "w": 1.2, "y": 0.0, "h": 2.0, "kind": "open"}]})
	b.box(Vector3(1.4, 0.8, 0.5), Vector3(0, 0.55, -1.5), "whitewash")
	b.box(Vector3(0.08, 0.7, 0.06), Vector3(0, 1.5, -1.8), "wood_dark", false)
	b.box(Vector3(0.4, 0.08, 0.06), Vector3(0, 1.62, -1.8), "wood_dark", false)
	b.box(Vector3(0.62, 0.05, 0.9), Vector3(0.55, 0.13, -0.3), "stone", false)
	b.text("MIGUEL\n7 anos", Vector3(0.55, 0.165, -0.3), 0.0, 44, Color("#2a2a28"), 0.0028).rotation.x = -PI * 0.5
	b.lamp(Vector3(0, 1.3, -1.3), Color("#ff9d4a"), 0.7, 3.5)
	b.tube(0.03, 0.12, Vector3(-0.4, 1.0, -1.5), "candle")
	b.finish()
	var barn := Builder.new(self, Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(BARN.x, World.height_at(BARN.x, BARN.y), BARN.y) - global_position))
	barn.reach = 260.0
	barn.house(Vector3(9.0, 3.0, 6.0), Vector3.ZERO, {"wall": "planks", "roof": "iron", "base": "rubble", "rise": 1.5,
		"front": [{"x": 0.0, "w": 2.6, "y": 0.0, "h": 2.4, "kind": "door", "skin": "planks"}]})
	barn.finish()


func grave_at() -> Vector3:
	return Vector3(GRAVE.x + 0.55, World.height_at(GRAVE.x, GRAVE.y) + 0.2, GRAVE.y - 0.3)
