## O que só existe à noite na fazenda, e o que ela deixa de manhã: fogo, tábuas abertas,
## caixão, nomes na geada, sal, giz, lampiões e a lembrança. Só desenha; quem manda é
## farm_night.gd. Filho do mapa, então as posições são do espaço da fazenda.
extends Node3D

const Map := preload("res://scripts/cases/fazenda/farm_map.gd")
const Stage := preload("res://scripts/cases/fazenda/farm_stage.gd")
const Texts := preload("res://scripts/cases/fazenda/farm_night_texts.gd")
const Art := preload("res://scripts/world/art.gd")
const Builder := preload("res://scripts/world/builder.gd")
const Folk := preload("res://scripts/creatures/townsfolk.gd")
const HeroModel := preload("res://scripts/hero_model.gd")
const ItemFx := preload("res://scripts/item_fx.gd")
const AMBER := Color("#ffab5e")
const HEARTH := Vector3(3.0, Map.FLOOR + 0.12, -7.18)
const PILE := Vector3(-7.4, 0, -54.5)
const KITCHEN_LOG := Vector3(-5.7, Map.FLOOR, 2.1)

var map: Map
var corpse: Node3D
var crowbar: Node3D
var pact: Node3D
var coat: Node3D
var kitchen_log: Node3D
var pile: Node3D
var _flames: Node3D
var _glow: OmniLight3D
var _logs: Array[Node3D] = []
var _open: Dictionary = {}
var _coffin: Node3D
var _names: Array = []
var _chalk: Node3D
var _salt: Dictionary = {}
var _lamps: Array[Node3D] = []
var _house_lights: Array[OmniLight3D] = []
var _echo: Array[Node3D] = []
var _time := 0.0


func build(of: Map) -> void:
	map = of
	_fire()
	_wood()
	_corpse()
	_grave()
	_wall_names()
	_lanterns()
	_memory_lights()
	coat = Node3D.new()
	coat.position = Vector3(6.1, Map.FLOOR + 1.62, -1.3)
	add_child(coat)
	map._box(coat, Vector3(0.52, 1.15, 0.16), Vector3.ZERO, Art.skin("cloth"))
	for side: float in [-1.0, 1.0]:
		var sleeve := map._box(coat, Vector3(0.13, 0.78, 0.13), Vector3(side * 0.31, 0.06, 0), Art.skin("cloth"))
		sleeve.rotation.z = side * 0.09
	coat.hide()


func _fire() -> void:
	_flames = ItemFx.ritual_fire(self, HEARTH, Vector2(0.34, 0.12))
	_flames.hide()
	_glow = OmniLight3D.new()
	_glow.light_color = AMBER
	_glow.omni_range = 11.0
	_glow.position = Vector3(3, Map.FLOOR + 0.75, -6.7)
	add_child(_glow)
	_glow.hide()
	for i in range(3):
		var log := _log()
		add_child(log)
		log.position = HEARTH + Vector3(-0.2 + 0.2 * i, 0.03 + 0.05 * (i % 2), 0.02)
		log.rotation.y = 0.5 - 0.5 * i
		log.hide()
		_logs.append(log)


func _log() -> Node3D:
	var root := Node3D.new()
	var body := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.055
	mesh.bottom_radius = 0.065
	mesh.height = 0.55
	mesh.radial_segments = 9
	body.mesh = mesh
	body.rotation.z = PI * 0.5
	body.material_override = Art.skin("wood")
	root.add_child(body)
	return root


## A pilha seca do celeiro, o pé de cabra na parede e as achas que Caio deixa na cozinha.
func _wood() -> void:
	pile = Node3D.new()
	pile.position = PILE + Vector3.UP * (map.ground(PILE.x, PILE.z) + 0.05)
	add_child(pile)
	for i in range(18):
		var log := _log()
		log.position = Vector3(0.02 * (i % 3), 0.07 + 0.12 * (i / 6), -0.36 + 0.14 * (i % 6))
		pile.add_child(log)
	kitchen_log = Node3D.new()
	kitchen_log.position = KITCHEN_LOG
	add_child(kitchen_log)
	for i in range(3):
		var log := _log()
		log.position = Vector3(0, 0.07 + (0.11 if i == 2 else 0.0), -0.08 + 0.15 * (i % 2) + (0.07 if i == 2 else 0.0))
		kitchen_log.add_child(log)
	kitchen_log.hide()
	crowbar = Node3D.new()
	crowbar.position = Vector3(8.82, map.ground(8, -60) + 1.35, -60)
	add_child(crowbar)
	var bar := Art.prop("fazenda/crowbar_01", 0.78)
	crowbar.add_child(bar)
	_upright(bar, 0.78)


## Deixa em pé, contra a parede, o que o arquivo traz deitado.
func _upright(model: Node3D, long: float) -> void:
	var size := HeroModel.mesh_bounds(model).size
	if size.x >= size.y and size.x >= size.z:
		model.rotation.z = PI * 0.5
	elif size.z >= size.y:
		model.rotation.x = PI * 0.5
	else:
		model.position.y = -long * 0.5


func _corpse() -> void:
	corpse = Node3D.new()
	# Quem o carrega (scene_puzzle.gd) escreve posições do mundo.
	corpse.top_level = true
	add_child(corpse)
	var body := HeroModel.load_model("characters/vengeful_ghost")
	if body != null and HeroModel.fit(body, PI / 2.0, Vector3.AXIS_Y, 1.8, Vector3.ZERO):
		var lying := Node3D.new()
		lying.add_child(body)
		lying.rotation = Vector3(-PI * 0.5, PI * 0.5, 0)
		lying.position = Vector3(0.9, 0.16, 0)
		corpse.add_child(lying)
	else:
		map._box(corpse, Vector3(1.75, 0.3, 0.5), Vector3(0, 0.16, 0), Art.skin("cloth"))


func _grave() -> void:
	var g := map.grave_at()
	_coffin = Node3D.new()
	_coffin.position = g + Vector3(1.3, 0, 0)
	add_child(_coffin)
	map._box(_coffin, Vector3(2.1, 0.03, 0.95), Vector3(0, 0.05, 0), Art.skin("black"))
	for side: float in [-1.0, 1.0]:
		map._box(_coffin, Vector3(1.9, 0.22, 0.05), Vector3(0, 0.1, side * 0.36), Art.skin("wood_dark"))
		map._box(_coffin, Vector3(0.05, 0.22, 0.72), Vector3(side * 0.95, 0.1, 0), Art.skin("wood_dark"))
	map._box(_coffin, Vector3(1.7, 0.05, 0.6), Vector3(0, 0.09, 0), Art.skin("cloth"))
	for i in range(11):
		var stone := map._box(_coffin, Vector3(0.2, 0.13, 0.17), Vector3(-0.7 + 0.145 * i, 0.17, 0.16 * sin(i * 2.3)), Art.skin("stone"))
		stone.rotation = Vector3(i, i * 1.7, i * 0.6)
	var lid := map._box(_coffin, Vector3(1.95, 0.05, 0.72), Vector3(0.1, 0.18, 0.95), Art.skin("wood_dark"))
	lid.rotation.x = 0.35
	pact = map._box(_coffin, Vector3(0.2, 0.004, 0.27), Vector3(0.55, 0.26, 0.1), Art.skin("paper"))
	_coffin.hide()


func pact_at() -> Vector3:
	return map.global_position + map.grave_at() + Vector3(1.85, 0.27, 0.1)


func coffin_at() -> Vector3:
	return map.global_position + map.grave_at() + Vector3(1.3, 0.12, 0)


## Escrita com o dedo, na geada: letra por letra, torta e escorrida.
func _wall_names() -> void:
	var y := map.ground(0, -73)
	for i in range(Texts.NAMES.size()):
		var at := Vector3(-4.0 + (i % 2) * 4.6 + sin(i * 2.0) * 0.5, y + 3.3 - 0.42 * i, -73.83)
		var letters: Array[GeometryInstance3D] = []
		for k in range(Texts.NAMES[i].length()):
			var mark: String = Texts.NAMES[i][k]
			var wide := 0.13 if mark in "ijltr" else (0.3 if mark in "mZ" else 0.22)
			at.x += wide * 0.5
			if mark != " ":
				var sway := sin(i * 5.1 + k * 2.7)
				var letter := Label3D.new()
				letter.text = mark
				letter.font_size = 110
				letter.pixel_size = 0.0042 * (1.0 + 0.16 * sin(i * 3.3 + k * 1.9))
				letter.outline_size = 0
				letter.modulate = Color(0.85, 0.93, 1.0, 0.0)
				letter.shaded = true
				letter.position = at + Vector3(0, 0.035 * sway, 0)
				letter.rotation.z = 0.16 * sway
				letter.scale = Vector3(0.82, 1.25, 1.0)
				add_child(letter)
				letters.append(letter)
				if (i + k * 3) % 4 == 0:
					# Um fio que escorreu antes de gelar.
					var long := 0.16 + 0.12 * absf(sway)
					var trail := map._box(self, Vector3(0.008, long, 0.003), at + Vector3(0.03 * sway, -0.1 - long * 0.5, 0), map._paint(Color(0.85, 0.93, 1.0, 0.0), true, 0.4))
					letters.append(trail)
			at.x += wide * 0.5
		_names.append(letters)


## Quanto da lista já se escreveu, em nomes; dentro de cada um, letra a letra.
func write_names(amount: float) -> void:
	for i in range(_names.size()):
		for k in range(_names[i].size()):
			var ink := clampf((amount - i) * _names[i].size() - k, 0.0, 1.0) * 0.85
			var letter: GeometryInstance3D = _names[i][k]
			if letter is Label3D:
				(letter as Label3D).modulate.a = ink
			else:
				(letter.material_override as StandardMaterial3D).albedo_color.a = ink * 0.7


func names_shown() -> bool:
	return (_names[-1][0] as Label3D).modulate.a > 0.5


func _lanterns() -> void:
	for at: Vector3 in [Vector3(-4.2, Map.FLOOR + 0.95, 6.45), Vector3(9.9, Map.FLOOR + 2.1, -4.0)]:
		var root := Node3D.new()
		root.position = at
		add_child(root)
		var shell := Art.prop("fazenda/Lantern_01", 0.34)
		shell.position.y = -0.12
		root.add_child(shell)
		var flame := map._paint(Color("#ffca85"), false, 0.4)
		flame.emission_enabled = true
		flame.emission = AMBER
		flame.emission_energy_multiplier = 2.5
		map._box(root, Vector3(0.022, 0.06, 0.022), Vector3(0, 0.01, 0), flame)
		var light := OmniLight3D.new()
		light.light_color = AMBER
		light.light_energy = 3.2
		light.omni_range = 7.0
		light.position.y = 0.35
		root.add_child(light)
		root.hide()
		_lamps.append(root)


func set_lamp(index: int, on: bool) -> void:
	_lamps[index].visible = on


# --- o que a dupla muda ---

## Tábuas arrancadas num trecho da varanda. No certo, o corpo; nos outros, terra.
func open_boards(spot: int, on: bool) -> void:
	if _open.has(spot) == on:
		return
	if not on:
		(_open[spot] as Node3D).queue_free()
		_open.erase(spot)
		return
	var root := Node3D.new()
	root.position = Vector3((Map.PORCH.x + Map.PORCH.y) * 0.5, Map.FLOOR, Map.GRAVES[spot])
	add_child(root)
	map._box(root, Vector3(2.4, 0.004, 0.95), Vector3(0, 0.006, 0), Art.skin("black"))
	map._box(root, Vector3(2.2, 0.004, 0.75), Vector3(0, 0.009, 0), Art.skin("c1_dirt"))
	for i in range(4):
		var board := map._box(root, Vector3(2.5, 0.04, 0.2), Vector3(0.15 * (i % 2), 0.04 + 0.045 * (i / 2), 0.72 + 0.2 * (i % 2)), Art.skin("wood_dark"))
		board.rotation.y = 0.12 * sin(i * 2.4)
	_open[spot] = root


func mark_boards(spot: int) -> void:
	if _chalk != null:
		_chalk.queue_free()
		_chalk = null
	if spot < 0:
		return
	_chalk = Node3D.new()
	_chalk.position = Vector3((Map.PORCH.x + Map.PORCH.y) * 0.5, Map.FLOOR + 0.008, Map.GRAVES[spot])
	add_child(_chalk)
	for turn: float in [0.5, -0.5]:
		map._box(_chalk, Vector3(1.3, 0.004, 0.05), Vector3.ZERO, Art.skin("white")).rotation.y = turn


## Linha de sal na soleira de uma porta ou no peitoril de uma janela.
func salt(id: String, on: bool) -> void:
	if _salt.has(id) == on:
		return
	if not on:
		(_salt[id] as Node3D).queue_free()
		_salt.erase(id)
		return
	var door: bool = Map.DOORS.has(id)
	var entry: Array = Map.DOORS[id] if door else Map.WINDOWS[id]
	var along: bool = entry[2] if door else false
	var upper: bool = entry[4] if door else entry[3]
	var at := Vector3(entry[0], (Map.UPPER if upper else Map.FLOOR) + (0.03 if door else 0.94), entry[1])
	_salt[id] = map._box(self, Vector3(1.0, 0.014, 0.09) if along else Vector3(0.09, 0.014, 1.0), at, Art.skin("white"))


## O gelo que soldava celeiro e lápide de dia racha à noite.
func thaw_seals(night: bool) -> void:
	map.frost.barn.visible = not night
	map.frost.grave.visible = not night


func open_coffin(on: bool) -> void:
	_coffin.visible = on


## `fuel` em segundos de lenha.
func set_fire(lit: bool, fuel: float) -> void:
	_flames.visible = lit
	_glow.visible = lit
	for i in range(3):
		_logs[i].visible = fuel > 25.0 * i
	_flames.scale = Vector3.ONE * lerpf(0.45, 1.0, clampf(fuel / 60.0, 0.0, 1.0))
	_glow.set_meta(&"power", lerpf(1.2, 5.0, clampf(fuel / 50.0, 0.0, 1.0)))


func lit() -> bool:
	return _flames.visible


func _process(delta: float) -> void:
	_time += delta
	if _glow.visible:
		_glow.light_energy = float(_glow.get_meta(&"power", 1.0)) * (0.88 + 0.08 * sin(_time * 9.0) + 0.05 * sin(_time * 23.0))


# --- a lembrança: a casa acesa, vista de fora ---

func _memory_lights() -> void:
	for at: Vector3 in [Vector3(3.0, 2.3, -4.8), Vector3(4.2, 2.3, 4.8), Vector3(3.6, 2.4, 0.0), Vector3(3.0, Map.UPPER + 1.9, -4.8)]:
		var light := OmniLight3D.new()
		light.light_color = AMBER
		light.light_energy = 2.6
		light.omni_range = 8.5
		light.position = at
		add_child(light)
		light.hide()
		_house_lights.append(light)


## `clue`: 1, alguém sobe no banquinho; 2, a poltrona vazia; 3, a mulher na escada.
func remember(on: bool, clue := 1) -> void:
	for light in _house_lights:
		light.visible = on
	for node in _echo:
		node.queue_free()
	_echo.clear()
	for figure in map.figures:
		map.set_layer(figure, 1 if on else Folk.PHOTO_LAYER)
	var smallest: Node3D = map.figures[-1]
	smallest.position.y = Map.FLOOR + (0.45 if on and clue == 1 else 0.0)
	# Na terceira ela se encosta no canto da vidraça, e se vê a escada atrás.
	smallest.position.z = 1.08 if on and clue == 3 else 1.35
	if not on:
		return
	var root := Node3D.new()
	add_child(root)
	_echo.append(root)
	match clue:
		1:
			var stool := Art.prop("vila/wooden_stool_01", 0.45)
			root.add_child(stool)
			stool.position = Vector3(smallest.position.x, Map.FLOOR, smallest.position.z)
		2:
			var chair := Node3D.new()
			chair.position = Vector3(5.6, Map.FLOOR, -4.8)
			chair.rotation.y = -PI * 0.5
			root.add_child(chair)
			for part: Array in [[Vector3(0.85, 0.42, 0.8), Vector3(0, 0.21, 0)], [Vector3(0.85, 1.0, 0.18), Vector3(0, 0.8, 0.36)], [Vector3(0.16, 0.7, 0.8), Vector3(-0.42, 0.35, 0)], [Vector3(0.16, 0.7, 0.8), Vector3(0.42, 0.35, 0)]]:
				map._box(chair, part[0], part[1], Art.skin("cloth"))
			for i: int in [0, 1]:
				map.set_layer(map.figures[i], Folk.PHOTO_LAYER)
			ItemFx.ritual_fire(root, HEARTH, Vector2(0.34, 0.12))
		3:
			var woman: Node3D = map.figures[0].duplicate()
			root.add_child(woman)
			map.set_layer(woman, 1)
			woman.position = Vector3(-3.0, Map.FLOOR + 0.55, 0.82)


# --- as manhãs ---

func finale(on: bool) -> void:
	coat.visible = on
	if on:
		for id: String in Map.LAIRS:
			map.frost[id].hide()
