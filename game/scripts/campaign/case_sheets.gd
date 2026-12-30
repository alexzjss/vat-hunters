extends RefCounted

## O que cada caso diz à campanha. Quem escreve é a seção do caso; aqui só há dados.
## - `losses`: quem ou o que se perde na 1ª, na 2ª e na 3ª noite falha.
## - `reward`: o item que fica depois de vencer.
## - `floor`: o mínimo de consumíveis para vencer uma noite.
## - `stuck`: [{place, line}] ditas pelo rádio do carro, de dia, a quem passou uns minutos
##   sem achar nada; só vale a de um lugar ainda não visitado.
## Áreas: o mundo devolve em `case_areas(id)`; a primeira é onde o dia se encerra.

const SHEETS := {
	"case_01_peao_sem_nome": {
		"losses": ["norberto", "olivia", "teresa"],
		"reward": "sal_de_norberto",
		# Lenha em segundos de fogo.
		"floor": {"sal": 2, "cartuchos": 2, "lenha": 90, "isqueiro": 1},
		# As falas da Cida de dia são da seção C1.
		"stuck": [],
	},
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
