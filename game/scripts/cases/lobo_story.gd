## Sorteio, documentos, ficha e falas do Caso 6. A cada partida a semente escolhe
## o lobo velho (quem mordeu), o lobo novo (quem foi mordido e não sabe), o que
## cada morador compra na venda e que ferida cada um tratou. Nenhum texto conclui
## nada: cada nome pede dois papéis. Textos e nomes são *proposta*.
extends RefCounted

const STAGE_TITLES := ["O bicho", "Quem mordeu", "Quem foi mordido"]

## Os oito que podem ser lobo. `mark` é a peça que continua visível na fera.
const PEOPLE := {
	"benta": {"name": "Benta", "job": "parteira", "mark": "xale verde", "color": Color("#3f8f4f")},
	"davi": {"name": "Davi", "job": "aprendiz do curtume", "mark": "boné vermelho", "color": Color("#b0342a")},
	"rosa": {"name": "Rosa", "job": "dona da venda", "mark": "avental azul", "color": Color("#2f5fb0")},
	"tiao": {"name": "Tião", "job": "açougueiro", "mark": "lenço amarelo", "color": Color("#d0a82a")},
	"celia": {"name": "Célia", "job": "professora", "mark": "cachecol roxo", "color": Color("#7a3f9a")},
	"otto": {"name": "Otto", "job": "mestre curtidor", "mark": "suspensórios laranja", "color": Color("#cf6a1c")},
	"inacio": {"name": "Inácio", "job": "padre", "mark": "estola branca", "color": Color("#d8d4c8")},
	"nena": {"name": "Nena", "job": "lavadeira", "mark": "faixa turquesa", "color": Color("#1fa6a0")},
}
## [termo que a ficha aceita, como aparece presa na cerca, como a venda anota]
const HABITS: Array = [
	["fumo de corda", "um fiapo de fumo de corda", "fumo de corda"],
	["rapé", "um punhado de rapé derramado", "rapé"],
	["vela de sebo", "um pingo grosso de vela de sebo", "vela de sebo"],
	["balas de anis", "um papel de balas de anis", "balas de anis"],
	["graxa de sela", "uma dedada de graxa de sela", "graxa de sela"],
	["cânfora", "uma pedrinha de cânfora", "cânfora"],
	["pedra-ume", "uma lasca de pedra-ume", "pedra-ume"],
	["sementes de abóbora", "cascas de sementes de abóbora", "sementes de abóbora"],
]
## [parte do corpo, com artigo]
const WOUNDS: Array = [
	["mão esquerda", "na mão esquerda"], ["mão direita", "na mão direita"],
	["ombro esquerdo", "no ombro esquerdo"], ["ombro direito", "no ombro direito"],
	["perna esquerda", "na perna esquerda"], ["perna direita", "na perna direita"],
	["costas", "nas costas"], ["pescoço", "no pescoço"],
]

## Ordem dos documentos: a mesma de LoboMap.PROOF_SPOTS.
const PARISH := 0
const JONAS_BOOK := 1
const FENCE := 2
const STORE := 3
const JONAS_NOTE := 4
const AID_BOOK := 5
## Só aparece sob a lanterna UV.
const UV_DOCUMENTS: Array[int] = [FENCE]

var elder := ""
var young := ""
## morador -> índice em HABITS e em WOUNDS.
var habit: Dictionary = {}
var wound: Dictionary = {}
var documents: Array = []
var sheet: Array = []


static func ids() -> Array:
	return PEOPLE.keys()


func _init(seed_value := 0) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value + 606
	var list := ids()
	var cast := _shuffled(list, rng)
	elder = cast[0]
	young = cast[1]
	var habits := _shuffled(range(HABITS.size()), rng)
	var wounds := _shuffled(range(WOUNDS.size()), rng)
	for i in range(list.size()):
		habit[list[i]] = habits[i]
		wound[list[i]] = wounds[i]
	_write_documents()
	_write_sheet()


static func _shuffled(source: Array, rng: RandomNumberGenerator) -> Array:
	var out := source.duplicate()
	for i in range(out.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var held: Variant = out[i]
		out[i] = out[j]
		out[j] = held
	return out


func name_of(id: String) -> String:
	return PEOPLE[id].name


func _write_documents() -> void:
	var sales := PackedStringArray()
	var aid := PackedStringArray()
	for id: String in ids():
		sales.append("%s: %s." % [PEOPLE[id].name, HABITS[habit[id]][2]])
		aid.append("%s: %s." % [PEOPLE[id].name, WOUNDS[wound[id]][0]])
	documents = [
		{"name": "livro paroquial", "stage": 1, "hand": "sexton", "title": "Igreja — livro paroquial", "key": true,
			"text": "Ano da seca. A fera de Barro Preto só anda na lua cheia. Chumbo não a para. Só a prata a derruba. Deus tenha pena de quem a carrega sem saber."},
		{"name": "caderno do Jonas", "stage": 1, "hand": "rough", "title": "Cabana — caderno do caçador", "key": true,
			"text": "Três luas vigiando. A doença passa pelo dente. O mordido não lembra de nada de manhã. Só volta a ser gente se morrer quem mordeu. Matar o mordido é matar um inocente."},
		{"name": "cerca do curtume", "stage": 2, "hand": "", "title": "Cerca do curtume — sob a luz roxa", "key": true,
			"text": "Sangue velho lavado, em forma de dentada. Presa na farpa ao lado, %s. Quem se agachou aqui esperou muito tempo antes do bote." % HABITS[habit[elder]][1]},
		{"name": "caderneta da venda", "stage": 2, "hand": "ledger", "title": "Venda — caderneta do fiado", "key": true,
			"text": "O que cada um manda separar toda semana. " + " ".join(sales)},
		{"name": "bilhete do Jonas", "stage": 3, "hand": "rough", "title": "Toco na mata — bilhete preso com faca", "key": true,
			"text": "Para quem vier. Na última lua atirei sal grosso no lobo mais novo. Pegou %s. De manhã a pessoa vai tratar sem saber por quê." % WOUNDS[wound[young]][1]},
		{"name": "curativos", "stage": 3, "hand": "note", "title": "Igreja — caderno de curativos", "key": true,
			"text": "Curativos desta semana, para prestar conta das gazes. " + " ".join(aid)},
		# Pistas falsas: tudo aponta para o caçador, e nada o culpa.
		{"name": "camisa rasgada", "stage": 0, "hand": "", "title": "Cabana — camisa com sangue",
			"text": "Camisa de homem grande, rasgada e dura de sangue. No chão, uma corrente grossa presa a uma argola. O cadeado está do lado de fora."},
		{"name": "papel do galinheiro", "stage": 0, "hand": "note", "title": "Galinheiro — recado de dois meses atrás",
			"text": "Sumiram três galinhas. No chão, papel de chocolate e penas. Deve ser a raposa outra vez. Arrumar a tela no sábado."},
		{"name": "nota de caça", "stage": 0, "hand": "rough", "title": "Cabana — nota pregada na parede",
			"text": "Mês passado acertei um javali na anca, perto do riacho. Fugiu para o mato. Não era o que procuro."},
		# Sem relação com o caso.
		{"name": "receita", "stage": 0, "hand": "note", "title": "Cozinha — receita de pão",
			"text": "Duas medidas de farinha, uma de água morna, fermento e sal. Sovar até descansar o braço. Assar em forno baixo."},
		{"name": "calendário", "stage": 0, "hand": "print", "title": "Parede — calendário do curtume",
			"text": "Couros Werner. Entregas às terças. Dezembro traz desconto em arreios e botinas."},
		{"name": "convite", "stage": 0, "hand": "print", "title": "Mesa — convite da quermesse",
			"text": "Quermesse de Santa Luzia. Leilão de prendas, quadrilha e canjica. Levem cadeiras."},
		{"name": "desenho", "stage": 0, "hand": "note", "title": "Banco — desenho de criança",
			"text": "Uma vaca grande, um sol e o nome Cecília escrito ao contrário."},
		{"name": "conta de luz", "stage": 0, "hand": "print", "title": "Gaveta — conta de luz",
			"text": "Consumo do mês. Pagar até o dia dez para evitar o corte do fornecimento."},
		{"name": "bilhete sem nome", "stage": 0, "hand": "note", "title": "Varal — bilhete dobrado",
			"text": "Lavei a camisa antes que acorde. Não pergunte nada. Se perguntar, diga que foi o vinho."},
	]


func _write_sheet() -> void:
	var names := ids().map(func(id: String) -> String: return String(PEOPLE[id].name).to_lower())
	names.append("jonas")
	var habit_terms := HABITS.map(func(entry: Array) -> String: return entry[0])
	var wound_terms := WOUNDS.map(func(entry: Array) -> String: return entry[0])
	var elder_name := name_of(elder).to_lower()
	var young_name := name_of(young).to_lower()
	sheet = [
		[
			{"id": "quando", "label": "Quando ele anda", "accept": ["lua cheia"], "reject": ["seca", "sábado"]},
			{"id": "arma", "label": "O que o derruba", "accept": ["prata"], "reject": ["chumbo", "sal", "faca"]},
			{"id": "cura", "label": "O que devolve o mordido", "accept": ["quem mordeu"], "reject": ["inocente", "prata"]},
		],
		[
			{"id": "deixou", "label": "O que ficou na cerca", "accept": [HABITS[habit[elder]][0]], "reject": _without(habit_terms, HABITS[habit[elder]][0])},
			{"id": "velho", "label": "Quem mordeu", "accept": [elder_name], "reject": _without(names, elder_name)},
		],
		[
			{"id": "ferida", "label": "Onde o sal pegou", "accept": [WOUNDS[wound[young]][0]], "reject": _without(wound_terms, WOUNDS[wound[young]][0])},
			{"id": "novo", "label": "Quem foi mordido", "accept": [young_name], "reject": _without(names, young_name)},
		],
	]


static func _without(list: Array, keep: String) -> Array:
	return list.filter(func(entry: String) -> bool: return entry != keep)


## O que cada morador diz, por etapa da ficha em aberto. As falas não mudam com
## o sorteio: quem é lobo sai dos papéis, não da conversa.
const LINES := {
	"benta": ["Benta: “Pus o xale porque esfria cedo. E tranco a porta antes das nove.”",
		"Benta: “Eu pego menino, não pego bicho. Procurem na mata, naquele Jonas.”",
		"Benta: “Lua assim, ninguém nasce direito. Rezem.”"],
	"davi": ["Davi: “O curtume fede o dia todo. À noite fede diferente.”",
		"Davi: “Dizem que o Jonas tem corrente em casa. Corrente para quê?”",
		"Davi: “Seu Otto mandou eu não ficar até tarde. Ordem de patrão.”"],
	"rosa": ["Rosa: “Vendo fiado para a vila toda. Está tudo na caderneta, no balcão.”",
		"Rosa: “Quem compra o quê? Leiam. Eu não falo de freguês.”",
		"Rosa: “Fechem minha janela quando saírem.”"],
	"tiao": ["Tião: “Carne some do gancho. Não é rato.”",
		"Tião: “Se eu pego o Jonas rondando meu quintal, capo.”",
		"Tião: “O sino toca e eu tranco tudo. Façam o mesmo.”"],
	"celia": ["Célia: “As crianças desenham um cachorro em pé. Todas, a mesma coisa.”",
		"Célia: “O padre anota cada gaze que gasta. Perguntem na igreja.”",
		"Célia: “Se ele fosse culpado, por que avisaria a gente para ficar em casa?”"],
	"otto": ["Otto: “Meu curtume, minhas regras. Não mexam na forja sem motivo.”",
		"Otto: “A cerca está manchada há semanas. Lavei, voltou a aparecer no escuro.”",
		"Otto: “Vocês trouxeram coisa que brilha no escuro? Então olhem a cerca.”"],
	"inacio": ["Padre Inácio: “O livro está no altar. A casa de Deus não esconde papel.”",
		"Padre Inácio: “Os castiçais são da paróquia. Se for para salvar alguém, levem.”",
		"Padre Inácio: “Quando o sino tocar, tragam quem puderem para dentro.”"],
	"nena": ["Nena: “Lavo para a vila inteira. Sangue sai com água fria.”",
		"Nena: “Cada um que me traz roupa rasgada diz que foi o arame.”",
		"Nena: “Eu não pergunto. Lavadeira que pergunta perde freguês.”"],
}
const JONAS_LINES := [
	"Jonas: “Sim, a corrente é minha. Não é para mim.”",
	"Jonas: “Quem mordeu sabe o que é. Quem foi mordido, não. Não confundam.”",
	"Jonas: “Fundam a prata na forja. E não errem.”",
]
const REFUGEE_LINES := {
	"zulmira": "Dona Zulmira: “No meu tempo o sino tocava uma vez por lua.”",
	"pedrinho": "Pedrinho: “Eu vi um cachorro grande andando de pé.”",
	"cecilia": "Cecília: “Vocês vão ficar até de manhã?”",
	"nicanor": "Nicanor: “Três entradas: a porta e as duas janelas. Giz segura um tempo.”",
}


func line(id: String, stage: int) -> String:
	if id == "jonas":
		return JONAS_LINES[stage - 1]
	if REFUGEE_LINES.has(id):
		return REFUGEE_LINES[id]
	return LINES[id][stage - 1]
