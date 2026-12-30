## Mochila aberta em 3D: grade 4 x 3 no plano y = 0, coluna para +X e linha para
## +Z, com os itens deitados nas casas. Serve no chão e dentro do porta-malas.
extends Node3D

const Backpack := preload("res://scripts/investigation/backpack.gd")
const TrunkCase := preload("res://scripts/trunk_case.gd")
const Equipment := preload("res://scripts/equipment_view.gd")
const HeroItems := preload("res://scripts/hero_items.gd")

const RUCKSACK := "res://assets/models/hero_items/backpack.glb"
## Parte de dentro da mochila no modelo (x, z) e altura do fundo.
const INSIDE := Rect2(-0.165, -0.295, 0.565, 0.59)
const FLOOR := 0.045
const EMPTY := Color(0.05, 0.055, 0.035, 0.42)
const TONES := [Color(0.72, 0.52, 0.24, 0.62), Color(0.30, 0.42, 0.46, 0.66), Color(0.52, 0.24, 0.16, 0.64),
	Color(0.44, 0.47, 0.20, 0.62), Color(0.40, 0.28, 0.44, 0.62)]
const GOOD := Color(0.36, 0.62, 0.27, 0.8)
const BAD := Color(0.62, 0.15, 0.13, 0.8)

var cell := 0.11
var _tiles: Array[StandardMaterial3D] = []
var _items: Dictionary = {}
var _shown: Dictionary = {}


func build(cell_size: float) -> void:
	cell = cell_size
	var size := Vector2(Backpack.WIDTH, Backpack.HEIGHT) * cell
	if not _dress(size):
		_tray(size)
	for y in range(Backpack.HEIGHT):
		for x in range(Backpack.WIDTH):
			var tile := _paint(EMPTY, 0.9)
			tile.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			_tiles.append(tile)
			_box(Vector3((x + 0.5) * cell, 0.0, (y + 0.5) * cell), Vector3(cell * 0.94, 0.002, cell * 0.94), tile)


## A mochila de lona aberta, esticada para o vão dela casar com a grade.
func _dress(size: Vector2) -> bool:
	var model := HeroItems._load(RUCKSACK)
	if model == null:
		return false
	# A aba do modelo sai para -X; aqui ela cai para trás, longe de quem arruma.
	var stretch := Vector3((size.y + cell * 0.18) / INSIDE.size.x, cell * 2.5, (size.x + cell * 0.18) / INSIDE.size.y)
	var middle := Vector3(INSIDE.get_center().x, FLOOR, INSIDE.get_center().y)
	var turn := Basis(Vector3.UP, -PI * 0.5) * Basis.from_scale(stretch)
	var holder := Node3D.new()
	holder.transform = Transform3D(turn, Vector3(size.x * 0.5, -0.004, size.y * 0.5) - turn * middle)
	holder.add_child(model)
	add_child(holder)
	return true


func _tray(size: Vector2) -> void:
	var cloth := _paint(Color("#3d4133"), 0.95)
	_box(Vector3(size.x * 0.5, -0.03, size.y * 0.5), Vector3(size.x + 0.05, 0.05, size.y + 0.05), cloth)
	for side in [-1.0, 1.0]:
		_box(Vector3(size.x * 0.5 + side * (size.x * 0.5 + 0.018), 0.005, size.y * 0.5), Vector3(0.03, 0.07, size.y + 0.06), cloth)
		_box(Vector3(size.x * 0.5, 0.005, size.y * 0.5 + side * (size.y * 0.5 + 0.018)), Vector3(size.x + 0.06, 0.07, 0.03), cloth)


## Casa sob um ponto local, ou (-1, -1).
func cell_at(local: Vector3) -> Vector2i:
	var at := Vector2i(floori(local.x / cell), floori(local.z / cell))
	return at if Rect2i(0, 0, Backpack.WIDTH, Backpack.HEIGHT).has_point(at) else Vector2i(-1, -1)


func show_bag(bag: Dictionary, hidden := "") -> void:
	for item: String in _items.keys():
		if not bag.has(item) or item == hidden or _shown.get(item) != bag[item]:
			_items[item].queue_free()
			_items.erase(item)
			_shown.erase(item)
	for item: String in bag:
		if item != hidden and not _items.has(item):
			var model := lay(item, bag[item], cell)
			add_child(model)
			_items[item] = model
			_shown[item] = bag[item].duplicate()
	var list := bag.keys()
	for i in range(_tiles.size()):
		var owner := Backpack.owner(bag, Vector2i(i % Backpack.WIDTH, i / Backpack.WIDTH))
		_tiles[i].albedo_color = EMPTY if owner.is_empty() or owner == hidden else TONES[list.find(owner) % TONES.size()]


## Pinta onde o item na mão cairia.
func preview(bag: Dictionary, item: String, place: Dictionary) -> void:
	var tint := GOOD if Backpack.fits(bag, item, place) else BAD
	for at in Backpack.covered(item, place):
		if Rect2i(0, 0, Backpack.WIDTH, Backpack.HEIGHT).has_point(at):
			_tiles[at.y * Backpack.WIDTH + at.x].albedo_color = tint


## Item deitado nas casas de `place`. A parte longa do modelo vai na primeira
## linha da forma; em peça quadrada, ocupa tudo.
static func lay(item: String, place: Dictionary, cell_size: float) -> Node3D:
	var turns := posmod(int(place.r), 4)
	var shape := Backpack.shape(item, 0)
	var row := shape.filter(func(at: Vector2i) -> bool: return at.y == 0).size()
	var rows := 1
	for at in shape:
		rows = maxi(rows, at.y + 1)
	var main := Vector2(row, rows if shape.size() == row * rows else 1)
	# Centro da parte longa depois de girar junto com a forma.
	var center := main * 0.5
	var bounds := Vector2(row, rows)
	for i in range(turns):
		center = Vector2(bounds.y - center.y, center.x)
		bounds = Vector2(bounds.y, bounds.x)
	var holder := Node3D.new()
	holder.position = Vector3((place.x + center.x) * cell_size, 0.0, (place.y + center.y) * cell_size)
	holder.rotation.y = -turns * PI * 0.5
	holder.add_child(flat(item, main * cell_size))
	return holder


## Modelo do item, deitado e centrado num retângulo.
static func flat(item: String, size: Vector2) -> Node3D:
	var content := Node3D.new()
	var info := Backpack.info(item)
	var model: Node3D = null
	if int(info.slot) > 0:
		model = HeroItems.dress(TrunkCase.load_item(int(info.slot) - 1), info.asset)
	if model == null and info.has("model"):
		model = (info.model as Callable).call()
	if model == null:
		var mesh := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(0.06, 0.03, 0.05)
		mesh.mesh = box
		mesh.material_override = _paint(Color("#b98a3c"), 0.4)
		model = mesh
	content.add_child(model)
	TrunkCase.lay_flat(content, Rect2(Vector2.ZERO, size))
	content.position.y -= TrunkCase.FOAM_TOP - 0.004
	return content


static func _paint(color: Color, roughness: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	return material


func _box(at: Vector3, size: Vector3, material: Material) -> void:
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mesh.mesh = box
	mesh.material_override = material
	mesh.position = at
	add_child(mesh)
