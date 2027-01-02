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
	# docs/secoes/C2_WENDIGO.md, seção 12.
	"case_02_galeria_fechada": {
		"caller": "Beto",
		"lines": [
			"“Tem alguém nesse canal? Fala baixo, por favor.”",
			"“É da Mina do Corvo, na serra. Tem um homem pendurado num pinheiro, e ninguém subiu lá.”",
			"“Não digam que fui eu.”",
		],
		"hints": [
			"“Sou eu de novo. É a estrada da neve, entre Restolho e o hospital. Tem fumaça de chaminé.”",
			"“Do lado de cima da estrada. Entrem de carro, senão ele não deixa ficar.”",
		],
		"under": {"line": "“Aqui… me ajuda. Eu não sinto as pernas.”", "during": 0, "at": 1.4},
		"note": ["Mina do Corvo, na serra", "Homem no pinheiro"],
		"note_hints": ["Estrada da neve, entre Restolho e o hospital", "Entrada do lado de cima, fumaça"],
	},
	# docs/secoes/C3_CABECA_CRUA.md, seção 12; a volta é de C3_FALAS.md, seção 9.
	"case_03_hospital_alagado": {
		"caller": "Lia",
		"lines": [
			"“Oi. Esse é o rádio do seu Amadeu, mas ele foi buscar pão.”",
			"“A gente está morando no hospital, o São Lázaro, porque a nossa casa ficou embaixo d'água.”",
			"“Tem um moço de pé lá no fundo. Ele perdeu na estátua. Vocês querem brincar também?”",
		],
		"hints": [
			"“É a Lia. Sobe a estrada de asfalto do posto. Tem uma bomba de gasolina antes.”",
			"“É do lado de baixo da estrada. O quintal virou lagoa, mas tem tábua. Não pisa forte, que ele escuta.”",
		],
		"under": {"line": "(três batidas num cano)", "during": 2, "at": 1.2},
		"note": ["Hospital São Lázaro", "Moço de pé na água"],
		"note_hints": ["Asfalto, depois da bomba", "Lado de baixo, passarela de tábua"],
		"again": {
			"lines": [
				"“Oi. É a Lia, de novo. Mudaram a gente de lugar, mas ele fala na pia também.”",
				"“O seu Amadeu está lá na tábua. Ele não entra, só espera.”",
			],
			"hints": ["“É a Lia. Falem com o seu Amadeu.”"],
			"under": {"line": "(três batidas num cano)", "during": 0, "at": 1.2},
			"note": ["Hospital São Lázaro, de novo", "Falar com Amadeu"],
			"note_hints": ["Na passarela"],
		},
	},
	# docs/secoes/C4_METAMORFO.md, seção 12. Quem chama é a criatura, com a voz do morto.
	"case_04_porto_amaro": {
		"caller": "Jonas",
		"lines": [
			"“Boa tarde. Aqui é o Jonas, de Porto Amaro.”",
			"“Ontem me viram em dois lugares, na mesma hora. Eu só estava em um.”",
			"“Venham armados. Perguntem por mim.”",
		],
		"hints": [
			"“Aqui é o Jonas. Do posto, é asfalto até o mar. Há uma bomba de gasolina na entrada.”",
			"“Aqui é o Jonas. Deixem o carro na praça, antes do canal. Todos vão recebê-los bem.”",
		],
		"note": ["Porto Amaro, litoral", "Jonas, visto em dois lugares"],
		"note_hints": ["Asfalto até o mar, bomba na entrada", "Praça, antes do canal"],
	},
	# docs/secoes/C5_MULHER_DE_BRANCO.md, seção 11. Quem chama é Augusto Vidal, que se diz zelador.
	"case_05_mulher_de_branco": {
		"caller": "Américo",
		"lines": [
			"“Boa noite. Desculpem incomodar. É o Américo, zelador da serraria de Remanso Fundo.”",
			"“Um moço sumiu na estrada, e o carro ficou seco. Tem uma mulher que anda por lá, coitada.”",
			"“Eu só queria que ela descansasse.”",
		],
		"hints": [
			"“É o Américo. Pela Encruzilhada Sul, para o lado do rio. Passou a ponte, está perto.”",
			"“Tem uma bomba de gasolina antes da entrada. Se ela pedir carona, sejam gentis. E não parem.”",
		],
		"note": ["Remanso Fundo", "Motorista sumido, carro seco"],
		"note_hints": ["Encruzilhada Sul, depois da ponte", "Bomba na entrada. Não parar"],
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
