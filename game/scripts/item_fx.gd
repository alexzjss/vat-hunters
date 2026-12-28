## Efeitos visuais dos itens: fumaça, pó, faíscas, sal, gasolina e objetos soltos.
## Só apresentação: nada aqui altera regras, colisão ou estado de rede.
extends RefCounted

const Atmosphere := preload("res://scripts/farm_atmosphere.gd")
const ItemAudio := preload("res://scripts/item_audio.gd")


## Nuvem curta de partículas macias (fumaça, pó de sal ou de giz).
static func puff(parent: Node3D, at: Vector3, color: Color, size: float, amount: int,
		velocity: Vector3, lifetime := 0.9, layer := 1) -> CPUParticles3D:
	var particles := CPUParticles3D.new()
	particles.position = at
	particles.amount = amount
	particles.lifetime = lifetime
	particles.one_shot = true
	particles.explosiveness = 0.7
	particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	particles.emission_sphere_radius = size * 0.35
	particles.direction = velocity.normalized() if not velocity.is_zero_approx() else Vector3.UP
	particles.spread = 42.0
	particles.gravity = Vector3(0, 0.12, 0)
	particles.damping_min = 1.2
	particles.damping_max = 2.4
	particles.initial_velocity_min = velocity.length() * 0.35
	particles.initial_velocity_max = velocity.length()
	particles.scale_amount_min = 0.5
	particles.scale_amount_max = 1.25
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.12, 1.0])
	fade.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, color.a), Color(1, 1, 1, 0)])
	particles.color_ramp = fade
	particles.mesh = _card(Vector2(size, size), Color(color, 1.0), 0.6)
	return _emit(parent, particles, layer)


static func _card(size: Vector2, tint: Color, opacity: float) -> QuadMesh:
	var card: QuadMesh = Atmosphere._soft_card(size, tint, opacity)
	# Sem isto, partículas ainda não emitidas (escala zero) aparecem como uma bola preta.
	(card.material as StandardMaterial3D).billboard_keep_scale = true
	return card


## Grãos, gotas ou faíscas com gravidade.
static func spray(parent: Node3D, at: Vector3, color: Color, size: float, amount: int,
		velocity: Vector3, duration := 0.5, spread := 16.0, glow := false, layer := 1) -> CPUParticles3D:
	var particles := CPUParticles3D.new()
	particles.position = at
	particles.amount = amount
	particles.lifetime = duration
	particles.one_shot = true
	particles.explosiveness = 0.9 if glow else 0.15
	particles.direction = velocity.normalized()
	particles.spread = spread
	particles.gravity = Vector3(0, -5.5, 0)
	particles.initial_velocity_min = velocity.length() * 0.7
	particles.initial_velocity_max = velocity.length() * 1.2
	particles.local_coords = false
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.7
	if glow:
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.emission_enabled = true
		material.emission = color
		material.emission_energy_multiplier = 2.5
	var grain := SphereMesh.new()
	grain.radius = size * 0.5
	grain.height = size
	grain.radial_segments = 5
	grain.rings = 3
	grain.material = material
	particles.mesh = grain
	return _emit(parent, particles, layer)


static func _emit(parent: Node3D, particles: CPUParticles3D, layer: int) -> CPUParticles3D:
	particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	particles.layers = layer
	particles.finished.connect(particles.queue_free)
	parent.add_child(particles)
	particles.emitting = true
	return particles


## Peça solta (cartucho, tampa) que voa em arco e some.
static func toss(parent: Node3D, at: Vector3, color: Color, radius: float, length: float,
		velocity: Vector3, layer := 2) -> MeshInstance3D:
	var piece := MeshInstance3D.new()
	var tube := CylinderMesh.new()
	tube.top_radius = radius
	tube.bottom_radius = radius
	tube.height = length
	tube.radial_segments = 10
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.55
	material.metallic = 0.25
	tube.material = material
	piece.mesh = tube
	piece.layers = layer
	piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	piece.position = at
	parent.add_child(piece)
	var flight := piece.create_tween()
	flight.tween_method(func(time: float) -> void:
		piece.position = at + velocity * time + Vector3.DOWN * 4.9 * time * time
		piece.rotation = Vector3(time * 14.0, 0.0, time * 9.0), 0.0, 0.55, 0.55)
	flight.tween_callback(piece.queue_free)
	return piece


## Grãos de sal espalhados sobre a cova.
static func salt_scatter(parent: Node3D, center: Vector3, half := Vector2(0.42, 0.66)) -> MultiMeshInstance3D:
	var grain := BoxMesh.new()
	grain.size = Vector3(0.016, 0.008, 0.016)
	var material := StandardMaterial3D.new()
	material.albedo_color = Color("#dfe3e4")
	material.roughness = 0.35
	grain.material = material
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.mesh = grain
	multi.instance_count = 520
	var random := RandomNumberGenerator.new()
	random.seed = 1967
	for i in range(multi.instance_count):
		# Mais denso ao longo do arco do despejo.
		var along := random.randf_range(-1.0, 1.0)
		var at := Vector3(sin(along * 2.2) * half.x * 0.55 + random.randfn(0.0, half.x * 0.28),
			random.randf_range(0.0, 0.035), along * half.y + random.randfn(0.0, 0.07))
		var turn := Basis(Vector3.UP, random.randf() * TAU).scaled(Vector3.ONE * random.randf_range(0.6, 1.5))
		multi.set_instance_transform(i, Transform3D(turn, at))
	var salt := MultiMeshInstance3D.new()
	salt.name = "RitualSalt"
	salt.multimesh = multi
	salt.position = center
	salt.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(salt)
	return salt


## Poças escuras e brilhantes de gasolina sobre os ossos.
static func gas_stains(parent: Node3D, center: Vector3, half := Vector2(0.42, 0.66)) -> Node3D:
	var root := Node3D.new()
	root.name = "GasStains"
	root.position = center
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.09, 0.07, 0.03, 0.72)
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.metallic = 0.4
	material.roughness = 0.06
	var random := RandomNumberGenerator.new()
	random.seed = 1210
	for i in range(14):
		var disc := CylinderMesh.new()
		disc.top_radius = random.randf_range(0.04, 0.15)
		disc.bottom_radius = disc.top_radius
		disc.height = 0.004
		disc.radial_segments = 12
		disc.material = material
		var stain := MeshInstance3D.new()
		stain.mesh = disc
		stain.position = Vector3(random.randf_range(-half.x, half.x), 0.012 + i * 0.0006,
			random.randf_range(-half.y, half.y))
		stain.scale = Vector3(1.0, 1.0, random.randf_range(0.6, 1.7))
		stain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(stain)
	parent.add_child(root)
	return root


## Brasa escura sob as chamas, no lugar de um bloco laranja liso.
static func _char(ember: MeshInstance3D) -> void:
	var material := ember.material_override as StandardMaterial3D if ember != null else null
	if material == null:
		return
	material.albedo_color = Color("#1a0d08")
	material.emission = Color("#c2410c")
	material.emission_energy_multiplier = 0.35


## Línguas de fogo e fumaça persistentes sobre a cova.
static func ritual_fire(parent: Node3D, center: Vector3, half := Vector2(0.36, 0.58)) -> Node3D:
	var root := Node3D.new()
	root.name = "RitualFire"
	root.position = center
	var flames := _column(root, half, 130, 0.75, Vector2(0.24, 0.34), 0.95,
		PackedColorArray([Color(1.0, 0.86, 0.45, 0.0), Color(1.0, 0.62, 0.16, 0.85),
			Color(0.85, 0.2, 0.04, 0.55), Color(0.3, 0.02, 0.0, 0.0)]))
	(flames.mesh.material as StandardMaterial3D).blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_column(root, half, 16, 3.2, Vector2(0.55, 0.55), 0.7,
		PackedColorArray([Color(0.32, 0.29, 0.28, 0.0), Color(0.3, 0.27, 0.26, 0.11),
			Color(0.32, 0.32, 0.34, 0.07), Color(0.36, 0.36, 0.38, 0.0)])).position.y = 0.75
	parent.add_child(root)
	return root


static func _column(root: Node3D, half: Vector2, amount: int, lifetime: float, card: Vector2,
		speed: float, colors: PackedColorArray) -> CPUParticles3D:
	var particles := CPUParticles3D.new()
	particles.amount = amount
	particles.lifetime = lifetime
	particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	particles.emission_box_extents = Vector3(half.x, 0.02, half.y)
	particles.direction = Vector3.UP
	particles.spread = 12.0
	particles.gravity = Vector3(0, 0.6, 0)
	particles.initial_velocity_min = speed * 0.3
	particles.initial_velocity_max = speed
	particles.scale_amount_min = 0.55
	particles.scale_amount_max = 1.2
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.18, 0.6, 1.0])
	ramp.colors = colors
	particles.color_ramp = ramp
	particles.mesh = _card(card, Color.WHITE, 0.9)
	particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(particles)
	return particles


## Efeitos da cova conforme a etapa: sal (2) e gasolina seguida de ignição (3).
## `previous` é a etapa já mostrada; devolve a nova.
static func show_ritual(parent: Node3D, previous: int, stage: int, ember: Node3D, flame: OmniLight3D,
		salt_height := -0.06) -> int:
	if stage == previous or ember == null or flame == null:
		return stage
	var center := ember.position + Vector3.UP * salt_height
	# Uma ignição interrompida não pode deixar a chama apagada.
	if flame.has_meta(&"base_energy"):
		flame.light_energy = flame.get_meta(&"base_energy")
		ember.scale = Vector3.ONE
	for node_name in ["RitualSalt", "GasStains", "RitualFire"]:
		var old := parent.get_node_or_null(NodePath(node_name))
		if old != null and (stage < 2 or node_name != "RitualSalt"):
			parent.remove_child(old)
			old.queue_free()
	if stage >= 2 and parent.get_node_or_null(^"RitualSalt") == null:
		salt_scatter(parent, center)
		if stage == 2 and previous == 1:
			puff(parent, center + Vector3.UP * 0.1, Color(0.42, 0.45, 0.5, 0.18), 0.26, 14, Vector3.UP * 0.5, 1.2)
			ItemAudio.play_at(parent, "salt_pour", center, -2.0, 14.0)
	if stage == 3:
		gas_stains(parent, center)
		var fire := ritual_fire(parent, center)
		_char(ember as MeshInstance3D)
		if previous == 2:
			fire.visible = false
			# A luz e as brasas sobem depois do gesto de riscar o isqueiro.
			var energy := flame.light_energy
			flame.set_meta(&"base_energy", energy)
			flame.light_energy = 0.0
			ember.scale = Vector3(0.05, 0.05, 0.05)
			ItemAudio.play_at(parent, "gas_pour", center, -3.0, 14.0)
			# Tempos casados com o gesto em primeira pessoa (EquipmentView.play_ritual).
			ItemAudio.play_at(parent, "lighter_strike", center + Vector3.UP, -2.0, 12.0, 0.95, 0.45)
			ItemAudio.play_at(parent, "lighter_strike", center + Vector3.UP, -2.0, 12.0, 1.05, 0.6)
			ItemAudio.play_at(parent, "ignite", center, 4.0, 40.0, 1.0, 0.9)
			# O tween morre junto com o fogo se a cova for reiniciada.
			var rise := fire.create_tween()
			rise.tween_interval(0.9)
			rise.tween_callback(func() -> void:
				fire.visible = true
				for flames: CPUParticles3D in fire.get_children():
					flames.restart())
			rise.tween_property(flame, "light_energy", energy * 2.4, 0.16)
			rise.parallel().tween_property(ember, "scale", Vector3.ONE, 0.35)
			rise.tween_property(flame, "light_energy", energy, 1.1)
	return stage
