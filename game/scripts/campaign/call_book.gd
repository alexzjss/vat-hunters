extends RefCounted

## Os chamados do rádio. Cada caso tem quem chama, o chamado e mais duas referências,
## ditas quando a dupla demora. O bilhete guarda só o que já foi dito.
## Textos provisórios até o Alex revisar; a história da Fazenda é da seção C1.

const CALLS := {
	"case_01_peao_sem_nome": {
		"caller": "Cida, da venda",
		"lines": [
			"“Alô? Isso ainda funciona? Aqui é a Cida, da venda da vila.”",
			"“É na Fazenda Vale Frio. Geou lá dentro da casa. Só dentro.”",
			"“Do posto, peguem a estrada de terra pro lado da serra velha, a que passa na vila. Venham de dia.”",
		],
		"hints": [
			"“É a Cida de novo. Passando a vila tem uma ponte. A fazenda é depois dela.”",
			"“Cida, da venda. Depois da ponte, primeira porteira. Tem um poste torto na entrada.”",
		],
		"note": ["Faz. Vale Frio", "Geou dentro da casa", "Do posto: terra, passa na vila"],
		"note_hints": ["Depois da ponte", "1ª porteira, poste torto"],
	},
}


## O que está escrito no bilhete depois de `heard` transmissões.
static func note(case_id: String, heard: int) -> PackedStringArray:
	var call: Dictionary = CALLS.get(case_id, {})
	if call.is_empty() or heard <= 0:
		return PackedStringArray()
	return PackedStringArray((call.note as Array) + (call.note_hints as Array).slice(0, heard - 1))


## As falas da transmissão de número `index`; depois da última referência, ela se repete.
static func broadcast(case_id: String, index: int) -> Array:
	var call: Dictionary = CALLS.get(case_id, {})
	if call.is_empty():
		return []
	if index <= 0:
		return call.lines
	return [call.hints[mini(index, (call.hints as Array).size()) - 1]]
