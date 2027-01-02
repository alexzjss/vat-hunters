## Falas aprovadas da prova da estrada, copiadas de docs/secoes/C5_FALAS.md (partes 7, 9 e 10).
## tests/ride_smoke.gd confere se cada uma está no documento.
extends RefCounted

## Em dupla ela vai no banco de trás: a mão não alcança o câmbio. Aprovado pelo Alex.
const FROM_BEHIND := {"A mão dela cobre a sua no câmbio.": "A mão dela pousa no seu ombro."}
## [ela, gesto, resposta quente, resposta fria, o que ela diz ao silêncio]
const FIRST: Array[Array] = [
	["Você dirige devagar. Gosto de quem não tem pressa.", "", "Hoje eu não tenho.", "A estrada é ruim.", "Calado. Melhor ainda."],
	["Faz quanto tempo que ninguém encosta em você?", "A mão dela cobre a sua no câmbio.", "Tempo demais.", "Tira a mão.", "Foi o que eu pensei."],
	["Olha para mim. Só um pouco.", "", "Estou olhando.", "Estou dirigindo.", "Você quer. Dá para ver no espelho."],
	["Eu fiquei naquela curva pensando em quem ia parar. Queria que fosse alguém com a sua boca.", "", "E agora parou.", "Não parei. Você entrou.", "Ela treme quando você mente."],
]

const SECOND: Array[Array] = [
	["Apaga o farol. Eu sei o caminho no escuro. Sei fazer muita coisa no escuro.", "", "Me mostra.", "O farol fica.", "Então eu espero você pedir."],
	["Encosta o carro. Não vou a lugar nenhum hoje. Nem você.", "", "Só um minuto.", "Não.", "Seu coração está na minha mão. Escuta."],
	["Eu quero você. Viu? Alguém tinha que dizer primeiro.", "", "Eu também.", "Você quer carona.", "Diz. Ninguém vai saber."],
	["Chega mais perto. O banco é largo, a noite é comprida.", "", "Não devia.", "Estou bem aqui.", "Devia, sim."],
]

const ALONE: Array[Array] = [
	["Esse banco era de quem?", "", "De ninguém, agora.", "Ele já volta.", "Está frio. Faz dias que ninguém senta aqui."],
	["Você fala sozinho quando dirige. Eu gosto da sua voz baixa.", "", "Então escuta.", "Não falo com você.", "Agora você parou. Por minha causa."],
	["Com ele aqui você nunca ia me olhar assim.", "", "Ele não está.", "Eu não estou olhando.", "O espelho me conta."],
	["Fica comigo. Ninguém está esperando você em lugar nenhum.", "", "Eu sei.", "Estão, sim.", "Ninguém chamou o seu nome hoje."],
]

const ENTER: Array[String] = ["Que bom que é você.", "Está frio lá fora. Aqui, não.", "Não precisa dizer nada. Dirige."]
const BESIDE: Array[String] = ["Ele não precisa ouvir.", "Manda ele dormir."]
const YIELDED := "Isso. Solta o volante. Eu seguro para você."
const REFUSED := "Você vai passar por mim de novo."
const AT_WHEEL := "Entra. Agora dirijo eu."
const WILLING := ["Entra. A gente te leva.", "Entra. Eu te levo."]
## A última viagem: [metros rodados, fala].
const TRIP: Array[Array] = [[20.0, "Você disse sim."], [75.0, "Ninguém diz sem querer alguma coisa."], [330.0, "Essa aí me viu passar."], [478.0, "Aqui eu molhei o vestido."]]
const GATE := "Elas já jantaram?"
const WINDOW := "Janela. Abre a janela."
const PARTNER := "Ei. Olha para a estrada."
const LOST := ["Cadê você?", "Estou na estrada. Estou a pé. Quem está dirigindo?"]
const CRANK := "Vai. Pega. Pega."
const WRONG := "Quem é essa?"
