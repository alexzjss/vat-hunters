## Textos da noite, das manhãs e dos finais (docs/secoes/C1_FALAS.md, seções 6 e 8 a 11).
extends RefCounted

const ASIDES := {
	"knock": "Você está aí dentro?", "knock_solo": "Não estou esperando ninguém.", "names": "É uma lista.",
	"coffin": "Seis homens para carregar isso.", "boards": "Ele nunca saiu daqui.", "corpse": "Não pesa nada.",
	"fire": "Lenha.", "morning": "Acabou o frio.",
}

const NAMES: Array[String] = ["Zé Raimundo", "Zé Raimundo", "Cozinheira", "Olívia", "Olívia", "Olívia", "Zé Raimundo", "Ca"]

## Provas que só a noite mostra. Não contam para a tarde cair.
const CATALOG := {
	"pact": {"side": "case", "tool": "", "place": "cemitério", "title": "Pacto no caixão", "hand": "note", "optional": true, "cards": ["olivia", "norberto", "caio"],
		"text": "Ele saiu para beber e caiu na estrada. É o que cada um vai dizer, hoje e sempre. Ninguém pergunta quem foi. Olívia. Norberto. Cida. Caio, com a outra mão. A Teresa não assina, porque dormia."},
	"stones": {"side": "creature", "tool": "", "place": "cemitério", "title": "O caixão", "optional": true, "cards": ["porch"],
		"text": "Pedras de rio."},
	"salt_line": {"side": "creature", "tool": "", "place": "casarão", "title": "Sal na soleira", "optional": true, "cards": ["receive"],
		"text": "O sal segura a porta. Com ela aberta, não segura nada."},
	"iron_back": {"side": "creature", "tool": "", "place": "casarão", "title": "Ferro", "optional": true, "cards": ["receive"],
		"text": "O ferro o espanta. Ele sempre volta para a mesma porta."},
}

## Provas das manhãs depois de uma perda.
const LOSSES := {
	"norberto_hand": {"side": "creature", "tool": "", "place": "casarão", "title": "Norberto na soleira", "cards": ["ghost"],
		"text": "Os joelhos colados na madeira, a mão ainda fechada em punhado. Há sal em volta, só até a metade da porta."},
	"norberto_book": {"side": "case", "tool": "", "place": "casarão", "title": "Caderno do sal", "hand": "ledger", "cards": ["salt", "porch"],
		"text": "Soleira feita. Tábua 4 trocada. Três e uma, às 2h. Não abri. / Soleira feita. Três e uma, às 3h. Não abri. / Varreram. Vou lá."},
	"olivia_chair": {"side": "creature", "tool": "", "place": "vila", "title": "Olívia em casa", "cards": ["ghost"],
		"text": "Sentada de frente para a porta, de vestido passado, com duas xícaras servidas."},
	"olivia_letter": {"side": "case", "tool": "", "place": "vila", "title": "Carta para Teresa", "hand": "note", "cards": ["teresa", "locked_out"],
		"text": "Teresa, eu disse a eles que fui eu. Errei a fechadura, e eles perceberam. Eu estava na escada e vi você arrastar o banquinho. Podia ter descido e não desci. Hoje abro eu. Mãe."},
	"teresa_truth": {"side": "case", "tool": "talk", "place": "vila", "title": "Teresa: a porta", "cards": ["teresa", "locked_out"],
		"text": "“Eu arrastei o banquinho, peguei a chave e dei duas voltas. Ele bateu até as quatro. Eu contei.”"},
	"teresa_body": {"side": "case", "tool": "", "place": "capela", "title": "Teresa na capela", "cards": ["teresa"],
		"text": "Na palma da mão, uma cicatriz antiga: argola redonda e duas voltas."},
	"simao_note": {"side": "case", "tool": "", "place": "capela", "title": "Bilhete na capela", "hand": "note", "cards": ["porch"],
		"text": "Fui para a minha irmã. A cova do patrão tem pedra. Agora eu digo."},
}
const TRUTH_TOPIC := {"name": "A porta", "line": "“Eu arrastei o banquinho, peguei a chave e dei duas voltas. Ele bateu até as quatro. Eu contei.”", "evidence": "teresa_truth", "locked": true}

## Saudação de cada um depois da perda de Norberto e depois da de Olívia.
const MORNINGS := {
	"cida": ["“Doze anos ele foi lá, e eu fingindo que não via o saco de sal.”", "“Hoje a venda não abre. Entrem.”"],
	"olivia": ["“O Norberto era o único que ainda ia vê-lo.”", ""],
	"teresa": ["“Foi por causa do anúncio. Do meu anúncio.”", "“Perguntem. Hoje eu respondo.”"],
	"caio": ["“A chave era da parede dele. Se eu não tivesse pegado…”", "“Ela ficou sozinha com a porta aberta. Todo mundo sabia.”"],
	"simao": ["“Esse eu enterro direito. Já escolhi o lugar.”", "“Dois. O chão está duro, e eu também.”"],
}
const CAIO_AGAIN := "“Vocês voltaram. Ninguém volta aqui.”"

const CHOICES := [["O que aconteceu.", true], ["Que ele caiu na estrada.", false]]

const NOTE := "Um saco de sal quase vazio e um bilhete: “Uma porta por noite. N.”"
const HANDFUL := "Um punhado de sal, ainda com a forma da mão dele."


## Quem vem até a varanda depois da vitória.
static func visitors(who: String, dead: Array) -> Array:
	# Vencer na segunda tentativa ainda não tem final aprovado: Teresa já morreu, e só Caio pode vir.
	if "teresa" in dead and who != "caio":
		return []
	match who:
		"teresa":
			return ["teresa"] if "olivia" in dead else ["olivia", "teresa"]
		"olivia":
			return ["teresa"] if "olivia" in dead else ["olivia", "teresa"]
		"norberto":
			return [] if "norberto" in dead else ["norberto"]
		"caio":
			return ["caio"]
	return []


## O que se diz na varanda: [quem, fala]; "" é o que se vê.
static func scene(who: String, dead: Array) -> Array:
	if "teresa" in dead and who != "caio":
		return []
	match who:
		"teresa":
			var ask := ["teresa", "“O que vocês vão dizer lá na vila?”"]
			if "olivia" in dead:
				return [["teresa", "“Ela estava na escada. Doze anos, e ela estava na escada.”"], ask]
			return [["olivia", "“Você não estava dormindo.”"], ["teresa", "“A senhora também não.”"],
				["", "Olívia pega a mão da filha, a da cicatriz, e não pergunta nada."], ask]
		"olivia":
			if "olivia" in dead:
				return [["", "Teresa dobra a carta e guarda."], ["teresa", "“Fiquem com a versão dela.”"]]
			return [["olivia", "“Eu já tinha dito que fui eu.”"], ["", "Teresa abre a boca, e a mãe balança a cabeça. Teresa não diz nada."]]
		"norberto":
			return [] if "norberto" in dead else [["norberto", "“As tábuas fui eu que preguei. Serve.”"]]
		"caio":
			return [["caio", "“Eu estava do lado de fora.” Ele mostra a mão. “Mas podem escrever.”"]]
	return []


static func reply(told: bool) -> Array:
	return ["teresa", "“Então eu falo primeiro.”"] if told else ["teresa", "“Obrigada.” Ela não parece aliviada."]


## Cida no rádio, minutos depois, já na estrada.
static func radio(ending: Dictionary) -> String:
	var dead: Array = ending.get("dead", [])
	if "teresa" in dead and not String(ending.get("who", "")) in ["norberto", ""]:
		return ""
	match String(ending.get("who", "")):
		"teresa":
			return "“A Teresa contou, aqui na venda, em voz alta. Ninguém falou nada. Aí o Caio puxou uma cadeira para ela.”" if ending.get("told", false) \
				else "“Enterraram o patrão de novo. Dessa vez o Simão não reclamou do peso.”"
		"olivia":
			return "" if "olivia" in dead else "“A Olívia foi com o guarda, de manhã. Deixou a casa aberta. A Teresa ainda não fechou.”"
		"norberto":
			return "“Puseram na conta do Norberto. Morto não reclama.”" if "norberto" in dead else "“Levaram o Norberto. Ele não disse que não. Nenhum de nós disse.”"
		"caio":
			return "“A oficina fechou. A Teresa ficou um tempo parada na frente.”"
	return "“Obrigada por terem ido. Vocês não perguntaram da porta. Eu ia responder.”"
