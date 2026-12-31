## A mina por dentro, contínua com a encosta: rampa, galeria da armadilha, câmara do sorteio,
## pedra e três ramais. A origem é a boca, na altura do chão de fora; `d` são metros para o norte
## (-Z). A planta é uma lista de retângulos, e as paredes nascem onde um não encosta em outro.
extends Node3D

const World := preload("res://scripts/world/world_data.gd")
const Builder := preload("res://scripts/world/builder.gd")
const Dressing := preload("res://scripts/cases/mina/mine_dressing.gd")
const Art := preload("res://scripts/world/art.gd")

const HIGH := 3.2
## Quanto o piso da mina fica abaixo da boca.
const DEEP := 7.0
## [x0, x1, d0, d1], em metros inteiros e sem se cobrirem.
const ROOMS := {
	"gallery": [-3, 3, 18, 56], "chamber": [-7, 7, 56, 67], "neck": [-2, 2, 67, 81], "cross": [-40, 40, 81, 85],
	"engine": [-54, -40, 76, 90], "stable_way": [-2, 2, 85, 95], "stable": [-7, 7, 95, 107], "pool": [40, 54, 76, 90],
	"side": [3, 28, 37, 41],
}
const LAIRS := ["engine", "stable", "pool"]
## Rampas: [x0, x1, d do alto, d do pé, piso no alto, piso no pé], com o piso contado da boca.
const RAMPS := {"mouth": [-2, 2, -2, 18, 0.0, -DEEP], "side": [24, 28, 8, 37, -2.3, -DEEP], "exit": [24, 28, 4, 8, 0.55, -2.3]}
const SUPPORTS := [22, 31, 40, 49]
const TRAP_SUPPORTS := [22, 31, 49]
const STONE_D := 71.0

var stone: Node3D
var stone_wall: StaticBody3D
## Bocas dos três canos na câmara, por ramal.
var pipes: Dictionary = {}
var marks: Node3D
## Paredes no plano, [Vector2, Vector2] em (x, d), para a criatura.
var edges: Array = []
var _cells: Dictionary = {}


func build() -> void:
	for id: String in ROOMS:
		var r: Array = ROOMS[id]
		for x in range(r[0], r[1]):
			for d in range(r[2], r[3]):
				_cells[Vector2i(x, d)] = true
	load("res://scripts/cases/mina/mine_rock.gd").load_skins()
	var b := Builder.new(self)
	b.reach = 260.0
	for id: String in ROOMS:
		var r: Array = ROOMS[id]
		var size := Vector3(r[1] - r[0], 0.3, r[3] - r[2])
		var middle := Vector3((r[0] + r[1]) * 0.5, -DEEP, -(r[2] + r[3]) * 0.5)
		b.box(size, middle + Vector3(0, -0.15, 0), "m_ground" if id != "pool" else "m_rock_wet")
		if id in LAIRS:
			_pierced_roof(b, r, vent_offset(id))
		else:
			b.box(size, middle + Vector3(0, HIGH + 0.15, 0), "cliff")
	_walls(b)
	for id: String in RAMPS:
		_ramp(b, RAMPS[id])
	_timber(b)
	_portal(b)
	_rubble(b)
	_pipes(b)
	_rooms(b)
	_dress(b)
	# Duas lâmpadas na fiação do gerador; daí para dentro, só a lanterna.
	for d: float in [24.0, 43.0]:
		b.lamp(Vector3(1.6, HIGH - 0.5 - DEEP, -d), Color("#ffb566"), 1.3, 8.0)
		Dressing.tube(b, 0.05, 0.12, Vector3(1.6, HIGH - 0.4 - DEEP, -d), "glow:#d98f3f", false, Vector3.ZERO, -1.0, 8)
	b.finish()
	_stone()


## Ponto da mina no mundo; `d` para dentro.
func at(x: float, d: float, lift := 0.0) -> Vector3:
	return global_position + Vector3(x, lift - DEEP, -d)


func middle(id: String, lift := 0.0) -> Vector3:
	var r: Array = ROOMS[id]
	return at((r[0] + r[1]) * 0.5, (r[2] + r[3]) * 0.5, lift)


## Em que parte da mina está, ou "".
func room_at(point: Vector3) -> String:
	var p := point - global_position
	if p.y > 1.0:
		return ""
	for id: String in ROOMS:
		var r: Array = ROOMS[id]
		if p.y < -DEEP + HIGH and p.x >= r[0] and p.x <= r[1] and -p.z >= r[2] and -p.z <= r[3]:
			return id
	for id: String in RAMPS:
		var r: Array = RAMPS[id]
		# Só conta como dentro depois de passar da abertura.
		if p.x >= r[0] and p.x <= r[1] and -p.z >= maxf(r[2], 5.0) and -p.z <= r[3]:
			return "ramp"
	return ""


## 0 na abertura, 1 onde a luz de fora não chega mais.
func depth_at(point: Vector3) -> float:
	if room_at(point).is_empty():
		return 0.0
	return clampf(-(point.y - global_position.y) / 4.0, 0.0, 1.0)


func open_stone(open: bool) -> void:
	stone.position.x = 3.4 if open else 0.0
	stone.visible = not open
	stone_wall.collision_layer = 0 if open else 1


func _dress(b: Builder) -> void:
	# Carregado aqui: mine_rock.gd também usa este script.
	load("res://scripts/cases/mina/mine_rock.gd").dress(self, b)


# --- peças ---

func _free(x: int, d: int) -> bool:
	return _cells.has(Vector2i(x, d))


func _doorway(x: int, d: int, side: Vector2i) -> bool:
	# As rampas entram na galeria pelo sul e na passagem lateral pelo sul.
	return side == Vector2i(0, -1) and (d == 18 and x >= -2 and x < 2 or d == 37 and x >= 24)


## Uma parede por trecho reto, do lado de fora das células.
func _walls(b: Builder) -> void:
	for side: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		var runs := {}
		for cell: Vector2i in _cells:
			if _free(cell.x + side.x, cell.y + side.y) or _doorway(cell.x, cell.y, side):
				continue
			var line := cell.x if side.x != 0 else cell.y
			var along := cell.y if side.x != 0 else cell.x
			runs.get_or_add(line, []).append(along)
		for line: int in runs:
			var list: Array = runs[line]
			list.sort()
			var start: int = list[0]
			for i in range(list.size()):
				if i + 1 < list.size() and list[i + 1] == list[i] + 1:
					continue
				var length: int = list[i] - start + 1
				var half := start + length * 0.5
				var wall := line + (1.0 if side.x + side.y > 0 else 0.0)
				edges.append([Vector2(wall, start), Vector2(wall, start + length)] if side.x != 0 else [Vector2(start, wall), Vector2(start + length, wall)])
				if side.x != 0:
					b.box(Vector3(0.5, HIGH, length), Vector3(line + (1.25 if side.x > 0 else -0.25), HIGH * 0.5 - DEEP, -half), "cliff")
				else:
					b.box(Vector3(length, HIGH, 0.5), Vector3(half, HIGH * 0.5 - DEEP, -(line + (1.25 if side.y > 0 else -0.25))), "cliff")
				if i + 1 < list.size():
					start = list[i + 1]


## Teto com o quadrado do respiradouro aberto.
func _pierced_roof(b: Builder, r: Array, hole: Vector3) -> void:
	var x0 := hole.x - 1.0
	var x1 := hole.x + 1.0
	var d0 := -hole.z - 1.0
	var d1 := -hole.z + 1.0
	for part: Array in [[r[0], x0, r[2], r[3]], [x1, r[1], r[2], r[3]], [x0, x1, r[2], d0], [x0, x1, d1, r[3]]]:
		b.box(Vector3(part[1] - part[0], 0.3, part[3] - part[2]), Vector3((part[0] + part[1]) * 0.5, HIGH + 0.15 - DEEP, -(part[2] + part[3]) * 0.5), "cliff")


func _ramp(b: Builder, r: Array) -> void:
	var run: float = r[3] - r[2]
	var drop: float = r[4] - r[5]
	var long := sqrt(run * run + drop * drop)
	var tilt := Vector3(-atan2(drop, run), 0, 0)
	var wide: float = r[1] - r[0]
	var middle := Vector3((r[0] + r[1]) * 0.5, (r[4] + r[5]) * 0.5, -(r[2] + r[3]) * 0.5)
	var up := Basis.from_euler(tilt) * Vector3.UP
	b.box(Vector3(wide, 0.3, long + 0.3), middle - up * 0.15, "m_earth", true, tilt)
	# Teto só onde a encosta já o cobre; antes disso, muros até a altura do chão.
	var covered := clampf(4.5 if r == RAMPS.mouth else 8.0, r[2], r[3])
	if covered < r[3]:
		var share: float = (covered + r[3]) * 0.5
		var y := lerpf(r[4], r[5], (share - r[2]) / run)
		var piece: float = (r[3] - covered) / run * long
		b.box(Vector3(wide, 0.3, piece + 0.4), Vector3(middle.x, y + HIGH / cos(tilt.x) + 0.15, -share), "cliff", true, tilt)
		for side: float in [-1.0, 1.0]:
			b.box(Vector3(0.5, HIGH + 0.5, piece + 0.3), Vector3(middle.x + side * (wide * 0.5 + 0.25), y + HIGH * 0.5, -share), "cliff", true, tilt)
	if covered > r[2]:
		var top: float = r[4] + 0.7
		var low := lerpf(r[4], r[5], (covered - r[2]) / run) - 0.5
		for side: float in [-1.0, 1.0]:
			b.box(Vector3(0.5, top - low, covered - r[2] + 0.4), Vector3(middle.x + side * (wide * 0.5 + 0.25), (top + low) * 0.5, -(covered + r[2]) * 0.5), "m_rock")


func _timber(b: Builder) -> void:
	for d: int in SUPPORTS:
		_frame(b, 0.0, d, 5.6)
	for x: int in [-34, -22, -10, 10, 22, 34]:
		_frame(b, x, 83, 3.8, true)
	for d: int in [77, 90]:
		_frame(b, 0.0, d, 3.8)
	for x: int in [10, 18]:
		_frame(b, x, 39, 3.8, true)
	# Trilhos, da rampa até o desabamento.
	for x: float in [-0.35, 0.35]:
		b.box(Vector3(0.06, 0.08, 34), Vector3(x, 0.04 - DEEP, -36.5), "rust", false)
	for i in range(28):
		b.box(Vector3(1.3, 0.05, 0.16), Vector3(0, 0.02 - DEEP, -20.5 - i * 1.2), "wood_dark", false)


func _frame(b: Builder, x: float, d: float, wide: float, across := false) -> void:
	var turn := PI * 0.5 if across else 0.0
	var basis := Basis(Vector3.UP, turn)
	var foot := Vector3(x, -DEEP, -d)
	for side: float in [-1.0, 1.0]:
		b.box(Vector3(0.24, HIGH - 0.25, 0.24), foot + basis * Vector3(side * (wide * 0.5 - 0.1), (HIGH - 0.25) * 0.5, 0), "wood_dark", true, Vector3(0, turn, 0))
	b.box(Vector3(wide + 0.2, 0.26, 0.28), foot + Vector3(0, HIGH - 0.14, 0), "wood_dark", false, Vector3(0, turn, 0))


func _portal(b: Builder) -> void:
	for side: float in [-1.0, 1.0]:
		b.box(Vector3(0.36, 3.4, 0.36), Vector3(side * 2.15, 1.0, 1.7), "wood_dark")
		b.rock(Vector3(2.6, 3.0, 5.0), Vector3(side * 3.7, 0.3, -1.4), 11 + int(side), "cliff")
	b.box(Vector3(5.2, 0.4, 0.5), Vector3(0, 2.8, 1.7), "wood_dark")
	b.text("MINA DO CORVO", Vector3(0, 2.8, 1.96), 0.0, 60, Color("#b9ab92"))
	# A verga de pedra tapa o vão entre o teto e a encosta.
	b.box(Vector3(4.6, 1.3, 0.6), Vector3(0, 1.5, -5.0), "wood_dark")
	b.box(Vector3(4.6, 1.0, 0.5), Vector3(26, 1.7, -8.3), "wood_dark")
	for x: float in [0.0, 26.0]:
		var d := 7.4 if x == 0.0 else 10.6
		b.rock(Vector3(7.5, 3.4, 6.0), Vector3(x, 1.9, -d), 21 + int(x), "cliff")
		b.rock(Vector3(6.6, 1.5, 5.2), Vector3(x, 3.1, -d - 0.2), 23 + int(x), "m_snow", false)
	for side: float in [-1.0, 1.0]:
		b.rock(Vector3(2.4, 2.4, 4.6), Vector3(26 + side * 3.4, 0.6, -5.8), 31 + int(side), "cliff")


## O desabamento entre a galeria e a câmara, com a fresta que Tomás cavou.
func _rubble(b: Builder) -> void:
	for i in range(9):
		var side := -1.0 if i % 2 == 0 else 1.0
		b.rock(Vector3(2.1, 1.7 + 0.3 * (i % 3), 2.0), Vector3(side * (1.75 + 0.45 * (i % 3)), -DEEP + 0.5 + 0.55 * (i / 3), -(54.2 + (i % 4) * 0.5)), 40 + i, "cliff")
	b.box(Vector3(2.2, 0.9, 2.2), Vector3(0, -DEEP + 2.8, -54.8), "cliff")


func _pipes(b: Builder) -> void:
	for i in range(3):
		var x := -1.2 + i * 1.2 + (-2.9 if i == 0 else (2.9 if i == 2 else 3.1))
		pipes[LAIRS[i]] = at(x, 66.7, 1.35)
		Dressing.tube(b, 0.09, 1.6, Vector3(x, -DEEP + 2.1, -66.75), "rust", false, Vector3.ZERO, -1.0, 10)
		Dressing.tube(b, 0.12, 0.3, Vector3(x, -DEEP + 1.35, -66.65), "rust", false, Vector3(PI * 0.5, 0, 0), -1.0, 10)
		b.text(["I", "II", "III"][i], Vector3(x + 0.26, -DEEP + 1.5, -66.96), 0.0, 40, Color("#c9bda2"), 0.004)


func _rooms(b: Builder) -> void:
	# Casa de máquinas, estábulo e poço, vazios de dia; a despensa é montada à noite.
	for x: float in [-4.6, -1.6, 1.6, 4.6]:
		b.box(Vector3(0.14, 1.3, 3.4), Vector3(x, -DEEP + 0.65, -105.0), "planks")
	b.box(Vector3(8.0, 0.12, 6.0), Vector3(48.5, -DEEP + 0.06, -84), "glass", false)
	# Poços dos respiradouros, do teto da sala até a grade.
	for id: String in LAIRS:
		var hole := vent_offset(id)
		var foot := -DEEP + HIGH
		var top := World.height_at(global_position.x + hole.x, global_position.z + hole.z) - global_position.y - 0.1
		for side: Vector3 in [Vector3(1.25, 0, 0), Vector3(-1.25, 0, 0), Vector3(0, 0, 1.25), Vector3(0, 0, -1.25)]:
			var size := Vector3(0.5, top - foot, 3.0) if side.x != 0.0 else Vector3(3.0, top - foot, 0.5)
			b.box(size, Vector3(hole.x, (top + foot) * 0.5, hole.z) + side, "cliff")


## Centro do respiradouro de um ramal, a partir da boca.
func vent_offset(id: String) -> Vector3:
	for entry: Dictionary in World.layout.holes:
		if entry.id == "respiradouro_%d" % (LAIRS.find(id) + 1):
			return Vector3((entry.box[0] + entry.box[2]) * 0.5 - global_position.x, 0, (entry.box[1] + entry.box[3]) * 0.5 - global_position.z)
	return Vector3.ZERO


func _stone() -> void:
	stone = Node3D.new()
	add_child(stone)
	var b := Builder.new(stone)
	b.reach = 120.0
	b.rock(Vector3(4.6, 4.4, 2.6), Vector3(0, -DEEP + 1.5, -STONE_D), 77, "cliff", false)
	b.finish()
	stone_wall = StaticBody3D.new()
	var holder := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(4.0, HIGH, 1.6)
	holder.shape = shape
	stone_wall.position = Vector3(0, -DEEP + HIGH * 0.5, -STONE_D)
	stone_wall.collision_mask = 0
	stone_wall.add_child(holder)
	add_child(stone_wall)
