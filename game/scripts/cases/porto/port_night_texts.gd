## Textos da noite, das manhãs e dos finais (docs/secoes/C4_FALAS.md, seções 8 a 12).
## tools/porto_confere.py compara este arquivo com o documento aprovado.
extends RefCounted

const ASIDES := {
	"apart": "Se eu não fizer o sinal, não sou eu.", "myself": "Eu acabei de sair dali.", "sign": "Faz o sinal.", "row": "Um deles não respira.",
	"name": "É assim que você se chama.", "morning": "Acabou.",
}
## Moradores armados: ao ver, ao perder de vista, ao baixar a arma.
const MOB := {
	"graca": ["“Parado! Mostra a mão. A outra!”", "“Estava aqui. Estava aqui agora.”", "“Espera. São eles. São eles de verdade.”"],
	"donato": ["“Não corre que é pior!”", "“Foi para a água?”", "“Abaixa isso. Eu atravessei esse homem.”"],
	"celso": ["“É ele, olha a cara dele!”", "“Some igual a fumaça.”", "“Então tem dois.”"],
	"zeca": ["“Fica aí. Fica aí, pelo amor de Deus.”", "“Eu não cavo mais nenhuma.”", "“Está bem. Está bem.”"],
	"evaristo": ["“Esse eu conheço.”", "“Ele volta. Sempre bate na porta.”", ""],
}
const ACCUSED := "“Foi você! Eu vi você!”"
const COPY := ["“Boa noite. Perdidos?”", "“Por aqui. Eu mostro.”", "“Foi ele, eu vi. Foi aquele ali.”"]
## Originais: ao ser achado e o que conta.
const HELD := {
	"lurdes": ["“Acende. Não, não acende. Ele volta quando… quando tem luz.”", "“Ele me perguntou como era o rosto dele. Eu falei que era bonito. Ele disse: você falou isso para todos.”"],
	"moraes": ["“Minha arma. Cadê a… não. Não precisa.”", "“Ele faz a minha voz melhor que eu. Mais calma.”"],
	"otavio": ["“Não bebam nada aqui.”", "“Ele me deu café. Dez gotas. Contou em voz alta.”"],
	"irene": ["“Ele me deixou a chave. Disse que eu ia esquecer.”", "“É educado. É a pior parte.”"],
	"other": ["“Eu estava na minha porta. Eu me vi… eu me vi passar.”", "“Ele pede para a gente não piscar.”"],
}
const SHOT := "“Assim está bom?”"
const LAST := "“Saí bem?”"

const MORNINGS := {
	"lurdes": ["“Eu não estava na rua. Estava? Não. Eu… não.”", "“Ponho dois cafés e jogo um fora.”"],
	"moraes": ["“Não sei que palavra escrever desta vez.”", "“Prendi o Evaristo. Ele agradeceu a janta.”"],
	"evaristo": ["“Não era ele. Era?”", "“Ela disse que tinha esquecido a chave.”"],
	"irene": ["“Agora são dois que ninguém matou.”", ""],
	"nico": ["“O relógio dele estava no braço certo. Eu olhei. Eles podiam ter olhado.”", "“Ela deixou o portão aberto para vocês.”"],
	"zeca": ["“Mais uma. Está tudo regado.”", "“Não tem mais lugar na sombra.”"],
}
const COPY_MORNING := "“Que noite. Vocês comeram alguma coisa?”"
const LOSSES := {
	"prescription": {"side": "case", "tool": "", "place": "Praça", "title": "Receita no bolso", "hand": "note", "cards": ["arson"], "text": "10 gotas. Perdão."},
	"irene_letter": {"side": "case", "tool": "", "place": "Casa de Jonas", "title": "Carta de Irene", "hand": "diary", "cards": ["evaristo", "mistaken"],
		"text": "O da mesa pegou a colher com a outra mão. Eu vi antes de o seu Evaristo levantar. Não falei a tempo."},
}
const NICO_AGAIN := "“Olha a minha mão. Queimada dos dois lados. Isso ele não faz igual.”"
const NICO_WINDOWS := "“Nas janelas é tudo papel. Quase tudo.”"

const ASK_HOME := "“Diz uma coisa que só você sabe.”"

const QUESTION := "O que dizer a Evaristo?"
const CHOICES := [["O da mesa era o bicho.", "truth"], ["Foi o monstro.", "lie"]]


## Falas do final: [quem, fala].
static func scene(ending: Dictionary) -> Array:
	var dead: Array = ending.get("dead", [])
	if "irene" in dead:
		return [["evaristo", "“E desta vez? Desta vez eu acertei?”"], ["", "Ninguém responde."]]
	match String(ending.get("who", "")):
		"evaristo": return []
		"irene": return [["evaristo", "“Ela nunca gostou do mar.”"]]
		"nico": return [["nico", "“Cuidado, por favor. Dói.”"]]
	return [["lurdes", "“Por conta da casa.”"]]


static func has_choice(ending: Dictionary) -> bool:
	return ending.get("who", "") == "evaristo" and not "irene" in ending.get("dead", [])


static func reply(fate: String) -> Array:
	if fate == "truth":
		return [["evaristo", "“Era.” Ele pousa o gancho no colo. “Ele disse que tinha esquecido a chave.”"]]
	return [["evaristo", "“Eu sabia. Conheço aquilo.” Ele volta à rede."], ["irene", "“Obrigada. Por ele.”"]]


## A notícia, na estrada: [quem, fala].
static func radio(ending: Dictionary) -> Array:
	var who := "Donato" if ending.get("who", "") == "nico" else "Nico"
	if ending.get("fate", "") == "truth" or "irene" in ending.get("dead", []) and ending.get("who", "") == "evaristo":
		return [who, "“É o Nico, de Porto Amaro. O Evaristo não sai mais de casa. Ele deixa a porta aberta.”"]
	if ending.get("fate", "") == "lie":
		return [who, "“É o Nico. O Evaristo ensina os meninos a reconhecer o bicho. Ele explica muito bem.”"]
	return [who, "“É o %s. Aqui está tudo ótimo. Todo mundo diz.”" % who]
