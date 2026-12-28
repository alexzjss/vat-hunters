extends RefCounted

const Pilot := preload("res://scripts/pilot_case.gd")
const Motel := preload("res://scripts/cases/motel_case.gd")

const CASES := [
	{
		"id": Pilot.CASE_ID,
		"title": Pilot.CASE_TITLE,
		"location": Pilot.CASE_LOCATION,
		"scene": "res://scenes/pilot_case.tscn",
		"briefing": "Outra fazenda isolada. Outra noite de geada. Confiram o porta-malas antes da neblina; comecem pelo casarão ou pelo celeiro.",
	},
	{
		"id": Motel.CASE_ID,
		"title": Motel.CASE_TITLE,
		"location": Motel.CASE_LOCATION,
		"scene": "res://scenes/motel_case.tscn",
		"briefing": "Hóspedes somem no motel da estrada, mas seus reflexos continuam nos quartos. Luz negra para o rastro; giz para cortar a passagem.",
	},
]


static func definition(case_id: String) -> Dictionary:
	for entry: Dictionary in CASES:
		if entry.id == case_id:
			return entry
	return CASES[0]
