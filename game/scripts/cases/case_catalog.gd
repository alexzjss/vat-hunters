extends RefCounted

const Pilot := preload("res://scripts/pilot_case.gd")
const Shapeshifter := preload("res://scripts/cases/shapeshifter_case.gd")
const Wendigo := preload("res://scripts/cases/wendigo_case.gd")
const Hospital := preload("res://scripts/cases/hospital_case.gd")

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
		"id": Hospital.CASE_ID,
		"title": Hospital.CASE_TITLE,
		"location": Hospital.CASE_LOCATION,
		"scene": "res://scenes/hospital_case.tscn",
		"briefing": "Três sumiram desde que a ala infantil reabriu. O porão está alagado e as crianças já sabiam o nome do que mora lá.",
	},
	{
		"id": Shapeshifter.CASE_ID,
		"title": Shapeshifter.CASE_TITLE,
		"location": Shapeshifter.CASE_LOCATION,
		"scene": "res://scenes/shapeshifter_case.tscn",
		"briefing": "Em Porto Amaro tem gente sendo vista em dois lugares. Fotografem antes de confiar. Levem prata.",
	},
]


static func definition(case_id: String) -> Dictionary:
	for entry: Dictionary in CASES:
		if entry.id == case_id:
			return entry
	return CASES[0]
