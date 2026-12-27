extends Node3D

const Terrain := preload("res://scripts/farm_terrain.gd")
const BeamShader := preload("res://shaders/mist_beam.gdshader")
const NightSky := preload("res://shaders/pnw_night_sky.gdshader")


static func forward_effects() -> bool:
	return DisplayServer.get_name() != "headless" and RenderingServer.get_current_rendering_method() == "forward_plus"


func build(panorama: Texture2D) -> void:
	var world := WorldEnvironment.new()
	var atmosphere := Environment.new()
	world.environment = atmosphere
	var forward := forward_effects()
	atmosphere.background_mode = Environment.BG_SKY
	atmosphere.background_energy_multiplier = 0.14
	var material := ShaderMaterial.new()
	material.shader = NightSky
	if panorama != null:
		material.set_shader_parameter(&"panorama", panorama)
		material.set_shader_parameter(&"has_panorama", true)
	material.set_shader_parameter(&"cloud_steps", 24 if forward else 8)
	atmosphere.sky = Sky.new()
	atmosphere.sky.process_mode = Sky.PROCESS_MODE_REALTIME
	atmosphere.sky.sky_material = material
	atmosphere.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	atmosphere.ambient_light_color = Color("#5f7c9e")
	atmosphere.ambient_light_energy = 0.12
	atmosphere.tonemap_mode = Environment.TONE_MAPPER_ACES
	atmosphere.adjustment_enabled = true
	atmosphere.adjustment_saturation = 0.90
	atmosphere.fog_enabled = true
	atmosphere.fog_mode = Environment.FOG_MODE_DEPTH
	atmosphere.fog_light_color = Color("#344456")
	atmosphere.fog_light_energy = 0.68
	atmosphere.fog_density = 0.92
	atmosphere.fog_depth_begin = 9.0
	atmosphere.fog_depth_end = 58.0
	atmosphere.fog_depth_curve = 1.25
	atmosphere.fog_aerial_perspective = 0.45
	atmosphere.fog_height = 0.65
	atmosphere.fog_height_density = 0.08
	atmosphere.fog_sky_affect = 0.72
	if forward:
		get_viewport().use_taa = true
		atmosphere.volumetric_fog_enabled = true
		atmosphere.volumetric_fog_density = 0.018
		atmosphere.volumetric_fog_albedo = Color("#6f849a")
		atmosphere.volumetric_fog_emission = Color("#0c131d")
		atmosphere.volumetric_fog_emission_energy = 0.35
		atmosphere.volumetric_fog_anisotropy = 0.62
		atmosphere.volumetric_fog_length = 68.0
		atmosphere.volumetric_fog_detail_spread = 1.6
		atmosphere.ssao_enabled = true
		atmosphere.ssao_radius = 1.45
		atmosphere.ssao_intensity = 2.0
		atmosphere.ssao_power = 1.9
		atmosphere.ssao_light_affect = 0.22
		atmosphere.ssil_enabled = true
		atmosphere.ssil_radius = 3.2
		atmosphere.ssil_intensity = 0.78
		atmosphere.ssr_enabled = true
		atmosphere.ssr_max_steps = 48
		atmosphere.ssr_fade_in = 0.15
		atmosphere.ssr_fade_out = 1.6
		atmosphere.ssr_depth_tolerance = 0.25
		atmosphere.glow_enabled = true
		atmosphere.glow_normalized = true
		atmosphere.glow_intensity = 0.45
		atmosphere.glow_strength = 0.85
		atmosphere.glow_bloom = 0.14
		atmosphere.glow_hdr_threshold = 0.95
	add_child(world)
	var moon := DirectionalLight3D.new()
	moon.rotation_degrees = Vector3(-29, -39, 0)
	moon.light_color = Color("#8fb4e8")
	moon.light_energy = 0.62
	moon.shadow_enabled = true
	moon.light_angular_distance = 1.8
	moon.shadow_blur = 2.0
	moon.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	moon.directional_shadow_blend_splits = true
	moon.directional_shadow_max_distance = 75
	if forward:
		moon.directional_shadow_split_1 = 0.075
		moon.directional_shadow_split_2 = 0.22
		moon.shadow_bias = 0.045
		moon.shadow_normal_bias = 0.8
	add_child(moon)
	_mist(Vector3(13, 0.49, -21), Vector3(5.8, 0.24, 4.1), 28, Vector2(5.3, 1.12))
	_mist(Vector3(-22, 0.57, -11), Vector3(5.0, 0.23, 5.6), 18, Vector2(6.5, 1.2))
	_mist(Vector3(3, 0.65, -8), Vector3(5.0, 0.30, 4.5), 20, Vector2(7.8, 1.5))
	_mist(Vector3(17, 1.20, -18), Vector3(7.1, 0.46, 5.8), 16, Vector2(9.1, 2.3))
	_mist(Vector3(11, 0.43, 9), Vector3(3.8, 0.22, 4.1), 16, Vector2(5.3, 1.13))
	if forward:
		_spores(Vector3(0.0, 1.25, 8.0), Vector3(6.0, 1.0, 4.5))
		_spores(Vector3(13.0, 1.45, -21.0), Vector3(4.6, 1.3, 3.5))
	add_shaft(Vector3(16.0, 5.3, -24.8), Vector3(11.2, -0.1, -20.1), Color("#a2bfdc"),
		2.25, 7.0, 11.6, 0.46).light_volumetric_fog_energy = 3.2
	add_shaft(Vector3(20.0, 6.7, -28.0), Vector3(12.6, -0.2, -21.8), Color("#adbed3"),
		1.05, 5.5, 13.8, 0.31).light_volumetric_fog_energy = 3.2


func clear_indoor_fog(center: Vector3, size: Vector3) -> void:
	if not forward_effects():
		return
	var material := FogMaterial.new()
	material.density = -0.06
	material.edge_fade = 0.25
	var volume := FogVolume.new()
	volume.shape = RenderingServer.FOG_VOLUME_SHAPE_BOX
	volume.size = size
	volume.position = center
	volume.material = material
	add_child(volume)


func _mist(at: Vector3, extents: Vector3, count: int, size: Vector2) -> void:
	var fog := CPUParticles3D.new()
	fog.position = at + Vector3.UP * Terrain.height_at(at.x, at.z)
	fog.amount = count
	fog.lifetime = 16.0
	fog.preprocess = 16.0
	fog.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	fog.emission_box_extents = extents
	fog.gravity = Vector3.ZERO
	fog.direction = Vector3(1, 0.04, -0.35)
	fog.spread = 23.0
	fog.initial_velocity_min = 0.08
	fog.initial_velocity_max = 0.28
	fog.scale_amount_min = 0.7
	fog.scale_amount_max = 1.45
	fog.angle_min = -9.0
	fog.angle_max = 9.0
	var lifetime_fade := Gradient.new()
	lifetime_fade.offsets = PackedFloat32Array([0.0, 0.27, 0.63, 1.0])
	lifetime_fade.colors = PackedColorArray([Color(1, 1, 1, 0), Color.WHITE, Color.WHITE, Color(1, 1, 1, 0)])
	fog.color_ramp = lifetime_fade
	fog.mesh = _soft_card(size, Color("#8599a5"), 0.10)
	_add_drifting_particles(self, fog, 0.065)


func _spores(at: Vector3, extents: Vector3) -> void:
	var motes := CPUParticles3D.new()
	motes.position = at + Vector3.UP * Terrain.height_at(at.x, at.z)
	motes.amount = 36
	motes.lifetime = 8.0
	motes.preprocess = 8.0
	motes.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	motes.emission_box_extents = extents
	motes.gravity = Vector3.ZERO
	motes.direction = Vector3(1.0, 0.25, -0.35)
	motes.spread = 50.0
	motes.initial_velocity_min = 0.07
	motes.initial_velocity_max = 0.19
	motes.scale_amount_min = 0.45
	motes.scale_amount_max = 1.15
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.30, 0.66, 1.0])
	fade.colors = PackedColorArray([Color.TRANSPARENT, Color.WHITE, Color.WHITE, Color.TRANSPARENT])
	motes.color_ramp = fade
	motes.mesh = _soft_card(Vector2(0.022, 0.022), Color("#a6adab"), 0.26)
	_add_drifting_particles(self, motes, 0.09)


static func _soft_card(size: Vector2, tint: Color, opacity: float) -> QuadMesh:
	var radial := Gradient.new()
	radial.offsets = PackedFloat32Array([0.0, 0.38, 1.0])
	radial.colors = PackedColorArray([Color(1, 1, 1, opacity), Color(1, 1, 1, opacity * 0.5), Color(1, 1, 1, 0)])
	var cloud := GradientTexture2D.new()
	cloud.gradient = radial
	cloud.fill = GradientTexture2D.FILL_RADIAL
	cloud.fill_from = Vector2(0.5, 0.5)
	cloud.fill_to = Vector2(1.0, 0.5)
	var wisps := StandardMaterial3D.new()
	wisps.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	wisps.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	wisps.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	wisps.vertex_color_use_as_albedo = true
	wisps.albedo_color = tint
	wisps.albedo_texture = cloud
	var card := QuadMesh.new()
	card.size = size
	card.material = wisps
	return card


static func _add_drifting_particles(parent: Node3D, source: CPUParticles3D, turbulence: float) -> void:
	source.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if not forward_effects():
		parent.add_child(source)
		return
	var gpu := GPUParticles3D.new()
	gpu.convert_from_particles(source)
	gpu.position = source.position
	gpu.cast_shadow = source.cast_shadow
	var bounds := source.emission_box_extents + Vector3.ONE * (1.0 + source.initial_velocity_max * source.lifetime)
	bounds += Vector3.ONE * (source.mesh.get_aabb().size.length() * source.scale_amount_max * 0.5)
	gpu.visibility_aabb = AABB(-bounds, 2.0 * bounds)
	source.free()
	var process_material := gpu.process_material as ParticleProcessMaterial
	process_material.turbulence_enabled = true
	process_material.turbulence_noise_strength = turbulence
	process_material.turbulence_noise_scale = 1.6
	process_material.turbulence_noise_speed = Vector3(0.08, 0.012, -0.03)
	parent.add_child(gpu)


func add_shaft(from: Vector3, target: Vector3, color: Color, energy: float, angle: float, length: float, opacity: float) -> SpotLight3D:
	var shaft := SpotLight3D.new()
	shaft.position = from
	shaft.light_color = color
	shaft.light_energy = energy
	shaft.light_volumetric_fog_energy = 1.2
	shaft.spot_angle = angle
	shaft.spot_range = length
	shaft.shadow_enabled = true
	shaft.light_size = 0.12
	shaft.shadow_blur = 1.6
	add_child(shaft)
	shaft.look_at(to_global(target))
	add_beam(shaft, length, opacity)
	return shaft


static func add_beam(light: SpotLight3D, length: float, opacity: float) -> ShaderMaterial:
	var cone := CylinderMesh.new()
	cone.bottom_radius = 0.035
	cone.top_radius = tan(deg_to_rad(light.spot_angle)) * length
	cone.height = length
	cone.radial_segments = 32
	cone.cap_top = false
	cone.cap_bottom = false
	var material := ShaderMaterial.new()
	material.shader = BeamShader
	material.set_shader_parameter("light_color", light.light_color)
	material.set_shader_parameter("strength", opacity)
	material.set_shader_parameter("shaft_length", length)
	var beam := MeshInstance3D.new()
	beam.mesh = cone
	beam.material_override = material
	beam.position.z = -length * 0.5
	beam.rotation.x = -PI * 0.5
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	light.add_child(beam)
	return material


static func flicker(phase: float, distance: float, manifested: bool) -> float:
	if not manifested:
		return 1.0
	var proximity := 1.0 - smoothstep(2.4, 12.0, distance)
	var pulse := 0.5 + 0.29 * sin(phase * 15.5) + 0.18 * sin(phase * 24.7 + 0.4)
	return 1.0 - proximity * (0.14 + 0.51 * pulse)
