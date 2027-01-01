## Textos da noite, das manhãs e dos finais (docs/secoes/C3_FALAS.md, seções 8 a 10).
extends RefCounted

const WARDS := {"abrigo": "Abrigo", "infantil": "Infantil", "consultas": "Consultas", "servico": "Serviço", "subsolo": "Subsolo"}
const NUMBERS := ["Um.", "Dois.", "Três.", "Quatro.", "Cinco.", "Seis.", "Sete.", "Oito.", "Nove.", "Dez."]

## Dalva, no alto-falante.
const SPEAKER := {
	"abrigo": "“No quarto grande, meu amor. Entre as camas.”",
	"infantil": "“Pertinho de mim. Vem ver a mamãe também.”",
	"consultas": "“Na sala dos papéis. Devagarinho, que é de vidro.”",
	"servico": "“Na cozinha, meu amor. Devagarinho.”",
	"subsolo": "“Aí pertinho de você. Que sorte.”",
}
const SPEAKER_FIRST := "“Boa noite, visitas. Fiquem quietinhos, e acaba logo. É o que eu digo a todo mundo.”"
const SPEAKER_FOOLED := "“Ali, meu bem. Ali.”"
const SPEAKER_SMART := "“Ai, que gente esperta.”"
const SPEAKER_SLOW := "O microfone abre. Só a respiração. Demora."
const SPEAKER_TIRED := "“Não me perguntem hoje, meu amor. A mamãe está cansada.”"
const SPEAKER_BOX := "“Isso é dele. Vocês não têm vergonha?”"
const SPEAKER_DARK := "A voz vem sem alto-falante, do alto da escada. “Miguel?”"

const TAPE := "A fita da canção, no alto-falante. Ala %s."

const PRATES := {
	"answer": "Prates: “Qual ala?”", "done": "Prates: “Feito. A outra morreu.”", "refuse": "Prates: “Se eu forçar, ficamos todos no escuro. Todos.”",
	"last": "Prates: “É o mesmo circuito daquela noite. Dessa vez eu conto certo.”",
}
const IVONE := {"phone": "Ivone, no telefone: “Tem alguém batendo no cano aqui. Não é um de vocês, é?”",
	"alone": "Ivone: “Eu sei que é perigoso. Mas ele está lá embaixo, em pé. Ninguém devia ficar em pé tanto tempo.”"}
const ASIDES := {"more": "Ele ainda quer jogar."}
const NOBODY := "Chama. Ninguém atende."

## Dalva, dentro da sala das banheiras.
const DALVA := {
	"enter": "Dalva: “Pode sair, meu amor. A mamãe achou você.”",
	"stay": "Dalva: “Ele tem medo do escuro. Vocês não sabem disso. Ninguém pergunta.”",
	"none": "Dalva: “Então liga.” Ela não se mexe.",
	"end": "Dalva: “Pode mexer, meu amor. Já pode mexer.”",
}
## Prova que a tira da água: [nome na lista, fala].
const PLEAS := {
	"tape_room": ["A fita do quarto", "Dalva: “Eu cantava para ele não ouvir os gritos.” Ela solta a borda."],
	"request": ["O pedido no bolso", "Dalva: “Eram adultos.” Ela olha para a mão. “Eu escolhia adultos.” Ela solta a borda."],
	"osorio": ["Osório", "Dalva: “Ele não tinha ninguém. Eu pensei: ninguém vai chorar.” Ela solta a borda."],
}
const BOUND := "“Quando eu virar, ninguém respira.”"

const LURES := {"pan": "Tampa de panela", "radio": "Rádio a pilha", "alarm": "Despertador de corda", "bell": "Sino da capela"}

## Provas que só a noite mostra. Não contam para a tarde cair.
const CATALOG := {
	"osorio": {"side": "case", "tool": "", "place": "Depósito", "title": "Osório", "optional": true, "cards": ["dalva"],
		"text": "De pé, entre as caixas, com o dedo nos lábios. No bolso, a etiqueta do leito 12."},
}

## Provas das manhãs depois de uma perda.
const LOSSES := {
	"ivone_hand": {"side": "case", "tool": "", "place": "Pé da escada", "title": "A mão de Ivone", "cards": ["dalva"],
		"text": "O pedido escrito e a chave da grade, na mão fechada."},
	"confession": {"side": "case", "tool": "", "place": "Casa de força", "title": "Verso do registro", "hand": "note", "cards": ["prates", "dalva"],
		"text": "Ela pediu, eu liguei. Assinei porque sempre assino. A chave das banheiras está no meu boné."},
}

## Saudação depois da perda de Ivone e depois da de Prates.
const MORNINGS := {
	"dalva": ["“Ela foi atrás do irmão. Família é assim.” Ela dobra o casaco de Ivone.", "“Ele estava cansado há trinta anos.”"],
	"prates": ["“Ouvi os passos dela pelo telefone. Depois ouvi ela parar.”", ""],
	"rubens": ["“Eu devia ter descido. Eu sempre devia ter alguma coisa.”", "“Quem é que vai cuidar do motor? Eu. Claro. Eu.”"],
	"amadeu": ["“Saí com quarenta e voltei a contar. Falta uma.”", "“Fica um lugar no barco. Vou deixar vazio.”"],
	"neide": ["“Ela me pediu a lanterna. Eu dei. Eu dei.”", "“Ele chorou naquela noite também. Ninguém perguntou por quê.”"],
	"lia": ["“Ela perdeu também?”", "“Ele está ganhando muito. Alguém tem que ganhar dele.”"],
}
const AMADEU_AGAIN := "“Entraram três. Conto toda noite. Continua faltando três.”"

const CHOICES := [["Entregar as provas.", "deliver"], ["Não entregar.", "keep"]]
const QUESTION := "O que fazer com as provas contra Dalva?"
const GIRL := [["lia", "“Ele não responde.” Ela olha para vocês. “Quem ganhou?”"], ["tino", "“Fala que foi empate.”"]]


## Falas do final: [quem, fala], conforme o que se respondeu e o que se fez.
static func scene(ending: Dictionary) -> Array:
	if ending.get("dalva", "") == "morta":
		return [["ivone", "“Todo mundo está chorando por ela.” Pausa. “Vocês, não. Por quê?”"]] if not "ivone" in ending.get("dead", []) else [["amadeu", "Todos choram por ela. Amadeu olha para vocês, e não pergunta."]]
	match String(ending.get("who", "")):
		"dalva":
			return []
		"rubens":
			return [["rubens", "“Tem gente que nasce para levar a culpa. Eu trouxe até o pão.”"], ["dalva", "“Não machuquem ele.”"]]
		"amadeu":
			return [["amadeu", "“Contei quarenta e uma cabeças. Nenhuma olhou para mim.”"]]
	return [["dalva", "“Coitado do Couto. Meu bem, você que é forte: me ajuda a fechar o porão?”"]]


static func has_choice(ending: Dictionary) -> bool:
	return ending.get("who", "") == "dalva" and ending.get("dalva", "") != "morta"


static func reply(fate: String, ivone: bool) -> Array:
	if fate == "keep":
		return [["dalva", "“Onde vai ser o próximo abrigo, Rubens? Vão precisar de alguém à noite.”"]]
	if ivone:
		return [["ivone", "Ela dobra o papel. “Dona Dalva, vem comigo? O barco está saindo.”"], ["dalva", "“Vou, meu bem. Leva a lanterna pequena.”"]]
	return [["amadeu", "“Tem lugar no meu barco, Dona Dalva.”"], ["dalva", "Ela olha para a manga vazia. “Você ficou tão bem, Amadeu.”"]]


## A notícia no rádio, na estrada.
static func radio(ending: Dictionary) -> String:
	if ending.get("dalva", "") == "morta":
		return "“É a Lia. A gente fez um desenho para a Dona Dalva. O Tino pôs ele do lado dela, de chapéu.”"
	if ending.get("who", "") != "dalva":
		return "“É a Lia. Sumiu um moço do abrigo novo. A Dona Dalva disse que ele foi embora de barco.”"
	if ending.get("fate", "") == "keep":
		return "“É a Lia. A Dona Dalva veio com a gente para o abrigo novo. Ela já perguntou onde fica o porão.”"
	if "ivone" in ending.get("dead", []):
		return "“Aqui é o Amadeu. Fui em curva. Demorei. Cheguei sozinho.”"
	return "“Aqui é o Amadeu. Saíram duas no barco. Chegou uma. Não perguntei.”"
