extends RefCounted

## Roteiro da chegada: legendas até as vozes serem gravadas. Os nomes dos irmãos
## ainda não foram escolhidos: troquem aqui.

const DRIVER := "Motorista"
const PASSENGER := "Passageiro"

## [segundo, quem fala, fala]. "" é narração.
const FULL := [
	[0.8, PASSENGER, "Se essa geada for papo de fazendeiro, você paga o café."],
	[4.4, DRIVER, "Queimou a lavoura numa noite só."],
	[7.6, PASSENGER, "E os peões não dormem mais lá. Vai ver o colchão é ruim."],
	[11.0, DRIVER, "Vai ver."],
	[13.0, "", "O rádio engasga em estática."],
	[14.2, PASSENGER, "Ouviu isso?"],
	[15.8, DRIVER, "Cala a boca."],
	[17.0, PASSENGER, "Tem alguém na estrada."],
	[19.8, DRIVER, "Tinha."],
	[21.6, PASSENGER, "Pega as coisas no porta-malas. E não fala que eu não avisei."],
]
const SHORT := [
	[0.6, PASSENGER, "De volta à geada."],
	[3.2, "", "O rádio engasga em estática."],
	[4.6, PASSENGER, "Olha ele ali."],
	[7.0, DRIVER, "Não saiu daqui."],
]
## Duração e o momento em que o presságio começa (o rádio chia).
const FULL_SECONDS := 25.0
const FULL_OMEN := 13.0
const SHORT_SECONDS := 9.5
const SHORT_OMEN := 3.2
const WALKIE := "📻 %s: “Fico no carro de olho na estrada. Chama se apertar.”" % PASSENGER

## A volta, ao amanhecer. A primeira fala muda se alguém caiu na caçada.
const RADIO := "Rádio"
const DAWN_CLEAN := "Olha lá. Sol nascendo e ninguém arranhado."
const DAWN_HURT := "Olha lá, sol nascendo. E eu ainda sentindo a pancada."
const RUMOR := "“...e mais ao sul, moradores reclamam de um barulho que ninguém explica...”"
## [segundo, quem fala, fala]; a primeira fala vem de DAWN_CLEAN ou DAWN_HURT.
const DAWN := [
	[1.2, PASSENGER, ""],
	[5.0, DRIVER, "A geada some até o meio-dia."],
	[8.4, PASSENGER, "Você dirige, eu durmo. Me acorda no café."],
	[11.8, "", "O rádio acha uma estação."],
	[14.0, RADIO, RUMOR],
	[18.0, DRIVER, "Desliga isso."],
	[20.4, PASSENGER, "Aumenta isso."],
	[23.0, DRIVER, "...Depois do café."],
]
## Vitória repetida: só o alívio e o boato.
const DAWN_SHORT := [
	[0.9, PASSENGER, ""],
	[4.0, RADIO, RUMOR],
	[7.6, DRIVER, "Depois do café."],
]
const DAWN_SECONDS := 27.0
const DAWN_SHORT_SECONDS := 11.5
