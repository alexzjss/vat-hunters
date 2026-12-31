extends RefCounted

## O que cada caso diz à campanha. Quem escreve é a seção do caso; aqui só há dados.
## - `losses`: quem ou o que se perde na 1ª, na 2ª e na 3ª noite falha.
## - `reward`: o que fica depois de vencer: as ferramentas achadas ali (nomes da B3) e o item.
## - `floor`: o mínimo de consumíveis para vencer uma noite.
## - `stuck`: [{place, line}] ditas pelo rádio do carro, de dia, a quem passou uns minutos
##   sem achar nada; só vale a de um lugar ainda não visitado.
## - `mornings`: a fala do rádio na manhã depois da 1ª e da 2ª falha.
## - `defeat`: [[segundo, fala]] da cena do caso perdido; `knocks` são batidas, em segundos.
## Áreas: o mundo devolve em `case_place(id).areas`; a primeira é onde o dia se encerra.

const SHEETS := {
	"case_01_peao_sem_nome": {
		"losses": ["norberto", "olivia", "teresa"],
		"reward": ["emf", "camera", "recorder", "thermometer", "sal_de_norberto"],
		# Lenha em segundos de fogo.
		"floor": {"sal": 2, "cartuchos": 2, "lenha": 90, "isqueiro": 1},
		# C1_FALAS.md, seções 9 e 11.
		"mornings": [
			"“É a Cida. O Norberto saiu de madrugada com o saco nas costas e não voltou.”",
			"“É a Cida. A casa da Olívia está aberta. Não como sempre. Está branca por dentro.”",
		],
		"defeat": [[2.0, "CIDA, DA VENDA: “É a Cida. A Teresa foi aí. Vocês viram a Teresa?”"], [7.4, "CIDA, DA VENDA: “Alguém?”"]],
		"knocks": [11.4, 12.0, 12.6, 14.2],
		# As falas da Cida de dia são da seção C1.
		"stuck": [],
	},
	"case_03_hospital_alagado": {"reward": ["samples"]},
	"case_06_lobisomem": {"reward": ["uv"]},
	"case_07_espantalho": {"reward": ["vigil"]},
}


static func sheet(case_id: String) -> Dictionary:
	return SHEETS.get(case_id, {})


## Quem se perde na falha de número `night` (1 a 3); "" se o caso não disser.
static func loss(case_id: String, night: int) -> String:
	var losses: Array = sheet(case_id).get("losses", [])
	return losses[night - 1] if night >= 1 and night <= losses.size() else ""


## A fala para quem emperrou, ou "" se já passaram por todos os lugares citados.
static func nudge(entries: Array, visited: Array) -> String:
	for entry: Dictionary in entries:
		if not entry.place in visited:
			return entry.line
	return ""
