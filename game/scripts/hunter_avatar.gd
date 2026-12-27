extends Node3D

const HumanoidModel := preload("res://scripts/humanoid_model.gd")
const MODELS: Array[String] = [
	"res://assets/models/hunter_field.glb",
	"res://assets/models/hunter_coat.glb",
]
const AUTHORED_SOLE_Y := 0.62857
const AUTHORED_STANDING_HEIGHT := 1.1314
const STANDING_HEIGHT := 1.76

var variant: int = 0


func _ready() -> void:
	var path := MODELS[variant % MODELS.size()]
	var model := HumanoidModel.instantiate(path)
	if model == null:
		push_error("Could not load " + path)
		return
	var standing_scale := STANDING_HEIGHT / AUTHORED_STANDING_HEIGHT
	model.scale *= standing_scale
	model.position = (model.position - Vector3.UP * AUTHORED_SOLE_Y) * standing_scale
	add_child(model)
	HumanoidModel.pose_standing(model)
