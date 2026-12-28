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
		# Ficha no mapa rodoviário: posição (0 a 1), foto e o texto sem spoiler no formato do caso
		# ("manchete", "bilhete" ou "radio"). "clipping" é o recorte colado depois de resolvido.
		"map": Vector2(0.34, 0.56),
		"photo": "res://assets/ui/case_vale_frio.jpg",
		"format": "manchete",
		"headline": "Geada fora de época castiga Vale Frio",
		"text": "Fazenda Vale Frio. A lavoura queimou numa noite só e os peões não querem mais dormir lá.",
		"clipping": "Vale Frio amanhece sem geada",
	},
]


static func definition(case_id: String) -> Dictionary:
	for entry: Dictionary in CASES:
		if entry.id == case_id:
			return entry
	return CASES[0]
