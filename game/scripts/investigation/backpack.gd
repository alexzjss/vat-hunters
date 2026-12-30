## Regras da mochila: grade 4 x 3, itens com forma, girar e encaixar. Só dados:
## quem guarda o estado é o anfitrião, em investigation.gd.
extends RefCounted

const WIDTH := 4
const HEIGHT := 3
const LINE_2 := [Vector2i(0, 0), Vector2i(1, 0)]
const LINE_3 := [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0)]
const CORNER := [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1)]
const ONE := [Vector2i(0, 0)]
const CASE_OBJECT := {"name": "Objeto", "slot": 0, "asset": "", "cells": ONE}
## slot: posição em equipment_view.ITEM_ASSETS (0 não vai à mão).
const ITEMS := {
	"emf": {"name": "Leitor EMF", "slot": 1, "asset": "emf_reader", "cells": LINE_3},
	"camera": {"name": "Câmera instantânea", "slot": 17, "asset": "instant_camera", "cells": CORNER},
	"recorder": {"name": "Gravador", "slot": 10, "asset": "tape_recorder", "cells": CORNER},
	"thermometer": {"name": "Termômetro", "slot": 19, "asset": "thermometer", "cells": ONE},
	"uv": {"name": "Ultravioleta", "slot": 7, "asset": "uv_flashlight", "cells": ONE},
	"samples": {"name": "Kit de amostras", "slot": 20, "asset": "sample_kit", "cells": LINE_2},
	"vigil": {"name": "Armadilhas de vigília", "slot": 21, "asset": "vigil_kit", "cells": CORNER},
	"shotgun": {"name": "Espingarda", "slot": 2, "asset": "winchester_1200",
		"cells": [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(3, 0), Vector2i(3, 1)]},
	"iron": {"name": "Barra de ferro", "slot": 3, "asset": "iron_bar", "cells": LINE_3},
	"salt": {"name": "Sal", "slot": 4, "asset": "ritual_salt", "cells": ONE},
	"fuel": {"name": "Galão", "slot": 5, "asset": "gas_can",
		"cells": [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]},
	"lighter": {"name": "Isqueiro", "slot": 22, "asset": "lighter", "cells": ONE},
	"chalk": {"name": "Giz", "slot": 8, "asset": "ritual_chalk", "cells": ONE},
	"cable": {"name": "Cabo", "slot": 14, "asset": "power_cable", "cells": CORNER},
	"fuses": {"name": "Fusíveis", "slot": 15, "asset": "fuses", "cells": ONE},
	"blade": {"name": "Lâmina de prata", "slot": 16, "asset": "silver_blade", "cells": LINE_2},
}
## Objetos que um caso acrescenta: item -> {name, cells, model?: Callable}.
static var extra: Dictionary = {}
const TOOLS := ["emf", "camera", "recorder", "thermometer", "uv", "samples", "vigil"]


## Objetos do caso não estão na tabela: ocupam uma casa, salvo aviso do caso.
static func info(item: String) -> Dictionary:
	if extra.has(item):
		return CASE_OBJECT.merged(extra[item], true)
	return ITEMS.get(item, CASE_OBJECT)


static func item_of_slot(slot: int) -> String:
	for item: String in ITEMS:
		if ITEMS[item].slot == slot and slot > 0:
			return item
	return ""


## Casas da forma girada `turns` vezes, com o canto em (0, 0).
static func shape(item: String, turns: int) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	cells.assign(info(item).cells)
	for i in range(posmod(turns, 4)):
		for j in range(cells.size()):
			cells[j] = Vector2i(-cells[j].y, cells[j].x)
	var low := cells[0]
	for cell in cells:
		low = Vector2i(mini(low.x, cell.x), mini(low.y, cell.y))
	for j in range(cells.size()):
		cells[j] -= low
	return cells


static func covered(item: String, place: Dictionary) -> Array[Vector2i]:
	var cells := shape(item, place.r)
	for i in range(cells.size()):
		cells[i] += Vector2i(place.x, place.y)
	return cells


static func owner(bag: Dictionary, cell: Vector2i) -> String:
	for item: String in bag:
		if cell in covered(item, bag[item]):
			return item
	return ""


## O próprio item não conta: serve também para mudá-lo de lugar.
static func fits(bag: Dictionary, item: String, place: Dictionary) -> bool:
	for cell in covered(item, place):
		if cell.x < 0 or cell.y < 0 or cell.x >= WIDTH or cell.y >= HEIGHT:
			return false
		if not owner(bag, cell) in ["", item]:
			return false
	return true


## Primeiro lugar livre, ou {} se não couber.
static func find_place(bag: Dictionary, item: String) -> Dictionary:
	for turns in range(4):
		for y in range(HEIGHT):
			for x in range(WIDTH):
				var place := {"x": x, "y": y, "r": turns}
				if fits(bag, item, place):
					return place
	return {}


static func used(bag: Dictionary) -> int:
	var total := 0
	for item: String in bag:
		total += info(item).cells.size()
	return total
