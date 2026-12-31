## Textos da noite, das manhãs e dos finais (docs/secoes/C2_FALAS.md, seções 6 e 8 a 10).
extends RefCounted

const ASIDES := {
	"voice": "Fala outra coisa.", "voice_solo": "Diz outra coisa.", "dragged": "Segue o risco na neve.", "nora": "Consegue andar?",
	"ready": "Falta ele.", "buried": "Ele já saiu disso uma vez.", "morning": "Acabou.",
}

## A imitação é sempre a mesma: palavras, pausas e tom. [frase, de quem é a voz].
const VOICES := {
	&"voice_anselmo": ["“Aqui… me ajuda. Eu não sinto as pernas.”", "anselmo"],
	&"voice_pine": ["“Achei ele. Vem ver.”", "lauro"],
	&"voice_davi": ["“Já comeu? Senta perto do fogão.”", "davi"],
	&"voice_baltazar": ["“Dou café, dou combustível.”", "baltazar"],
	&"voice_inacio": ["“Esperem lá fora.”", "inacio"],
	&"voice_shout": ["“Aqui embaixo!”", "beto"],
}
const NORA := {
	"arrive": "“Não corre. Ele ouve pé, não ouve voz baixa.”",
	"tied": "“Não puxa a corda. Aperta. Deixa que eu faço.”",
	"plate": "“Ele traz todo dia. Eu viro o prato, e ele desvira.”",
	"tomas": "“Às vezes ele olha as mãos e lembra. Dura uns dez segundos. A gente anda nesses dez.”",
	"davi": "“Ele disse que ia buscar gente.” Ela conta nos dedos. “Achei que era longe.”",
	"out": "“Eu tinha esquecido que o frio cheira.”",
	"bait": "“Tomás. Sou eu. Vem.”",
}
## Provas que a convencem, na ordem em que valem.
const LEVER := [
	[["stick", "lots"], "“Então foi por isso que o Davi não chorou.” Ela pega a alavanca. “Grita quando for a hora.”"],
	[["tape_chamber"], "“Ele guardou a voz de todo mundo. A dele, não.” Ela pega a alavanca."],
	[["claws", "corpse"], "“Ele tinha medo de altura.” Ela pega a alavanca."],
]
const LEVER_NONE := "“Não me pede isso.” Ela põe a mão na alavanca, sem fechar os dedos."

const DOOR := ["Zulmira: “Quem é? Diz uma coisa que não seja sopa.”", "Baltazar: “Ainda tem lenha para meia hora. Mentira. Para dez minutos.”"]
const DOOR_ALONE := ["Zulmira: “Quem é? Diz uma coisa que não seja sopa.”"]
const STOVE_OUT := "Beto, no rádio: “O fogão apagou. Alguém traz fogo. Por favor.”"
const STOVE_LIT := "Zulmira: “Agora sim. Não deixo apagar de novo.”"
const ROOF := "Beto, no rádio: “Telhado. Agora. No telhado.”"
const DAVI_CAUGHT := "Davi: “Eu só queria que ninguém descesse. Está todo mundo tão bem.”"
const DAVI_COMES := "Davi: “Claro. Eu ajudo. Vocês já comeram?”"
const LAST_WORD := "“Nora?”"

## Provas que só a noite mostra. Não contam para a tarde cair.
const CATALOG := {
	"ore_sack": {"side": "creature", "tool": "", "place": "Boca da mina", "title": "Saco de minério", "optional": true, "cards": ["fire"],
		"text": "Prata em pedra. Há pegadas dele em volta do saco, e uma em cima."},
	"dug_out": {"side": "creature", "tool": "", "place": "Galeria", "title": "A galeria caída", "optional": true, "cards": ["fire"],
		"text": "A rocha cobriu tudo. Do outro lado, já se ouve unha."},
	"stopped_by_light": {"side": "creature", "tool": "", "place": "Mata", "title": "O limite da luz", "optional": true, "cards": ["fire"],
		"text": "Ele parou onde a chama acabava, e ficou."},
}

## Provas das manhãs depois de uma perda.
const LOSSES := {
	"fifth_day": {"side": "case", "tool": "", "place": "Barraco do chefe", "title": "Caderno aberto no 5º dia", "hand": "ledger", "cards": ["baltazar", "nora"],
		"text": "Dia 5. Parei. O cano batia. Mandei cobrir com lona."},
	"paiol_key": {"side": "case", "tool": "", "place": "Barraco do chefe", "title": "Chave do paiol", "cards": [],
		"text": "Pendurada no prego, com a etiqueta virada para fora."},
	"gnawed_rope": {"side": "creature", "tool": "", "place": "Enfermaria", "title": "Corda roída", "cards": ["davi_beast"],
		"text": "Roída por dentro da porta. As marcas são de dente, e são muitas."},
	"changed_trail": {"side": "creature", "tool": "", "place": "Enfermaria", "title": "Rastro de bota", "cards": ["davi_beast", "wendigo"],
		"text": "Bota, bota, bota. Depois um pé descalço, comprido demais."},
}

## Saudação depois da perda de Baltazar e depois da de Inácio.
const MORNINGS := {
	"zulmira": ["“Quatro canecas na mesa. A dele eu não lavo hoje.”", "“Sentei esse homem à minha mesa. Repeti o prato dele.”"],
	"inacio": ["“Eu devia ter mostrado a ficha. Está aqui, toma.”", ""],
	"beto": ["“Ele me xingava todo dia. Está muito quieto.”", "“Ele me deu o pudim dele. Por que ele não quis o pudim?”"],
	"davi": ["“Que perda. Eu faço o jantar hoje.”", ""],
}
const BETO_AGAIN := "“Pergunta outra coisa. Qualquer coisa. Aí vocês sabem que sou eu.”"

const CHOICES := [["Que fique com vocês.", "deliver"], ["Ele vai com a gente, para longe.", "away"]]
const WAKE_NORA := "Você acorda no escuro, amarrado. Alguém respira ao seu lado."
const WAKE_ALONE := "Você acorda no escuro, amarrado."


## Falas do final: [quem, fala], conforme o que se respondeu e o que se fez.
static func scene(ending: Dictionary) -> Array:
	var who := String(ending.get("who", ""))
	var dead: Array = ending.get("dead", [])
	var nora: bool = ending.get("nora", "") != "morta"
	if ending.get("davi", "") == "isca":
		var lines: Array = []
		if nora:
			lines.append(["nora", "“Ele sabia que era isca?”"])
		lines.append(["", "Ninguém responde."])
		return lines
	if ending.get("davi", "") in ["mudado", "morto"]:
		return [["zulmira", "“Então o Tomás não era. Diz de novo. Devagar.”"]] if who == "davi" else [["zulmira", "“Não me conta quem era. Hoje, não.”"]]
	match who:
		"davi":
			return [["", "Os palitos estão na mesa."], ["zulmira", "“Tem um talho aqui.”"], ["davi", "“Vocês também iam querer saber.”"]]
		"baltazar" when not "baltazar" in dead:
			return [["baltazar", "“É roubo, não é matança.”"], ["", "Ele repete, já do lado de fora."]]
	return [["davi", "“Ele não era mau. Era a fome.”"], ["", "Davi serve o café."]]


static func has_choice(ending: Dictionary) -> bool:
	return ending.get("who", "") == "davi" and not ending.get("davi", "") in ["isca", "mudado", "morto"]


static func reply(fate: String) -> Array:
	return ["baltazar", "“Dezenove dias, Davi. A gente vem ver se sobrou.”"] if fate == "deliver" else ["davi", "“Obrigado. De verdade.” Pausa. “Vocês já comeram?”"]


## A notícia de Beto, na estrada.
static func radio(ending: Dictionary) -> String:
	match String(ending.get("fate", "")):
		"deliver": return "“É o Beto. A gente foi ver. Não sobrou.”"
		"away": return "“É o Beto. Sobrou uma caneca. A Zulmira não lava.”"
	if ending.get("davi", "") in ["isca", "mudado", "morto"]:
		return ""
	return "“É o Beto. O Davi está cozinhando agora. Todo mundo elogia.”"
