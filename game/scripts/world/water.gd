## Rio, represa, mar e as pontes por cima.
extends Node3D

const World := preload("res://scripts/world/world_data.gd")
const Art := preload("res://scripts/world/art.gd")
const Builder := preload("res://scripts/world/builder.gd")
const DECK_HALF := 4.0


func build() -> void:
	var skin := _skin(Vector2(0.0, 0.035), 0.3)
	var first := int(World.lake.first)
	var last := int(World.lake.last)
	_ribbon(World.river.slice(0, first + 1), 14.5, -0.15, skin)
	_ribbon(World.river.slice(last, World.river.size()), 14.5, -0.15, skin)
	var lake := World.river.slice(first, last + 1)
	for i in range(lake.size()):
		lake[i].y = World.lake.level
	_ribbon(lake, 74.0, 0.0, _skin(Vector2(0.004, 0.006), 0.16))
	var sea := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(6000, 9000)
	sea.mesh = plane
	sea.material_override = _skin(Vector2(0.012, 0.02), 0.6)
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


func _skin(flow: Vector2, choppy: float) -> ShaderMaterial:
	var skin := ShaderMaterial.new()
	skin.shader = preload("res://shaders/world_water.gdshader")
	skin.set_shader_parameter("ripple", Art.map("world_snow", "normal"))
	skin.set_shader_parameter("flow", flow)
	skin.set_shader_parameter("choppy", choppy)
	return skin


func _ribbon(points: PackedVector3Array, half: float, lift: float, skin: Material) -> void:
	if points.size() < 2:
		return
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_normal(Vector3.UP)
	for i in range(points.size()):
		var side := _side(points, i) * half
		tool.set_tangent(Plane(1, 0, 0, 1))
		tool.set_uv(Vector2(-half + 0.001, i * 4.0))
		tool.add_vertex(points[i] - side + Vector3(0, lift, 0))
		tool.set_uv(Vector2(half, i * 4.0))
		tool.add_vertex(points[i] + side + Vector3(0, lift, 0))
	for i in range(points.size() - 1):
		for k: int in [0, 2, 1, 1, 2, 3]:
			tool.add_index(i * 2 + k)
	var node := MeshInstance3D.new()
	node.mesh = tool.commit()
	node.material_override = skin
	add_child(node)


static func _side(points: PackedVector3Array, i: int) -> Vector3:
	var along := (points[mini(i + 1, points.size() - 1)] - points[maxi(i - 1, 0)]) * Vector3(1, 0, 1)
	return along.normalized().cross(Vector3.UP)


func _dam(at: Vector3, along: Vector3, level: float) -> void:
	var wall := Builder.new(self, Transform3D(Basis.looking_at((along * Vector3(1, 0, 1)).normalized()), Vector3(at.x, level, at.z)))
	wall.reach = 1500.0
	wall.box(Vector3(170, 34, 6), Vector3(0, -15.2, 0), "concrete_dark")
	for i in range(18):
		var x := -80.0 + i * 9.4
		# Contrafortes do lado seco (-Z é rio abaixo) e guarda-corpo.
		wall.box(Vector3(1.4, 30, 3.4), Vector3(x, -14.5, -4.2), "concrete", false, Vector3(-0.1, 0, 0))
	for side: float in [-1.0, 1.0]:
		wall.box(Vector3(170, 0.9, 0.22), Vector3(0, 2.25, side * 2.8), "concrete")
	for x: float in [-30.0, 6.0]:
		wall.box(Vector3(5, 0.5, 1.6), Vector3(x, -2.0, -3.6), "rust", false)
		wall.box(Vector3(3.4, 3.4, 0.5), Vector3(x, -4.0, -3.3), "rust", false)
	# Casa de máquinas, com a porta para a passarela.
	wall.box(Vector3(6, 3.6, 5), Vector3(24, 3.6, 0), "concrete", true)
	wall.box(Vector3(6.5, 0.25, 5.5), Vector3(24, 5.5, 0), "concrete_dark", false)
	for z: float in [-2.55, 2.55]:
		wall.box(Vector3(1.5, 0.9, 0.06), Vector3(24, 4.2, z), "glass", false)
	wall.box(Vector3(0.08, 2.1, 1.0), Vector3(20.97, 2.9, 0), "rust", false)
	wall.finish()


func _bridge(points: PackedVector3Array, surface: String) -> void:
	var paved := surface == "a"
	var deck := Builder.new(self)
	deck.reach = 700.0
	var faces := PackedVector3Array()
	for i in range(points.size() - 1):
		var a := points[i] + Vector3(0, 0.02, 0)
		var b := points[i + 1] + Vector3(0, 0.02, 0)
		var sa := _side(points, i) * DECK_HALF
		var sb := _side(points, i + 1) * DECK_HALF
		for triangle: Vector3 in [a - sa, b - sb, a + sa, a + sa, b - sb, b + sb]:
			faces.append(triangle)
		var middle := a.lerp(b, 0.5)
		var pose := Basis.looking_at(b - a).get_euler()
		var long := a.distance_to(b) + 0.08
		if paved:
			deck.box(Vector3(DECK_HALF * 2.0, 0.6, long), middle - Vector3(0, 0.31, 0), "concrete_dark", false, pose)
		else:
			for k in range(8):
				var at := a.lerp(b, (k + 0.5) / 8.0)
				deck.box(Vector3(DECK_HALF * 2.0 + 0.1 * sin(k * 2.7 + i), 0.12, long / 8.0 - 0.04), at - Vector3(0, 0.07, 0), "planks", false, pose)
			for x: float in [-2.6, 0.0, 2.6]:
				deck.box(Vector3(0.34, 0.5, long), middle + sa.normalized() * x - Vector3(0, 0.4, 0), "wood_dark", false, pose)
		for side: float in [-1.0, 1.0]:
			var edge := middle + sa.lerp(sb, 0.5) * side * 0.955
			var wood := "concrete" if paved else "wood_dark"
			deck.box(Vector3(0.2, 0.2, long), edge + Vector3(0, 0.95, 0), wood, false, pose)
			deck.box(Vector3(0.12, 0.16, long), edge + Vector3(0, 0.5, 0), wood, false, pose)
			deck.box(Vector3(0.24, 1.1, 0.24), edge + Vector3(0, 0.45, 0), wood, false, pose)
			deck.block(Vector3(0.24, 1.2, long), Transform3D(Basis.from_euler(pose), edge + Vector3(0, 0.55, 0)))
		if i % 4 == 2:
			for side: float in [-1.0, 1.0]:
				var foot := middle + sa * side * 0.7
				var drop := foot.y - World.height_at(foot.x, foot.z) + 1.0
				if drop > 1.4:
					deck.box(Vector3(0.6, drop, 0.6), foot - Vector3(0, drop * 0.5 + 0.3, 0), "concrete" if paved else "wood_dark", true)
	deck.mesh_solid(faces)
	deck.finish()
