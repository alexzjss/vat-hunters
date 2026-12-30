## A pista de perto: uma fita por trecho de 80 m sobre o terreno, com tinta, trincas,
## trilhos e poças. De longe quem mostra a estrada é o próprio chão.
extends Node3D

const World := preload("res://scripts/world/world_data.gd")
const Art := preload("res://scripts/world/art.gd")
const PIECE := 20
const VIEW := 330.0
const ACROSS: Array[float] = [-3.7, -2.0, 0.0, 2.0, 3.7]


func build() -> void:
	var skin := ShaderMaterial.new()
	skin.shader = preload("res://shaders/world_road.gdshader")
	for entry: Array in [["asphalt", "world_asphalt"], ["dirt", "ground"]]:
		skin.set_shader_parameter(entry[0] + "_tex", Art.map(entry[1]))
		skin.set_shader_parameter(entry[0] + "_nor", Art.map(entry[1], "normal"))
	for road: Dictionary in World.roads:
		var points: PackedVector3Array = road.points
		for start in range(0, points.size() - 1, PIECE):
			var node := MeshInstance3D.new()
			node.mesh = _strip(road, start, mini(start + PIECE, points.size() - 1))
			node.material_override = skin
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			node.visibility_range_end = VIEW
			node.sorting_offset = 1.0
			add_child(node)


func _strip(road: Dictionary, first: int, last: int) -> ArrayMesh:
	var points: PackedVector3Array = road.points
	# O asfalto coberto de neve continua asfalto por baixo.
	var paved: bool = (road.surface as String).contains("a")
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows := 0
	var steps := (last - first) * 2
	for k in range(steps + 1):
		var t := first + k * 0.5
		var i := mini(int(t), points.size() - 2)
		var at := points[i].lerp(points[i + 1], t - i)
		var before := points[maxi(i - 1, 0)]
		var after := points[mini(i + 2, points.size() - 1)]
		var along := ((points[i + 1] - before).lerp(after - points[i], t - i) * Vector3(1, 0, 1)).normalized()
		var side := along.cross(Vector3.UP)
		var bridge: bool = road.bridge[i] == "1" or road.bridge[i + 1] == "1" or road.bridge[maxi(0, i - 3)] == "1" or road.bridge[mini(points.size() - 1, i + 4)] == "1"
		for x in ACROSS:
			var p := at + side * x
			var ground := World.height_at(p.x, p.z)
			# Sobre a ponte a fita segue o tabuleiro, não o leito do rio.
			p.y = (at.y + 0.05) if bridge else ground + 0.015
			tool.set_normal(Vector3.UP if bridge else World.normal_at(p.x, p.z))
			tool.set_tangent(Plane(1, 0, 0, 1))
			tool.set_uv(Vector2(x, t * 4.0))
			tool.set_color(Color(1.0 if paved else 0.0, World.snow_at(p.x, p.z), 0))
			tool.add_vertex(p)
		rows += 1
	var width := ACROSS.size()
	for r in range(rows - 1):
		for c in range(width - 1):
			var a := r * width + c
			for index: int in [a, a + width, a + 1, a + 1, a + width, a + width + 1]:
				tool.add_index(index)
	return tool.commit()
