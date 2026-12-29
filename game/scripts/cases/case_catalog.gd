extends RefCounted

const Pilot := preload("res://scripts/pilot_case.gd")
const Wendigo := preload("res://scripts/cases/wendigo_case.gd")
const Hospital := preload("res://scripts/cases/hospital_case.gd")
const Shapeshifter := preload("res://scripts/cases/shapeshifter_case.gd")
const Remanso := preload("res://scripts/cases/remanso_case.gd")
const Lobo := preload("res://scripts/cases/lobo_case.gd")
const Vila := preload("res://scripts/cases/vila_case.gd")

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
		"map": Vector2(0.31, 0.56),
		"photo": "res://assets/ui/case_vale_frio.jpg",
		"format": "manchete",
		"headline": "Geada fora de época castiga Vale Frio",
		"text": "Fazenda Vale Frio. A lavoura queimou numa noite só e os peões não querem mais dormir lá.",
		"clipping": "Vale Frio amanhece sem geada",
	},
	{
		"id": Wendigo.CASE_ID,
		"title": Wendigo.CASE_TITLE,
		"location": Wendigo.CASE_LOCATION,
		"scene": "res://scenes/wendigo_case.tscn",
		"briefing": "A neve fechou a mina de prata e três pessoas sumiram. Há vozes na mata que não soltam vapor. Levem fogo.",
		"map": Vector2(0.41, 0.23),
		"photo": "res://assets/ui/case_vale_do_corvo.jpg",
		"format": "bilhete",
		"headline": "",
		"text": "Três sumiram depois que a neve fechou a mina. Tem voz chamando na mata, e ela não solta vapor. Tragam fogo.",
		"clipping": "Estrada da mina reabre",
	},
	{
		"id": Hospital.CASE_ID,
		"title": Hospital.CASE_TITLE,
		"location": Hospital.CASE_LOCATION,
		"scene": "res://scenes/hospital_case.tscn",
		"briefing": "Três sumiram desde que a ala infantil reabriu. O porão está alagado e as crianças já sabiam o nome do que mora lá.",
		"map": Vector2(0.66, 0.4),
		"photo": "res://assets/ui/case_sao_lazaro.jpg",
		"format": "radio",
		"headline": "",
		"text": "Aqui é do São Lázaro. O porão encheu d’água e três não voltaram. As crianças dizem que ele tem nome. Câmbio.",
		"clipping": "São Lázaro volta a ter luz",
	},
	{
		"id": Shapeshifter.CASE_ID,
		"title": Shapeshifter.CASE_TITLE,
		"location": Shapeshifter.CASE_LOCATION,
		"scene": "res://scenes/shapeshifter_case.tscn",
		"briefing": "Em Porto Amaro tem gente sendo vista em dois lugares. Fotografem antes de confiar. Levem prata.",
		"map": Vector2(0.84, 0.74),
		"photo": "res://assets/ui/case_porto_amaro.jpg",
		"format": "manchete",
		"headline": "Moradores juram ver os próprios vizinhos em dobro",
		"text": "Porto Amaro. Delegacia acumula queixas de gente vista em dois lugares na mesma hora.",
		"clipping": "Porto Amaro dorme de porta aberta",
	},
	{
		"id": Remanso.CASE_ID,
		"title": Remanso.CASE_TITLE,
		"location": Remanso.CASE_LOCATION,
		"scene": "res://scenes/remanso_case.tscn",
		"briefing": "Uma estrada velha, um casarão revirado e uma cidade que fala baixo. Cheguem como estiverem; lá dentro há o que carregar.",
		"map": Vector2(0.23, 0.85),
		"photo": "res://assets/ui/case_remanso.jpg",
		"format": "radio",
		"headline": "",
		"text": "Caminhão na escuta? Tem uma moça de branco no meio da pista, perto de Remanso. Quem para, não chega. Câmbio.",
		"clipping": "Estrada de Remanso reaberta à noite",
		# Escolhível sem resolver o anterior, enquanto o caso está em teste.
		"open": true,
	},
	{
		"id": Lobo.CASE_ID,
		"title": Lobo.CASE_TITLE,
		"location": Lobo.CASE_LOCATION,
		"scene": "res://scenes/lobo_case.tscn",
		"briefing": "Uma vila de curtidores que se tranca antes das nove. A lua enche hoje. A prata está lá; levem o que puder ler o escuro.",
		"map": Vector2(0.58, 0.68),
		"photo": "res://assets/ui/case_barro_preto.jpg",
		"format": "bilhete",
		"headline": "",
		"text": "Não venham de noite. Se vierem, não saiam da rua. Ele não sabe o que é. O outro sabe.",
		"clipping": "Curtume de Barro Preto volta a abrir",
		# Escolhível sem resolver o anterior, enquanto o caso está em teste.
		"open": true,
	},
	{
		"id": Vila.CASE_ID,
		"title": Vila.CASE_TITLE,
		"location": Vila.CASE_LOCATION,
		"scene": "res://scenes/vila_case.tscn",
		"briefing": "Uma vila em festa, seis safras boas seguidas e um Espantalho de que todo mundo fala. Sejam bem-vindos, e leiam antes de comer.",
		"map": Vector2(0.2, 0.34),
		"photo": "res://assets/ui/case_restolho.jpg",
		"format": "manchete",
		"headline": "Vila Restolho convida para a Festa da Colheita",
		"text": "Entrada franca, bolo e pouso para quem vem de fora. Venham ver o Espantalho.",
		"clipping": "Restolho cancela a festa deste ano",
		"open": true,
	},
]


static func definition(case_id: String) -> Dictionary:
	for entry: Dictionary in CASES:
		if entry.id == case_id:
			return entry
	return CASES[0]
