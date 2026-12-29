## Abre a investigação do Caso 5 sozinho, fora do menu:
## godot4 --path game res://scenes/remanso_investigacao.tscn
extends Node3D

const Case := preload("res://scripts/cases/remanso_case.gd")


func _ready() -> void:
	var case := Case.new()
	case.name = "Case"
	case.peer_ids = PackedInt32Array([multiplayer.get_unique_id()])
	case.leave_requested.connect(get_tree().quit)
	add_child(case)
