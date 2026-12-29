## Documentos, ficha e moradores do Caso 5. Nenhum texto conclui nada: cada
## resposta pede dois ou mais papéis. `stage` 0 é pista falsa ou objeto sem
## relação com o caso, legível a qualquer hora. Textos e nomes são *proposta*.
extends RefCounted

const STAGE_TITLES := ["Quem era ela", "O que fizeram com ela", "Onde estão as filhas"]

## Ficha: um trecho vale quando é curto, cita um termo de `accept` e nenhum de `reject`.
const SHEET: Array = [
	[
		{"id": "nome", "label": "Nome de solteira", "accept": ["duarte"], "reject": ["vidal", "odete", "prado"]},
		{"id": "apelido", "label": "Como a chamavam", "accept": ["lena"], "reject": ["helena", "odete", "clarinha"]},
		{"id": "oficio", "label": "Ofício", "accept": ["costur"], "reject": ["serraria", "pensão", "quarto", "onde"]},
	],
	[
		{"id": "arquivou", "label": "Quem arquivou a queixa", "accept": ["moura"], "reject": ["sales", "bento", "augusto"]},
		{"id": "louca", "label": "Quem a chamou de louca", "accept": ["sales"], "reject": ["moura", "bento", "augusto"]},
		{"id": "plano", "label": "O que o marido planejava", "accept": ["levo", "levar"],
			"reject": ["matar", "vender", "flores", "vestido"]},
	],
	[
		{"id": "comodo", "label": "O cômodo onde estão", "accept": ["costuro", "de costura", "dos fundos"],
			"reject": ["crianças", "banheiro", "poço", "rio", "costureira"]},
		{"id": "mandou", "label": "Quem mandou fechar", "accept": ["prefeit"], "reject": ["padre", "sales", "augusto"]},
	],
]

## Na ordem de RemansoMap.PROOF_SPOTS.
const DOCUMENTS: Array = [
	# 0–2: quem era ela.
	{"name": "livro de casamentos", "stage": 1, "hand": "sexton", "title": "Capela — livro de casamentos", "key": true,
		"text": "12 de maio. Casaram-se A. Vidal, serraria, e Helena Duarte, 19 anos. Madrinha: Odete Prado. A noiva chorou e disse que era de alegria."},
	{"name": "porta-retrato", "stage": 1, "hand": "note", "title": "Armazém — porta-retrato no balcão",
		"text": "No verso da foto: Lena e as meninas, Clarinha e Inês, no portão de casa. Que Deus guarde as três."},
	{"name": "recibo", "stage": 1, "hand": "ledger", "title": "Armazém — recibo de aviamentos",
		"text": "Três metros de renda e linha branca, fiado, para a costureira do casarão. Vai reabrir o próprio vestido de noiva. Assina: Lena."},
	# 3–5: o que fizeram com ela.
	{"name": "queixa", "stage": 2, "hand": "print", "title": "Delegacia — queixa de 9 de junho", "key": true,
		"text": "Helena V. declara que o marido lhe bate e tranca a porta. Arquive-se: briga de casal. Del. R. Moura."},
	{"name": "bilhete", "stage": 2, "hand": "rough", "title": "Pensão — bilhete sem envelope", "key": true,
		"text": "Odete, no sábado levo as meninas para a capital. Ela não precisa saber antes. Guarde meu chapéu. A."},
	{"name": "laudo", "stage": 2, "hand": "print", "title": "Consultório — laudo",
		"text": "H. V., 27 anos. Queixas fantasiosas contra o esposo. Histeria. Recomendo repouso. 2 de junho. Dr. A. Sales. Ficha: primeira consulta em 9 de junho."},
	# 6–8: onde estão as filhas.
	{"name": "carta", "stage": 3, "hand": "diary", "title": "Casarão — carta não enviada", "key": true,
		"text": "Ele quer levar as minhas filhas. Não vai. Dei banho nelas, pus a camisola, e agora dormem onde eu costuro. Falem baixo quando entrarem."},
	{"name": "conta do pedreiro", "stage": 3, "hand": "ledger", "title": "Delegacia — conta do pedreiro",
		"text": "Parede nova no térreo do casarão, fechando o cômodo dos fundos. Serviço de uma noite, sem perguntas. Pago pela prefeitura."},
	{"name": "livro do padre", "stage": 3, "hand": "sexton", "title": "Casa paroquial — livro do Padre Bento", "key": true,
		"text": "Dois caixões pequenos desceram vazios, por ordem do prefeito. Rezei assim mesmo. A família, dirão, mudou-se para o litoral."},
	# 9–14: pistas falsas e objetos sem relação.
	{"name": "bilhete anônimo", "stage": 0, "hand": "rough", "title": "Borracharia — bilhete amassado",
		"text": "Foi a Odete. Ela queria a casa e o marido. Procurem no poço dos Vidal."},
	{"name": "notas da serraria", "stage": 0, "hand": "ledger", "title": "Cozinha — notas da serraria",
		"text": "Quarenta tábuas de pinho, frete pago. Duas serras para amolar. Folga de sábado cancelada."},
	{"name": "receita", "stage": 0, "hand": "note", "title": "Casa da Zefa — receita",
		"text": "Chá de erva-cidreira para quem não dorme. Três folhas, sem açúcar. Acender uma vela para as almas."},
	{"name": "calendário", "stage": 0, "hand": "", "title": "Oficina — calendário de parede",
		"text": "Folhinha de uma loja de pneus. Agosto circulado, com a palavra revisão."},
	{"name": "desenho", "stage": 0, "hand": "note", "title": "Casarão — desenho no quarto de cima",
		"text": "Um cachorro, uma casa e um sol. Para a tia Marta, da sua sobrinha Bia."},
	{"name": "convite", "stage": 0, "hand": "print", "title": "Casarão — convite de festa",
		"text": "Festa de Nossa Senhora do Remanso. Quermesse, leilão de prendas e baile. Traga um prato."},
]

## O que cada morador diz, por etapa da ficha em aberto.
const NPCS := {
	"cida": ["Dona Cida: “Os Vidal? Se mudaram para o litoral, coisa antiga.”",
		"Dona Cida: “Vendi muito pano para aquela casa. Não pergunte para quê.”",
		"Dona Cida: “Eu vi o vestido molhado. Fechei a porta. Deus me perdoe.”"],
	"amaro": ["Seu Amaro: “Se virem uma moça na estrada, não parem.”",
		"Seu Amaro: “Meu pai dirigia para o seu Augusto. Nunca quis falar da última viagem.”",
		"Seu Amaro: “Ele saiu da cidade sozinho, naquela noite. Sem criança nenhuma.”"],
	"bento": ["Padre Bento: “O livro de casamentos está no altar. Leiam, se precisarem.”",
		"Padre Bento: “Era uma mulher doente. Foi o que nos disseram.”",
		"Padre Bento: “Há coisas que escrevi para não ter de dizer.”"],
	"sales": ["Dr. Sales: “Não atendo a esta hora.”",
		"Dr. Sales: “Histeria. Assinei e assinaria de novo.”",
		"Dr. Sales: “Saiam. Aquela parede não é problema meu.”"],
	"zefa": ["Zefa: “Ela era boa. Costurava para a cidade toda.”",
		"Zefa: “Apanhava calada. Quando falou, riram.”",
		"Zefa: “Ouvi as meninas naquela noite. Não voltei para ver.”"],
}
