## Placas: em cada cruzamento, uma por estrada que chega, com o que há em cada
## direção; e marcos de quilômetro.
extends Node3D

const World := preload("res://scripts/world/world_data.gd")
const Builder := preload("res://scripts/world/builder.gd")
const NAMES := {"J": "Encruzilhada Sul"}


static func node_name(id: String) -> String:
	for place: Dictionary in World.layout.places:
		if place.id == id:
			return place.name
	return NAMES.get(id, id)


func build() -> void:
	var arms := {}
	for road: Dictionary in World.roads:
		if road.loop:
			continue
		var points: PackedVector3Array = road.points
		var back := points.duplicate()
		back.reverse()
		for end: Array in [[road.from, points, road.to], [road.to, back, road.from]]:
			if not arms.has(end[0]):
				arms[end[0]] = []
			arms[end[0]].append({"out": end[1], "to": end[2], "km": points.size() * 4.0 / 1000.0})
		_markers(points)
	for node: String in arms:
		for incoming: Dictionary in arms[node]:
			_board(node, incoming, arms[node])


## `arm.out` sai do cruzamento; quem chega vem no sentido contrário.
func _board(node: String, arm: Dictionary, all: Array) -> void:
	var line: PackedVector3Array = arm.out
	var i := mini(9, line.size() - 2)
	# Duas estradas que saem quase juntas: a placa anda até a beira ficar livre das outras.
	while i < mini(40, line.size() - 2) and not _verge_free(line[i] + _travel(line, i).cross(Vector3.UP) * 5.6, arm, all):
		i += 1
	var travel := _travel(line, i)
	var rows: Array[String] = [node_name(node).to_upper()]
	for other: Dictionary in all:
		if other == arm:
			continue
		var way: Vector3 = ((other.out[mini(12, other.out.size() - 1)] - other.out[0]) * Vector3(1, 0, 1)).normalized()
		var angle := travel.signed_angle_to(way, Vector3.UP)
		var arrow := "↑" if absf(angle) < 0.6 else ("←" if angle > 0.0 else "→")
		rows.append("%s %s  %s km" % [arrow, node_name(other.to), ("%.1f" % other.km).replace(".", ",")])
	plate(line[i] + travel.cross(Vector3.UP) * 5.6, travel, rows)


static func _travel(line: PackedVector3Array, i: int) -> Vector3:
	return ((line[i - 1] - line[i + 1]) * Vector3(1, 0, 1)).normalized()


static func _verge_free(at: Vector3, arm: Dictionary, all: Array) -> bool:
	for other: Dictionary in all:
		if other == arm:
			continue
		for k in range(mini(60, other.out.size())):
			var point: Vector3 = other.out[k]
			if Vector2(point.x - at.x, point.z - at.z).length() < 6.5:
				return false
	return true


## Uma placa de estrada gasta. A encomenda da "mesma placa duas vezes" usa esta também.
func plate(at: Vector3, travel: Vector3, rows: Array[String]) -> Node3D:
	at.y = World.height_at(at.x, at.z)
	var wear := absf(sin(at.x * 0.7 + at.z))
	# O texto olha para +Z: de frente para quem chega.
	var lean := Basis(Vector3.BACK, (wear - 0.5) * 0.07) * Basis(Vector3.RIGHT, (wear - 0.3) * 0.05)
	var post := Builder.new(self, Transform3D(Basis.looking_at(travel) * lean, at))
	post.reach = 260.0
	var tall := 0.42 * rows.size() + 0.24
	for x: float in [-1.35, 1.35]:
		post.box(Vector3(0.11, 1.9 + tall, 0.11), Vector3(x, (1.5 + tall) * 0.5, 0), "rust")
	post.box(Vector3(4.0, tall, 0.05), Vector3(0, 1.45 + tall * 0.5, 0.09), "rust", false)
	post.box(Vector3(3.94, tall - 0.06, 0.052), Vector3(0, 1.45 + tall * 0.5, 0.093), "chrome" if wear > 2.0 else "paint_cream", false)
	post.box(Vector3(3.86, tall - 0.14, 0.054), Vector3(0, 1.45 + tall * 0.5, 0.096), "paint_green", false)
	# Ferrugem que escorre dos parafusos.
	for k in range(4):
		var x := -1.35 if k % 2 == 0 else 1.35
		post.box(Vector3(0.05 + 0.04 * k * wear, 0.16 + 0.1 * k * wear, 0.056), Vector3(x + 0.08 * wear, 1.52 + tall * (0.25 + 0.5 * float(k / 2)), 0.0975), "rust", false)
	for r in range(rows.size()):
		var label := post.text(rows[r], Vector3(-1.78, 1.45 + tall - 0.33 - r * 0.42, 0.13), 0.0, 44 if r > 0 else 50, Color("#cfcbb9") if r > 0 else Color("#d8b878"))
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	return post.finish()


func _markers(points: PackedVector3Array) -> void:
	var every := 125
	for i in range(every, points.size() - 60, every):
		var along := ((points[i + 1] - points[i - 1]) * Vector3(1, 0, 1)).normalized()
		var at := points[i] + along.cross(Vector3.UP) * 4.7
		at.y = World.height_at(at.x, at.z)
		var post := Builder.new(self, Transform3D(Basis.looking_at(along), at))
		post.reach = 120.0
		post.box(Vector3(0.36, 1.0, 0.14), Vector3(0, 0.45, 0), "concrete", false)
		post.text("km\n%s" % ("%.1f" % (i * 4.0 / 1000.0)).replace(".", ","), Vector3(0, 0.68, 0.075), 0.0, 34, Color("#24221d"))
		post.finish()
