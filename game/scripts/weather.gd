extends RefCounted

## Clima de fora, igual em todos os casos: névoa baixa que encara a câmera.

const MistShader := preload("res://shaders/weather_mist.gdshader")



## Véus de névoa espalhados numa área (x, z), fora de um corredor central.
static func mist(parent: Node3D, area: Rect2, count: int, height: Callable, tint: Color, seed_value: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	for i in range(count):
		var x := rng.randf_range(area.position.x, area.end.x)
		var z := rng.randf_range(area.position.y, area.end.y)
		var quad := QuadMesh.new()
		quad.size = Vector2(rng.randf_range(9.0, 15.0), rng.randf_range(1.6, 2.6))
		var material := ShaderMaterial.new()
		material.shader = MistShader
		material.set_shader_parameter("strength", rng.randf_range(0.34, 0.5))
		material.set_shader_parameter("seed", rng.randf() * 20.0)
		material.set_shader_parameter("tint", tint)
		var card := MeshInstance3D.new()
		card.mesh = quad
		card.material_override = material
		card.position = Vector3(x, float(height.call(x, z)) + quad.size.y * 0.35, z)
		card.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(card)


static func flat(_x: float, _z: float) -> float:
	return 0.0
