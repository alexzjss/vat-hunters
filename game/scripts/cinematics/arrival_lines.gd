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
