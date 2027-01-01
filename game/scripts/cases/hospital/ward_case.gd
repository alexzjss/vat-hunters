## O caso do Hospital São Lázaro, "O Filho do Porão": o dia. A noite é de ward_night.gd e as
## manhãs, de ward_morning.gd. Roteiro: docs/secoes/C3_CABECA_CRUA.md. Textos: ward_texts.gd, gerado de docs/secoes/C3_FALAS.md.
extends "res://scripts/cases/world_case.gd"

const Texts := preload("res://scripts/cases/hospital/ward_texts.gd")
const Map := preload("res://scripts/cases/hospital/ward_map.gd")
const Game := preload("res://scripts/cases/hospital/ward_game.gd")
const Night := preload("res://scripts/cases/hospital/ward_night.gd")
const NightTexts := preload("res://scripts/cases/hospital/ward_night_texts.gd")
const Morning := preload("res://scripts/cases/hospital/ward_morning.gd")
const Sounds := preload("res://scripts/cases/hospital/ward_sounds.gd")
const Trail := preload("res://scripts/investigation/trail.gd")
const Builder := preload("res://scripts/world/builder.gd")

## As respostas certas; o jogo não confere, só a noite e os finais usam.
const ANSWERS := {"creature": "made", "weakness": "current", "lair": "", "extra": "prates", "who": "dalva", "how": "tied", "why": "keep_down"}
## Segundos segurando [E] no volante da comporta: um só, ou os dois juntos.
const WHEEL_ALONE := 8.0
const WHEEL_TOGETHER := 4.0
const WHEEL_REACH := 3.5
## Provas até Dalva pedir o favor.
const FAVOR_AFTER := 10
## Batidas no cano e o tempo até o eco voltar.
const KNOCKS := 2
const KNOCK_GAP := 0.45
const ECHO_AFTER := 4.0
## Quem está a esta distância da mesma prumada ouve o eco e o anota.
const ECHO_REACH := 4.0
const SCARES := ["voice", "answer", "fingers", "couto"]
## Marca de EMF -> prova que ela dá, com o aparelho parado em cima.
const EMF_PROOFS := {"grave_mark": "grave", "drain_38": "drains", "drain_20": "drains", "drain_laundry": "drains", "drain_linen": "drains", "drain_boiler": "drains"}
const DRAIN_TEXT := "Um ralo. A água desce devagar."
## Cômodo -> lugar que a dica de Lia cita.
const VISITS := {"big_ward": "abrigo", "old_ward": "enfermaria", "power": "forca", "archive": "arquivo", "lab": "laboratorio"}

var map: Map
var game: Game
var night: Night
var morning: Morning
var sounds: Sounds
var trail: Trail
## O que mudou nesta campanha, igual nos dois computadores.
var lair := "laundry"
var surname := ""
var _scare := ""
var _scare_done := false
var _knock_wait := 0.0
var _emf_on := ""
var _emf_time := 0.0
var _crossing := false
var _veil: ColorRect


# --- montagem ---

func _prepare() -> void:
	map = guest.ward
	var rng := RandomNumberGenerator.new()
	rng.seed = run.campaign.state.case_seed + 303
	lair = Map.LAIRS[rng.randi() % 3]
	surname = Texts.SURNAMES[rng.randi() % Texts.SURNAMES.size()]
	# No máximo um susto de dia, e metade dos dias não tem nenhum.
	rng.seed = run.campaign.state.case_seed * 7 + run.campaign.night
	_scare = SCARES[rng.randi() % SCARES.size()] if rng.randf() < 0.5 else ""
	run.use_rooms([{"center": map.center(), "radius": 46.0}])
	if multiplayer.is_server():
		run.use_radios([map.at("big_ward", 10.6, 0.9, 0.6)] as Array[Vector3])


func _settled() -> void:
	game = Game.new()
	game.name = "Game"
	game.case = self
	add_child(game)
	morning = Morning.new()
	morning.case = self
	morning.run = run
	add_child(morning)
	sounds = Sounds.new()
	sounds.case = self
	add_child(sounds)
	_lay_trail()
	map.sink(sluice_shut() and inv.night, 0.0, true)
	map.couto_pose(false)
	var layer := CanvasLayer.new()
	layer.layer = 40
	add_child(layer)
	_veil = ColorRect.new()
	_veil.color = Color(0, 0, 0, 0)
	_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(_veil)


func case_title() -> String:
	return "O Filho do Porão"


func case_location() -> String:
	return "Hospital São Lázaro"


func trunk_items() -> Array:
	return ["emf", "camera", "recorder", "thermometer", "shotgun", "lighter"]


func _daylight(at: Vector3) -> float:
	return [0.0, 0.45, 0.6][map.level_at(at)] if map.level_at(at) >= 0 else 1.0


func _moods() -> Dictionary:
	return Texts.MOODS


func _fill(text: String) -> String:
	return text.replace("{sobrenome}", surname)


## A canção conta quantos vêm: a dupla é a próxima.
func _song(line: String) -> String:
	return line if peer_ids.size() < 2 else line.replace("hoje vem um moço", "hoje vêm dois moços")


func dead() -> Array:
	return run.campaign.fallen(run.campaign.active_case)


## Como o caso terminou, para a campanha lembrar.
func ending() -> Dictionary:
	return {"who": inv.conclusion("who"), "dead": dead().duplicate(), "fate": ""}


func sluice_shut() -> bool:
	return run.campaign.fact("comporta", false)


func set_phase(phase: int) -> void:
	var dark := phase == Campaign.Phase.NIGHT
	local_hunter.can_sneak = dark
	if night != null and not dark:
		# Só na fila: o aviso pode vir do meio do quadro da própria noite.
		night.stop()
		night.queue_free()
		night = null
	map.open_gates(false)
	map.light_wards([] if dark else ["abrigo", "servico"])
	if game != null:
		game.stop()
	match phase:
		Campaign.Phase.DAY:
			for who: String in map.people:
				(map.people[who] as Node3D).show()
				map.send_home(who)
			morning.apply_losses()
		Campaign.Phase.NIGHT:
			morning.apply_losses()
			# O abrigo é retirado de barco. Quem fica, a noite mostra.
			for who: String in map.people:
				(map.people[who] as Node3D).hide()
				map.send_home(who)
			if night == null:
				night = Night.new()
				night.case = self
				night.run = run
				add_child(night)
		Campaign.Phase.DAWN:
			_step_outside()
			if run.campaign.state.dawn == "victory":
				morning.finale()


## Ninguém amanhece preso lá dentro.
func _step_outside() -> void:
	if map.level_at(local_hunter.global_position) >= 0:
		local_hunter.global_position = Map.DOOR_OUT
		local_hunter.velocity = Vector3.ZERO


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


func _exit_tree() -> void:
	super()
	# A tabela da mochila é estática: não fica nada deste caso nela.
	for item: String in NightTexts.LURES:
		Backpack.extra.erase(item)


func leave() -> void:
	if night != null:
		night.stop()
	morning.leave()
	sounds.leave()
	_step_outside()
	game.stop()
	super()
	local_hunter.water_drag = 1.0
	map.open_gates(false)
	map.light_wards(["abrigo", "servico"])
	map.fingers.hide()
	map.sink(false, 0.0, true)
	world.set_pond("patio_hospital", 40.7)


# --- provas ---

func _declare() -> void:
	inv.extra_question = "Quem ajudou a fazê-lo?"
	inv.samples.extra = {"battery": "polos da pilha"}
	for id: String in NightTexts.CATALOG:
		inv.catalog[id] = NightTexts.CATALOG[id].duplicate(true)
	inv.cards = Texts.CARDS.duplicate()
	for id: String in Texts.CATALOG:
		var entry: Dictionary = Texts.CATALOG[id].duplicate(true)
		entry.text = _fill(entry.text)
		entry.cards = entry.cards.map(func(card: String) -> String: return lair if card == "lair" else card)
		inv.catalog[id] = entry
	for who: String in Texts.HELP:
		inv.catalog["help_" + who] = {"side": "case", "tool": "talk", "place": "Hospital", "title": Texts.RESIDENTS[who].name + ": hoje à noite", "cards": [],
			"text": Texts.HELP[who], "optional": true}
	# A represa é visita opcional.
	inv.catalog.gate_book["optional"] = true
	var residents := {}
	for who: String in Texts.RESIDENTS:
		var person: Dictionary = Texts.RESIDENTS[who].duplicate(true)
		person["node"] = map.people[who]
		residents[who] = person
	# Achado numa noite perdida, Osório também se mostra a Dalva.
	residents.dalva.proofs["osorio"] = {"line": "“Ele não tinha ninguém. Eu pensei: ninguém vai chorar.”"}
	inv.talk.residents = residents
	_declare_shore()
	_declare_upstairs()
	_declare_ground()
	_declare_couto()
	_declare_pipes()
	var hidden := _spot(Vector3(0, -900, 0), 0.0)
	inv.places = {"capelinha": _spot(Vector3(Map.GRAVE.x, 0, Map.GRAVE.y), 5.0), "represa": _spot(world.mark("represa_volante").origin, 14.0)}
	# Por dentro, um andar fica em cima do outro: quem confere é _watch_rooms().
	for place: String in ["escada", "canos"] + VISITS.values():
		inv.places[place] = hidden


func _neutral(id: String, at: Vector3, radius := 0.4) -> void:
	inv.points[id] = {"kind": "mark", "at": at, "radius": radius, "text": Texts.NEUTRAL[id][1]}


func _voice(id: String, at: Vector3, radius: float) -> void:
	inv.points[id] = {"kind": "voice", "at": at, "radius": radius, "evidence": id, "line": _song(Texts.TAPES[id])}


func _declare_shore() -> void:
	inv.points["grave_mark"] = {"kind": "still", "at": map.grave_at()}
	_neutral("suitcase", Vector3(945.2, map.deck_at(Vector2(945.2, -633.6)) + 0.35, -633.2), 0.5)
	var book: Transform3D = world.mark("represa_livro")
	_paper(book.origin + Vector3.UP * 0.01, "gate_book")
	var wheel: Transform3D = world.mark("represa_volante")
	var b := Builder.new(self, wheel)
	b.reach = 90.0
	b.tube(0.05, 0.9, Vector3(0, 0.45, 0), "h_rust", true)
	b.tube(0.42, 0.05, Vector3(0, 0.98, 0), "red_iron", false, Vector3(0.35, 0, 0), -1.0, 22)
	b.tube(0.33, 0.056, Vector3(0, 0.98, 0), "black", false, Vector3(0.35, 0, 0), -1.0, 22)
	for turn: float in [0.0, PI / 3.0, PI * 2.0 / 3.0]:
		b.box(Vector3(0.8, 0.045, 0.05), Vector3(0, 0.99, 0), "red_iron", false, Vector3(0.35, turn, 0))
	b.finish()


func wheel_at() -> Vector3:
	return world.mark("represa_volante") * Vector3(0, 0.98, 0)


func _declare_upstairs() -> void:
	_paper(map.at("waiting", -0.2, 0.79, -0.7), "list")
	_neutral("cage", map.at("waiting", 3.4, 1.05, -3.5))
	_mark("old_photo", map.at("big_ward", 9.2, 1.45, 3.9), 0.4)
	_neutral("album", map.at("big_ward", -9.0, 0.4, 0.9))
	_neutral("domino", map.at("canteen", -6.4, 0.82, -0.55))
	_mark("drawing", map.at("old_ward", -5.35, 1.3, 0.6), 0.6)
	_neutral("poster", map.at("bathroom", 5.6, 1.6, -4.1))
	_mark("salt_line", map.at("bathroom", 1.0, 0.03, 3.85), 0.6)
	_voice("tape_ward", map.inn(2, 6.0, 0.1, 9.2), 5.0)
	_voice("tape_bath", map.inn(2, 20.5, 0.1, 3.4), 4.0)
	_mark("prints", map.inn(2, 13.0, 0.03, 9.6), 0.8)
	var b := Builder.new(self)
	b.reach = 40.0
	# O desenho de giz de cera: uma porta e alguém de chapéu.
	var wall := map.at("old_ward", -5.38, 1.3, 0.6)
	b.box(Vector3(0.01, 0.62, 0.48), wall, "paper", false)
	for line: Array in [[Vector3(0.012, 0.42, 0.02), Vector3(0.004, -0.04, 0.16)], [Vector3(0.012, 0.42, 0.02), Vector3(0.004, -0.04, -0.02)], [Vector3(0.012, 0.02, 0.2), Vector3(0.004, 0.17, 0.07)],
			[Vector3(0.012, 0.2, 0.1), Vector3(0.004, -0.1, -0.14)], [Vector3(0.012, 0.07, 0.08), Vector3(0.004, 0.05, -0.14)], [Vector3(0.012, 0.03, 0.17), Vector3(0.004, 0.1, -0.14)]]:
		b.box(line[0], wall + line[1], "paint_red" if line[1].z > -0.03 else "tar", false)
	var chair := map.inn(2, 22.4, 0.0, 9.1)
	b.prop("hospital/wheelchair_01", chair, 0.7, 1.05, Vector3(0.6, 0.9, 0.6))
	b.finish()
	_neutral("wheelchair", chair + Vector3.UP * 0.92, 0.5)


func _declare_ground() -> void:
	_neutral("notices", map.at("lobby", 3.6, 1.7, 4.0), 0.6)
	_paper(map.at("archive", 3.6, 0.79, -1.6), "surgery")
	_paper(map.at("power", -4.6, 1.09, -0.2), "load_log")
	_mark("clock", map.at("power", -6.2, 2.4, 1.6), 0.5)
	inv.points["generator"] = {"kind": "noise", "at": map.at("power", 1.8, 1.0, 2.4), "radius": 0.9, "strength": 1.0}
	inv.points["kit"] = {"kind": "mark", "at": map.at("lab", -2.4, 1.02, 3.4), "radius": 0.45, "item": "samples", "text": "Um estojo de amostras, com os frascos inteiros."}
	for drain: Array in [["drain_38", Vector2(38, 10)], ["drain_20", Vector2(20, 10)], ["drain_laundry", Map.DRAINS.laundry], ["drain_linen", Map.DRAINS.linen], ["drain_boiler", Map.DRAINS.boiler]]:
		var at := map.inn(1, drain[1].x, 0.05, drain[1].y)
		inv.points[drain[0]] = {"kind": "emf", "at": at, "strength": 0.8}
		inv.points[drain[0] + "_look"] = {"kind": "mark", "at": at, "radius": 0.4, "text": DRAIN_TEXT}
	var under: Vector2 = Map.DRAINS[lair]
	_voice("tape_room", map.inn(1, under.x, 0.1, under.y), 3.6)


## Patamar da escada do fundo, e Couto.
func _declare_couto() -> void:
	var rest := map.inn(0, 25.6, 2.0, 18.9)
	_mark("plate", rest + Vector3(0, 0.08, 0), 0.4)
	_mark("bulbs", map.inn(0, 32.0, 2.05, 18.9), 0.5)
	var b := Builder.new(self)
	b.reach = 40.0
	b.tube(0.14, 0.025, rest + Vector3(0, 0.015, 0), "white", false, Vector3.ZERO, 0.17, 20)
	b.box(Vector3(0.13, 0.008, 0.02), rest + Vector3(0.05, 0.04, 0.02), "chrome", false, Vector3(0, 0.6, 0.1))
	b.tube(0.04, 0.11, rest + Vector3(0.26, 0.055, 0.05), "white", false, Vector3.ZERO, 0.045)
	for i in range(14):
		b.box(Vector3(0.05, 0.004, 0.03), map.inn(0, 32.0 + 0.1 * sin(i * 2.4), 2.005, 18.95 + 0.07 * cos(i * 1.7)), "glass", false, Vector3(0.2 * sin(i), i, 0))
	b.finish()
	var c := map.inn(0, Map.COUTO.x, 0.0, Map.COUTO.y)
	var parts := {"nails": [Vector3(-0.26, 0.98, 0.1), "corpse", ""], "mouth": [Vector3(0, 1.58, -0.1), "corpse", ""], "hands": [Vector3(0.1, 1.42, -0.16), "finger", ""],
		"bow": [Vector3(0.2, 1.1, -0.14), "knot", ""], "scorch": [Vector3(-0.12, 1.28, -0.14), "burnt", ""], "pocket": [Vector3(0.12, 1.02, -0.16), "request", ""]}
	for part: String in parts:
		var proof: String = parts[part][1]
		inv.points[part] = {"kind": "body_part", "at": c + parts[part][0], "look": Vector3(0.12, 0.1, -0.62), "celsius": 11.0, "text": Texts.CATALOG[proof].text, "evidence": proof}
	inv.bodies["couto"] = {"at": c + Vector3(0, 1.3, -0.1), "radius": 0.65, "parts": parts.keys()}
	inv.points["anchor"] = {"kind": "photo", "at": c + Vector3(0, 1.35, -0.2), "radius": 0.8, "photo": "anchor"}
	_voice("tape_stairs", c + Vector3(0, 0.5, 0), 4.5)
	inv.points["shred"] = {"kind": "sample", "at": c + Vector3(-0.26, 0.98, 0.05), "radius": 0.7, "material": "fiapo entre os dedos",
		"reactions": {"battery": {"text": "Ele se encolhe.", "evidence": "shred"}}}


func _declare_pipes() -> void:
	for id: String in Map.LAIRS:
		for level: int in [1, 2]:
			var at := map.pipe_at(id, level) + Vector3(0, 0.5, 0)
			inv.points["heat_%s_%d" % [id, level]] = {"kind": "heat", "at": at, "radius": 0.5, "celsius": 24.0 if id == lair else 9.0}
			if id == lair:
				inv.points["heat_%s_%d" % [id, level]]["evidence"] = "warm_pipe"


## Pés descalços e molhados no piso seco, de um ralo ao outro: um pequeno, um grande.
func _lay_trail() -> void:
	trail = Trail.new()
	trail.hunters = hunters
	add_child(trail)
	for i in range(11):
		var at := map.inn(2, 6.6 + i * 1.05, 0.012, 9.45 + (0.2 if i % 2 == 0 else -0.05))
		trail.add("print", at, -PI * 0.5)


# --- o que as provas mudam ---

func _on_proof(id: String, _peer: int) -> void:
	if not multiplayer.is_server():
		return
	for who: String in Texts.OPENS:
		for topic: String in Texts.OPENS[who]:
			if id in Texts.OPENS[who][topic]:
				_unlock(who, topic)
	if inv.found.size() >= FAVOR_AFTER:
		_unlock("dalva", "favor")
	inv.push()


## Uma prova pode abrir dois assuntos; e Lia não se ofende.
func _tidy_talk() -> void:
	inv.talk.moods["lia"] = 0
	for who: String in inv.talk.residents:
		var open: Dictionary = inv.talk.unlocked.get(who, {})
		for proof: Dictionary in inv.talk.residents[who].proofs.values():
			if proof.has("also") and open.has(proof.unlock):
				for topic: String in proof.also:
					open[topic] = true


func _on_state() -> void:
	if multiplayer.is_server():
		_tidy_talk()
	super()


func _on_effect(what: StringName, data: Dictionary) -> void:
	# Quem contou o que escondia passa a falar da noite.
	if what == &"speech" and multiplayer.is_server():
		var who: String = data.get("resident", "")
		for topic: String in Texts.HELP_AFTER.get(who, []):
			if data.line == inv.talk.residents[who].topics[topic].line:
				_unlock(who, "help")
		if who == "dalva":
			for proof: String in NightTexts.PLEAS:
				if data.line == inv.talk.residents.dalva.proofs[proof].line:
					var known: Array = (run.campaign.fact("dalva_sabe", []) as Array).duplicate()
					if not proof in known:
						known.append(proof)
						run.campaign.set_fact("dalva_sabe", known)
	# O convite é um assunto da conversa; dito, a partida começa.
	if what == &"speech" and data.get("resident", "") == "lia" and data.line == Texts.GAME.invite and multiplayer.is_server():
		_start_game.call_deferred()
	super(what, data)
	if what == &"reaction" and data.reacts:
		ItemAudio.play_at(self, "creak", data.at, -8.0, 6.0, 1.9)


func _start_game() -> void:
	inv.talk.speaking.erase("lia")
	inv.push()
	game.begin(_scare == "voice" and not _scare_done)


func _murmur(resident: String, line: String) -> void:
	say_as(resident, line, inv.talk.at(resident), -5.0, inv.talk.HEARING * 1.6)


## Cada um tem o seu timbre, no ritmo da legenda. Uma gravação em audio/voice/hospital/ toma o lugar.
func say_as(who: String, line: String, at: Vector3, volume: float, reach: float) -> void:
	var spoken := Audio.clip("res://assets/audio/voice/hospital/%s_%d.ogg" % [who, absi(line.hash())])
	if spoken != null:
		_syllable(spoken, at, 1.0, 0.0, volume + 5.0, reach)
		return
	# A narração entre as falas não tem voz: só o que está entre aspas.
	var words := PackedStringArray()
	var open := false
	for word in line.split(" ", false):
		open = open or word.contains("“")
		if open:
			words.append(word)
		if word.contains("”"):
			open = false
	var when := 0.0
	var total := mini(words.size(), 18)
	for i in range(total):
		var fall := 1.06 - 0.14 * i / maxf(1.0, total - 1.0)
		if words[i].contains("?") or i + 1 < total and words[i + 1].contains("?"):
			fall += 0.16
		for k in range(clampi(words[i].length() / 4, 1, 3)):
			var clip := Audio.clip("res://assets/audio/hospital/voz_%s_%d.ogg" % [who, 1 + absi(hash(words[i]) + k * 5) % 6])
			if clip != null:
				_syllable(clip, at, fall * (1.0 + 0.05 * sin(i * 2.3 + k)), when, volume, reach)
			when += 0.135
		when += 0.05
		if words[i].right(1) in [",", ".", ";", ":", "…", "?", "”"]:
			when += 0.28


func _syllable(clip: AudioStream, at: Vector3, pitch: float, when: float, volume: float, reach: float) -> void:
	get_tree().create_timer(maxf(when, 0.01)).timeout.connect(func() -> void:
		if not is_inside_tree():
			return
		var voice := Audio.spatial(self, clip, volume, reach, at, &"SFX")
		voice.pitch_scale = pitch
		voice.finished.connect(voice.queue_free)
		voice.play())


func say_line(text: String, seconds := 4.6) -> void:
	_show_notice(text)
	notice_time = seconds


# --- a porta ---

func _door(origin: Vector3, direction: Vector3) -> String:
	if map.level_at(origin) < 0:
		return "in" if inv.sees(origin, direction, Vector3(979, 42.3, -643.7), 3.4, 1.0) else ""
	return "out" if map.room_at(origin) == "lobby" and inv.sees(origin, direction, map.inn(1, 29.0, 1.3, 0.35), 3.0, 1.0) else ""


## Escurece, muda quem está aqui de lugar e clareia. Cada computador move o próprio caçador.
func blink(move: Callable) -> void:
	if _crossing:
		return
	_crossing = true
	var fade := create_tween()
	fade.tween_property(_veil, "color:a", 1.0, 0.3)
	fade.tween_callback(move)
	fade.tween_interval(0.25)
	fade.tween_property(_veil, "color:a", 0.0, 0.45)
	fade.tween_callback(func() -> void: _crossing = false)


func cross(inward: bool) -> void:
	ItemAudio.play(self, "creak", -8.0, 0.8)
	blink(func() -> void:
		local_hunter.global_position = map.inn(1, Map.DOOR_IN.x, 0.05, Map.DOOR_IN.y) if inward else Map.DOOR_OUT
		local_hunter.velocity = Vector3.ZERO
		local_hunter.rotation.y = 0.0 if inward else PI
		local_hunter.head.rotation.x = 0.0)


# --- gestos próprios ---

func target() -> Dictionary:
	if _seated() or run.scene != null or _crossing or game.running() and map.room_at(local_hunter.global_position) == "corridor" and map.level_at(local_hunter.global_position) == 2:
		return {}
	if night != null and local_hunter.captive in [&"", &"bound"] and bench.mode.is_empty() and not field.choosing():
		var thing := night.target(local_hunter.head.global_position, -local_hunter.head.global_basis.z)
		if not thing.is_empty():
			return thing
	if morning.waiting() and local_hunter.global_position.distance_to(map.people.dalva.global_position) < 5.0:
		return {"do": "fate", "id": "dalva"}
	if local_hunter.downed or local_hunter.captive != &"" or not bench.mode.is_empty() or not _talking.is_empty():
		return super()
	var origin := local_hunter.head.global_position
	var direction := -local_hunter.head.global_basis.z
	var way := _door(origin, direction)
	if not way.is_empty():
		return {"do": "door", "id": way}
	if not sluice_shut() and not inv.night and inv.sees(origin, direction, wheel_at(), 2.4, 0.6):
		return {"do": "wheel", "id": "comporta"}
	# Com o termômetro na mira, o cano se mede; de mãos livres, se bate.
	if _knock_wait <= 0.0 and not aiming and not inv.night:
		for id: String in Map.LAIRS:
			for level: int in [1, 2]:
				if inv.sees(origin, direction, map.pipe_at(id, level), 2.0, 0.32):
					return {"do": "knock", "id": "%s_%d" % [id, level]}
	var now := super()
	if night != null and now.get("do", "") in ["talk", "show"]:
		# De noite, quem ficou não conversa: cada um tem um só recado.
		now = {}
	return now


func _case_prompt() -> String:
	var now := target()
	if now.is_empty():
		return ""
	return "Segure [E]" if _seconds(now) > 0.0 else "[E]"


func _seconds(now: Dictionary) -> float:
	if now.do == "wheel":
		var helped := hunters.values().any(func(hunter: Node3D) -> bool: return hunter != local_hunter and hunter.global_position.distance_to(wheel_at()) < WHEEL_REACH)
		return WHEEL_TOGETHER if helped else WHEEL_ALONE
	return float(HOLDS.get(now.do, night.need(now.do) if night != null else 0.0))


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
	return night.tag() if night != null and bench.mode.is_empty() and (kit == 0 or night.holds_me()) else super()


func _interact() -> void:
	var now := target()
	if now.is_empty():
		return
	var seconds := _seconds(now)
	if seconds > 0.0:
		_hold = {"do": now.do, "id": now.id, "time": 0.0, "need": seconds}
		if night != null:
			night.hold_begun(now.do)
		return
	act(now.do, now.id)


func act(what: String, id: String) -> void:
	if night != null and night.act(what, id):
		return
	match what:
		"fate": morning.open_choice()
		"door": cross(id == "in")
		"wheel": _ask_wheel.rpc_id(1)
		"knock":
			_knock_wait = ECHO_AFTER
			_ask_knock.rpc_id(1, id)
		_: super(what, id)


@rpc("any_peer", "call_local", "reliable")
func _ask_wheel() -> void:
	if not multiplayer.is_server() or sluice_shut() or (hunters[_asker()] as Node3D).global_position.distance_to(wheel_at()) > 4.0:
		return
	run.campaign.set_fact("comporta", true)
	_shut_sluice.rpc()


@rpc("authority", "call_local", "reliable")
func _shut_sluice() -> void:
	ItemAudio.play_at(self, "creak", wheel_at(), 0.0, 40.0, 0.5)
	world.set_pond("patio_hospital", 40.5)


@rpc("any_peer", "call_local", "reliable")
func _ask_knock(id: String) -> void:
	if not multiplayer.is_server():
		return
	var column := id.get_slice("_", 0)
	var level := int(id.get_slice("_", 1))
	var peer := _asker()
	if not column in Map.LAIRS or not level in [1, 2] or not hunters.has(peer) or (hunters[peer] as Node3D).global_position.distance_to(map.pipe_at(column, level)) > 3.5:
		return
	var answered := _scare == "answer" and not _scare_done
	_scare_done = _scare_done or answered
	_play_knock.rpc(column, level, answered)
	if not inv.visited.has("canos"):
		inv.visited["canos"] = true
		inv.push()
	if column == lair:
		get_tree().create_timer(ECHO_AFTER + 1.2).timeout.connect(func() -> void:
			if is_inside_tree():
				inv.discover("pipe", peer))


## Seco na mão; o eco volta do subsolo, oco ou abafado, e soa em toda a prumada.
@rpc("authority", "call_local", "reliable")
func _play_knock(column: String, level: int, answered: bool) -> void:
	for i in range(KNOCKS):
		knock_at(map.pipe_at(column, level), i * KNOCK_GAP, 0.0, 1.25)
		for floor_number: int in [1, 2]:
			var from := map.pipe_at(column, floor_number) + Vector3(0, -1.1, 0)
			if column == lair:
				knock_at(from, ECHO_AFTER + i * KNOCK_GAP, -9.0, 0.7, "tub_beat_1")
			else:
				knock_at(from, ECHO_AFTER + i * KNOCK_GAP, -5.0, 0.72)
				knock_at(from, ECHO_AFTER + i * KNOCK_GAP + 0.16, -13.0, 0.72)
	if answered:
		for i in range(3):
			knock_at(map.pipe_at(column, level), 1.9 + i * 0.3, 2.0, 1.0)


func knock_at(at: Vector3, wait: float, volume: float, pitch: float, clip := "knock_2") -> void:
	get_tree().create_timer(maxf(wait, 0.01)).timeout.connect(func() -> void:
		if not is_inside_tree():
			return
		var player := Audio.spatial(self, Audio.clip("res://assets/audio/hospital/%s.ogg" % clip), volume, 16.0, at, &"SFX")
		player.pitch_scale = pitch
		player.finished.connect(player.queue_free)
		player.play())


# --- quadro a quadro ---

func _update_case(delta: float) -> void:
	super(delta)
	_knock_wait = maxf(0.0, _knock_wait - delta)
	var drop := map.depth_at(local_hunter.global_position)
	if map.level_at(local_hunter.global_position) < 0:
		drop = maxf(0.0, world.World.water_level_at(local_hunter.global_position.x, local_hunter.global_position.z) - local_hunter.global_position.y)
	local_hunter.water_drag = 1.0 if drop < 0.05 else lerpf(0.94, 0.5, clampf(drop / 0.9, 0.0, 1.0))
	map.sink(sluice_shut() and inv.night, delta)
	_read_marks(delta)
	if multiplayer.is_server() and not inv.night:
		_watch_rooms()
		_watch_couto()


func _watch_rooms() -> void:
	for hunter: Node3D in hunters.values():
		var room := map.room_at(hunter.global_position)
		var place: String = VISITS.get(room, "")
		if map.level_at(hunter.global_position) == 0:
			place = "escada"
		if not place.is_empty() and not inv.visited.has(place):
			inv.visited[place] = true
			inv.push()


## O ponteiro parado sobre a cova, ou tremendo sobre o ralo, também é prova.
func _read_marks(delta: float) -> void:
	var on := ""
	if kit == 1 and local_hunter.captive == &"" and Vector2(local_hunter.velocity.x, local_hunter.velocity.z).length() < 0.4:
		for id: String in EMF_PROOFS:
			var offset: Vector3 = inv.spot(id) - local_hunter.global_position
			if Vector2(offset.x, offset.z).length() < EMF_NEAR and absf(offset.y) < 1.6 and not inv.found.has(EMF_PROOFS[id]):
				on = id
	if on != _emf_on:
		_emf_on = on
		_emf_time = 0.0
	elif not on.is_empty():
		_emf_time += delta
		if _emf_time > EMF_SETTLE:
			_emf_time = 0.0
			_note_mark.rpc_id(1, on)


@rpc("any_peer", "call_local", "reliable")
func _note_mark(id: String) -> void:
	if not multiplayer.is_server() or not EMF_PROOFS.has(id):
		return
	var peer := _asker()
	if hunters.has(peer) and inv.has_item(peer, "emf") and inv.spot(id).distance_to((hunters[peer] as Node3D).global_position) < EMF_NEAR + 2.0:
		inv.discover(EMF_PROOFS[id], peer)


# --- o susto raro do dia ---

func scare_done() -> void:
	_scare_done = true


@rpc("authority", "call_local", "reliable")
func play_drain_voice() -> void:
	for i in range(4):
		ItemAudio.play_at(self, "talk_%d" % (1 + i % 3), map.inn(2, 6.0, 0.0, 9.2), -3.0, 14.0, 0.62, i * 0.42)


func _open_point(id: String) -> void:
	super(id)
	if id.begins_with("drain_"):
		_ask_drain.rpc_id(1, id)


@rpc("any_peer", "call_local", "reliable")
func _ask_drain(id: String) -> void:
	if multiplayer.is_server() and _scare == "fingers" and not _scare_done and inv.points.has(id):
		_scare_done = true
		_show_fingers.rpc(inv.points[id].at)


## Já estavam ali, segurando a grade: recolhem-se devagar.
@rpc("authority", "call_local", "reliable")
func _show_fingers(at: Vector3) -> void:
	map.fingers.global_position = at + Vector3(0, 0.05, 0)
	map.fingers.show()
	ItemAudio.play_at(self, "creak", at, -10.0, 8.0, 1.6, 0.7)
	var slide := create_tween()
	slide.tween_interval(0.9)
	slide.tween_property(map.fingers, "position:y", map.fingers.position.y - 0.24, 1.8)
	slide.tween_callback(map.fingers.hide)


## Atrás da grade, alguém puxa a faixa: a mão do morto muda quando ninguém olha.
func _watch_couto() -> void:
	if _scare != "couto" or _scare_done or not (inv.found.has("anchor") or inv.found.has("corpse")):
		return
	var at := map.inn(0, Map.COUTO.x, 1.4, Map.COUTO.y)
	var near := false
	for hunter: Node3D in hunters.values():
		var to: Vector3 = at - hunter.head.global_position
		if map.level_at(hunter.global_position) != 0 or to.length() > 12.0:
			continue
		near = true
		if to.normalized().dot(-hunter.head.global_basis.z) > 0.15:
			return
	if near:
		_scare_done = true
		_move_couto.rpc()


@rpc("authority", "call_local", "reliable")
func _move_couto() -> void:
	map.couto_pose(true)
	ItemAudio.play_at(self, "creak", map.inn(0, 34.0, 0.8, 9.6), -12.0, 9.0, 1.5)


# --- frases dos caçadores ---

func _aside_text(id: String) -> String:
	return Texts.ASIDES[id][0 if peer_ids.size() > 1 else 1]


func _next_aside() -> String:
	var here := local_hunter.global_position
	var level := map.level_at(here)
	if not _said.has("arrival") and here.distance_to(Vector3(898, here.y, -624)) < 9.0:
		return "arrival"
	if not _said.has("chapel") and Vector2(here.x, here.z).distance_to(Map.GRAVE) < 2.6:
		return "chapel"
	if not _said.has("shelter") and level == 2 and map.room_at(here) == "big_ward":
		return "shelter"
	if level == 0:
		if not _said.has("corpse") and inv.found.has("corpse"):
			return "corpse"
		if not _said.has("gate") and here.distance_to(map.inn(0, 24.0, 0.0, 10.0)) < 2.4:
			return "gate"
	if not _said.has("game") and game.played and level == 2:
		return "game"
	for id: String in ["pipe", "tape_room", "dalva_favor"]:
		if not _said.has(id) and inv.found.get(id, 0) == multiplayer.get_unique_id():
			return id
	return ""
