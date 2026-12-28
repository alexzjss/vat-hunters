extends RefCounted

const Pilot := preload("res://scripts/pilot_case.gd")
const Motel := preload("res://scripts/cases/motel_case.gd")
const Wendigo := preload("res://scripts/cases/wendigo_case.gd")
const Dam := preload("res://scripts/dam_case.gd")

const CASES := [
	{
		"id": Pilot.CASE_ID,
		"title": Pilot.CASE_TITLE,
		"location": Pilot.CASE_LOCATION,
		"scene": "res://scenes/pilot_case.tscn",
		"briefing": "Outra fazenda isolada. Outra noite de geada. Descubram quem ele era, como morreu e em qual cova está. Comecem pelo casarão.",
	},
	{
		"id": Wendigo.CASE_ID,
		"title": Wendigo.CASE_TITLE,
		"location": Wendigo.CASE_LOCATION,
		"scene": "res://scenes/wendigo_case.tscn",
		"briefing": "A neve fechou a mina de prata e três pessoas sumiram. Há vozes na mata que não soltam vapor. Levem fogo.",
	},
	{
		"id": Dam.CASE_ID,
		"title": Dam.CASE_TITLE,
		"location": Dam.CASE_LOCATION,
		"scene": "res://scenes/dam_case.tscn",
		"briefing": "A comporta velha abriu e algo cego voltou com a água. Façam pouco barulho; o gravador de fita pode desviar a caçada.",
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
