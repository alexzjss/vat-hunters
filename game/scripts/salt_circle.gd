extends MultiMeshInstance3D
## Anel de sal grosso no chão, assentado no relevo.

const GRAINS := 520


func setup(center: Vector3, radius: float, height: Callable) -> void:
	var grain := BoxMesh.new()
	grain.size = Vector3(0.028, 0.016, 0.022)
	var salt := StandardMaterial3D.new()
	salt.albedo_color = Color("#d9d8d0")
	salt.roughness = 0.75
	# Um brilho mínimo para o anel ser lido no escuro, sem virar neon.
	salt.emission_enabled = true
	salt.emission = Color("#8a8e92")
	salt.emission_energy_multiplier = 0.18
	grain.material = salt
	var ring := MultiMesh.new()
	ring.transform_format = MultiMesh.TRANSFORM_3D
	ring.mesh = grain
	ring.instance_count = GRAINS
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in range(GRAINS):
		var angle := TAU * i / GRAINS
		var reach := radius + rng.randf_range(-0.05, 0.05)
		var at := Vector3(center.x + cos(angle) * reach, 0, center.z + sin(angle) * reach)
		at.y = float(height.call(at.x, at.z)) + 0.02
		var basis := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.6, 1.5))
		ring.set_instance_transform(i, Transform3D(basis, at))
	multimesh = ring
