## Um caso hospedado no Vale de Alkor (`alkor_world.gd`). O nó existe desde que o mundo
## abre e fica na origem dele: monta os lugares do caso, liga e desliga a caçada conforme a
## campanha e responde o que o mundo e a campanha perguntam. Cada caso estende este arquivo
## e entra na lista GUESTS do mundo; o caminho do nó é igual nos dois computadores.
extends Node3D

const Campaign := preload("res://scripts/campaign/campaign.gd")
const State := preload("res://scripts/campaign/campaign_state.gd")

## O id do caso no catálogo e em `locations.gd`.
var id := ""
var world: Node3D
## A caçada, só enquanto o caso está aberto. Tem `welcome(peer)`, `farewell(peer)`,
## `has_overlay()` e `wants_key()`.
var case: Node


## Os lugares, uma vez, com o carro e os caçadores do mundo já prontos.
func build() -> void:
	pass


## Toda mudança de fase, de qualquer caso; `before` é a fase anterior.
func set_phase(_phase: int, _before: int, _state: State) -> void:
	pass


## O caso está aberto de dia, à noite e no amanhecer; na estrada, não.
func is_open(phase: int, state: State) -> bool:
	return state.active_case == id and phase != Campaign.Phase.ROAD


## Falas para quando a dupla trava.
func stuck_lines() -> Array:
	return []
