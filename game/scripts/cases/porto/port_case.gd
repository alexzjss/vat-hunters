## O caso de Porto Amaro, "O Homem dos Retratos". A noite é de port_night.gd e as manhãs, de
## port_morning.gd. Roteiro: docs/secoes/C4_METAMORFO.md.
## Textos: port_texts.gd, gerado de docs/secoes/C4_FALAS.md.
extends "res://scripts/cases/world_case.gd"

const Texts := preload("res://scripts/cases/porto/port_texts.gd")
const Map := preload("res://scripts/cases/porto/port_map.gd")
const Folk := preload("res://scripts/cases/porto/port_folk.gd")
const Album := preload("res://scripts/cases/porto/port_album.gd")
const Tide := preload("res://scripts/cases/porto/port_tide.gd")
const Night := preload("res://scripts/cases/porto/port_night.gd")
const Morning := preload("res://scripts/cases/porto/port_morning.gd")
const Sounds := preload("res://scripts/cases/porto/port_sounds.gd")
const Builder := preload("res://scripts/world/builder.gd")

## As respostas certas; o jogo não confere, só a noite e os finais usam.
const ANSWERS := {"creature": "faceless", "weakness": "portrait", "lair": "", "extra": "", "who": "evaristo", "how": "blow", "why": "mistaken"}
const TWINS := ["lurdes", "moraes", "otavio"]
## Assuntos que abrem com a prova dada, e a ajuda que nasce deles.
const HELP_AFTER := {"nico": ["nico_negative"], "irene": ["irene_table"], "donato": ["moraes_ferry"]}
## Banheiras: segundos em cada uma, na ordem. Na primeira o rosto surge: soltar cedo deixa o
## papel claro, e passar do ponto o escurece; nos dois casos, outra folha.
const TRAYS := [6.0, 2.0, 3.0]
const TOO_DARK := 8.5
const SCARES := ["pose", "twice", "us"]
const SIGNALS := ["Duas piscadas", "Três piscadas", "Facho no chão", "Facho em círculo", "Mão aberta", "Mão no peito"]
const SPOTS := ["nico", "cinema", "galpao"]

var map: Map
var album: Album
## As duas margens, só à noite.
var tide: Tide
## A caçada em curso, só à noite.
var night: Night
var morning: Morning
## O que mudou nesta campanha, igual nos dois computadores.
var copy := "lurdes"
var lair := "studio"
var flipped := "moraes"
var names: Array[String] = []
var negative_spot := "nico"
var letter_spot := "lanchonete"
var knife_spot := "nico"
var _scare := ""
var _scare_done := false
var _sheet: MeshInstance3D
var _developing := 0.0
var _print_line: Node3D
var _us: MeshInstance3D
var _watched := {}


# --- montagem ---

func _prepare() -> void:
	map = guest.town
	var rng := RandomNumberGenerator.new()
	rng.seed = run.campaign.state.case_seed + 404
	copy = TWINS[rng.randi() % 3]
	lair = Map.LAIRS[rng.randi() % 3]
	var honest := TWINS.filter(func(who: String) -> bool: return who != copy)
	flipped = honest[rng.randi() % 2]
	copy = _copy_today()
	names.assign(Texts.NAMES)
	for i in range(names.size() - 1, 0, -1):
		var j := rng.randi() % (i + 1)
		var keep := names[i]
		names[i] = names[j]
		names[j] = keep
	negative_spot = SPOTS[rng.randi() % 3]
	letter_spot = ["lanchonete", "vilma", "cinema"][rng.randi() % 3]
	knife_spot = ["nico", "rosalia", "galpao"][rng.randi() % 3]
	# No máximo um susto de dia, e metade dos dias não tem nenhum.
	rng.seed = run.campaign.state.case_seed * 7 + run.campaign.night
	_scare = SCARES[rng.randi() % SCARES.size()] if rng.randf() < 0.5 else ""
	map.arrange(copy, lair, flipped)


func dead() -> Array:
	return run.campaign.fallen(run.campaign.active_case)


## Depois de cada falha a cópia é sorteada de novo, entre os que restam.
func _copy_today() -> String:
	var rng := RandomNumberGenerator.new()
	rng.seed = run.campaign.state.case_seed + 404
	var first: String = TWINS[rng.randi() % 3]
	if run.campaign.failures() == 0:
		return first
	rng.seed = run.campaign.state.case_seed * 13 + run.campaign.failures()
	var left := TWINS.filter(func(who: String) -> bool: return not who in dead() or "cidade" in dead())
	return left[rng.randi() % left.size()]


func _settled() -> void:
	morning = Morning.new()
	morning.case = self
	morning.run = run
	add_child(morning)
	var sounds := Sounds.new()
	sounds.case = self
	add_child(sounds)
	album = Album.new()
	add_child(album)
	album.closed.connect(_sync_cursor)
	_lay_trail()
	_build_sheet()


func case_title() -> String:
	return "O Homem dos Retratos"


func case_location() -> String:
	return "Porto Amaro"


func trunk_items() -> Array:
	return ["emf", "camera", "recorder", "thermometer", "shotgun", "lighter"]


func _daylight(at: Vector3) -> float:
	var house := map.inside(at)
	if house == "nico" and ((map.places.nico.pose as Transform3D).affine_inverse() * at).x < -1.0:
		return 0.0
	return 0.45 if house != "" else 1.0


func _moods() -> Dictionary:
	return Texts.MOODS


func _fill(text: String) -> String:
	return text.replace("{retratista}", names[0]).replace("{antigo dono}", names[1]).replace("{cliente}", names[2]).replace("{covil}", Texts.CARDS[lair]) \
		.replace("{casa da faca}", {"nico": "na casa do Nico", "rosalia": "na porta da Rosália", "galpao": "no galpão das redes"}[knife_spot])


## Como o caso terminou, para a campanha lembrar.
func ending() -> Dictionary:
	return {"who": inv.conclusion("who"), "copy": copy, "dead": dead().duplicate(), "fate": ""}


func set_phase(phase: int) -> void:
	map.set_tide(phase == Campaign.Phase.NIGHT)
	local_hunter.can_sneak = phase == Campaign.Phase.NIGHT
	if phase != Campaign.Phase.NIGHT:
		if night != null:
			# Só na fila: o aviso pode vir do meio do quadro da própria noite.
			night.stop()
			night.queue_free()
			night = null
		if tide != null:
			tide.stop()
			tide.queue_free()
			tide = null
		for id: String in Map.LAIRS:
			map.open_back(id, false)
	match phase:
		Campaign.Phase.DAY:
			_recast()
			morning.apply_losses()
		Campaign.Phase.NIGHT:
			morning.apply_losses()
			if tide == null:
				tide = Tide.new()
				tide.name = "Tide"
				tide.case = self
				tide.map = map
				add_child(tide)
				var square := int(run.campaign.fact("square", 0))
				tide.start(Tide.Bank.SQUARE if square == 0 else Tide.Bank.PORT)
				night = Night.new()
				night.case = self
				night.run = run
				night.tide = tide
				add_child(night)
		Campaign.Phase.DAWN:
			if run.campaign.state.dawn == "victory":
				morning.finale()


## Outra pessoa é a cópia hoje. As provas já achadas continuam mostrando quem ela foi.
func _recast() -> void:
	var now := _copy_today()
	if now == copy:
		return
	var before := copy
	copy = now
	map.arrange(copy, lair, flipped)
	for who: String in [before, copy]:
		for topic: String in Texts.RESIDENTS[who].topics:
			var proof: String = Texts.RESIDENTS[who].topics[topic].get("evidence", "")
			if not proof.is_empty() and not inv.found.has(proof):
				inv.catalog[proof].text = _fill(Texts.CATALOG[proof].text)
		inv.talk.residents[who] = _resident(who)
		for id: String in inv.points:
			if id in ["heat_" + who, who + "_face"]:
				inv.points[id].node = map.people[who]


func welcome(peer: int) -> void:
	super(peer)
	if night != null:
		supplies[peer] = night.state.ammo


func farewell(peer: int) -> void:
	if night != null:
		night.part(peer)
	super(peer)


func wants_key() -> bool:
	return bench != null and night != null and night.holds_me() or super()


func _threat_position() -> Vector3:
	return night.threat() if night != null else super()


func leave() -> void:
	super()
	if night != null:
		night.stop()
	if tide != null:
		tide.stop()
	morning.leave()
	map.set_tide(false)
	for id: String in Map.LAIRS:
		map.open_back(id, false)


# --- provas ---

func _declare() -> void:
	inv.extra_question = "Quem é a cópia hoje?"
	inv.cards = {}
	for card: String in Texts.CARDS:
		inv.cards[card] = _fill(Texts.CARDS[card])
	for id: String in Texts.CATALOG:
		var entry: Dictionary = Texts.CATALOG[id].duplicate(true)
		entry.text = _fill(entry.text)
		entry.cards = entry.cards.map(func(card: String) -> String: return lair if card == "lair" else card)
		inv.catalog[id] = entry
	inv.catalog["knife"].place = {"nico": "Casa de Nico", "rosalia": "Porta de Rosália", "galpao": "Galpão das redes"}[knife_spot]
	inv.catalog["negative"].place = {"nico": "Casa de Nico", "cinema": "Cinema", "galpao": "Galpão das redes"}[negative_spot]
	inv.catalog["letter"].place = {"lanchonete": "Lanchonete", "vilma": "Porta de Vilma", "cinema": "Cinema"}[letter_spot]
	for who: String in Texts.HELP:
		inv.catalog["help_" + who] = {"side": "case", "tool": "talk", "place": "Porto Amaro", "title": Texts.RESIDENTS[who].name + ": hoje à noite", "cards": [],
			"text": Texts.HELP[who], "optional": true}
	inv.talk.residents = {}
	for who: String in Texts.RESIDENTS:
		inv.talk.residents[who] = _resident(who)
	_declare_square()
	_declare_houses()
	_declare_port()
	_declare_mud()
	inv.places = {
		"lanchonete": _spot(map.at("lanchonete", 0, 0, 0), 6.5), "delegacia": _spot(map.at("delegacia", 0, 0, 0), 6.0), "farmacia": _spot(map.at("farmacia", 0, 0, 0), 6.0),
		"casa_jonas": _spot(map.at("jonas", 0, 0, 0), 5.5), "casa_nico": _spot(map.at("nico", 0, 0, 0), 5.0), "estudio": _spot(map.at("studio", 0, 0, 5.0), 7.5),
		"lama": _spot(map.spot(map.channel(24.0), 24.0), 11.0), "cemiterio": _spot(map.spot(Map.GRAVES.x, Map.GRAVES.y), 12.0), "cais": _spot(map.spot(104, -22), 16.0),
	}


## Um dos três fala como a cópia; os outros, como eles mesmos.
func _resident(who: String) -> Dictionary:
	var person: Dictionary = Texts.RESIDENTS[who].duplicate(true)
	person["node"] = map.people[who]
	if who != copy:
		return person
	for key: String in ["greeting", "closed", "refusal"]:
		person[key] = person["copy_" + key]
	for topic: String in person.topics:
		var entry: Dictionary = person.topics[topic]
		entry.line = _fill(entry.copy)
		if entry.has("evidence") and not inv.found.has(entry.evidence):
			inv.catalog[entry.evidence].text = entry.copy
	for proof: String in person.proofs:
		person.proofs[proof].line = person.proofs[proof].copy
	return person


func _neutral(id: String, at: Vector3, radius := 0.4) -> void:
	inv.points[id] = {"kind": "mark", "at": at, "radius": radius, "text": Texts.NEUTRAL[id][1]}


func _heat(id: String, at: Vector3, celsius: float, more := {}) -> void:
	inv.points[id] = {"kind": "heat", "at": at, "radius": 0.5, "celsius": celsius}
	inv.points[id].merge(more, true)


func _voice(id: String, at: Vector3, radius: float) -> void:
	inv.points[id] = {"kind": "voice", "at": at, "radius": radius, "evidence": id, "line": Texts.TAPES[id]}


func _emf(id: String, at: Vector3, strength := 1.0) -> void:
	inv.points[id + "_mark"] = {"kind": "emf", "at": at, "strength": strength}


func _wall(building: String, x: float, lift: float, z: float) -> Vector3:
	return map.at(building, x, lift, z)


func _declare_square() -> void:
	for who: String in TWINS:
		var tall: float = Folk.FACES[who][1]
		inv.points[who + "_face"] = {"kind": "photo", "at": Vector3.ZERO, "node": map.people[who], "offset": Vector3(0, tall - 0.14, 0), "radius": 0.6, "photo": who + "_faces"}
		inv.points["frame_" + who] = {"kind": "mark", "at": map.frame_at(who).origin, "radius": 0.45, "text": "", "frame": who}
	for who: String in map.people:
		_heat("heat_" + who, Vector3.ZERO, 36.0, {"node": map.people[who], "offset": Vector3(0, 1.25, 0)})
	# Lanchonete.
	_paper(_wall("lanchonete", 1.6, 0.96, -1.62), "orders")
	_mark("key", _wall("lanchonete", -4.4, 1.5, -5.8), 0.4)
	_key_ring(_wall("lanchonete", -4.4, 1.5, -5.85), map.turn("lanchonete"))
	_neutral("menu", _wall("lanchonete", -3.4, 1.12, -1.3), 0.4)
	_neutral("regatta", _wall("lanchonete", 6.3, 1.6, 2.4), 0.5)
	# Farmácia.
	_paper(_wall("farmacia", -1.4, 1.06, -0.75), "poisons")
	_neutral("scale", _wall("farmacia", 4.6, 1.5, 3.0), 0.5)
	# Delegacia. Roupa e foto se examinam de perto, na prateleira.
	_paper(_wall("delegacia", 0.9, 0.81, -0.5), "report")
	_neutral("ashtray", _wall("delegacia", -0.2, 0.84, -0.4), 0.3)
	var shelf := _wall("delegacia", 4.6, 1.1, -4.5)
	var out := (map.places.delegacia.pose as Transform3D).basis * Vector3(0, 0.14, 0.62)
	for part: Array in [["boots", -0.4, "Botas secas, sem sal. Um furo na gola, largo de um dedo."], ["corpse", 0.35, Texts.CATALOG.corpse.text]]:
		inv.points[part[0]] = {"kind": "body_part", "at": _wall("delegacia", 4.6 + part[1], 1.08, -4.55), "look": out, "text": part[2], "evidence": part[0]}
	inv.bodies["locker"] = {"at": shelf, "radius": 0.9, "parts": ["boots", "corpse"]}
	# Cemitério.
	_mark("ring", map.shed() + Vector3(0, 0.38, 0), 0.4)
	_emf("ring", map.shed() + Vector3(0, 0.38, 0), 0.05)
	_mark("newspaper", map.nameless() + Vector3(0, 0.1, 0.4), 0.5)
	_paper_prop(map.nameless() + Vector3(0, 0.03, 0.4))
	# Porta de Rosália e de Vilma.
	_mark("ribbon", _wall("rosalia", -1.6, 1.25, 3.91), 0.45)
	_paper_prop(_wall("rosalia", -1.6, 1.25, 3.87), true, map.turn("rosalia"))
	_neutral("dummy", _wall("vilma", 1.6, 1.0, 4.35), 0.6)
	_dummy(_wall("vilma", 1.6, -0.2, 4.35))


func _declare_houses() -> void:
	# A mesa: uma cadeira e um prato fora do lugar; as marcas dizem onde estavam.
	var chair := Node3D.new()
	add_child(chair)
	chair.add_child(Map.FarmMap.worn(Art.prop("painted_wooden_chair_01", 0.95)))
	chair.position = _wall("jonas", 3.4, 0.0, 2.2)
	var plate := Node3D.new()
	add_child(plate)
	_plate(plate)
	plate.position = _wall("jonas", 3.6, 0.92, -4.3)
	var yaw := map.turn("jonas")
	inv.puzzle.pieces = {
		"fourth_chair": {"node": chair, "scene": "table", "home": _wall("jonas", 0.45, 0.0, -0.6), "yaw": wrapf(yaw - PI * 0.5, -PI, PI), "reach": 0.7, "turn": 60.0},
		"fourth_plate": {"node": plate, "scene": "table", "home": _wall("jonas", -0.2, 0.8, -0.6), "yaw": wrapf(yaw + PI * 0.5, -PI, PI), "reach": 0.75, "turn": 75.0, "height": 0.05},
	}
	_mark("table", _wall("jonas", -0.9, 0.85, -0.6), 0.8, {"needs": {"scene": "table"}})
	_mark("sill", _wall("jonas", 0.0, 0.05, 4.6), 0.55)
	_mark("sleeve", _wall("jonas", 5.15, 1.4, -0.9), 0.5)
	_mark("policy", _wall("jonas", 4.9, 0.95, -4.4), 0.4)
	_voice("tape_sill", _wall("jonas", 0.0, 0.5, 4.6), 3.4)
	# Nico.
	_mark("covered_mirror", _wall("nico", -5.75, 1.4, 0.6), 0.5)
	_mark("salts", _wall("nico", -4.9, 0.9, 3.6), 0.5)
	_mark("knife", {"nico": _wall("nico", 2.0, 0.84, 2.6), "rosalia": _wall("rosalia", 3.6, 0.3, 4.15), "galpao": _wall("galpao", 3.0, 0.96, -6.4)}[knife_spot], 0.4)
	_emf("knife", inv.points.knife.at)
	_knife(inv.points.knife.at)
	_mark("negative", {"nico": _wall("nico", 4.6, 0.5, -3.4), "cinema": _wall("cinema", 3.7, 1.12, 9.6), "galpao": _wall("galpao", 4.4, 0.96, -6.3)}[negative_spot], 0.45)
	_paper_prop(inv.points.negative.at)
	_paper({"lanchonete": _wall("lanchonete", 4.4, 0.8, 3.1), "vilma": _wall("vilma", -3.6, 0.35, 4.15), "cinema": _wall("cinema", 1.9, 1.07, 9.6)}[letter_spot], "letter")


func _declare_port() -> void:
	for id: String in Map.LAIRS:
		var here := id == lair
		_heat("warm_room" if here else "cold_" + id, map.grate(id), 24.0 if here else 9.0, {"evidence": "warm_room"} if here else {})
	_voice("tape_grate", map.grate(lair), 4.5)
	inv.points["backdrop"] = {"kind": "photo", "at": map.crack(lair, 1.1), "radius": 0.7, "photo": "backdrop"}
	# Estúdio.
	_mark("window", map.window_at(1).origin, 0.55)
	_mark("flipped", map.window_at(Map.WINDOW.find(flipped)).origin + Vector3(0, -0.2, 0), 0.22)
	_mark("plate", _wall("studio", 1.2, 2.5, 9.25), 0.8)
	_sign_text("Foto " + names[1], _wall("studio", 1.2, 2.6, 9.27), map.turn("studio"), 90)
	_mark("client", _wall("studio", -2.2, 1.5, 9.14), 0.4)
	map.frame("client", "jonas", Transform3D(Basis(Vector3.UP, map.turn("studio")), _wall("studio", -2.2, 1.66, 9.14)), 0.95)
	_sign_text(names[2], _wall("studio", -2.2, 1.06, 9.2), map.turn("studio"), 36)
	_mark("knob", _wall("studio", -1.2, 1.0, 2.05), 0.4)
	_mark("bed", _wall("studio", -5.4, 0.4, 1.2), 0.8)
	_voice("tape_studio", _wall("studio", -4.4, 0.8, 2.2), 3.0)
	# Galpão, cinema e portas do porto.
	_mark("hook", _wall("galpao", 5.6, 1.5, -2.0), 0.5)
	_emf("hook", _wall("galpao", 5.6, 1.5, -2.0))
	_neutral("buoy", _wall("galpao", 5.85, 1.5, 1.2), 0.5)
	_neutral("ticket", _wall("cinema", 2.0, 1.1, 10.3), 0.35)
	_mark("receipt", _wall("donato", -1.6, 1.3, 3.91), 0.4)
	_paper_prop(_wall("donato", -1.6, 1.3, 3.87), true, map.turn("donato"))
	_mark("badge", _wall("donato", 3.4, 0.2, 4.15), 0.45)


func _declare_mud() -> void:
	_mark("tracks", map.spot(map.channel(30.0) + 0.2, 30.0, 0.05), 1.3)
	_mark("skin", map.spot(map.channel(16.0) - 2.6, 16.0, 0.08), 0.6)
	_emf("skin", map.spot(map.channel(16.0) - 2.6, 16.0, 0.08))
	_voice("tape_mud", map.spot(map.channel(38.0), 38.0, 0.4), 6.0)
	var b := Builder.new(self)
	b.reach = 60.0
	var at := map.spot(map.channel(16.0) - 2.6, 16.0, 0.02)
	for i in range(5):
		b.box(Vector3(0.34, 0.006, 0.22), at + Vector3(0.18 * sin(i * 2.0), 0.006 * i, 0.16 * cos(i * 1.6)), "paper", false, Vector3(0.05 * i, i * 0.8, 0))
	b.finish()


# --- peças pequenas ---

func _thing(at: Vector3, yaw := 0.0) -> Builder:
	var b := Builder.new(self, Transform3D(Basis(Vector3.UP, yaw), at))
	b.reach = 50.0
	return b


func _paper_prop(at: Vector3, wall := false, yaw := 0.0) -> void:
	var b := _thing(at, yaw)
	b.box(Vector3(0.2, 0.26, 0.006) if wall else Vector3(0.2, 0.006, 0.26), Vector3.ZERO, "paper", false)
	b.finish()


func _knife(at: Vector3) -> void:
	var b := _thing(at, 0.6)
	b.box(Vector3(0.05, 0.02, 0.2), Vector3.ZERO, "cloth", false)
	b.box(Vector3(0.03, 0.024, 0.11), Vector3(0, 0.002, 0.15), "wood_dark", false)
	b.finish()


func _key_ring(at: Vector3, yaw: float) -> void:
	var b := _thing(at, yaw)
	for i in range(4):
		b.box(Vector3(0.02, 0.1, 0.008), Vector3(-0.05 + i * 0.035, -0.06, 0.04), "black" if i == 2 else "chrome", false, Vector3(0, 0, 0.2 * (i - 1.5)))
	b.finish()


func _dummy(at: Vector3) -> void:
	var b := _thing(at)
	b.tube(0.03, 0.9, Vector3(0, 0.45, 0), "wood_dark")
	b.tube(0.17, 0.62, Vector3(0, 1.15, 0), "paint_cream", false, Vector3.ZERO, 0.2, 14)
	b.finish()


func _plate(root: Node3D) -> void:
	var b := Builder.new(root)
	b.reach = 50.0
	b.tube(0.12, 0.02, Vector3.ZERO, "white", false, Vector3.ZERO, 0.13, 16)
	# A colher vai junto, do lado esquerdo de quem come.
	b.box(Vector3(0.025, 0.008, 0.17), Vector3(0.19, -0.005, 0), "chrome", false)
	b.finish()


func _sign_text(text: String, at: Vector3, yaw: float, size: int) -> void:
	var b := _thing(at, yaw)
	b.text(text, Vector3(0, 0, 0.03), 0.0, size, Color("#a8946c"), 0.0045)
	b.finish()


## Pé direito e pé esquerdo, com a sola de verdade: no rastro da cópia eles vêm trocados.
func _sole(at: Vector3, yaw: float, left: bool, skin: Material) -> void:
	var outline := PackedVector2Array([Vector2(-0.032, -0.14), Vector2(0.032, -0.14), Vector2(0.036, -0.05), Vector2(0.03, 0.0), Vector2(0.052, 0.07), Vector2(0.045, 0.13),
		Vector2(0.005, 0.16), Vector2(-0.035, 0.125), Vector2(-0.046, 0.06), Vector2(-0.03, -0.03)])
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_normal(Vector3.UP)
	var side := 1.0 if left else -1.0
	for i: int in Geometry2D.triangulate_polygon(outline):
		tool.add_vertex(Vector3(outline[i].x * side, 0, -outline[i].y) * 1.15)
	var node := MeshInstance3D.new()
	node.mesh = tool.commit()
	node.material_override = skin
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.position = at
	node.rotation.y = yaw
	node.visibility_range_end = 50.0
	add_child(node)


func _lay_trail() -> void:
	var mud := StandardMaterial3D.new()
	mud.albedo_color = Color("#15110c")
	mud.roughness = 0.9
	mud.cull_mode = BaseMaterial3D.CULL_DISABLED
	# Um vem da balsa para a cidade; o outro vai, pisando com os pés trocados.
	for walk: Array in [[1.3, 46.0, 6.0, false], [-1.1, 8.0, 46.0, true]]:
		var count := int(absf(walk[2] - walk[1]) / 0.72)
		for i in range(count):
			var z: float = lerpf(walk[1], walk[2], float(i) / count)
			var ahead: float = z + signf(walk[2] - walk[1])
			var way := Vector2(map.channel(ahead) - map.channel(z), ahead - z).normalized()
			var left := i % 2 == 0
			# À esquerda de quem anda.
			var over := Vector2(way.y, -way.x) * (0.13 if left else -0.13)
			_sole(map.spot(map.channel(z) + walk[0] + over.x, z + over.y, 0.05), atan2(-way.x, -way.y), left != walk[3], mud)


# --- o que as provas mudam ---

func _on_proof(id: String, _peer: int) -> void:
	if not multiplayer.is_server():
		return
	for who: String in HELP_AFTER:
		if id in HELP_AFTER[who]:
			_unlock(who, "help")
	if id == "orders" and _scare == "twice" and not _scare_done:
		_seen_twice.rpc()
	inv.push()


func _on_effect(what: StringName, data: Dictionary) -> void:
	super(what, data)
	if what == &"flash" and String(data.evidence).ends_with("_faces"):
		var who := String(data.evidence).trim_suffix("_faces")
		_photograph(who, int(data.peer))


func _photograph(who: String, peer: int) -> void:
	await album.take(who, map.people[who], Folk.FACES[who][1])
	if not is_inside_tree():
		return
	if who == copy and _scare == "pose" and not _scare_done:
		_scare_done = true
		map._steady[who] = Map.STARE + 1.5
	if peer == multiplayer.get_unique_id():
		_set_aiming(false)
		_compare(who)


func _compare(who: String) -> void:
	# O retrato só entra na página depois de alguém o ter visto na parede.
	var seen: bool = inv.taken.has("frame_" + who)
	album.show_pages(who + "_faces", [[album.today.get(who), "%s, hoje" % Texts.RESIDENTS[who].name, false], [Map.portrait(who) if seen else null, "Retrato do estúdio" if seen else "", false]])
	_sync_cursor()


func read(id: String) -> void:
	if id.ends_with("_faces") and Texts.CATALOG.has(id):
		hud.set_journal_open(false)
		_compare(id.trim_suffix("_faces"))
	elif id == "portrait":
		album.show_pages(id, [[Map.portrait("portraitist"), names[0], false]])
		_sync_cursor()
	else:
		super(id)


func _has_overlay() -> bool:
	return super() or album != null and album.showing != ""


func _input(event: InputEvent) -> void:
	if album != null and album.showing != "":
		if event.is_action_pressed("ui_cancel") or event.is_action_pressed("interact") or event is InputEventMouseButton and event.pressed:
			album.close()
			get_viewport().set_input_as_handled()
		return
	super(event)


# --- gestos próprios ---

func target() -> Dictionary:
	if _seated() or run.scene != null or album != null and album.showing != "":
		return {}
	if night != null and local_hunter.captive in [&"", &"hidden"] and bench.mode.is_empty():
		var thing := night.target(local_hunter.head.global_position, -local_hunter.head.global_basis.z)
		if not thing.is_empty():
			return thing
	if morning.waiting() and local_hunter.global_position.distance_to(map.people.evaristo.global_position) < 4.0:
		return {"do": "fate", "id": "evaristo"}
	if tide != null and bench.mode.is_empty() and not local_hunter.downed:
		var crossing := tide.target(local_hunter.head.global_position, -local_hunter.head.global_basis.z)
		if not crossing.is_empty():
			return crossing
	var now := super()
	if night != null and now.get("do", "") in ["talk", "show"]:
		# À noite ninguém para para conversar.
		now = {}
	if not now.is_empty() or local_hunter.downed or local_hunter.captive != &"" or not bench.mode.is_empty() or not _talking.is_empty():
		return now
	var origin := local_hunter.head.global_position
	var direction := -local_hunter.head.global_basis.z
	if inv.found.has("negative") and not inv.found.has("portrait"):
		var step := _tray()
		if inv.sees(origin, direction, tray_at(step), 2.4, 0.4):
			return {"do": "tray", "id": str(step)}
	if peer_ids.size() > 1 and run.campaign.phase == Campaign.Phase.DAY and inv.sees(origin, direction, hood(), 2.6, 0.7):
		return {"do": "signal", "id": ""}
	return now


func tray_at(step: int) -> Vector3:
	return map.at("nico", -4.7 + step * 1.1, 0.95, -3.8)


## A banheira da vez.
func _tray() -> int:
	return 2 if inv.taken.has("tray_1") else (1 if inv.taken.has("tray_0") else 0)


func hood() -> Vector3:
	return world.car.global_position - world.car.global_basis.z * 1.5 + Vector3.UP * 0.9


func _case_prompt() -> String:
	var now := target()
	if now.is_empty():
		return ""
	return "Segure [E]" if HOLDS.has(now.do) or now.do == "tray" or _seconds(now) > 0.0 else "[E]"


## Quanto se segura [E] nos gestos da noite.
func _seconds(now: Dictionary) -> float:
	return maxf(night.need(now.get("do", "")), tide.need(now.get("do", ""))) if night != null else 0.0


func _case_progress() -> float:
	return night.rescue_share() if night != null and _hold.get("do", "") == "rescue" else super()


func _case_action(id: int, kind: int, slot: int, aim: Vector3) -> void:
	if night != null and kind == ACT_ATTACK:
		night.attack(id, slot, aim)


func _handle_action(id: int, kind: int, slot: int, aim: Vector3) -> void:
	if kind == ACT_RELOAD:
		if night != null and slot == Night.SHOTGUN and slot in loadout.get(id, []):
			night.reload(id)
		return
	super(id, kind, slot, aim)


func _tag() -> String:
	return night.tag() if night != null and bench.mode.is_empty() and kit == 0 else super()


## [V] faz o sinal combinado, à noite.
func _unhandled_input(event: InputEvent) -> void:
	if night != null and event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_V and not _seated() and run.scene == null:
		night.signal_now()
		get_viewport().set_input_as_handled()
		return
	super(event)


func _interact() -> void:
	var now := target()
	if now.get("do", "") == "tray":
		_hold = {"do": "tray", "id": now.id, "time": 0.0, "need": TOO_DARK if now.id == "0" else float(TRAYS[int(now.id)])}
		ItemAudio.play_at(self, "draw_liquid", tray_at(int(now.id)), -6.0, 8.0)
		return
	if _seconds(now) > 0.0:
		_hold = {"do": now.do, "id": now.id, "time": 0.0, "need": _seconds(now)}
		night.hold_begun(now.do)
		return
	super()


func act(what: String, id: String) -> void:
	if tide != null and tide.act(what) or night != null and night.act(what, id):
		return
	match what:
		"fate": morning.open_choice()
		"tray":
			# Segurar a primeira até o fim queima a folha.
			_ask_tray.rpc_id(1, int(id), TOO_DARK if id == "0" else float(TRAYS[int(id)]))
		"signal":
			var options := []
			for i in range(SIGNALS.size()):
				options.append([SIGNALS[i], i])
			field.choose("O sinal de vocês", options, func(choice: int) -> void:
				_ask_signal.rpc_id(1, choice)
				_ask_side.call_deferred())
			_sync_cursor()
		"examine" when inv.points.get(id, {}).has("frame"):
			_ask_frame.rpc_id(1, inv.points[id].frame)
			album.show_pages("frame", [[Map.portrait(inv.points[id].frame), Texts.RESIDENTS[inv.points[id].frame].name, false]])
			_sync_cursor()
		_: super(what, id)


@rpc("any_peer", "call_local", "reliable")
func _ask_frame(who: String) -> void:
	if multiplayer.is_server() and who in TWINS:
		inv.taken["frame_" + who] = true
		inv.push()


## Junto com o sinal se decide quem fica na praça quando a maré subir.
func _ask_side() -> void:
	field.choose("Quem fica na praça?", [[NAMES[0], 0], [NAMES[1], 1]], func(who: int) -> void:
		_set_side.rpc_id(1, who)
		_sync_cursor())
	_sync_cursor()


@rpc("any_peer", "call_local", "reliable")
func _set_side(who: int) -> void:
	if multiplayer.is_server() and who in [0, 1]:
		run.campaign.set_fact("square", who)


@rpc("any_peer", "call_local", "reliable")
func _ask_signal(choice: int) -> void:
	if multiplayer.is_server() and choice >= 0 and choice < SIGNALS.size():
		run.campaign.set_fact("signal", choice)
		_signal_set.rpc(choice)


@rpc("authority", "call_local", "reliable")
func _signal_set(choice: int) -> void:
	_show_notice(SIGNALS[choice])
	notice_time = 4.0


## `seconds` é quanto a folha ficou no banho.
@rpc("any_peer", "call_local", "reliable")
func _ask_tray(step: int, seconds: float) -> void:
	if not multiplayer.is_server() or step != _tray() or not inv.found.has("negative") or inv.found.has("portrait"):
		return
	var peer := _asker()
	if (hunters[peer] as Node3D).global_position.distance_to(tray_at(step)) > 3.4:
		return
	if step == 0 and seconds < TRAYS[0] - 1.0:
		return
	var burnt := step == 0 and seconds >= TOO_DARK - 0.2
	if not burnt:
		inv.taken["tray_%d" % step] = true
	_tray_done.rpc(step, burnt)
	inv.push()
	if step == 2:
		inv.discover("portrait", peer)


@rpc("authority", "call_local", "reliable")
func _tray_done(step: int, burnt: bool) -> void:
	ItemAudio.play_at(self, "draw_liquid", tray_at(step), -4.0, 9.0, 1.2)
	if burnt:
		_developing = 0.0
	elif step == 2:
		_developing = TRAYS[0]
	_place_sheet()


## A folha que vai de banheira em banheira, com o rosto subindo no papel.
func _build_sheet() -> void:
	_sheet = MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(0.3, 0.39)
	_sheet.mesh = quad
	var paint := StandardMaterial3D.new()
	paint.albedo_color = Color("#e6dfcf")
	paint.albedo_texture = Map.portrait("portraitist")
	paint.emission_enabled = true
	paint.emission = Color("#8c2a1e")
	paint.emission_energy_multiplier = 0.15
	_sheet.material_override = paint
	add_child(_sheet)
	_place_sheet()


func _place_sheet() -> void:
	var done := inv.found.has("portrait")
	_sheet.visible = inv.found.has("negative")
	var yaw := map.turn("nico")
	if done:
		# Secando no varal.
		_sheet.global_transform = Transform3D(Basis(Vector3.UP, yaw), map.at("nico", -3.0, 1.7, -3.18))
	else:
		_sheet.global_transform = Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, -PI * 0.5), tray_at(_tray()) - Vector3(0, 0.02, 0))
	_shade_sheet()


func _shade_sheet() -> void:
	var paint: StandardMaterial3D = _sheet.material_override
	var far := TRAYS[0] if inv.taken.has("tray_0") or inv.found.has("portrait") else _developing
	# Papel branco, depois o rosto, depois preto.
	var clear := clampf(1.0 - far / TRAYS[0], 0.0, 1.0)
	paint.emission = Color("#e6b8a8")
	paint.emission_energy_multiplier = clear * 1.1
	paint.albedo_color = Color("#e6dfcf").lerp(Color.BLACK, clampf((far - TRAYS[0] - 1.0) / 1.4, 0.0, 1.0))


# --- quadro a quadro ---

func _process(delta: float) -> void:
	super(delta)
	if bench == null or _sheet == null:
		return
	if _hold.get("do", "") == "tray" and _hold.id == "0":
		_developing = _hold.time
		_shade_sheet()
	elif _developing > 0.0 and not inv.taken.has("tray_0"):
		_developing = 0.0
		_shade_sheet()


## Soltar a tecla na primeira banheira é o que tira a folha do banho.
func _stop_revive() -> void:
	if _hold.get("do", "") == "tray" and _hold.id == "0" and _hold.time < TOO_DARK:
		_ask_tray.rpc_id(1, 0, _hold.time)
	super()


func _on_state() -> void:
	super()
	if _sheet != null:
		_place_sheet()


func _update_case(delta: float) -> void:
	super(delta)
	if inv.night or _scare_done or _scare != "us" or not multiplayer.is_server():
		return
	for hunter: Node3D in hunters.values():
		if map.inside(hunter.global_position) == "nico":
			_scare_done = true
			_hang_us.rpc()
			return


# --- o susto raro do dia ---

## Uma foto da dupla, de costas, já seca no varal de Nico.
@rpc("authority", "call_local", "reliable")
func _hang_us() -> void:
	_scare_done = true
	_us = MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(0.34, 0.26)
	_us.mesh = quad
	_us.position = map.at("nico", -4.4, 1.74, -3.18)
	_us.rotation.y = map.turn("nico")
	var paint := StandardMaterial3D.new()
	paint.albedo_color = Color("#d9cfba")
	_us.material_override = paint
	add_child(_us)
	if DisplayServer.get_name() == "headless":
		return
	# Pelas costas, de longe e um pouco do alto, agora mesmo.
	var back := local_hunter.global_basis.z
	var seat: Vector3 = local_hunter.global_position + Vector3.UP * 1.4
	lab.developed.connect(func(id: String, picture: Texture2D) -> void:
		if id == "us" and is_instance_valid(_us):
			paint.albedo_texture = picture)
	lab.shoot("us", seat + back * 2.6 + Vector3.UP * 0.5, (-back * 2.6 - Vector3.UP * 0.5).normalized())


## Quem ficou atrás do balcão já está no fim da rua, de costas, e vira a esquina.
@rpc("authority", "call_local", "reliable")
func _seen_twice() -> void:
	_scare_done = true
	while is_inside_tree() and map.inside(local_hunter.global_position) == "lanchonete":
		await get_tree().process_frame
	if not is_inside_tree():
		return
	var double := Folk.figure("lurdes", true)
	map.add_child(double)
	var from := map.spot(-50.0, 31.0)
	double.global_position = from
	double.basis = Basis(Vector3.UP, PI) * Basis.from_scale(Vector3(-1, 1, 1))
	var walked := 0.0
	while is_inside_tree() and walked < 16.0:
		await get_tree().process_frame
		var delta := get_process_delta_time()
		walked += delta * 1.1
		double.global_position = map.spot(-50.0 - maxf(0.0, walked - 7.0), 31.0 + minf(walked, 7.0))
		double.basis = Basis(Vector3.UP, PI if walked < 7.0 else PI * 0.5) * Basis.from_scale(Vector3(-1, 1, 1))
		double.get_meta(&"rig").animate(delta, 1.1)
	double.queue_free()


# --- frases dos caçadores ---

func _aside_text(id: String) -> String:
	return Texts.ASIDES[id][0 if peer_ids.size() > 1 else 1]


func _next_aside() -> String:
	if not _said.has("arrival") and local_hunter.global_position.distance_to(map.spot(-50, -10)) < 24.0:
		return "arrival"
	for id: String in ["lurdes_jonas", "window", "tracks", "table", "portrait", "tape_grate"]:
		if not _said.has(id) and inv.found.get(id, 0) == multiplayer.get_unique_id():
			return id
	if not _said.has("signal") and peer_ids.size() > 1 and inv.found.size() >= 12 and local_hunter.global_position.distance_to(hood()) < 6.0:
		return "signal"
	return ""


# --- vozes ---

func _murmur(resident: String, line: String) -> void:
	say_as(resident, line, inv.talk.at(resident), -4.0, inv.talk.HEARING * 1.6, resident == copy)


## Cada pessoa tem as próprias sílabas; a frase cai no fim, a pergunta sobe, e há pausa para tomar ar.
## `smooth` é a cópia: a mesma voz, no mesmo compasso do começo ao fim, sem queda e sem respirar. Uma
## gravação em voice/porto/<pessoa>_<número da fala>.ogg toma o lugar delas.
func say_as(who: String, line: String, at: Vector3, volume: float, reach: float, smooth := false) -> void:
	var spoken := Audio.clip("res://assets/audio/voice/porto/%s_%d.ogg" % [who, absi(line.hash())])
	if spoken != null:
		_syllable(spoken, at, 1.0, 0.0, volume + 5.0, reach)
		return
	# A narração entre as falas não tem voz: só o que está entre aspas.
	var words := PackedStringArray()
	var open := false
	for word in line.split(" ", false):
		if word.begins_with("“"):
			open = true
		if open:
			words.append(word)
		if word.contains("”"):
			open = false
	if words.is_empty():
		words = line.split(" ", false)
	var when := 0.0
	var total := mini(words.size(), 18)
	for i in range(total):
		var fall := 1.0 if smooth else 1.06 - 0.14 * i / maxf(1.0, total - 1.0)
		if not smooth and (words[i].contains("?") or i + 1 < total and words[i + 1].contains("?")):
			fall += 0.16
		for k in range(clampi(words[i].length() / 4, 1, 3)):
			var file := "res://assets/audio/porto/voz_%s%s_%d.ogg" % [who, "_liso" if smooth else "", 1 + absi(hash(words[i]) + k * 5) % 6]
			var clip := Audio.clip(file)
			if clip != null:
				_syllable(clip, at, fall * (1.0 if smooth else 1.0 + 0.05 * sin(i * 2.3 + k)), when, volume, reach)
			when += 0.15 if smooth else 0.135
		when += 0.04 if smooth else 0.05
		if not smooth and words[i].right(1) in [",", ".", ";", ":", "…", "?", "”"]:
			when += 0.28


func _syllable(clip: AudioStream, at: Vector3, pitch: float, wait: float, volume: float, reach: float) -> void:
	get_tree().create_timer(wait).timeout.connect(func() -> void:
		if not is_inside_tree():
			return
		var voice := Audio.spatial(self, clip, volume, reach, at, &"Voice")
		voice.pitch_scale = pitch
		voice.finished.connect(voice.queue_free)
		voice.play())
