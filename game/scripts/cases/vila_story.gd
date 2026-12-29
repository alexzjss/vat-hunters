## Documentos, ficha, moradores e fotos do Caso 7. Nenhum texto conclui nada:
## cada resposta pede dois ou mais papéis. `stage` 0 é pista falsa, objeto sem
## relação ou foto, legível a qualquer hora. Textos e nomes são *proposta*.
extends RefCounted

const STAGE_TITLES := ["A colheita", "Quem estava no poste", "O que segura a palha"]

## Ficha: um trecho vale quando é curto, cita um termo de `accept` e nenhum de `reject`.
const SHEET: Array = [
	[
		{"id": "quando", "label": "Quando a vila escolhe", "accept": ["última noite"], "reject": ["primeira", "missa", "leilão"]},
		{"id": "quem", "label": "Quem escolhe", "accept": ["aníbal", "matos"], "reject": ["nair", "zulmira", "sineiro"]},
		{"id": "recebe", "label": "O que o escolhido recebe", "accept": ["bolo"], "reject": ["xarope", "bingo"]},
	],
	[
		{"id": "nome", "label": "O nome dele", "accept": ["davi"], "reject": ["lia", "osvaldo", "jonas", "menino"]},
		{"id": "oficio", "label": "O que ele fazia", "accept": ["rádio"], "reject": ["caminhão", "professora", "sino"]},
		{"id": "levava", "label": "O que ele levava consigo", "accept": ["medalha"], "reject": ["relógio", "óculos", "chapéu"]},
	],
	[
		{"id": "ordem", "label": "De onde vem a ordem", "accept": ["figueira"], "reject": ["poço", "moinho", "sino"]},
		{"id": "onde", "label": "Onde ela está", "accept": ["pomar"], "reject": ["praça", "milharal", "igreja"]},
		{"id": "quantos", "label": "Quantos ela já tomou", "accept": ["cinco"], "reject": ["seis", "sexto", "quatro"]},
	],
]

## Na ordem de VilaMap.PROOF_SPOTS. Fotos têm `photo` (número do ano).
const DOCUMENTS: Array = [
	# 0–5: a colheita.
	{"name": "programa da festa", "stage": 1, "hand": "print", "title": "Praça — programa da Festa da Colheita", "key": true,
		"text": "Missa, quermesse e leilão de prendas. Na última noite da festa acende-se a fogueira grande. O poste é enfeitado depois."},
	{"name": "recado da sacristã", "stage": 1, "hand": "note", "title": "Igreja — recado preso na porta",
		"text": "Nair, avise o povo: só se escolhe quando a fogueira grande se apagar. Nem antes, nem na missa."},
	{"name": "ata da cooperativa", "stage": 1, "hand": "ledger", "title": "Cooperativa — ata de março", "key": true,
		"text": "O Presidente propõe manter o costume, que salvou a safra. Aprovado sem voto contrário. A escolha cabe a quem preside."},
	{"name": "placa de posse", "stage": 1, "hand": "print", "title": "Cooperativa — placa na parede",
		"text": "Cooperativa de Restolho. Presidente: Aníbal Matos. Doze anos cuidando do que é nosso."},
	{"name": "caderno de receitas", "stage": 1, "hand": "diary", "title": "Pensão — caderno de receitas",
		"text": "Bolo de milho da festa. O primeiro pedaço é de quem vem de fora, nunca dos nossos."},
	{"name": "bilhete da pensão", "stage": 1, "hand": "rough", "title": "Pensão — bilhete no balcão",
		"text": "Zulmira, o quarto 2 está ocupado. Leve o primeiro pedaço antes que durmam. A."},
	# 6–9: quem estava no poste.
	{"name": "registro da pensão", "stage": 2, "hand": "ledger", "title": "Pensão — livro de hóspedes", "key": true,
		"text": "Quarto 2. D. Nogueira, de Rio Preto. Veio por uma semana. Conta paga pela cooperativa. Saída: em branco."},
	{"name": "carta da irmã", "stage": 2, "hand": "diary", "title": "Correio — carta nunca entregue", "key": true,
		"text": "Davi, a mãe pergunta de você. A outra metade da nossa medalha está comigo. Desde a festa você não escreve. Lia."},
	{"name": "ordem de serviço", "stage": 2, "hand": "print", "title": "Torre — ordem de serviço",
		"text": "Conserto da antena repetidora. Técnico de rádio: D. Nogueira. Pagar somente depois da festa."},
	{"name": "caderneta", "stage": 2, "hand": "rough", "title": "Barracão da torre — caderneta molhada",
		"text": "Antena quase pronta. Amanhã vou embora. Esta gente sorri demais. Aperto o meu pedaço de medalha e lembro de casa."},
	# 10–15: o que segura a palha.
	{"name": "diário do fundador", "stage": 3, "hand": "sexton", "title": "Igreja — diário antigo", "key": true,
		"text": "A figueira morta deu fruto quando o forasteiro amanheceu no poste. Desde então ela pede, e nós damos."},
	{"name": "desenho de criança", "stage": 3, "hand": "note", "title": "Escola — desenho na parede",
		"text": "Uma árvore com braços e muitas bocas. Embaixo, em letra torta: a figueira que fala baixinho."},
	{"name": "mapa de plantio", "stage": 3, "hand": "ledger", "title": "Cooperativa — mapa de plantio", "key": true,
		"text": "Talhão norte: pomar velho. Não arar, não colher, não podar. Reserva da presidência."},
	{"name": "recado do podador", "stage": 3, "hand": "rough", "title": "Casa da costureira — recado sob a porta",
		"text": "Não entro mais no pomar velho. Aquela coisa deu figo no frio e o figo tem cheiro de gente."},
	{"name": "caderno da costureira", "stage": 3, "hand": "note", "title": "Casa da costureira — caderno de encomendas", "key": true,
		"text": "Cinco casacos iguais, do mesmo pano. Mais um já cortado, a pedido. Pago adiantado pela presidência."},
	{"name": "contrato", "stage": 3, "hand": "print", "title": "Cooperativa — contrato de compra", "key": true,
		"text": "A VF-17 compra a safra inteira de Restolho enquanto a figueira produzir. Perguntas não fazem parte do preço."},
	# 16–20: as fotos da festa.
	{"name": "foto da festa", "stage": 0, "photo": 1, "hand": "", "title": "Retrato da festa — moldura da praça",
		"text": "Primeira festa depois da seca. O povo sorri diante do milho."},
	{"name": "foto da festa", "stage": 0, "photo": 2, "hand": "", "title": "Retrato da festa — parede da pensão",
		"text": "Festa da Colheita. Dona Zulmira serve a mesa."},
	{"name": "foto da festa", "stage": 0, "photo": 3, "hand": "", "title": "Retrato da festa — sacristia",
		"text": "Bênção das sementes, fim de tarde."},
	{"name": "foto da festa", "stage": 0, "photo": 4, "hand": "", "title": "Retrato da festa — cooperativa",
		"text": "Safra recorde. A diretoria agradece."},
	{"name": "foto da festa", "stage": 0, "photo": 5, "hand": "", "title": "Retrato da festa — escola",
		"text": "Apresentação das crianças na festa do ano passado."},
	# 21–29: cantiga, pistas falsas e objetos sem relação.
	{"name": "cantiga", "stage": 0, "hand": "note", "title": "Escola — a cantiga da colheita",
		"text": "O primeiro vendia fita e não voltou pra casa, a segunda deixou o giz caído pelo chão, o terceiro rodou a noite e deu na mesma estrada, a quarta quis guardar a vila num clarão, o quinto foi subir pra consertar a voz, e o sexto chegou de carro, ainda sem nome entre nós."},
	{"name": "bilhete do poço", "stage": 0, "hand": "rough", "title": "Praça — bilhete no balde do poço",
		"text": "Quem cai no poço volta de noite. Não deixem criança chegar perto."},
	{"name": "queixa do sineiro", "stage": 0, "hand": "print", "title": "Igreja — queixa rabiscada",
		"text": "O sineiro anda de noite. Já o viram subir a torre de chapéu e voltar sem ele."},
	{"name": "carta de uma mãe", "stage": 0, "hand": "diary", "title": "Correio — carta amarelada",
		"text": "Meu menino virou espantalho, dizem as vizinhas. Mentira: foi trabalhar na capital em março."},
	{"name": "aviso do moinho", "stage": 0, "hand": "note", "title": "Armazém — aviso pregado",
		"text": "O moinho range sozinho. É o eixo torto e o vento. Parem de inventar."},
	{"name": "conta de luz", "stage": 0, "hand": "ledger", "title": "Pensão — conta de luz",
		"text": "Consumo de agosto. Vencimento dia 10. Multa de dois por cento."},
	{"name": "santinho", "stage": 0, "hand": "print", "title": "Igreja — santinho de quermesse",
		"text": "Nossa Senhora das Sementes, rogai por nós. Lembrança da quermesse."},
	{"name": "calendário de adubo", "stage": 0, "hand": "", "title": "Cooperativa — calendário",
		"text": "Adubos Serra Azul. Outubro circulado, com a palavra calcário."},
	{"name": "resultado do bingo", "stage": 0, "hand": "note", "title": "Praça — quadro do bingo",
		"text": "Linha: mesa 4. Cartela cheia: Dona Tereza. Prêmio: uma leitoa."},
]

## O que cada morador diz, por etapa da ficha em aberto.
const NPCS := {
	"zulmira": ["Dona Zulmira: “Cara de fome a de vocês. Tem bolo quentinho ali na mesa.”",
		"Dona Zulmira: “O moço do quarto dois? Foi embora. Acho que foi.”",
		"Dona Zulmira: “Comam. Por favor, comam. É mais fácil para todo mundo.”"],
	"anibal": ["Seu Aníbal: “Esse carro está batendo biela. Meu rapaz resolve, é só deixar a chave.”",
		"Seu Aníbal: “O Espantalho não faz mal a quem é bem recebido.”",
		"Seu Aníbal: “Seis safras boas. Vocês sabem o que é passar fome?”"],
	"nair": ["Sacristã Nair: “Tem cama limpa na casa paroquial, se quiserem passar a noite.”",
		"Sacristã Nair: “Já rezei por cada um. Não me pergunte os nomes.”",
		"Sacristã Nair: “Tranque a porta. Se baterem na janela, não abra. Ou abra.”"],
}

## Ofertas dos moradores: rótulo e o que se ouve ao aceitar.
const OFFERS := {
	"zulmira": {"label": "Aceitar o bolo de milho", "heard": "Dona Zulmira: “O do quarto dois também gostou. Era moço da antena.”"},
	"anibal": {"label": "Entregar a chave do carro", "heard": "Seu Aníbal: “Fica pronto depois da fogueira. Ninguém sai antes dela.”"},
	"nair": {"label": "Aceitar a cama", "heard": "Sacristã Nair: “Tem um retrato na sacristia que eu não consigo mais olhar.”"},
}

## Riscos de palha que o aliado deixa no chão.
const STRAW_WORDS := ["NÃO COMA", "SOMOS", "NÃO DURMA", "AQUI NÃO", "EU ERA", "A ÁRVORE"]
