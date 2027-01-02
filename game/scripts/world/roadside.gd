## A beira da estrada: postes de madeira com fios frouxos, defensas nas curvas com
## barranco, cercas no vale e pneus e tambores largados.
extends Node3D

const World := preload("res://scripts/world/world_data.gd")
const Builder := preload("res://scripts/world/builder.gd")
const Art := preload("res://scripts/world/art.gd")
const POLE_GAP := 11
const POLE_HEIGHT := 7.6


func build() -> void:
	for r in range(World.roads.size()):
		var road: Dictionary = World.roads[r]
		# A beira de um circuito é do caso.
		if road.loop:
			continue
		var points: PackedVector3Array = road.points
		var paved: bool = (road.surface as String).contains("a")
		if paved or r in [0, 3, 5, 12]:
			_poles(points, road.bridge, 1.0 if r % 2 == 0 else -1.0)
		_rails(points, road.bridge)
		if not paved:
			_fence(points, r)


static func _frame(points: PackedVector3Array, i: int) -> Vector3:
	return ((points[mini(i + 1, points.size() - 1)] - points[maxi(i - 1, 0)]) * Vector3(1, 0, 1)).normalized()


func _poles(points: PackedVector3Array, bridge: String, side: float) -> void:
	var tops: Array[Array] = []
	var group: Builder = null
	var count := 0
	for i in range(14, points.size() - 14, POLE_GAP):
		if bridge[i] == "1":
			tops.clear()
			continue
		var along := _frame(points, i)
		var out := along.cross(Vector3.UP) * side
		var at := points[i] + out * 7.6
		at.y = World.height_at(at.x, at.z)
		if World.road_distance(at.x, at.z) < 6.0 or World.cleared(at.x, at.z) or World.water_level_at(at.x, at.z) > at.y:
			tops.clear()
			continue
		if group == null or count % 6 == 0:
			if group != null:
				group.finish()
			# A origem no meio do grupo, para sumir pela distância certa.
			group = Builder.new(self)
			group.reach = 380.0
		count += 1
		var lean := Vector3(0.02 * sin(i * 1.7), atan2(out.x, out.z), 0.025 * sin(i * 2.9))
		group.tube(0.15, POLE_HEIGHT + 1.0, at + Vector3(0, POLE_HEIGHT * 0.5 - 0.5, 0), "wood_dark", true, lean, 0.1, 9)
		var top := at + Vector3(0, POLE_HEIGHT - 0.5, 0)
		group.box(Vector3(0.12, 0.13, 2.0), top, "wood_dark", false, Vector3(0, lean.y, 0))
		var now: Array = []
		for x: float in [-0.85, 0.0, 0.85]:
			var pin := top + out * x + Vector3(0, 0.14, 0)
			group.tube(0.04, 0.16, pin, "paint_cream", false, Vector3.ZERO, 0.03, 6)
			now.append(pin + Vector3(0, 0.08, 0))
		if not tops.is_empty():
			for k in range(3):
				_wire(group, tops[-1][k], now[k], 0.9 + 0.35 * sin(i + k * 2.0))
		tops.append(now)
	if group != null:
		group.finish()


func _wire(group: Builder, a: Vector3, b: Vector3, sag: float) -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var side := (b - a).cross(Vector3.UP).normalized()
	var last := a
	for i in range(1, 9):
		var t := i / 8.0
		var next := a.lerp(b, t) - Vector3(0, sag * 4.0 * t * (1.0 - t), 0)
		for wide: Vector3 in [side * 0.013, Vector3.UP * 0.013]:
			for p: Vector3 in [last - wide, next - wide, next + wide, last - wide, next + wide, last + wide,
					last - wide, next + wide, next - wide, last - wide, last + wide, next + wide]:
				tool.set_normal(Vector3.UP)
				tool.add_vertex(p)
		last = next
	group.add(tool.commit(), Transform3D.IDENTITY, "black")


## Defensa onde a beira cai mais de 2,5 m.
func _rails(points: PackedVector3Array, bridge: String) -> void:
	for side: float in [-1.0, 1.0]:
		var run: Array[int] = []
		for i in range(2, points.size() - 2):
			var out := _frame(points, i).cross(Vector3.UP) * side
			var far := points[i] + out * 13.0
			var steep: bool = points[i].y - World.height_at(far.x, far.z) > 2.5 and bridge[i] == "0"
			if steep:
				run.append(i)
			if (not steep or run.size() >= 24 or i == points.size() - 3) and not run.is_empty():
				if run.size() >= 4:
					_rail(points, run, side)
				run.clear()
				if steep:
					run.append(i)


func _rail(points: PackedVector3Array, run: Array[int], side: float) -> void:
	var rail := Builder.new(self)
	rail.reach = 240.0
	for k in range(run.size() - 1):
		var ends: Array[Vector3] = []
		for i: int in [run[k], run[k + 1]]:
			var p := points[i] + _frame(points, i).cross(Vector3.UP) * side * 4.5
			p.y = World.height_at(p.x, p.z)
			ends.append(p)
		if run[k + 1] - run[k] != 1:
			continue
		var turn := Basis.looking_at(ends[1] - ends[0]).get_euler()
		var middle := ends[0].lerp(ends[1], 0.5)
		rail.box(Vector3(0.06, 0.3, ends[0].distance_to(ends[1]) + 0.05), middle + Vector3(0, 0.66, 0), "iron", true, turn)
		rail.box(Vector3(0.1, 0.05, ends[0].distance_to(ends[1]) + 0.05), middle + Vector3(0, 0.66, 0), "rust", false, turn)
		rail.box(Vector3(0.13, 1.0, 0.13), ends[0] + Vector3(0, 0.35, 0), "wood_dark", false)
	rail.finish()


## Cerca de arame com mourões tortos em trechos do vale.
func _fence(points: PackedVector3Array, r: int) -> void:
	var fence: Builder = null
	var last := Vector3.INF
	var made := 0
	for i in range(30, points.size() - 30):
		var wanted := sin(i * 0.045 + r * 2.1) > 0.35 and World.forest_at(points[i].x, points[i].z) < 0.5 and World.snow_at(points[i].x, points[i].z) < 0.3
		var side := 1.0 if r % 2 == 1 else -1.0
		var at := points[i] + _frame(points, i).cross(Vector3.UP) * side * 9.5
		if not wanted or World.road_distance(at.x, at.z) < 7.5 or World.water_level_at(at.x, at.z) > World.height_at(at.x, at.z) - 0.3:
			if fence != null:
				fence.finish()
			fence = null
			last = Vector3.INF
			continue
		at.y = World.height_at(at.x, at.z)
		if fence == null or made % 24 == 0:
			if fence != null:
				fence.finish()
			fence = Builder.new(self)
			fence.reach = 170.0
		made += 1
		fence.tube(0.07, 1.5, at + Vector3(0, 0.5, 0), "wood_dark", false, Vector3(0.1 * sin(i * 3.1), 0, 0.12 * sin(i * 1.9)), 0.055, 6)
		if last != Vector3.INF:
			for h: float in [0.45, 0.8, 1.12]:
				_wire(fence, last + Vector3(0, h, 0), at + Vector3(0, h, 0), 0.06)
		last = at
	if fence != null:
		fence.finish()
