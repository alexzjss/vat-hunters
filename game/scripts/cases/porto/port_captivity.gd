## A captura do Metamorfo: o preso acorda no covil, sentado entre os originais, e ele sai com o
## rosto do preso. Prazos, resgate e fim da noite são os da B4; aqui muda só o lugar, e não há
## uma forma dele rondando o preso.
extends "res://scripts/ai/captivity.gd"


func _hide_body(_prey: Dictionary, _hunters: Array[Dictionary]) -> Vector3:
	return stage.lair


func _far_from(_at: Vector3) -> Vector3:
	return stage.lair


func _haunt(_one: Dictionary, _prey: Dictionary, _delta: float) -> void:
	pass
