## Placas: em cada cruzamento, uma por estrada que chega, com o que há em cada
## direção; e marcos de quilômetro.
extends Node3D

const World := preload("res://scripts/world/world_data.gd")
const Blocks := preload("res://scripts/world/blocks.gd")
const GREEN := Color("#1c4a35")
const NAMES := {"J": "Encruzilhada Sul"}


static func node_name(id: String) -> String:
	for place: Dictionary in World.layout.places:
		if place.id == id:
			return place.name
	return NAMES.get(id, id)


func build() -> void:
	var arms := {}
	for road: Dictionary in World.roads:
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
	var travel := ((line[i - 1] - line[i + 1]) * Vector3(1, 0, 1)).normalized()
	var right := travel.cross(Vector3.UP)
	var post := Node3D.new()
	post.position = line[i] + right * 5.6
	post.position.y = World.height_at(post.position.x, post.position.z)
	# O texto do Label3D olha para +Z: de frente para quem chega.
	post.basis = Basis.looking_at(travel)
	add_child(post)
	var rows: Array[String] = [node_name(node).to_upper()]
	for other: Dictionary in all:
		if other == arm:
			continue
		var way: Vector3 = ((other.out[mini(12, other.out.size() - 1)] - other.out[0]) * Vector3(1, 0, 1)).normalized()
		var angle := travel.signed_angle_to(way, Vector3.UP)
		var arrow := "↑" if absf(angle) < 0.6 else ("←" if angle > 0.0 else "→")
		rows.append("%s %s  %s km" % [arrow, node_name(other.to), ("%.1f" % other.km).replace(".", ",")])
	var tall := 0.42 * rows.size() + 0.2
	for x: float in [-1.3, 1.3]:
		Blocks.box(post, Vector3(0.1, 1.5 + tall, 0.1), Vector3(x, (1.5 + tall) * 0.5, 0), Color("#6a665e"))
	Blocks.box(post, Vector3(3.9, tall, 0.06), Vector3(0, 1.45 + tall * 0.5, 0.08), GREEN, false)
	for r in range(rows.size()):
		var label := Blocks.text(post, rows[r], Vector3(-1.8, 1.45 + tall - 0.32 - r * 0.42, 0.13), 44 if r > 0 else 50, Color("#ece7d6") if r > 0 else Color("#e8c987"))
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT


func _markers(points: PackedVector3Array) -> void:
	var every := 125
	for i in range(every, points.size() - 60, every):
		var along := ((points[i + 1] - points[i - 1]) * Vector3(1, 0, 1)).normalized()
		var post := Node3D.new()
		post.position = points[i] + along.cross(Vector3.UP) * 4.7
		post.position.y = World.height_at(post.position.x, post.position.z)
		post.basis = Basis.looking_at(along)
		add_child(post)
		Blocks.box(post, Vector3(0.34, 0.9, 0.12), Vector3(0, 0.45, 0), Color("#8d8a80"), false)
		Blocks.text(post, "km\n%s" % ("%.1f" % (i * 4.0 / 1000.0)).replace(".", ","), Vector3(0, 0.62, 0.07), 34, Color("#1d1b18"))
