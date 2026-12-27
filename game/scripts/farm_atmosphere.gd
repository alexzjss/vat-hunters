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
	atmosphere.ambient_light_energy = 0.28
	atmosphere.tonemap_mode = Environment.TONE_MAPPER_ACES
	atmosphere.adjustment_enabled = true
	atmosphere.adjustment_saturation = 0.73
	atmosphere.fog_enabled = true
	atmosphere.fog_light_color = Color("#505e66")
	atmosphere.fog_density = 0.0105
	atmosphere.fog_aerial_perspective = 0.48
	atmosphere.fog_height = 0.8
	atmosphere.fog_height_density = 0.13
	atmosphere.fog_sky_affect = 0.73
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
	_mist(Vector3(13, 0.45, -21), Vector3(4.1, 0.16, 2.9), 28)
	_mist(Vector3(-22, 0.57, -11), Vector3(4.1, 0.19, 4.6), 18)
	_mist(Vector3(15, 0.55, 9), Vector3(3.8, 0.16, 4.1), 16)


func _mist(at: Vector3, extents: Vector3, count: int) -> void:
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
	card.size = Vector2(5.3, 0.94)
	card.material = wisps
	fog.mesh = card
	fog.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(fog)


static func add_beam(light: SpotLight3D, length: float, opacity: float) -> void:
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
	var beam := MeshInstance3D.new()
	beam.mesh = cone
	beam.material_override = material
	beam.position.z = -length * 0.5
	beam.rotation.x = -PI * 0.5
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	light.add_child(beam)
