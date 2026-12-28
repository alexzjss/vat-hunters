## Clarão e estilhaços de sal quando um golpe acerta a aparição. Some sozinho.
extends Node3D

const LIFETIME := 0.9


static func spawn(parent: Node, at: Vector3) -> void:
	var burst: Node3D = load("res://scripts/spirit_burst.gd").new()
	burst.name = "SpiritBurst"
	burst.position = at
	parent.add_child(burst)


func _ready() -> void:
	var flash := OmniLight3D.new()
	flash.light_color = Color("#cfe6ff")
	flash.light_energy = 7.0
	flash.omni_range = 7.0
	add_child(flash)
	var glow := Gradient.new()
	glow.set_color(0, Color.WHITE)
	glow.set_color(1, Color(1, 1, 1, 0))
	var speck := GradientTexture2D.new()
	speck.gradient = glow
	speck.width = 32
	speck.height = 32
	speck.fill = GradientTexture2D.FILL_RADIAL
	speck.fill_from = Vector2(0.5, 0.5)
	speck.fill_to = Vector2(1.0, 0.5)
	var material := StandardMaterial3D.new()
	material.albedo_texture = speck
	material.vertex_color_use_as_albedo = true
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	var mote := QuadMesh.new()
	mote.size = Vector2(0.11, 0.11)
	mote.material = material
	var shards := CPUParticles3D.new()
	shards.mesh = mote
	shards.amount = 90
	shards.lifetime = LIFETIME
	shards.one_shot = true
	shards.explosiveness = 0.95
	shards.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	shards.emission_box_extents = Vector3(0.25, 0.8, 0.25)
	shards.spread = 180.0
	shards.gravity = Vector3(0, 0.8, 0)
	shards.initial_velocity_min = 0.6
	shards.initial_velocity_max = 3.2
	shards.damping_min = 2.0
	shards.damping_max = 4.0
	var fade := Gradient.new()
	fade.set_color(0, Color(0.86, 0.94, 1.0, 0.95))
	fade.set_color(1, Color(0.35, 0.5, 0.65, 0.0))
	shards.color_ramp = fade
	add_child(shards)
	shards.emitting = true
	var tween := create_tween()
	tween.tween_property(flash, "light_energy", 0.0, 0.35)
	tween.tween_interval(LIFETIME - 0.35 + 0.1)
	tween.tween_callback(queue_free)
