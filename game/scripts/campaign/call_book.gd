extends RefCounted

## Os chamados do rádio. Cada caso tem quem chama, o chamado e mais duas referências,
## ditas quando a dupla demora. O bilhete guarda só o que já foi dito.
## O da Fazenda é o do roteiro aprovado (docs/secoes/C1_FAZENDA.md, seção 11).

## `under` é uma segunda voz, por baixo dos chiados, sempre igual: {line, during, at}. Entra
## na fala de número `during` de cada transmissão, `at` segundos depois de ela começar.

const CALLS := {
	"case_01_peao_sem_nome": {
		"caller": "Cida, da venda",
		"lines": [
			"“Alô? Isso ainda funciona? Aqui é a Cida, da venda de São Brás.”",
			"“Acharam um homem morto na porteira da Fazenda Vale Frio. O carro ligado, e gelo por dentro do vidro.”",
			"“Do posto, estrada de terra, passando a vila. Venham de dia.”",
		],
		"hints": [
			"“É a Cida de novo. Depois da vila tem uma ponte. A fazenda é do lado de lá.”",
			"“Cida, da venda. Passou a ponte, primeira porteira. O carro dele ainda está lá.”",
		],
		"note": ["Faz. Vale Frio", "Morto na porteira", "Do posto: terra, passa em São Brás"],
		"note_hints": ["Depois da ponte", "1ª porteira, carro parado"],
		# Quando o caso foi perdido e o chamado volta (C1_FALAS.md, seção 11).
		"again": {
			"lines": [
				"“É a Cida. Agora eu falo do posto.”",
				"“A casa acendeu de novo, sem ninguém dentro. Só o Caio ficou em São Brás.”",
				"“Vocês já sabem o caminho.”",
			],
			"hints": ["“É a Cida. Passem no Caio primeiro.”"],
			"note": ["Faz. Vale Frio, de novo", "Falar com Caio"],
			"note_hints": ["Oficina, São Brás"],
		},
	},
}


static func caller(case_id: String) -> String:
	return (CALLS.get(case_id, {}) as Dictionary).get("caller", "Rádio")


## O texto da vez: `again` é o chamado de um caso que já foi perdido.
static func _call(case_id: String, again: bool) -> Dictionary:
	var call: Dictionary = CALLS.get(case_id, {})
	return call.again if again and call.has("again") else call


## O que está escrito no bilhete depois de `heard` transmissões.
static func note(case_id: String, heard: int, again := false) -> PackedStringArray:
	var call := _call(case_id, again)
	if call.is_empty() or heard <= 0:
		return PackedStringArray()
	return PackedStringArray((call.note as Array) + (call.note_hints as Array).slice(0, heard - 1))


## O bilhete do chamado em curso, já com o texto da vez. Vazio sem chamado.
static func note_for(state: RefCounted) -> PackedStringArray:
	return note(state.call_case, state.call_heard, state.call_case in state.lost)


## A segunda voz do chamado, ou {}.
static func under(case_id: String, again := false) -> Dictionary:
	return _call(case_id, again).get("under", {})


## As falas da transmissão de número `index`; depois da última referência, ela se repete.
static func broadcast(case_id: String, index: int, again := false) -> Array:
	var call := _call(case_id, again)
	if call.is_empty():
		return []
	if index <= 0:
		return call.lines
	return [call.hints[mini(index, (call.hints as Array).size()) - 1]]
