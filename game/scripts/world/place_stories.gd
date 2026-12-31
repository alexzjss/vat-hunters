## O que se lê e se acha nos 8 lugares. Cada história começa e termina ali; nada liga
## com a campanha. Rumores dos casos entram por `RUMORS`, escritos pelas seções C1 a C7.
extends RefCounted

## id do lugar -> papéis {title, text}
const PAPERS := {
	"motel": [
		{"title": "Livro de hóspedes", "text": "Quarto 6. Entrada dia 3, pago até o dia 12. Sozinha, uma mala.\n\nDia 5: pediu para trocar o espelho. Troquei.\nDia 8: pediu para tirar o espelho. Tirei.\nDia 11: pediu desculpa pelo barulho. Não teve barulho.\nDia 12: bati às dez. A mala está lá, a chave está por dentro, a janela não abre.\n\nDeixei o quarto pago por mais nove dias, por via das dúvidas."},
		{"title": "Bilhete atrás da cabeceira", "text": "Se acharem isto, não tirem a cama do lugar.\n\nEla dorme embaixo e acorda com a luz."},
	],
	"onibus": [
		{"title": "Lista de passageiros, Linha 14", "text": "Partida 22h10. Dezessete passageiros, dezessete malas.\n\nAcostamento, 23h02: parada pedida por todos, ao mesmo tempo.\nDesceram com as malas. Arrumaram em fila, da menor para a maior, e entraram na mata em silêncio.\n\nEu buzinei até as quatro."},
		{"title": "Etiqueta de mala", "text": "Dentro: roupa dobrada, uma escova de dentes, um sapato só.\n\nNo verso, a lápis: “não precisa trazer nada”."},
	],
	"torre": [
		{"title": "Caderno do vigia, Torre 3", "text": "Noite 1. Luz fixa, a oeste. Uns nove quilômetros. Não é fogo.\nNoite 2. Oito.\nNoite 3. Sete. Liguei para a Torre 2. Não veem nada.\nNoite 5. Cinco. Apaguei o lampião e ela piscou.\nNoite 7. Três. Tem alguém segurando.\nNoite 8. Dois. Não subo mais a escada de costas.\nNoite 9. Está embaixo da mata, bem aqui. Não faz barulho."},
		{"title": "Última folha do caderno", "text": "Noite 10. A oeste, uns nove quilômetros, uma torre com a luz acesa.\n\nHoje sou eu que vou até lá."},
	],
	"caverna": [
		{"title": "Riscos na parede", "text": "Quarenta riscos, em grupos de cinco. O último é mais fundo que os outros.\n\nAo lado, com carvão: “no quarenta a neve parou e eu ouvi a estrada. Não fui. Aqui eu já sei quem está comigo.”"},
	],
	"farol": [
		{"title": "Carta do faroleiro", "text": "À Capitania.\n\nApaguei a luz no dia 9 por vontade minha e assumo a culpa pelo barco.\n\nHá três noites um navio responde ao farol com outra luz, no mesmo ritmo. Não está no mar. Está debaixo dele, e sobe um pouco cada vez que eu acendo.\n\nPodem me prender. Só não mandem outro para acender."},
		{"title": "Resposta, sem selo", "text": "Recebida a sua carta. O senhor está dispensado.\n\nO substituto já chegou. Veio por mar."},
	],
	"represa": [
		{"title": "Planilha da casa de máquinas", "text": "Consumo da rua submersa: zero desde o enchimento.\nMês passado: 11 kWh.\nEste mês: 14.\n\nMandei cortar o cabo. Já estava cortado."},
		{"title": "Recorte de jornal", "text": "ALKOR INAUGURA REPRESA. A Rua do Meio, com 22 casas, ficou sob as águas. Todos os moradores foram realocados, garante a prefeitura.\n\nÀ margem, a caneta: 21. Contei as famílias. São 21."},
	],
	"capela": [
		{"title": "Ex-votos da curva", "text": "Vinte e três plaquinhas, uma para cada batida, sempre com nome e data.\n\nAs mais velhas têm letra de gente diferente. As últimas nove têm a mesma letra.\n\nA de baixo ainda está com a tinta fresca. A data é amanhã."},
	],
	"colonia": [
		{"title": "Caderno de chamada, Escola Santa Rita", "text": "Doze famílias, doze alunos. Doze presentes.\n\nDe março em diante: treze presentes. A professora não anotou o nome, só pôs um traço.\n\nEm junho, um aviso: “por favor, parem de perguntar de quem ele é filho. Ele fica triste, e aí é pior.”"},
		{"title": "Prato virado", "text": "Doze mesas postas. Em cada uma, um prato a mais, virado para baixo.\n\nSó na última casa o prato está virado para cima. Está limpo, e a cadeira, puxada."},
	],
}

## Lembranças que vão para o carro: {name, look}
const KEEPSAKES := {
	"motel": {"name": "chaveiro do quarto 6", "look": "key"},
	"onibus": {"name": "etiqueta de mala", "look": "tag"},
	"torre": {"name": "apito do vigia", "look": "whistle"},
	"caverna": {"name": "pedra de sal", "look": "salt"},
	"farol": {"name": "farolzinho de latão", "look": "beacon"},
	"represa": {"name": "ficha de luz", "look": "coin"},
	"capela": {"name": "fita da capela", "look": "ribbon"},
	"colonia": {"name": "laço de escola", "look": "bow"},
}

## Suprimentos em cada lugar. Os nomes são os da mochila da B3.
const SUPPLIES := {
	"motel": ["filme", "pilhas"], "onibus": ["pilhas", "cartuchos"], "torre": ["cartuchos", "sal"],
	"caverna": ["sal", "sal"], "farol": ["pilhas", "sal"], "represa": ["cartuchos", "pilhas"],
	"capela": ["sal", "filme"], "colonia": ["filme", "cartuchos"],
}

## id do lugar -> [{case, title, text}]. Preenchido pelas seções dos casos.
static var RUMORS := {}


static func papers(place: String) -> Array:
	var out: Array = (PAPERS.get(place, []) as Array).duplicate()
	out.append_array(RUMORS.get(place, []))
	return out
