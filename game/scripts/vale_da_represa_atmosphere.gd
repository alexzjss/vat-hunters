extends Node3D

const Terrain := preload("res://scripts/vale_da_represa_terrain.gd")
const FarmAtmosphere := preload("res://scripts/farm_atmosphere.gd")
const NightSky := preload("res://shaders/pnw_night_sky.gdshader")


func build(panorama: Texture2D) -> void:
	var world := WorldEnvironment.new()
	var atmosphere := Environment.new()
	world.environment = atmosphere
	var forward := FarmAtmosphere.forward_effects()
	atmosphere.background_mode = Environment.BG_SKY
	atmosphere.background_energy_multiplier = 0.11
	var material := ShaderMaterial.new()
	material.shader = NightSky
	if panorama != null:
		material.set_shader_parameter(&"panorama", panorama)
		material.set_shader_parameter(&"has_panorama", true)
	material.set_shader_parameter(&"cloud_steps", 6 if forward else 8)
	atmosphere.sky = Sky.new()
	atmosphere.sky.process_mode = Sky.PROCESS_MODE_INCREMENTAL
	atmosphere.sky.radiance_size = Sky.RADIANCE_SIZE_128
	atmosphere.sky.sky_material = material
	atmosphere.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	atmosphere.ambient_light_color = Color("#587493")
	atmosphere.ambient_light_energy = 0.19
	atmosphere.tonemap_mode = Environment.TONE_MAPPER_ACES
	atmosphere.adjustment_enabled = true
	atmosphere.adjustment_saturation = 0.88
	atmosphere.fog_enabled = true
	atmosphere.fog_mode = Environment.FOG_MODE_DEPTH
	atmosphere.fog_light_color = Color("#304152")
	atmosphere.fog_light_energy = 0.72
	atmosphere.fog_density = 1.0
	atmosphere.fog_depth_begin = 10.0
	atmosphere.fog_depth_end = 68.0
	atmosphere.fog_depth_curve = 1.35
	atmosphere.fog_aerial_perspective = 0.48
	atmosphere.fog_height = 0.5
	atmosphere.fog_height_density = 0.12
	atmosphere.fog_sky_affect = 0.76
	if forward:
		get_viewport().msaa_3d = Viewport.MSAA_DISABLED
		get_viewport().use_taa = true
		atmosphere.volumetric_fog_enabled = true
		atmosphere.volumetric_fog_density = 0.016
		atmosphere.volumetric_fog_albedo = Color("#71869a")
		atmosphere.volumetric_fog_emission = Color("#0b121b")
		atmosphere.volumetric_fog_emission_energy = 0.31
		atmosphere.volumetric_fog_anisotropy = 0.66
		atmosphere.volumetric_fog_length = 42.0
		atmosphere.volumetric_fog_detail_spread = 2.0
		atmosphere.volumetric_fog_gi_inject = 0.0
		atmosphere.glow_enabled = true
		atmosphere.glow_normalized = true
		atmosphere.glow_intensity = 0.32
		atmosphere.glow_strength = 0.68
		atmosphere.glow_bloom = 0.075
		atmosphere.glow_hdr_threshold = 0.94
	add_child(world)
	var moon := DirectionalLight3D.new()
	moon.rotation_degrees = Vector3(-31, -43, 0)
	moon.light_color = Color("#8eb2e4")
	moon.light_energy = 0.76
	moon.shadow_enabled = true
	moon.light_angular_distance = 1.8
	moon.shadow_blur = 2.1
	moon.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	moon.directional_shadow_max_distance = 48.0
	moon.directional_shadow_split_1 = 0.28
	moon.shadow_bias = 0.045
	moon.shadow_normal_bias = 0.8
	add_child(moon)
	_mist(Vector3(0, Terrain.RESERVOIR_LEVEL + 0.15, -39), Vector3(24, 0.3, 13), 30, Vector2(8.0, 1.7))
	_mist(Vector3(-14, Terrain.RESERVOIR_LEVEL + 0.25, -26), Vector3(14, 0.22, 8), 22, Vector2(6.8, 1.35))
	_mist(Vector3(2, Terrain.RIVER_LEVEL + 0.42, 3), Vector3(12, 0.3, 13), 28, Vector2(7.4, 1.55))
	_mist(Vector3(-6, -2.0, -12), Vector3(9, 0.28, 4), 20, Vector2(5.8, 1.25))
	_mist(Vector3(23, 1.0, -18), Vector3(9, 0.24, 5), 16, Vector2(5.4, 1.1))
	if forward:
		_spores(Vector3(1.0, -1.1, -8.0), Vector3(8.0, 1.4, 4.0))
		_spores(Vector3(0.0, 1.8, -27.0), Vector3(18.0, 1.2, 8.0))


func _mist(at: Vector3, extents: Vector3, count: int, size: Vector2) -> void:
	var fog := CPUParticles3D.new()
	fog.position = at
	fog.amount = count
	fog.lifetime = 16.0
	fog.preprocess = 16.0
	fog.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	fog.emission_box_extents = extents
	fog.gravity = Vector3.ZERO
	fog.direction = Vector3(0.85, 0.03, 0.42)
	fog.spread = 24.0
	fog.initial_velocity_min = 0.08
	fog.initial_velocity_max = 0.25
	fog.scale_amount_min = 0.75
	fog.scale_amount_max = 1.5
	fog.angle_min = -8.0
	fog.angle_max = 8.0
	var lifetime_fade := Gradient.new()
	lifetime_fade.offsets = PackedFloat32Array([0.0, 0.27, 0.63, 1.0])
	lifetime_fade.colors = PackedColorArray([Color(1, 1, 1, 0), Color.WHITE, Color.WHITE, Color(1, 1, 1, 0)])
	fog.color_ramp = lifetime_fade
	fog.mesh = FarmAtmosphere._soft_card(size, Color("#879aa6"), 0.105)
	FarmAtmosphere._add_drifting_particles(self, fog, 0.06)


func _spores(at: Vector3, extents: Vector3) -> void:
	var motes := CPUParticles3D.new()
	motes.position = at
	motes.amount = 30
	motes.lifetime = 8.0
	motes.preprocess = 8.0
	motes.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	motes.emission_box_extents = extents
	motes.gravity = Vector3.ZERO
	motes.direction = Vector3(0.7, 0.18, 0.38)
	motes.spread = 50.0
	motes.initial_velocity_min = 0.06
	motes.initial_velocity_max = 0.17
	motes.scale_amount_min = 0.45
	motes.scale_amount_max = 1.1
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.3, 0.66, 1.0])
	fade.colors = PackedColorArray([Color.TRANSPARENT, Color.WHITE, Color.WHITE, Color.TRANSPARENT])
	motes.color_ramp = fade
	motes.mesh = FarmAtmosphere._soft_card(Vector2(0.022, 0.022), Color("#a9b1ae"), 0.24)
	FarmAtmosphere._add_drifting_particles(self, motes, 0.085)


func add_shaft(from: Vector3, target: Vector3, color: Color, energy: float, angle: float, length: float, opacity: float) -> SpotLight3D:
	var shaft := SpotLight3D.new()
	shaft.position = from
	shaft.light_color = color
	shaft.light_energy = energy
	shaft.light_volumetric_fog_energy = 1.2
	shaft.spot_angle = angle
	shaft.spot_range = length
	FarmAtmosphere.fade_light(shaft, length + 8.0)
	add_child(shaft)
	shaft.look_at(to_global(target))
	FarmAtmosphere.add_beam(shaft, length, opacity)
	return shaft
