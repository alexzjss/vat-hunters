extends RefCounted

const Pilot := preload("res://scripts/pilot_case.gd")

## Um caso novo é só mais uma ficha aqui: o menu e o carregamento leem desta lista.
## A cena precisa ter `peer_ids`, `leave_requested`, `outcome` e `health`.
const CASES := [
	{
		"id": Pilot.CASE_ID,
		"title": Pilot.CASE_TITLE,
		"location": Pilot.CASE_LOCATION,
		"scene": "res://scenes/pilot_case.tscn",
		"briefing": "Outra fazenda isolada. Outra noite de geada. Descubram quem ele era, como morreu e em qual cova está. Comecem pelo casarão.",
	},
]


static func definition(case_id: String) -> Dictionary:
	for entry: Dictionary in CASES:
		if entry.id == case_id:
			return entry
	return CASES[0]
