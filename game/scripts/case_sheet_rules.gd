extends RefCounted
## Ficha do caso piloto: campos de cada etapa e o que conta como resposta certa.
## Um trecho vale quando é curto, cita um termo de `accept` e nenhum de `reject`
## (assim não dá para grifar a frase inteira e acertar por sorte).

const MAX_WORDS := 5
const EDGES := "“”‘’\"'.,;:!?()—-"
const STAGES: Array = [
	[
		{"id": "nome", "label": "Quem nunca saiu da fazenda", "accept": ["tomé", "arruda"], "reject": ["elias", "bento", "moreira", "salgado"]},
		{"id": "funcao", "label": "O que ele fazia aqui", "accept": ["guarda-livros"], "reject": ["tropeiro", "ferrador"]},
		{"id": "rastro", "label": "O que marca o rastro dele", "accept": ["meia-ferradura"], "reject": ["lenço", "gaio"]},
		{"id": "sinal", "label": "Sinal pelo qual o reconheciam", "accept": ["sempre-viva"], "reject": ["lenço", "gaio"]},
	],
	[
		{"id": "motivo", "label": "O que ele descobriu", "accept": ["sacas", "livro verdadeiro"], "reject": ["lenço", "dívida", "querosene"]},
		{"id": "mandante", "label": "Quem mandou fazer", "accept": ["silas", "s. hargrove"],
			"reject": ["margaret", "rourke", "capataz", "patroa"]},
		{"id": "quem", "label": "Quem fez", "accept": ["rourke", "capataz"],
			"reject": ["hargrove", "silas", "patrão", "patroa", "ferrador", "salgado"]},
		{"id": "onde", "label": "Onde", "accept": ["celeiro"], "reject": ["estábulo", "oficina", "bosque", "poço"]},
		{"id": "hora", "label": "A que horas", "accept": ["3h07"], "reject": ["1h15", "23h40"]},
	],
	[
		{"id": "enterrou", "label": "Quem o enterrou", "accept": ["margaret", "patroa"],
			"reject": ["rourke", "silas", "coveiro", "capataz"]},
		{"id": "perto", "label": "O que ainda alcança onde ele está", "accept": ["sino"], "reject": ["poço", "celeiro", "gerador"]},
		{"id": "falta", "label": "O que a pedra dele não tem", "accept": ["nome"], "reject": ["data", "flor", "cruz"]},
	],
]


## Grifo limpo de pontuação nas pontas; vazio se for longo demais para ser resposta.
static func option(excerpt: String) -> String:
	var words := excerpt.split(" ", false)
	if words.size() > MAX_WORDS:
		return ""
	var clean := " ".join(words)
	while not clean.is_empty() and EDGES.contains(clean[0]):
		clean = clean.substr(1)
	while not clean.is_empty() and EDGES.contains(clean[-1]) and not clean.ends_with("."):
		clean = clean.left(-1)
	# Ponto final sai, mas o da inicial ("T. Arruda") fica no meio.
	return clean.trim_suffix(".").strip_edges()


static func correct(field: Dictionary, answer: String) -> bool:
	var text := answer.to_lower()
	var has := func(term: String) -> bool: return text.contains(term)
	return not answer.is_empty() and (field.accept as Array).any(has) and not (field.reject as Array).any(has)


static func field(id: String) -> Dictionary:
	for stage: Array in STAGES:
		for entry: Dictionary in stage:
			if entry.id == id:
				return entry
	return {}


static func stage_of(id: String) -> int:
	for i in range(STAGES.size()):
		if (STAGES[i] as Array).any(func(entry: Dictionary) -> bool: return entry.id == id):
			return i + 1
	return 0
