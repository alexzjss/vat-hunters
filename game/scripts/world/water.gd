## Rio, represa, mar e as pontes por cima.
extends Node3D

const World := preload("res://scripts/world/world_data.gd")
const Art := preload("res://scripts/world/art.gd")
const Builder := preload("res://scripts/world/builder.gd")
const DECK_HALF := 4.0
## Na barragem, em metros pelo eixo dela: a subida da margem e a comporta que se alcança.
const ACCESS := 72.0
const GATE := 40.0


## Pontos que os casos podem usar: nome -> Transform3D.
var marks: Dictionary = {}
var sea: MeshInstance3D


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
	sea = MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(6000, 9000)
	sea.mesh = plane
	sea.material_override = _skin(Vector2(0.012, 0.02), 0.6)
	sea.position = Vector3(3900, World.SEA_LEVEL, 0)
	add_child(sea)
	# Um mundo novo começa com a água do mapa, não com a da partida anterior.
	for entry: Dictionary in World.layout.get("ponds", []):
		World.ponds[entry.id].level = float(entry.level)
		_pond(entry.id)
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


func _pond(id: String) -> void:
	# Um pouco além do desenho: a borda fica escondida no barranco.
	var shape: PackedVector2Array = Geometry2D.offset_polygon(World.ponds[id].surface, 2.0)[0]
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var order := Geometry2D.triangulate_polygon(shape)
	for i in range(0, order.size(), 3):
		var a := shape[order[i]]
		var b := shape[order[i + 1]]
		var c := shape[order[i + 2]]
		# Virado para cima, seja qual for o sentido do desenho.
		for p: Vector2 in ([a, b, c] if (b - a).cross(c - a) > 0.0 else [a, c, b]):
			tool.set_normal(Vector3.UP)
			tool.set_tangent(Plane(1, 0, 0, 1))
			tool.set_uv(p)
			tool.add_vertex(Vector3(p.x, 0, p.y))
	var node := MeshInstance3D.new()
	node.name = "pond_" + id
	node.mesh = tool.commit()
	node.material_override = _skin(Vector2(0.003, 0.004), 0.12)
	add_child(node)
	set_level(id, World.ponds[id].level)


func set_level(id: String, level: float) -> void:
	World.ponds[id].level = level
	if World.ponds[id].tide:
		World.sea_level = maxf(World.SEA_LEVEL, level - 0.02)
		sea.position.y = World.sea_level
	var node := get_node("pond_" + id) as Node3D
	node.visible = level > -1000.0
	node.position.y = level if node.visible else 0.0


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
	wall.box(Vector3(170, 0.9, 0.22), Vector3(0, 2.25, -2.8), "concrete")
	# Do lado do lago o guarda-corpo abre em ACCESS, com dois degraus para a margem.
	wall.box(Vector3(85 + ACCESS - 1.1, 0.9, 0.22), Vector3((ACCESS - 1.1 - 85) * 0.5, 2.25, 2.8), "concrete")
	wall.box(Vector3(85 - ACCESS - 1.1, 0.9, 0.22), Vector3((ACCESS + 1.1 + 85) * 0.5, 2.25, 2.8), "concrete")
	for i in range(2):
		wall.box(Vector3(2.2, 0.8, 0.5), Vector3(ACCESS, 1.2 - i * 0.2, 3.25 + i * 0.5), "concrete", false)
	# Quem sobe pisa numa rampa: a quina de um degrau barra a pessoa.
	var slope := Basis(Vector3.RIGHT, atan2(0.66, 1.75))
	wall.block(Vector3(2.2, 0.3, 1.95), Transform3D(slope, Vector3(ACCESS, 1.48, 3.72) - slope.y * 0.15))
	for x: float in [-30.0, GATE]:
		wall.box(Vector3(5, 0.5, 1.6), Vector3(x, -2.0, -3.6), "rust", false)
		wall.box(Vector3(3.4, 3.4, 0.5), Vector3(x, -4.0, -3.3), "rust", false)
	# Casa de máquinas, com a porta para a passarela.
	wall.box(Vector3(6, 3.6, 5), Vector3(24, 3.6, 0), "concrete", true)
	wall.box(Vector3(6.5, 0.25, 5.5), Vector3(24, 5.5, 0), "concrete_dark", false)
	for z: float in [-2.55, 2.55]:
		wall.box(Vector3(1.5, 0.9, 0.06), Vector3(24, 4.2, z), "glass", false)
	wall.box(Vector3(0.08, 2.1, 1.0), Vector3(20.97, 2.9, 0), "rust", false)
	marks["represa_volante"] = wall.root.global_transform * Transform3D(Basis.IDENTITY, Vector3(GATE, 1.8, -2.3))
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
