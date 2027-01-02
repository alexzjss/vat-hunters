## O caso de Remanso Fundo, "Me Leva para Casa", em blocos. A noite é de fundo_night.gd e as manhãs,
## de fundo_morning.gd.
## Roteiro: docs/secoes/C5_MULHER_DE_BRANCO.md. Textos: fundo_texts.gd, gerado de C5_FALAS.md.
extends "res://scripts/cases/world_case.gd"

const Texts := preload("res://scripts/cases/remanso/fundo_texts.gd")
const Map := preload("res://scripts/cases/remanso/fundo_map.gd")
const Builder := preload("res://scripts/world/builder.gd")
const Ground := preload("res://scripts/cases/remanso/ride_ground.gd")
const Night := preload("res://scripts/cases/remanso/fundo_night.gd")
const Morning := preload("res://scripts/cases/remanso/fundo_morning.gd")
const CallBook := preload("res://scripts/campaign/call_book.gd")

## As respostas certas; o jogo não confere, só a noite e os finais usam.
const ANSWERS := {"creature": "ghost", "weakness": "names", "lair": "", "extra": "vidal", "who": "helena", "how": "bath", "why": "taking"}
const LAIRS := ["bridge", "wheel", "boat"]
const HALVES := ["store", "clinic", "school"]
const HALF_PLACE := {"store": "Armazém", "clinic": "Consultório", "school": "Escola"}
const RESIDUE := {"bridge": "cal da ponte", "wheel": "limo de roda", "boat": "tinta azul de barco"}
const SCARES := ["belt", "mirror", "window"]
## Provas em que o ponteiro parado também diz alguma coisa: nenhuma leitura.
const SILENT := ["stones", "mute_tomb"]
const CHALK_TIME := 1.2
## Da última viagem: até onde o carro tem de chegar de cada marca, e devagar.
const TRIP_NEAR := 9.0
const TRIP_PACE := 6.0
const TO_PLACE := {"gate": "ao portão", "cove": "ao remanso", "station": "à delegacia", "clinic": "ao consultório", "store": "ao armazém", "school": "à escola", "house": "à casa velha", "road": "à curva"}

var map: Map
## A caçada em curso, só à noite.
var night: Night
var morning: Morning
## O que mudou nesta campanha, igual nos dois computadores.
var lair := "bridge"
var half_spot := "store"
var pair: Array = []
var cars: Array[int] = [0, 1, 2]
var _scare := ""
var _scare_done := false
var _belt: Node3D
var _emf_on := ""
var _emf_time := 0.0
var _chalked := ""


# --- montagem ---

func _prepare() -> void:
	map = guest.town
	var rng := RandomNumberGenerator.new()
	rng.seed = run.campaign.state.case_seed + 505
	lair = LAIRS[rng.randi() % 3]
	half_spot = HALVES[rng.randi() % 3]
	pair = Texts.NAMES[rng.randi() % Texts.NAMES.size()]
	var first := rng.randi() % 3
	cars.assign([first, (first + 1) % 3, (first + 2) % 3])
	# No máximo um susto de dia, e metade dos dias não tem nenhum.
	rng.seed = run.campaign.state.case_seed * 7 + run.campaign.night
	_scare = SCARES[rng.randi() % SCARES.size()] if rng.randf() < 0.5 else ""
	map.lair = lair


func _settled() -> void:
	morning = Morning.new()
	morning.case = self
	morning.run = run
	add_child(morning)
	run.campaign.stuck.connect(_on_stuck)
	_place_chalk()


func case_title() -> String:
	return "Me Leva para Casa"


func case_location() -> String:
	return "Remanso Fundo"


func trunk_items() -> Array:
	return ["emf", "camera", "recorder", "thermometer", "shotgun", "iron", "lighter"]


func _daylight(at: Vector3) -> float:
	return 0.45 if map.inside(at) != "" else 1.0


func _moods() -> Dictionary:
	return Texts.MOODS


func _fill(text: String) -> String:
	return text.replace("{velha}", pair[0] + pair[1]).replace("{nova}", pair[2] + pair[3]).replace("{a1}", pair[0]).replace("{a2}", pair[1]) \
		.replace("{b1}", pair[2]).replace("{b2}", pair[3]).replace("{lugar}", HALF_PLACE[half_spot])


func dead() -> Array:
	return run.campaign.fallen(run.campaign.active_case)


## Como o caso terminou, para a campanha lembrar.
func ending() -> Dictionary:
	return {"who": inv.conclusion("who"), "fate": "held" if night != null and night.state.bound else "free", "dead": dead().duplicate(), "older": pair[0] + pair[1], "younger": pair[2] + pair[3]}


func set_phase(phase: int) -> void:
	local_hunter.can_sneak = phase == Campaign.Phase.NIGHT
	map.show_watcher(false)
	if phase != Campaign.Phase.NIGHT and night != null:
		# Só na fila: o aviso pode vir do meio do quadro da própria noite.
		night.stop()
		night.name = "OldNight"
		night.queue_free()
		night = null
	match phase:
		Campaign.Phase.DAY:
			morning.apply_losses(true)
		Campaign.Phase.NIGHT:
			morning.apply_losses(false)
			if _belt != null:
				_belt.queue_free()
				_belt = null
			if night == null:
				night = Night.new()
				night.case = self
				night.run = run
				add_child(night)
		Campaign.Phase.DAWN:
			if run.campaign.state.dawn == "victory":
				morning.finale()


func farewell(peer: int) -> void:
	if night != null:
		night.part(peer)
	super(peer)


func wants_key() -> bool:
	return bench != null and night != null and night.dreaming() or super()


func _threat_position() -> Vector3:
	return night.threat() if night != null else super()


func leave() -> void:
	super()
	if night != null:
		night.stop()
	morning.leave()
	map.set_chalk("")
	map.show_watcher(false)
	if run.campaign.stuck.is_connected(_on_stuck):
		run.campaign.stuck.disconnect(_on_stuck)
	if _belt != null:
		_belt.queue_free()


# --- provas ---

func _declare() -> void:
	inv.extra_question = "Quem é a voz do rádio?"
	inv.cards = {}
	for card: String in Texts.CARDS:
		inv.cards[card] = Texts.CARDS[card]
	for id: String in Texts.CATALOG:
		var entry: Dictionary = Texts.CATALOG[id].duplicate(true)
		entry.text = _fill(entry.text)
		entry.place = _fill(entry.place)
		entry.cards = entry.cards.map(func(card: String) -> String: return lair if card == "lair" else card)
		inv.catalog[id] = entry
	inv.catalog.residue.text = "Na marca molhada, um resto preso: %s." % RESIDUE[lair]
	for who: String in Texts.HELP:
		inv.catalog["help_" + who] = {"side": "case", "tool": "talk", "place": "Remanso Fundo", "title": Texts.RESIDENTS[who].name + ": hoje à noite", "cards": [],
			"text": Texts.HELP[who], "optional": true}
	inv.talk.residents = {}
	for who: String in Texts.RESIDENTS:
		var person: Dictionary = Texts.RESIDENTS[who].duplicate(true)
		person["node"] = map.people[who]
		inv.talk.residents[who] = person
		_heat("heat_" + who, Vector3.ZERO, 36.0, {"node": map.people[who], "offset": Vector3(0, 1.25, 0)})
	_declare_gate()
	_declare_town()
	_declare_chapel()
	_declare_manor()
	_declare_mill()
	_declare_water()
	inv.places = {
		"gate": _spot(map.valter_car().origin, 9.0), "cove": _spot(map.spot(Map.BODY), 16.0), "station": _spot(map.at("station", 0, 0, 0), 6.0), "clinic": _spot(map.at("clinic", 0, 0, 0), 5.5),
		"store": _spot(map.at("store", 0, 0, 0), 6.0), "school": _spot(map.at("school", 0, 0, 0), 7.0), "house": _spot(map.at("manor", 0, 0, 0), 8.5), "road": _spot(Map.trip(0).origin, 14.0),
		"genesio": _spot(map.at("genesio", 0, 0, 0), 5.5), "chapel": _spot(map.spot(Map.CHAPEL), 14.0), "mill": _spot(map.at("mill", 0, 0, 0), 11.0), "yard": _spot(map.spot(Vector2(13, 2)), 9.0),
	}


func _neutral(id: String, at: Vector3, radius := 0.4) -> void:
	inv.points[id] = {"kind": "mark", "at": at, "radius": radius, "text": Texts.NEUTRAL[id][1]}


func _heat(id: String, at: Vector3, celsius: float, more := {}) -> void:
	inv.points[id] = {"kind": "heat", "at": at, "radius": 0.5, "celsius": celsius}
	inv.points[id].merge(more, true)


func _voice(id: String, at: Vector3, radius: float) -> void:
	inv.points[id] = {"kind": "voice", "at": at, "radius": radius, "evidence": id, "line": Texts.TAPES[id]}


func _emf(id: String, at: Vector3, strength := 1.0) -> void:
	inv.points[id + "_mark"] = {"kind": "emf", "at": at, "strength": strength}


func _declare_gate() -> void:
	var car := map.valter_car()
	_mark("valter_car", car * Vector3(0, 1.38, -0.42), 0.3)
	_mark("wallet", car * Vector3(-0.38, 0.84, 0.05), 0.3)
	_box(car * Vector3(-0.38, 0.83, 0.05), Vector3(0.11, 0.03, 0.09), "tar", 0.4)
	_mark("ring", car * Vector3(0.28, 1.04, -0.6), 0.22)
	_emf("ring", car * Vector3(0.39, 0.85, 0.05))
	_box(car * Vector3(0.28, 1.0, -0.6), Vector3(0.1, 0.04, 0.06), "chrome", car.basis.get_euler().y)
	_neutral("brushes", car * Vector3(0, 0.98, 1.7), 0.5)
	_box(car * Vector3(0, 1.04, 1.7), Vector3(0.6, 0.2, 0.4), "wood", car.basis.get_euler().y)
	_voice("tape_gate", map.spot(Ground.GATE + Vector2(-8, 0), 1.0), 7.0)
	_mark("footprints", map.spot(Vector2(-117, -59), 0.1), 1.6)
	# A curva só se vê na foto.
	inv.points["curve"] = {"kind": "photo", "at": map.lady_at() + Vector3.UP * 1.2, "radius": 0.8, "photo": "curve"}
	for step in range(3):
		var at := Map.trip(step).origin
		inv.points["trip_%d" % step] = {"kind": "mark", "at": Map.trip(step) * Vector3(-1.9 if step == 1 else 0.0, 0.1, 0), "radius": 1.1, "text": ""}


func _declare_town() -> void:
	# Três carros, um sinal em cada um; o santo vai com o do batom.
	var wet := map.car_pose(cars[0])
	_mark("wet_seat", wet * Vector3(0.39, 0.84, 0.05), 0.34)
	for i in range(3):
		_emf("wet_seat_%d" % i, map.car_pose(i) * Vector3(0.39, 0.84, 0.05))
		var seat := map.car_pose(i)
		_box(seat * Vector3(0.39, 0.803, 0.05), Vector3(0.44, 0.008, 0.4), "glass", seat.basis.get_euler().y)
	_mark("radio_off", map.car_pose(cars[1]) * Vector3(0.02, 1.02, -0.6), 0.3)
	var kiss := map.car_pose(cars[2])
	_mark("lipstick", kiss * Vector3(0.74, 1.16, -0.28), 0.28)
	_box(kiss * Vector3(0.74, 1.16, -0.28), Vector3(0.006, 0.03, 0.05), "paint_red", kiss.basis.get_euler().y)
	_neutral("saint", kiss * Vector3(-0.1, 1.14, -0.74), 0.2)
	_box(kiss * Vector3(-0.1, 1.17, -0.74), Vector3(0.05, 0.1, 0.03), "paint_blue", kiss.basis.get_euler().y + 1.2)
	_voice("tape_yard", map.spot(Vector2(13, 0.8), 1.0), 7.0)
	_mark("bust", map.spot(Map.BUST, 0.95) + Vector3(0, 0, 0.3), 0.5)
	_mark("folder", map.at("station", 1.3, 0.84, -0.9), 0.3)
	_box(map.at("station", 1.3, 0.82, -0.9), Vector3(0.24, 0.02, 0.32), "paint_cream", map.turn("station") + 0.2)
	_mark("letters", map.at("store", 3.5, 0.84, 0.8), 0.35)
	for i in range(5):
		_box(map.at("store", 3.3 + i * 0.09, 0.82 + i * 0.008, 0.76 + 0.03 * sin(i * 2.0)), Vector3(0.2, 0.006, 0.12), "paper", i * 0.4)
	_mark("pattern", map.at("store", 4.4, 1.2, -2.0), 0.45)
	_neutral("scale", map.at("store", 1.4, 1.15, -1.0), 0.35)
	_mark("visits", map.at("clinic", 0.5, 0.84, -0.7), 0.3)
	_box(map.at("clinic", 0.5, 0.83, -0.7), Vector3(0.4, 0.05, 0.28), "tar", map.turn("clinic"))
	_paper(map.at("clinic", 3.6, 1.82, -3.24), "report", true)
	_mark("register", map.at("school", -1.0, 0.84, -1.1), 0.32)
	_box(map.at("school", -1.0, 0.83, -1.1), Vector3(0.44, 0.04, 0.3), "paint_green", 0.1)
	_neutral("map", map.at("school", 6.3, 1.5, -1.0), 0.6)
	var half: Vector3 = {"store": map.at("store", 4.05, 0.84, 1.1), "clinic": map.at("clinic", -2.0, 0.9, -3.1), "school": map.at("school", 4.6, 1.74, -3.45)}[half_spot]
	_mark("half", half, 0.3)
	_box(half, Vector3(0.14, 0.006, 0.07), "white", 0.5)
	_neutral("garage", map.at("garage", 0.0, 1.5, 4.1), 0.5)
	_box(map.at("garage", 0.0, 1.5, 4.12), Vector3(0.5, 0.24, 0.02), "paint_cream", map.turn("garage"))
	_mark("bill", map.at("genesio", 1.6, 1.5, -3.6), 0.5)


func _declare_chapel() -> void:
	var stones := (map.spot(Map.STONES[0], 0.2) + map.spot(Map.STONES[1], 0.2)) * 0.5
	_mark("stones", stones, 0.9)
	_paper(map.spot(Map.SHRINE, 1.0) + Vector3(-0.16, 0, 0), "note")
	var tomb := Transform3D(Basis(Vector3.UP, PI * 0.5), map.spot(Map.TOMB))
	_mark("mute_tomb", tomb * Vector3(0, 0.7, 1.5), 0.8)
	inv.points["coffin"] = {"kind": "photo", "at": tomb * Vector3(0, 1.2, 0.0), "radius": 0.5, "photo": "coffin"}


func _declare_manor() -> void:
	# Contar por fora é olhar os fundos; por dentro, é ter estado nos dois cômodos que dão para eles.
	inv.points["windows"] = {"kind": "mark", "at": map.at("manor", 0.55, 1.6, -6.05), "radius": 1.3, "text": ""}
	_heat("wall", map.at("manor", 0.5, 1.3, -1.82), 3.0, {"evidence": "wall", "radius": 0.9})
	_heat("wall_side", map.at("manor", -5.2, 1.3, -1.82), 9.0, {"radius": 0.9})
	_heat("wall_far", map.at("manor", 5.4, 1.3, -1.82), 9.0, {"radius": 0.9})
	_mark("iron_feet", map.at("manor", 0.6, 3.1, -4.6), 0.6)
	_mark("heights", map.at("manor", -1.0, 1.18, 2.42), 0.35)
	_mark("staged_room", map.at("manor", -2.2, 3.65, -5.4), 0.6)
	_mark("tickets", map.at("manor", 4.2, 0.84, -4.4), 0.3)
	for i in range(3):
		_box(map.at("manor", 4.1 + i * 0.07, 0.82 + i * 0.006, -4.4 + i * 0.02), Vector3(0.14, 0.006, 0.06), "paper", 0.3 * i)
	_paper(map.at("manor", 5.0, 0.82, -4.3), "receipt")
	_mark("belt", map.at("manor", 3.1, 4.4, -1.64), 0.4)
	_neutral("metronome", map.at("manor", -4.6, 1.32, -2.35), 0.3)


func _declare_mill() -> void:
	_heat("warm_bed", map.at("mill", 9.9, 0.5, -4.7), 24.0, {"evidence": "warm_bed", "radius": 0.8})
	_mark("salt_line", map.at("mill", 7.1, 0.06, -1.5), 0.45)
	_box(map.at("mill", 7.05, 0.045, -1.5), Vector3(0.1, 0.006, 0.24), "black", map.turn("mill") + 0.2)
	_mark("residue", map.at("mill", 2.6, 0.0, 7.9) * Vector3(1, 0, 1) + Vector3(0, _ground(map.at("mill", 2.6, 0.0, 7.9)) + 0.05, 0), 0.5)
	_neutral("saw", map.at("mill", -3.5, 1.2, 0.0), 0.6)
	_voice("tape_mill", map.at("mill", 1.0, 1.0, 5.6), 5.5)
	# As pegadas que dão a volta na serraria, e a que traz o resto.
	for i in range(18):
		var at := map.at("mill", 4.4 - i * 0.55, 0.0, 7.6 + 0.3 * sin(i * 0.5) + (0.1 if i % 2 == 0 else -0.1))
		at.y = _ground(at) + 0.02
		_box(at, Vector3(0.24, 0.008, 0.09), "glass", map.turn("mill") + 0.05)
	var stain: String = {"bridge": "white", "wheel": "paint_green", "boat": "paint_blue"}[lair]
	_box(inv.points.residue.at, Vector3(0.1, 0.012, 0.05), stain, 0.4)


func _declare_water() -> void:
	var spots: Array = Map.LAIRS[lair]
	var level: float = Ground.World.ponds.remanso.level
	var at := map.spot(spots[1], 0.98) + Vector3(0.5, 0, 0)
	_mark("thread", at, 0.4)
	_box(at + Vector3(0, -0.06, 0.02), Vector3(0.02, 0.2, 0.006), "white", 0.0)
	_emf("thread", at, 0.5)
	var cold := Ground.world_point(spots[0])
	_emf("lair", Vector3(cold.x, level, cold.y), 1.0)
	_heat("cold_water", Vector3(cold.x, level, cold.y), 3.0, {"evidence": "cold_water", "radius": 1.0})
	var plain := Ground.world_point(spots[2])
	_heat("plain_water", Vector3(plain.x, level, plain.y), 11.0, {"radius": 1.0})
	_voice("tape_lair", at, 5.0)
	inv.points["valter"] = {"kind": "body_part", "at": map.spot(Map.BODY, 0.3), "look": Vector3(0.3, 1.5, 0.3), "text": Texts.CATALOG.valter.text, "evidence": "valter"}
	inv.bodies["valter"] = {"at": map.spot(Map.BODY, 0.3), "radius": 0.9, "parts": ["valter"]}


func _ground(at: Vector3) -> float:
	return Ground.World.height_at(at.x, at.z)


func _box(at: Vector3, size: Vector3, skin: String, yaw: float) -> void:
	var b := Builder.new(self, Transform3D(Basis(Vector3.UP, yaw), at))
	b.reach = 50.0
	b.box(size, Vector3.ZERO, skin, false)
	b.finish()


# --- o que as provas mudam ---

func _on_proof(id: String, peer: int) -> void:
	if not multiplayer.is_server():
		return
	for who: String in Texts.HELP_AFTER:
		if Texts.HELP_AFTER[who] == id:
			_unlock(who, "help")
	for key: String in Texts.BOTH:
		if (Texts.BOTH[key] as Array).all(func(need: String) -> bool: return inv.found.has(need)):
			_unlock(key.get_slice("/", 0), key.get_slice("/", 1))
	# Queiroz tira do bolso a queixa que arquivou.
	if id == "queiroz_vidal":
		inv.discover("complaint", peer)
	if inv.found.has("register") and inv.found.has("half"):
		inv.discover("names", peer)
	inv.push()


## Uma etapa que só conta junto com outras: fica em `taken`, que os dois recebem.
func _step(id: String, peer: int) -> void:
	if inv.taken.has(id):
		return
	inv.taken[id] = true
	inv.push()
	if ["trip_0", "trip_1", "trip_2"].all(func(step: String) -> bool: return inv.taken.has(step)):
		inv.discover("last_trip", peer)
	if ["windows", "in_music", "in_office"].all(func(step: String) -> bool: return inv.taken.has(step)):
		inv.discover("window", peer)


@rpc("any_peer", "call_local", "reliable")
func _ask_step(id: String) -> void:
	if not multiplayer.is_server() or not (id == "windows" or id in ["trip_0", "trip_1", "trip_2"]):
		return
	var peer := _asker()
	if hunters.has(peer) and inv.spot(id).distance_to((hunters[peer] as Node3D).global_position) < 14.0:
		_step(id, peer)


@rpc("any_peer", "call_local", "reliable")
func _ask_silent(id: String) -> void:
	if not multiplayer.is_server() or not id in SILENT:
		return
	var peer := _asker()
	if hunters.has(peer) and inv.has_item(peer, "emf") and inv.spot(id).distance_to((hunters[peer] as Node3D).global_position) < EMF_NEAR + 2.0:
		inv.discover(id, peer)


func _update_case(delta: float) -> void:
	super(delta)
	_listen_silence(delta)
	map.show_lady(night == null and not _seated() or night == null and _scare == "mirror" and not _scare_done)
	if run.campaign.phase != Campaign.Phase.DAY:
		return
	_scare_step()
	if not multiplayer.is_server():
		return
	_drive_trip()
	for peer: int in hunters:
		var p := map.in_manor((hunters[peer] as Node3D).global_position)
		if p.y > -0.5 and p.y < 2.0 and p.z > -5.9 and p.z < -2.0:
			if p.x > -6.4 and p.x < -1.4:
				_step("in_music", peer)
			elif p.x > 2.4 and p.x < 6.4:
				_step("in_office", peer)


## Refaz a viagem de Valter: devagar sobre as três marcas, na ordem em que ele as deixou.
func _drive_trip() -> void:
	if not inv.taken.has("trip_2") and absf(world.car.speed) < TRIP_PACE:
		for step in range(3):
			if inv.taken.has("trip_%d" % step):
				continue
			var driver: int = world.seats.peers[0]
			if driver != 0 and Map.trip(step).origin.distance_to(world.car.global_position) < TRIP_NEAR:
				_step("trip_%d" % step, driver)
			break


## O ponteiro que não mexe também é leitura: parado, com o EMF na mão.
func _listen_silence(delta: float) -> void:
	var on := ""
	if item_in_hand() == "emf" and Vector2(local_hunter.velocity.x, local_hunter.velocity.z).length() < 0.4:
		for id: String in SILENT:
			var offset: Vector3 = inv.spot(id) - local_hunter.global_position
			if not inv.found.has(id) and Vector2(offset.x, offset.z).length() < EMF_NEAR:
				on = id
	_emf_time = _emf_time + delta if on == _emf_on and not on.is_empty() else 0.0
	_emf_on = on
	if _emf_time > EMF_SETTLE:
		_emf_time = -5.0
		_ask_silent.rpc_id(1, on)


# --- gestos próprios ---

func target() -> Dictionary:
	if _seated() or run.scene != null:
		return {}
	if night != null and bench.mode.is_empty() and local_hunter.captive == &"":
		var thing := night.target(local_hunter.head.global_position, -local_hunter.head.global_basis.z)
		if not thing.is_empty():
			return thing
	var now := super()
	if night != null and now.get("do", "") in ["talk", "show"]:
		# À noite ninguém para para conversar.
		now = {}
	if not now.is_empty() or local_hunter.downed or local_hunter.captive != &"" or not bench.mode.is_empty() or not _talking.is_empty():
		return now
	# Depois de faltar uma janela, qualquer parede serve; o jogo não diz qual é a boa.
	if inv.found.has("window") and run.campaign.phase == Campaign.Phase.DAY:
		for id: String in Map.WALLS:
			var wall: Array = Map.WALLS[id]
			if id != run.campaign.fact("chalk", "") and inv.sees(local_hunter.head.global_position, -local_hunter.head.global_basis.z, map.at("manor", wall[0], wall[1], wall[2]), 2.2, 0.7):
				return {"do": "chalk", "id": id}
	return now


func _case_prompt() -> String:
	var now: String = target().get("do", "")
	return "Segure [E]" if now == "chalk" or night != null and night.need_time(now) > 0.0 else super()


func _interact() -> void:
	var now := target()
	if night != null and night.need_time(now.get("do", "")) > 0.0:
		_hold = {"do": now.do, "id": now.id, "time": 0.0, "need": night.need_time(now.do)}
		return
	if now.get("do", "") == "chalk":
		_hold = {"do": "chalk", "id": now.id, "time": 0.0, "need": CHALK_TIME}
		ItemAudio.play_at(self, "board_pin", local_hunter.global_position, -8.0, 8.0, 0.7)
		return
	super()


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
	return night.tag() if night != null and bench.mode.is_empty() else super()


## [N] diz o nome da mais velha; [K], o da mais nova. J e M já são o dossiê e o mapa.
func _input(event: InputEvent) -> void:
	if night != null and run.scene == null and not run.menu.visible and event is InputEventKey and event.pressed and not event.echo and event.physical_keycode in [KEY_N, KEY_K] and not _has_overlay():
		night.call_name("older" if event.physical_keycode == KEY_N else "younger")
		get_viewport().set_input_as_handled()
		return
	super(event)


func act(what: String, id: String) -> void:
	if night != null and night.act_on(what, id):
		return
	if what == "chalk":
		_ask_chalk.rpc_id(1, id)
		return
	if what == "examine" and (id == "windows" or id.begins_with("trip_")):
		_ask_step.rpc_id(1, id)
		if id == "windows":
			_say_aside("four")
		return
	super(what, id)


@rpc("any_peer", "call_local", "reliable")
func _ask_chalk(id: String) -> void:
	if multiplayer.is_server() and Map.WALLS.has(id) and inv.found.has("window"):
		run.campaign.set_fact("chalk", id)
		_chalk_set.rpc(id)


@rpc("authority", "call_local", "reliable")
func _chalk_set(id: String) -> void:
	_chalked = id
	map.set_chalk(id)


func _place_chalk() -> void:
	_chalk_set(String(run.campaign.fact("chalk", "")))


func _on_state() -> void:
	super()
	var now := String(run.campaign.fact("chalk", ""))
	if now != _chalked:
		_chalk_set(now)


# --- o rádio, para quem emperra ---

## O Américo cita um lugar que falta; desmascarado, ele se cala e quem chama é Marina.
func _on_stuck() -> void:
	if not multiplayer.is_server() or run.radio.speaking or run.scene != null:
		return
	if not hunters.keys().any(func(peer: int) -> bool: return (hunters[peer] as Node3D).global_position.distance_to(world.car.global_position) < run.RADIO_REACH):
		return
	for entry: Dictionary in Texts.STUCK:
		if inv.visited.has(entry.place):
			continue
		var line: String = entry.line
		var who := CallBook.caller(run.campaign.active_case)
		if inv.conclusion("extra") == "vidal":
			who = "Marina"
			line = Texts.UNMASKED.replace("{ao lugar}", TO_PLACE[entry.place])
		run.campaign.tell_node(run, &"_say", [who, line])
		run._say(who, line)
		return


# --- o susto raro do dia ---

func _scare_step() -> void:
	if _scare_done or _scare.is_empty():
		return
	var eye := get_viewport().get_camera_3d()
	match _scare:
		"belt":
			# O cinto do banco vazio, afivelado, e o assento molhado: quem volta ao carro é que vê.
			if _belt == null and inv.found.size() >= 12 and not world.is_seated(multiplayer.get_unique_id()) and local_hunter.global_position.distance_to(world.car.global_position) > 30.0:
				_belt = Node3D.new()
				world.car.shell.add_child(_belt)
				var b := Builder.new(_belt)
				b.box(Vector3(0.045, 0.74, 0.012), Vector3(0.4, 0.9, 0.2), "tar", false, Vector3(0.1, 0, 0.62))
				b.box(Vector3(0.44, 0.045, 0.012), Vector3(0.39, 0.66, 0.0), "tar", false)
				b.box(Vector3(0.42, 0.006, 0.4), Vector3(0.39, 0.57, 0.02), "glass", false)
				b.finish()
			elif _belt != null and _seated():
				_scare_done = true
				get_tree().create_timer(9.0).timeout.connect(func() -> void:
					if is_instance_valid(_belt):
						_belt.queue_free()
						_belt = null)
		"mirror":
			# Passou da curva: no retrovisor, por um instante, alguém ficou na beira.
			if _seated() and world.car.speed > 3.0 and world.car.global_position.distance_to(map.lady_at()) > 24.0 and world.car.global_position.distance_to(map.lady_at()) < 60.0 \
					and (world.car.global_position - map.lady_at()).dot(-world.car.global_basis.z) > 20.0:
				_scare_done = true
		"window":
			if eye == null:
				return
			var at := map.at("manor", 0.55, 1.6, -6.1)
			var far := local_hunter.global_position.distance_to(at)
			if map._watcher.visible:
				# Some quando se olha direito, ou ao chegar perto.
				if far < 8.0 or far > 40.0:
					map.show_watcher(false)
					_scare_done = true
			elif inv.taken.has("in_music") and far < 22.0 and far > 12.0 and (eye.global_position - at).normalized().dot(-eye.global_basis.z) > 0.5:
				map.show_watcher(true)


# --- frases dos caçadores ---

func _aside_text(id: String) -> String:
	return Texts.ASIDES[id]


func _say_aside(id: String) -> void:
	if not _said.has(id):
		_said[id] = true
		_show_notice("“%s”" % _aside_text(id))
		notice_time = 4.0


func _next_aside() -> String:
	if not _said.has("arrival") and local_hunter.global_position.distance_to(world.car.global_position) < 20.0 and run.scene == null:
		return "arrival"
	if not _said.has("three") and inv.taken.has("in_music") and inv.taken.has("in_office") and map.inside(local_hunter.global_position) == "manor":
		return "three"
	for id: String in ["valter_car", "footprints", "odete_keeper", "iron_feet", "coffin"]:
		if not _said.has(id) and inv.found.get(id, 0) == multiplayer.get_unique_id():
			return id
	if not _said.has("bust") and inv.conclusion("extra") == "vidal" and local_hunter.global_position.distance_to(map.spot(Map.BUST)) < 4.0:
		return "bust"
	return ""
