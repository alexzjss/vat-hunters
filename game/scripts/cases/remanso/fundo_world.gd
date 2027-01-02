## O Vale de Alkor com Remanso Fundo dentro, só para o lançador deste caso. O terreno próprio é
## escrito na memória antes de o mundo montar; o jogo publicado continua igual.
extends "res://scripts/cases/alkor_world.gd"

const Paths := preload("res://scripts/cases/remanso/fundo_ground.gd")
const FundoGuest := preload("res://scripts/cases/remanso/fundo_guest.gd")


func _ready() -> void:
	Paths.ready()
	super()
	if car == null:
		return
	var guest: Guest = FundoGuest.new()
	guest.world = self
	guests.append(guest)
	add_child(guest)
	guest.build()
