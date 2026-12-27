extends Node3D

const Terrain := preload("res://scripts/farm_terrain.gd")
const BeamShader := preload("res://shaders/mist_beam.gdshader")


func build(panorama: Texture2D) -> void:
	var world := WorldEnvironment.new()
	var atmosphere := Environment.new()
	world.environment = atmosphere
	atmosphere.background_mode = Environment.BG_SKY if panorama != null else Environment.BG_COLOR
	atmosphere.background_color = Color("#303e50")
	atmosphere.background_energy_multiplier = 0.19
	if panorama != null:
		var material := PanoramaSkyMaterial.new()
		material.panorama = panorama
		atmosphere.sky = Sky.new()
		atmosphere.sky.sky_material = material
		atmosphere.sky_rotation.y = 0.72
	atmosphere.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	atmosphere.ambient_light_color = Color("#a7bed7")
	atmosphere.ambient_light_energy = 0.16
	atmosphere.tonemap_mode = Environment.TONE_MAPPER_ACES
	atmosphere.adjustment_enabled = true
	atmosphere.adjustment_saturation = 0.90
	atmosphere.fog_enabled = true
	atmosphere.fog_mode = Environment.FOG_MODE_DEPTH
	atmosphere.fog_light_color = Color("#596771")
	atmosphere.fog_light_energy = 0.76
	atmosphere.fog_density = 0.94
	atmosphere.fog_depth_begin = 8.0
	atmosphere.fog_depth_end = 66.0
	atmosphere.fog_depth_curve = 1.30
	atmosphere.fog_aerial_perspective = 0.38
	atmosphere.fog_height = 1.32
	atmosphere.fog_height_density = 0.16
	atmosphere.fog_sky_affect = 0.76
	if RenderingServer.get_current_rendering_method() == "forward_plus":
		atmosphere.volumetric_fog_enabled = true
		atmosphere.volumetric_fog_density = 0.011
		atmosphere.volumetric_fog_albedo = Color("#a4b3c0")
		atmosphere.glow_enabled = true
		atmosphere.glow_intensity = 0.38
		atmosphere.glow_bloom = 0.12
	add_child(world)
	var moon := DirectionalLight3D.new()
	moon.rotation_degrees = Vector3(-29, -39, 0)
	moon.light_color = Color("#a6c5fa")
	moon.light_energy = 0.76
	moon.shadow_enabled = true
	moon.directional_shadow_max_distance = 75
	add_child(moon)
	_mist(Vector3(13, 0.49, -21), Vector3(5.8, 0.20, 4.1), 32, Vector2(5.3, 0.82))
	_mist(Vector3(-22, 0.57, -11), Vector3(5.0, 0.19, 5.6), 18, Vector2(6.5, 1.0))
	_mist(Vector3(3, 0.65, -8), Vector3(6.1, 0.24, 5.0), 22, Vector2(7.8, 1.3))
	_mist(Vector3(17, 1.20, -18), Vector3(7.1, 0.39, 5.8), 20, Vector2(10.3, 2.2))
	_mist(Vector3(11, 0.43, 9), Vector3(3.8, 0.16, 4.1), 16, Vector2(5.3, 0.94))
	add_shaft(Vector3(23, 8.6, -26), Vector3(9.0, -0.2, -18), Color("#a2bccd"), 1.28, 9.0, 17.0, 0.29)
	add_shaft(Vector3(20, 6.7, -28), Vector3(10.8, -0.4, -19), Color("#adbdc7"), 0.64, 6.7, 14.0, 0.20)


func _mist(at: Vector3, extents: Vector3, count: int, size: Vector2) -> void:
	var fog := CPUParticles3D.new()
	fog.position = at + Vector3.UP * Terrain.height_at(at.x, at.z)
	fog.amount = count
	fog.lifetime = 16.0
	fog.preprocess = 16.0
	fog.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	fog.emission_box_extents = extents
	fog.gravity = Vector3.ZERO
	fog.direction = Vector3(1, 0.015, -0.35)
	fog.spread = 14.0
	fog.initial_velocity_min = 0.08
	fog.initial_velocity_max = 0.28
	fog.scale_amount_min = 0.7
	fog.scale_amount_max = 1.45
	var lifetime_fade := Gradient.new()
	lifetime_fade.offsets = PackedFloat32Array([0.0, 0.27, 0.63, 1.0])
	lifetime_fade.colors = PackedColorArray([Color(1, 1, 1, 0), Color.WHITE, Color.WHITE, Color(1, 1, 1, 0)])
	fog.color_ramp = lifetime_fade
	var radial := Gradient.new()
	radial.offsets = PackedFloat32Array([0.0, 0.30, 1.0])
	radial.colors = PackedColorArray([Color(1, 1, 1, 0.16), Color(1, 1, 1, 0.10), Color(1, 1, 1, 0)])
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
	wisps.albedo_color = Color("#8599a5")
	wisps.albedo_texture = cloud
	var card := QuadMesh.new()
	card.size = size
	card.material = wisps
	fog.mesh = card
	fog.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(fog)


func add_shaft(from: Vector3, target: Vector3, color: Color, energy: float, angle: float, length: float, opacity: float) -> SpotLight3D:
	var shaft := SpotLight3D.new()
	shaft.position = from
	shaft.light_color = color
	shaft.light_energy = energy
	shaft.light_volumetric_fog_energy = 1.2
	shaft.spot_angle = angle
	shaft.spot_range = length
	shaft.shadow_enabled = true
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
