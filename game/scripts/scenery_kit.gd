## Malhas de cenário usadas por mais de um mapa.
extends RefCounted


## Caixa de cantos arredondados e superfície irregular (colchão, travesseiro).
static func soft_box(size: Vector3, sag: float, seed_value: int) -> ArrayMesh:
	var noise := FastNoiseLite.new()
	noise.seed = seed_value
	noise.frequency = 2.6
	var half := size / 2.0
	var round_by := minf(half.y, 0.09)
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cuts := 18
	for axis in range(3):
		for side: float in [-1.0, 1.0]:
			var grid: Array[Vector3] = []
			for j in range(cuts + 1):
				for i in range(cuts + 1):
					var p := Vector3.ZERO
					p[axis] = side * half[axis]
					p[(axis + 1) % 3] = lerpf(-1.0, 1.0, float(i) / cuts) * half[(axis + 1) % 3]
					p[(axis + 2) % 3] = lerpf(-1.0, 1.0, float(j) / cuts) * half[(axis + 2) % 3]
					var core := p.clamp(-half + Vector3.ONE * round_by, half - Vector3.ONE * round_by)
					p = core + (p - core).normalized() * round_by
					var middle := (1.0 - pow(p.x / half.x, 2.0)) * (1.0 - pow(p.z / half.z, 2.0))
					p.y -= sag * maxf(0.0, middle) * (1.0 if p.y > 0.0 else 0.3)
					p.y += noise.get_noise_3dv(p) * 0.018
					grid.append(p)
			for j in range(cuts):
				for i in range(cuts):
					var a := j * (cuts + 1) + i
					var quad: Array[int] = [a, a + 1, a + cuts + 2, a, a + cuts + 2, a + cuts + 1]
					if side < 0.0:
						quad.reverse()
					for index in quad:
						surface.add_vertex(grid[index])
	surface.index()
	surface.generate_normals()
	return surface.commit()


## Caixa com as quinas cortadas: seis faces recuadas, doze chanfros e oito cantos.
static func bevel_box(size: Vector3, bevel: float) -> ArrayMesh:
	var half := size / 2.0
	var cut := minf(bevel, minf(half.x, minf(half.y, half.z)) * 0.45)
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Ponto de um canto (sinais em `corner`) que encosta na face do eixo `axis`.
	var point := func(corner: Vector3, axis: int) -> Vector3:
		var p := corner * (half - Vector3.ONE * cut)
		p[axis] = corner[axis] * half[axis]
		return p
	var face := func(points: Array, normal: Vector3) -> void:
		for i in range(1, points.size() - 1):
			var tri: Array = [points[0], points[i], points[i + 1]]
			# Na Godot a face de fora gira no sentido horário.
			if (tri[1] - tri[0]).cross(tri[2] - tri[0]).dot(normal) > 0.0:
				tri = [tri[0], tri[2], tri[1]]
			for vertex: Vector3 in tri:
				surface.set_normal(normal)
				surface.add_vertex(vertex)
	for axis in range(3):
		var u := (axis + 1) % 3
		var v := (axis + 2) % 3
		for side: float in [-1.0, 1.0]:
			var quad: Array = []
			for pair: Array in [[-1.0, -1.0], [1.0, -1.0], [1.0, 1.0], [-1.0, 1.0]]:
				var corner := Vector3.ZERO
				corner[axis] = side
				corner[u] = pair[0]
				corner[v] = pair[1]
				quad.append(point.call(corner, axis))
			var normal := Vector3.ZERO
			normal[axis] = side
			face.call(quad, normal)
		# Chanfros ao longo de `axis`, entre as faces u e v.
		for su: float in [-1.0, 1.0]:
			for sv: float in [-1.0, 1.0]:
				var low := Vector3.ZERO
				low[axis] = -1.0
				low[u] = su
				low[v] = sv
				var high := low
				high[axis] = 1.0
				var normal := Vector3.ZERO
				normal[u] = su
				normal[v] = sv
				face.call([point.call(low, u), point.call(high, u), point.call(high, v), point.call(low, v)], normal.normalized())
	for x: float in [-1.0, 1.0]:
		for y: float in [-1.0, 1.0]:
			for z: float in [-1.0, 1.0]:
				var corner := Vector3(x, y, z)
				face.call([point.call(corner, 0), point.call(corner, 1), point.call(corner, 2)], corner.normalized())
	return surface.commit()
