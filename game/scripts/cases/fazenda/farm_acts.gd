## Os sustos da B4, com a cadeira usada como cadeira: aqui há clipe para sentar.
extends "res://scripts/ai/scare_acts.gd"


func seated_next_room(prey: Dictionary) -> Dictionary:
	var made := super(prey)
	if made.has("show"):
		made.show.clip = &"sit_fire"
	return made
