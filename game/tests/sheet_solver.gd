extends RefCounted
## Preenche a ficha pelos mesmos caminhos do jogador: grifa, escolhe e confere.

const Pilot := preload("res://scripts/pilot_case.gd")
const MarkedText := preload("res://scripts/ui/marked_text.gd")
const RIGHT := {"nome": "T. Arruda", "funcao": "guarda-livros", "sinal": "sempre-viva",
	"quem": "Rourke", "onde": "celeiro", "hora": "3h07", "enterrou": "Margaret Hargrove"}


## Grifa o trecho no primeiro documento já achado que o contém; devolve a resposta.
static func highlight(pilot: Pilot, id: int, phrase: String) -> String:
	var wanted := MarkedText.words(phrase)
	for document in range(pilot.PROOFS.size()):
		if not pilot.targets_checked[document]:
			continue
		var words := MarkedText.words(pilot._document_text(document))
		for start in range(words.size() - wanted.size() + 1):
			var found := true
			for i in range(wanted.size()):
				found = found and words[start + i].contains(wanted[i])
			if found:
				for i in range(wanted.size()):
					pilot._apply_mark(id, document, start + i, true)
				return Pilot.SheetRules.option(" ".join(words.slice(start, start + wanted.size())))
	return ""


static func fill(pilot: Pilot, id: int, stage: int, replace := {}) -> void:
	for entry: Dictionary in Pilot.SheetRules.STAGES[stage - 1]:
		var phrase: String = replace.get(entry.id, RIGHT[entry.id])
		pilot._apply_answer(id, entry.id, highlight(pilot, id, phrase))


static func solve(pilot: Pilot, id: int, stage: int) -> void:
	fill(pilot, id, stage)
	pilot.sheet_cooldown = 0.0
	pilot._apply_check(id, stage)


static func solve_all(pilot: Pilot, id: int) -> void:
	for stage in range(1, 4):
		solve(pilot, id, stage)
