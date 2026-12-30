## Rio, represa, mar e as pontes por cima.
extends Node3D

const World := preload("res://scripts/world/world_data.gd")
const Blocks := preload("res://scripts/world/blocks.gd")
const DECK_HALF := 4.0


func build() -> void:
	var skin := StandardMaterial3D.new()
	skin.albedo_color = Color(0.045, 0.075, 0.085, 0.93)
	skin.roughness = 0.08
	skin.metallic_specular = 0.7
	skin.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	skin.cull_mode = BaseMaterial3D.CULL_DISABLED
	var first := int(World.lake.first)
	var last := int(World.lake.last)
	_ribbon(World.river.slice(0, first + 1), 14.5, -0.15, skin)
	_ribbon(World.river.slice(last, World.river.size()), 14.5, -0.15, skin)
	var lake := World.river.slice(first, last + 1)
	for i in range(lake.size()):
		lake[i].y = World.lake.level
	_ribbon(lake, 74.0, 0.0, skin)
	var sea := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(6000, 9000)
	sea.mesh = plane
	sea.material_override = skin
	sea.position = Vector3(3900, World.SEA_LEVEL, 0)
	add_child(sea)
	_dam(World.river[last], World.river[last] - World.river[last - 4], World.lake.level)
	for road: Dictionary in World.roads:
		var start := -1
		for i in range((road.bridge as String).length() + 1):
			var over: bool = i < (road.bridge as String).length() and road.bridge[i] == "1"
			if over and start < 0:
				start = i
			elif not over and start >= 0:
				_bridge((road.points as PackedVector3Array).slice(maxi(0, start - 4), i + 4), road.surface[start])
				start = -1


func _ribbon(points: PackedVector3Array, half: float, lift: float, skin: Material) -> void:
	if points.size() < 2:
		return
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_normal(Vector3.UP)
	for i in range(points.size()):
		var side := _side(points, i) * half
		tool.add_vertex(points[i] - side + Vector3(0, lift, 0))
		tool.add_vertex(points[i] + side + Vector3(0, lift, 0))
	for i in range(points.size() - 1):
		for k: int in [0, 1, 2, 1, 3, 2]:
			tool.add_index(i * 2 + k)
	var node := MeshInstance3D.new()
	node.mesh = tool.commit()
	node.material_override = skin
	add_child(node)


static func _side(points: PackedVector3Array, i: int) -> Vector3:
	var along := (points[mini(i + 1, points.size() - 1)] - points[maxi(i - 1, 0)]) * Vector3(1, 0, 1)
	return along.normalized().cross(Vector3.UP)


func _dam(at: Vector3, along: Vector3, level: float) -> void:
	var wall := Node3D.new()
	wall.position = Vector3(at.x, level, at.z)
	wall.basis = Basis.looking_at((along * Vector3(1, 0, 1)).normalized())
	add_child(wall)
	Blocks.box(wall, Vector3(170, 34, 6), Vector3(0, -15.2, 0), Color("#5c5b57"))
	Blocks.box(wall, Vector3(170, 1.0, 0.3), Vector3(0, 2.2, 2.3), Color("#3b3b3a"))
	Blocks.box(wall, Vector3(5, 5, 5), Vector3(24, 4.0, 0), Color("#4b4843"))


func _bridge(points: PackedVector3Array, surface: String) -> void:
	var faces := PackedVector3Array()
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(points.size() - 1):
		var a := points[i] + Vector3(0, 0.03, 0)
		var b := points[i + 1] + Vector3(0, 0.03, 0)
		var sa := _side(points, i) * DECK_HALF
		var sb := _side(points, i + 1) * DECK_HALF
		var under := Vector3(0, -0.7, 0)
		for quad: Array in [[a - sa, a + sa, b - sb, b + sb], [a + sa, a + sa + under, b + sb, b + sb + under], [a - sa + under, a - sa, b - sb + under, b - sb]]:
			for k: int in [0, 1, 2, 1, 3, 2]:
				faces.append(quad[k])
				tool.add_vertex(quad[k])
		for side: float in [-1.0, 1.0]:
			var p := a.lerp(b, 0.5) + sa * side * 0.96
			var rail := Node3D.new()
			rail.position = p
			rail.basis = Basis.looking_at(b - a)
			add_child(rail)
			Blocks.box(rail, Vector3(0.16, 0.22, a.distance_to(b) + 0.1), Vector3(0, 0.85, 0), Color("#5e564a"))
			if i % 2 == 0:
				Blocks.box(rail, Vector3(0.2, 1.0, 0.2), Vector3(0, 0.45, 0), Color("#4c453b"), false)
	tool.generate_normals()
	var deck := MeshInstance3D.new()
	deck.mesh = tool.commit()
	deck.material_override = Blocks.skin(Color("#2c2d2f") if surface == "a" else Color("#5a4631"))
	add_child(deck)
	var shape := ConcavePolygonShape3D.new()
	shape.backface_collision = true
	shape.set_faces(faces)
	var body := StaticBody3D.new()
	body.collision_mask = 0
	var holder := CollisionShape3D.new()
	holder.shape = shape
	body.add_child(holder)
	add_child(body)
