## Contrato da B3 com as outras bases (docs/PLANO_MUNDO_ABERTO.md, seção 3).
## Quem é de fora usa só o que está neste arquivo; o estado e a rede ficam em
## investigation.gd. Tudo é decidido no anfitrião e repetido nos dois.
extends Node

## Primeira vez que a dupla acha a prova `id`.
signal evidence_found(id: String, peer: int)
signal board_changed()
## Para o mapa de papel: a dupla entrou neste lugar.
signal place_visited(place: String)
## Para a IA: um flash disparou em `at`.
signal flash_fired(peer: int, at: Vector3)
## Para a IA: uma armadilha de vigília ("flour", "bell" ou "thread") disparou.
signal vigil_triggered(kind: String, at: Vector3)

## Só no anfitrião, para a IA: alguém usou ou largou um item.
signal item_used(peer: int, item: String, at: Vector3, dropped: bool)

const CREATURE_KEYS: Array[String] = ["creature", "weakness", "lair"]
const CASE_KEYS: Array[String] = ["who", "how", "why"]
const EXTRA_KEY := "extra"

## Provas do caso: id -> {side, tool, place, title, text, hand, cards}. `side` é
## "creature" ou "case"; `cards`, os cartões de resposta que ela oferece.
var catalog: Dictionary = {}
## Texto de cada cartão de resposta.
var cards: Dictionary = {}
## Prova achada -> quem achou, na ordem em que apareceram.
var found: Dictionary = {}


func evidence(id: String) -> Dictionary:
	var entry: Dictionary = catalog.get(id, {})
	return {"id": id, "side": entry.get("side", ""), "tool": entry.get("tool", ""), "place": entry.get("place", "")}


func found_list() -> Array:
	return found.keys().map(evidence)


## Cartão preso na pergunta `key`, ou "" quando não há. Não diz se está certo.
func conclusion(_key: String) -> String:
	return ""


## Quanto da investigação já se achou, de 0 a 1. Prova plantada não conta.
func progress() -> float:
	return 0.0


## Mochila aberta no chão: vulnerável e sem ver em volta.
func is_packing(_peer: int) -> bool:
	return false


func save_state() -> Dictionary:
	return {}


func load_state(_state: Dictionary) -> void:
	pass
