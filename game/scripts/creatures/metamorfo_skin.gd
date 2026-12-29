## Pele largada onde ele trocou de rosto. Fresca, é úmida; vai secando e some.
extends Node3D

const LIFE := 90.0

var age := 0.0
var _material := StandardMaterial3D.new()


func _ready() -> void:
	_material.albedo_color = Color("#6e483f")
	_material.roughness = 0.12
	_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	_material.vertex_color_use_as_albedo = true
	var rng := RandomNumberGenerator.new()
	rng.seed = int(position.x * 71.0) ^ int(position.z * 137.0)
	var noise := FastNoiseLite.new()
	noise.seed = rng.randi()
	noise.frequency = 3.0
	var fold := MeshInstance3D.new()
	fold.mesh = _sheet(noise)
	fold.material_override = _material
	add_child(fold)


## Um pano de pele amarrotado no chão: borda rasgada, dobras e furos.
func _sheet(noise: FastNoiseLite) -> ArrayMesh:
	const STEPS := 22
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var point := func(i: int, j: int) -> void:
		var uv := Vector2(i, j) / STEPS * 2.0 - Vector2.ONE
		var at := Vector2(uv.x * 0.55, uv.y * 0.34)
		var ridge := absf(noise.get_noise_2d(at.x, at.y * 2.2))
		var edge := 1.0 - uv.length() - noise.get_noise_2d(at.y * 1.7, at.x) * 0.5
		var tone := 0.65 + ridge * 1.1
		surface.set_color(Color(tone, tone, tone, clampf(edge * 4.0, 0.0, 0.94)))
		surface.add_vertex(Vector3(at.x, 0.008 + ridge * 0.09 * clampf(edge * 2.0, 0.0, 1.0), at.y))
	for i in range(STEPS):
		for j in range(STEPS):
			for corner: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				point.call(i + corner.x, j + corner.y)
	surface.generate_normals()
	return surface.commit()


func _process(delta: float) -> void:
	age += delta
	var dry := clampf(age / LIFE, 0.0, 1.0)
	_material.roughness = lerpf(0.12, 0.85, dry)
	_material.albedo_color.a = 1.0 - smoothstep(0.75, 1.0, dry)
	if age >= LIFE:
		queue_free()
