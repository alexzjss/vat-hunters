extends Node3D

const HumanoidModel := preload("res://scripts/humanoid_model.gd")
const Wisp := preload("res://shaders/ghost_wisp.gdshader")
const MODEL := "res://assets/models/ghost_period.glb"

var figure := Node3D.new()
var ghost_mist: CPUParticles3D
var phase := 0.0


func _ready() -> void:
	figure.name = "CorporealFigure"
	figure.position.y = -1.08
	add_child(figure)
	var model := HumanoidModel.instantiate(MODEL)
	if model != null:
		figure.add_child(model)
		HumanoidModel.pose_standing(model)
	else:
		push_error("Could not load " + MODEL)
	_add_mist()


func _process(delta: float) -> void:
	phase += delta
	figure.position.y = -1.08 + sin(phase * 1.6) * 0.034
	figure.rotation.z = sin(phase * 0.84) * 0.024
	figure.rotation.y = sin(phase * 0.65) * 0.082


func _add_mist() -> void:
	var mist := CPUParticles3D.new()
	mist.name = "ColdDrift"
	mist.position = Vector3(-0.06, -0.82, 0.05)
	mist.local_coords = true
	mist.amount = 32
	mist.lifetime = 3.4
	mist.preprocess = 3.4
	mist.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	mist.emission_box_extents = Vector3(0.39, 0.15, 0.28)
	mist.direction = Vector3(0.76, 0.37, 0.16)
	mist.spread = 33.0
	mist.gravity = Vector3(0.04, 0.035, 0.0)
	mist.initial_velocity_min = 0.08
	mist.initial_velocity_max = 0.32
	mist.scale_amount_min = 0.58
	mist.scale_amount_max = 1.4
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.22, 0.60, 1.0])
	fade.colors = PackedColorArray([Color.TRANSPARENT, Color.WHITE, Color.WHITE, Color.TRANSPARENT])
	mist.color_ramp = fade
	var material := ShaderMaterial.new()
	material.shader = Wisp
	var quad := QuadMesh.new()
	quad.size = Vector2(0.76, 0.34)
	quad.material = material
	mist.mesh = quad
	mist.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mist)
	ghost_mist = mist
