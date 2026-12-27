extends Node3D

const HumanoidModel := preload("res://scripts/humanoid_model.gd")
const MODELS: Array[String] = [
	"res://assets/models/hunter_field.glb",
	"res://assets/models/hunter_coat.glb",
]

var variant: int = 0


func _ready() -> void:
	var path := MODELS[variant % MODELS.size()]
	var model := HumanoidModel.instantiate(path)
	if model == null:
		push_error("Could not load " + path)
		return
	add_child(model)
	HumanoidModel.pose_standing(model)
