## Porta-malas dos casos novos: berços à vista, a mochila de quem está ali e o
## quadro preso por dentro da tampa. Quem olha fica em +Z, virado para -Z.
extends "res://scripts/trunk_case.gd"

const Backpack := preload("res://scripts/investigation/backpack.gd")
const BagModel := preload("res://scripts/investigation/bag_model.gd")
const BoardView := preload("res://scripts/investigation/board_view.gd")
const Materials := preload("res://scripts/investigation/materials.gd")

const BAY := Vector2(1.74, 0.68)
const COLUMNS := 5
const BERTH := Vector2(0.19, 0.145)
const BERTHS_AT := Vector2(-0.84, -0.24)
const CELL := 0.115
const BAG_AT := Vector3(0.265, 0.03, -0.13)

var bag: BagModel
var board: BoardView
## Itens que têm berço, na ordem.
var berths: Array = []
var _berth_items: Dictionary = {}


func build(shell: Material) -> void:
	name = "TrunkBay"
	var foam := Materials.pbr("hosp_fabric", Color("#5b4d42"), 2.4)
	var bed := _foam_material(Color("#2b2a28"))
	_box(self, Vector3(0, -0.03, 0), Vector3(BAY.x, 0.06, BAY.y), shell)
	_box(self, Vector3(0, 0.005, 0), Vector3(BAY.x - 0.04, 0.014, BAY.y - 0.04), foam)
	for side: float in [-1.0, 1.0]:
		_box(self, Vector3(side * BAY.x * 0.5, 0.03, 0), Vector3(0.03, 0.1, BAY.y), shell)
	for i in range(berths.size()):
		var area := _berth(i)
		_box(self, Vector3(area.position.x, 0.014, area.position.y), Vector3(area.size.x - 0.014, 0.006, area.size.y - 0.014), bed)
		var model := BagModel.flat(berths[i], area.size - Vector2(0.01, 0.01))
		var holder := Node3D.new()
		holder.position = Vector3(area.position.x, 0.02, area.position.y)
		holder.add_child(model)
		add_child(holder)
		_berth_items[berths[i]] = holder
	bag = BagModel.new()
	bag.position = BAG_AT
	add_child(bag)
	bag.build(CELL)
	board = BoardView.new()
	board.position = Vector3(0, 0.19 + BoardView.SIZE.y * 0.5, -BAY.y * 0.5 - 0.10)
	board.rotation_degrees.x = -8.0
	add_child(board)
	var lamp := OmniLight3D.new()
	lamp.name = "CaseLamp"
	lamp.position = Vector3(0, 0.75, 0.35)
	lamp.light_color = Color("#ffc27a")
	lamp.light_energy = 0.75
	lamp.light_volumetric_fog_energy = 0.1
	lamp.omni_range = 1.9
	add_child(lamp)


## Centro e tamanho do berço `index`.
func _berth(index: int) -> Rect2:
	var at := BERTHS_AT + BERTH * 0.5 + Vector2(index % COLUMNS, index / COLUMNS) * BERTH
	return Rect2(at, BERTH)


## Item cujo berço está sob o ponto local, com ou sem o item dentro.
func berth_at(local: Vector3) -> String:
	for i in range(berths.size()):
		var area := _berth(i)
		if absf(local.x - area.position.x) < BERTH.x * 0.5 and absf(local.z - area.position.y) < BERTH.y * 0.5:
			return berths[i]
	return ""


## Berço de item ainda não liberado nunca é criado; o que saiu fica vazio.
func show_trunk(trunk: Dictionary, hidden := "") -> void:
	for item: String in _berth_items:
		_berth_items[item].visible = trunk.has(item) and item != hidden


# A mira direta na maleta é dos casos antigos.
func slot_at(_origin: Vector3, _aim: Vector3) -> int:
	return 0


func show_taken(_taken: Array) -> void:
	pass


func highlight(_slot: int) -> void:
	pass
