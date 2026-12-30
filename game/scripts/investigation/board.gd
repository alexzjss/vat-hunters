## Quadro de conclusões: provas presas na cortiça, uma resposta por pergunta e
## barbantes. Não confere nada: `conclusion()` devolve o que a dupla prendeu.
extends RefCounted

## Posições na cortiça vão de 0 a 1; as provas entram na metade de baixo.
const COLUMNS := 6
const ROWS := 3
const FIRST := Vector2(0.10, 0.60)
const STEP := Vector2(0.16, 0.15)

var key := "board"
var case: Node
## Prova -> posição na cortiça.
var pieces: Dictionary = {}
## Provas que a dupla tirou da frente.
var envelope: Array = []
## Pergunta -> cartão.
var answers: Dictionary = {}
## [prova, pergunta].
var strings: Array = []
## Peça na mão de alguém: prova -> caçador.
var holds: Dictionary = {}
## Só desenho: caçador -> {piece, at}.
var hands: Dictionary = {}


func pin_new(evidence: String) -> void:
	for i in range(COLUMNS * ROWS):
		var at := FIRST + Vector2(i % COLUMNS, i / COLUMNS) * STEP
		if not pieces.values().any(func(other: Vector2) -> bool: return other.distance_to(at) < 0.06):
			pieces[evidence] = at
			return
	envelope.append(evidence)


## Cartões que as provas achadas oferecem, sem repetir.
func offered() -> Array:
	var list := []
	for evidence: String in case.found:
		for card: String in case.catalog[evidence].get("cards", []):
			if not card in list:
				list.append(card)
	return list


func handle(peer: int, data: Dictionary) -> void:
	if not case.near_trunk(peer):
		return
	var piece := String(data.get("piece", ""))
	var question := String(data.get("key", ""))
	match String(data.get("do", "")):
		"hold":
			if not pieces.has(piece) or holds.has(piece):
				return
			_release(peer)
			holds[piece] = peer
		"move":
			if holds.get(piece, 0) != peer:
				return
			holds.erase(piece)
			var at := Vector2(float(data.get("x", 0.5)), float(data.get("y", 0.5)))
			if at.is_finite():
				pieces[piece] = at.clamp(Vector2(0.03, 0.03), Vector2(0.97, 0.95))
		"release":
			_release(peer)
		"remove":
			if not pieces.has(piece) or not holds.get(piece, peer) == peer:
				return
			holds.erase(piece)
			pieces.erase(piece)
			strings = strings.filter(func(pair: Array) -> bool: return pair[0] != piece)
			envelope.append(piece)
		"restore":
			if not piece in envelope:
				return
			envelope.erase(piece)
			pin_new(piece)
		"answer":
			var card := String(data.get("card", ""))
			if not question in case.questions() or not (card.is_empty() or card in offered()):
				return
			if card.is_empty():
				answers.erase(question)
			else:
				answers[question] = card
		"string":
			if not pieces.has(piece) or not question in case.questions():
				return
			var pair := [piece, question]
			if pair in strings:
				strings.erase(pair)
			else:
				strings.append(pair)
		_:
			return
	case.push()
	case.board_changed.emit()


func _release(peer: int) -> void:
	for piece: String in holds.keys():
		if holds[piece] == peer:
			holds.erase(piece)


func save() -> Dictionary:
	return {"pieces": pieces.duplicate(), "envelope": envelope.duplicate(), "answers": answers.duplicate(),
		"strings": strings.duplicate(true), "holds": holds.duplicate()}


func restore(state: Dictionary) -> void:
	pieces = state.get("pieces", {}).duplicate()
	envelope = state.get("envelope", []).duplicate()
	answers = state.get("answers", {}).duplicate()
	strings = state.get("strings", []).duplicate(true)
	holds = state.get("holds", {}).duplicate()
