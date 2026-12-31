## Kit de amostras: colhe num frasco e testa com um reagente. Lê pontos "sample"
## {at, material, reactions: {reagente: {text, evidence?}}}. Reagente errado não
## reage e gasta o frasco.
extends RefCounted

const REAGENTS := ["salt", "silver", "iron", "fire"]
const NAMES := {"salt": "sal", "silver": "prata", "iron": "ferro", "fire": "fogo"}

## Testes que só este caso tem, como {"battery": "polos da pilha"}; declare nos dois.
var extra: Dictionary = {}
var key := "samples"
var case: Node
## Caçador -> ponto colhido que está no frasco.
var holding: Dictionary = {}


func tests() -> Array:
	return REAGENTS + extra.keys()


func title(reagent: String) -> String:
	return extra.get(reagent, NAMES.get(reagent, reagent))


func use(peer: int, mode: String) -> void:
	if mode in tests():
		_test(peer, mode)
	else:
		_collect(peer)


func _collect(peer: int) -> void:
	if holding.has(peer):
		return
	var id: String = case.aimed(case.eye(peer), case.aim(peer), ["sample"])
	if id.is_empty():
		return
	if int(case.vials[peer]) <= 0:
		case.tell(peer, "Acabaram os frascos.")
		return
	case.vials[peer] -= 1
	holding[peer] = id
	case.push()
	case.cast(&"collect", {"peer": peer, "point": id})


func _test(peer: int, reagent: String) -> void:
	if not holding.has(peer):
		return
	var point: Dictionary = case.points[holding[peer]]
	holding.erase(peer)
	case.push()
	var reaction: Dictionary = point.reactions.get(reagent, {})
	case.cast(&"reaction", {"peer": peer, "reagent": reagent, "reacts": not reaction.is_empty(),
		"at": case.eye(peer) + case.aim(peer) * 0.6})
	case.tell(peer, reaction.get("text", "Nada acontece no frasco."))
	if reaction.has("evidence"):
		case.discover(reaction.evidence, peer)


func save() -> Dictionary:
	return {"holding": holding.duplicate()}


func restore(state: Dictionary) -> void:
	holding = state.get("holding", {}).duplicate()
