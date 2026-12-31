## Estado da investigação de um caso, com autoridade no anfitrião. O caso cria
## este nó, declara provas e pontos (catalog, cards, points…) e o adiciona à
## árvore nos dois computadores com o mesmo nome. Cada mudança manda o estado
## inteiro: é pequeno e quem reconecta recebe tudo de uma vez.
extends "res://scripts/investigation/evidence.gd"

const Backpack := preload("res://scripts/investigation/backpack.gd")
const Board := preload("res://scripts/investigation/board.gd")
const MarkedText := preload("res://scripts/ui/marked_text.gd")
const Talk := preload("res://scripts/investigation/talk.gd")
const ScenePuzzle := preload("res://scripts/investigation/scene_puzzle.gd")
const EmfTool := preload("res://scripts/investigation/tools/emf.gd")
const ThermometerTool := preload("res://scripts/investigation/tools/thermometer.gd")
const CameraTool := preload("res://scripts/investigation/tools/camera.gd")
const RecorderTool := preload("res://scripts/investigation/tools/recorder.gd")
const UltravioletTool := preload("res://scripts/investigation/tools/ultraviolet.gd")
const SamplesTool := preload("res://scripts/investigation/tools/samples.gd")
const VigilTool := preload("res://scripts/investigation/tools/vigil.gd")

signal state_changed()
## Efeitos no mundo (som, luz, marca) que cada computador desenha.
signal effect(name: StringName, data: Dictionary)
## Aviso curto ou fala para um caçador.
signal told(peer: int, message: String)

const REACH := 2.6
## Distância em que o porta-malas aceita trocas.
const TRUNK_REACH := 4.0
const FILM_PER_DAY := 8
const FILM_SPARE := 8
const VIALS_PER_DAY := 6
## Sem achado novo por este tempo, alguém comenta um lugar não visitado.
const HINT_AFTER := 360.0

## Pontos do mundo. Todo ponto tem `kind`, `at` e, quando dá prova, `evidence`.
## Os campos próprios de cada tipo estão descritos na ferramenta que o lê.
var points: Dictionary = {}
## Lugares do caso: id -> {at, radius, hint}. `hint` é a fala que cita o lugar.
var places: Dictionary = {}
## Corpos: id -> {at, radius, parts}. Cada parte é um ponto "body_part" com
## `look`, de onde a vista se aproxima; `tool` esconde a parte de quem não a leva.
var bodies: Dictionary = {}
var trunk_at := Vector3.ZERO
## Pergunta própria do caso no quadro, ou vazio.
var extra_question := ""

var hunters: Dictionary = {}
## Mochila de cada um: item -> {x, y, r}.
var bags: Dictionary = {}
## Largados no mundo: item -> posição.
var dropped: Dictionary = {}
## Itens no porta-malas.
var trunk: Dictionary = {}
var film: Dictionary = {}
var film_spare := FILM_SPARE
var vials: Dictionary = {}
var packing: Dictionary = {}
## Grifos pessoais nos papéis: prova -> palavras.
var marks: Dictionary = {}
## Provas plantadas durante o caso: id -> {entry, point}, iguais nos dois.
var planted: Dictionary = {}
## Quais delas são falsas. Fica só no anfitrião.
var fakes: Dictionary = {}
## Itens que a criatura levou; voltam no fim do caso.
var stolen: Dictionary = {}
## Humor da criatura, da B4: 0 curiosa, 1 irritada, 2 furiosa, 3 com medo.
var creature_mood := 0
var visited: Dictionary = {}
var night := false
## Pontos cujo objeto já foi para uma mochila.
var taken: Dictionary = {}
## Luzes e aparelhos: ponto -> ligado.
var lit: Dictionary = {}
var board := Board.new()
var talk := Talk.new()
var puzzle := ScenePuzzle.new()
var emf := EmfTool.new()
var thermometer := ThermometerTool.new()
var camera := CameraTool.new()
var recorder := RecorderTool.new()
var ultraviolet := UltravioletTool.new()
var samples := SamplesTool.new()
var vigil := VigilTool.new()
## Posição da criatura no anfitrião; Vector3.INF quando não há.
var creature_at := Vector3.INF
## A dica de lugar depois de um tempo parado; a campanha usa o rádio do carro.
var auto_hint := true
var _quiet := 0.0
## Tempo mínimo entre dois usos de ferramenta do mesmo caçador.
var _cooldown: Dictionary = {}


func setup(hunter_nodes: Dictionary, items: Array) -> void:
	hunters = hunter_nodes.duplicate()
	for peer: int in hunters:
		_equip(peer)
	for item: String in items:
		trunk[item] = true
	for id: String in points:
		if points[id].kind in ["light", "noise"]:
			lit[id] = bool(points[id].get("on", true))
	for part: RefCounted in _parts():
		part.set(&"case", self)
	puzzle.reset()


func _equip(peer: int) -> void:
	bags[peer] = {}
	film[peer] = FILM_PER_DAY
	vials[peer] = VIALS_PER_DAY


## O parceiro entrou no meio. Chame nos dois computadores, com o nó já na cena.
func add_hunter(peer: int, node: Node3D) -> void:
	hunters[peer] = node
	if not bags.has(peer):
		_equip(peer)
	push()


## O parceiro saiu: a mochila dele volta ao porta-malas e o que fazia se solta.
## Chame nos dois computadores, de preferência antes de liberar o nó.
func remove_hunter(peer: int) -> void:
	if not hunters.has(peer):
		return
	if is_instance_valid(hunters[peer]):
		puzzle.let_fall(peer)
	for part: Dictionary in [puzzle.carried, talk.speaking]:
		for id: String in part.keys():
			if part[id] == peer:
				part.erase(id)
	if recorder.holder == peer:
		recorder.holder = 0
		recorder.left = 0.0
	for item: String in bags[peer]:
		trunk[item] = true
	for table: Dictionary in [hunters, bags, film, vials, packing, samples.holding, ultraviolet.on, _cooldown]:
		table.erase(peer)
	push()
	state_changed.emit()


func _parts() -> Array:
	return [board, talk, puzzle, emf, thermometer, camera, recorder, ultraviolet, samples, vigil]


func _physics_process(delta: float) -> void:
	if hunters.is_empty():
		return
	ultraviolet.tick(delta)
	if not multiplayer.is_server():
		return
	for peer: int in _cooldown:
		_cooldown[peer] = maxf(0.0, _cooldown[peer] - delta)
	for peer: int in hunters:
		# Quem cai ou é pego solta o que carregava.
		if (hunters[peer] as Node3D).get(&"downed") or not String(captive(peer)).is_empty():
			puzzle.let_fall(peer)
	recorder.tick(delta)
	vigil.tick()
	_visit_places()
	_quiet += delta
	if _quiet >= HINT_AFTER and auto_hint and not night:
		_quiet = 0.0
		_hint()


# --- mundo ---

## O dono do caso pode trocar por um raio de verdade; aqui, sem parede.
var clear_line: Callable = func(_from: Vector3, _to: Vector3) -> bool: return true


func eye(peer: int) -> Vector3:
	return (hunters[peer] as Node3D).get(&"head").global_position


func aim(peer: int) -> Vector3:
	return -(hunters[peer] as Node3D).get(&"head").global_basis.z


func sees(origin: Vector3, direction: Vector3, at: Vector3, reach: float, radius: float) -> bool:
	var offset := at - origin
	var depth := direction.dot(offset)
	if depth <= 0.0 or offset.length() > reach or (offset - depth * direction).length() > radius:
		return false
	return clear_line.call(origin, origin + offset * maxf(0.0, 1.0 - 0.25 / maxf(0.25, offset.length())))


## Ponto dos tipos pedidos sob a mira; o mais central vence.
func aimed(origin: Vector3, direction: Vector3, kinds: Array, reach := REACH) -> String:
	var best := ""
	var best_side := INF
	for id: String in points:
		var point: Dictionary = points[id]
		if not point.kind in kinds or not enabled(id):
			continue
		var at := spot(id)
		if not sees(origin, direction, at, reach, point.get("radius", 0.4)):
			continue
		var offset := at - origin
		var side := (offset - direction.dot(offset) * direction).length()
		if side < best_side:
			best_side = side
			best = id
	return best


func spot(id: String) -> Vector3:
	var node: Node3D = points[id].get("node")
	return node.global_position + points[id].get("offset", Vector3.ZERO) if node != null else points[id].at


## Um ponto pode depender de outra coisa: cena montada, prova achada, noite.
func enabled(id: String) -> bool:
	if taken.has(id):
		return false
	var needs: Dictionary = points[id].get("needs", {})
	if needs.has("scene") and not puzzle.is_solved(needs.scene):
		return false
	if needs.has("evidence") and not found.has(needs.evidence):
		return false
	return not (needs.has("night") and bool(needs.night) != night)


## 0 no escuro total, 1 com luz plena. O dia ao ar livre vem em `daylight`.
var daylight: Callable = func(_at: Vector3) -> float: return 0.0


func light_at(at: Vector3) -> float:
	var level: float = daylight.call(at) * (0.0 if night else 1.0)
	for id: String in lit:
		var point: Dictionary = points[id]
		if point.kind == "light" and lit[id] and point.at.distance_to(at) < point.get("reach", 4.0):
			level = maxf(level, 1.0)
	return clampf(level, 0.0, 1.0)


func _visit_places() -> void:
	for place: String in places:
		if visited.has(place):
			continue
		for peer: int in hunters:
			var offset: Vector3 = hunters[peer].position - places[place].at
			if Vector2(offset.x, offset.z).length() < places[place].radius:
				visited[place] = true
				_announce_place.rpc(place)
				break


@rpc("authority", "call_local", "reliable")
func _announce_place(place: String) -> void:
	visited[place] = true
	place_visited.emit(place)


## Conversa normal que cita um lugar, nunca o que há nele.
func _hint() -> void:
	for place: String in places:
		if not visited.has(place) and not String(places[place].get("hint", "")).is_empty():
			tell_all(places[place].hint)
			return


# --- provas ---

## Só no anfitrião. Repetida, não faz nada.
func discover(id: String, peer: int) -> void:
	if found.has(id) or not catalog.has(id):
		return
	found[id] = peer
	_quiet = 0.0
	board.pin_new(id)
	push()
	_announce.rpc(id, peer)


@rpc("authority", "call_local", "reliable")
func _announce(id: String, peer: int) -> void:
	evidence_found.emit(id, peer)


func conclusion(key: String) -> String:
	return board.answers.get(key, "")


func questions() -> Array[String]:
	var keys := CREATURE_KEYS + CASE_KEYS
	if not extra_question.is_empty():
		keys.append(EXTRA_KEY)
	return keys


func is_packing(peer: int) -> bool:
	return packing.has(peer)


# --- pedidos ---

## Porta única: local no anfitrião, por RPC no convidado.
func request(action: StringName, data := {}) -> void:
	if multiplayer.is_server():
		_handle(multiplayer.get_unique_id(), action, data)
	else:
		_ask.rpc_id(1, action, data)


@rpc("any_peer", "call_remote", "reliable")
func _ask(action: StringName, data: Dictionary) -> void:
	if multiplayer.is_server():
		_handle(multiplayer.get_remote_sender_id(), action, data)


func _handle(peer: int, action: StringName, data: Dictionary) -> void:
	if not hunters.has(peer) or (hunters[peer] as Node3D).get(&"downed"):
		return
	# No banco do carro só se grifa o dossiê; preso, nada.
	if captive(peer) != &"" and not (captive(peer) == &"seated" and action == &"mark"):
		return
	# Com um peso nas mãos só dá para pô-lo no chão.
	if puzzle.burdened(peer) and action != &"scene":
		return
	match action:
		&"pack": _pack(peer, bool(data.get("open", false)))
		&"put": _put(peer, String(data.get("item", "")), _place(data))
		&"stow": _stow(peer, String(data.get("item", "")))
		&"drop": _drop(peer, String(data.get("item", "")))
		&"pick": _pick(peer, String(data.get("item", "")))
		&"give": _give(peer, String(data.get("item", "")))
		&"loot": _loot(peer, String(data.get("item", "")))
		&"use": _use(peer, String(data.get("item", "")), String(data.get("mode", "")))
		&"examine": _examine(peer)
		&"detail": _detail(peer, String(data.get("point", "")))
		&"mark": _mark(String(data.get("id", "")), int(data.get("word", -1)), bool(data.get("on", false)))
		&"lamp":
			if bags[peer].has("uv"):
				ultraviolet.set_lamp(peer, bool(data.get("on", false)))
		&"switch": _switch(peer)
		&"board": board.handle(peer, data)
		&"talk": talk.handle(peer, data)
		&"scene": puzzle.handle(peer, data)
		&"exam": _exam(peer, String(data.get("part", "")))


static func _place(data: Dictionary) -> Dictionary:
	return {"x": int(data.get("x", 0)), "y": int(data.get("y", 0)), "r": posmod(int(data.get("r", 0)), 4)}


func captive(peer: int) -> StringName:
	var state: Variant = (hunters[peer] as Node3D).get(&"captive")
	return state if state is StringName else &""


func near_trunk(peer: int) -> bool:
	var offset: Vector3 = hunters[peer].position - trunk_at
	return Vector2(offset.x, offset.z).length() < TRUNK_REACH


# --- mochila ---

func _pack(peer: int, open: bool) -> void:
	if packing.has(peer) == open:
		return
	if open:
		packing[peer] = true
	else:
		packing.erase(peer)
	push()


## Do porta-malas para a mochila, ou de uma casa para outra.
func _put(peer: int, item: String, place: Dictionary) -> void:
	var bag: Dictionary = bags[peer]
	var from_trunk := not bag.has(item)
	if from_trunk and not (trunk.has(item) and near_trunk(peer)):
		return
	if not Backpack.fits(bag, item, place):
		tell(peer, "Não coube aqui.")
		return
	trunk.erase(item)
	bag[item] = place
	if from_trunk and item == "camera":
		_refill_film(peer)
	push()


func _refill_film(peer: int) -> void:
	var wanted := mini(FILM_PER_DAY - int(film[peer]), film_spare)
	film[peer] += wanted
	film_spare -= wanted


func _stow(peer: int, item: String) -> void:
	if bags[peer].has(item) and near_trunk(peer):
		bags[peer].erase(item)
		trunk[item] = true
		push()


func _drop(peer: int, item: String) -> void:
	if not bags[peer].has(item):
		return
	bags[peer].erase(item)
	var hunter: Node3D = hunters[peer]
	dropped[item] = hunter.position - hunter.global_basis.z * 0.7 + Vector3.UP * 0.05
	item_used.emit(peer, item, dropped[item], true)
	if item == "recorder":
		recorder.left_behind(peer, dropped[item])
	push()


func aimed_drop(origin: Vector3, direction: Vector3) -> String:
	for item: String in dropped:
		if sees(origin, direction, dropped[item], REACH, 0.45):
			return item
	return ""


func _pick(peer: int, item: String) -> void:
	if not dropped.has(item) or hunters[peer].position.distance_to(dropped[item]) > REACH + 0.6:
		return
	if recorder.is_running(item):
		tell(peer, "Ainda está gravando.")
		return
	if _take(peer, item):
		dropped.erase(item)
		push()


func _take(peer: int, item: String) -> bool:
	var place := Backpack.find_place(bags[peer], item)
	if place.is_empty():
		tell(peer, "A mochila está cheia.")
		return false
	bags[peer][item] = place
	return true


func partner_near(peer: int, reach := 2.4) -> int:
	for other: int in hunters:
		if other != peer and hunters[other].position.distance_to(hunters[peer].position) < reach:
			return other
	return 0


func _give(peer: int, item: String) -> void:
	var other := partner_near(peer)
	if other == 0 or not bags[peer].has(item):
		return
	if Backpack.find_place(bags[other], item).is_empty():
		tell(peer, "Não cabe na mochila do parceiro.")
		return
	bags[peer].erase(item)
	_take(other, item)
	push()


## Só de parceiro caído.
func _loot(peer: int, item: String) -> void:
	var other := partner_near(peer)
	if other == 0 or not (hunters[other] as Node3D).get(&"downed") or not bags[other].has(item):
		return
	if _take(peer, item):
		bags[other].erase(item)
		push()


## Objeto do caso que entra na mochila (a chave, a relíquia).
func take_object(peer: int, item: String) -> bool:
	if bags.values().any(func(bag: Dictionary) -> bool: return bag.has(item)) or trunk.has(item) or dropped.has(item):
		return false
	return _take(peer, item)


# --- pedidos das outras bases (só no anfitrião) ---

## Põe um item na mochila de alguém; false se não couber ou se já existir.
func give_item(peer: int, item: String) -> bool:
	if not hunters.has(peer) or not take_object(peer, item):
		return false
	push()
	return true


func take_item(peer: int, item: String) -> bool:
	if not bags.has(peer) or not bags[peer].erase(item):
		return false
	push()
	return true


func has_item(peer: int, item: String) -> bool:
	return bags.get(peer, {}).has(item)


## A criatura leva um item largado; ele volta no fim do caso.
func steal_dropped(item: String) -> bool:
	if not dropped.has(item) or recorder.is_running(item):
		return false
	dropped.erase(item)
	stolen[item] = true
	push()
	return true


## Consumíveis da investigação, para a campanha guardar e repor.
func stock() -> Dictionary:
	return {"film": film.duplicate(), "film_spare": film_spare, "vials": vials.duplicate()}


func set_stock(state: Dictionary) -> void:
	for peer: int in film:
		film[peer] = int(state.get("film", film).get(peer, film[peer]))
		vials[peer] = int(state.get("vials", vials).get(peer, vials[peer]))
	film_spare = int(state.get("film_spare", film_spare))
	push()


func add_film(amount: int) -> void:
	film_spare += amount
	push()


## Prova que aparece no meio do caso. A falsa é igual às outras para quem joga.
func plant(id: String, entry: Dictionary, point: Dictionary, fake := false) -> void:
	planted[id] = {"entry": entry, "point": point}
	if fake:
		fakes[id] = true
	_grow()
	push()


func is_fake(id: String) -> bool:
	return fakes.has(id)


func _grow() -> void:
	for id: String in planted:
		if not catalog.has(id):
			catalog[id] = planted[id].entry
			points[id] = planted[id].point


func progress() -> float:
	var total := 0
	var known := 0
	for id: String in catalog:
		if planted.has(id) or catalog[id].get("optional", false):
			continue
		total += 1
		known += int(found.has(id))
	return float(known) / total if total > 0 else 0.0


# --- ferramentas ---

func _use(peer: int, item: String, mode: String) -> void:
	if not bags[peer].has(item) or float(_cooldown.get(peer, 0.0)) > 0.0:
		return
	_cooldown[peer] = 0.25
	item_used.emit(peer, item, hunters[peer].position, false)
	match item:
		"camera": camera.shoot(peer)
		"recorder": recorder.use(peer, mode)
		"uv": ultraviolet.toggle(peer)
		"samples": samples.use(peer, mode)
		"thermometer": thermometer.settle(peer)
		"vigil": vigil.place(peer, mode)


func _switch(peer: int) -> void:
	var id := aimed(eye(peer), aim(peer), ["light", "noise"])
	if id.is_empty():
		return
	lit[id] = not bool(lit.get(id, true))
	push()


## [E] num papel, objeto ou marca. O que é neutro se vê e não se anota.
func _examine(peer: int) -> void:
	var id := aimed(eye(peer), aim(peer), ["paper", "object", "mark", "uv"])
	if id.is_empty():
		vigil.examine(peer)
		return
	var point: Dictionary = points[id]
	if point.kind == "uv" and not ultraviolet.reveals(id):
		return
	if point.has("item") and take_object(peer, point.item):
		taken[id] = true
	if point.has("evidence"):
		discover(point.evidence, peer)
	push()
	_open.rpc_id(peer, id)


@rpc("authority", "call_local", "reliable")
func _open(id: String) -> void:
	effect.emit(&"open", {"point": id})


## O detalhe escondido de um objeto girado na mão (`detail_evidence`).
func _detail(peer: int, id: String) -> void:
	if points.has(id) and points[id].has("detail_evidence") and hunters[peer].position.distance_to(spot(id)) < REACH + 1.0:
		discover(points[id].detail_evidence, peer)


func _mark(id: String, word: int, on: bool) -> void:
	if not found.has(id) or word < 0 or word >= MarkedText.words(catalog[id].get("text", "")).size():
		return
	var words: Array = marks.get(id, []).duplicate()
	if on == (word in words):
		return
	if on:
		words.append(word)
		words.sort()
	else:
		words.erase(word)
	marks[id] = words
	push()


func body_parts(peer: int, body: String) -> Array:
	return bodies[body].parts.filter(func(part: String) -> bool:
		return enabled(part) and (not points[part].has("tool") or bags[peer].has(points[part].tool)))


## Parte de um corpo examinada de perto.
func _exam(peer: int, part: String) -> void:
	if not points.has(part) or points[part].kind != "body_part" or not enabled(part):
		return
	if hunters[peer].position.distance_to(spot(part)) > REACH + 0.8:
		return
	if points[part].has("tool") and not bags[peer].has(points[part].tool):
		return
	if points[part].has("evidence"):
		discover(points[part].evidence, peer)


## Onde a mão do parceiro está no quadro; só desenho, sem passar pelo estado.
func show_hand(piece: String, at: Vector2) -> void:
	_hand.rpc(piece, at)


@rpc("any_peer", "call_remote", "unreliable_ordered")
func _hand(piece: String, at: Vector2) -> void:
	board.hands[multiplayer.get_remote_sender_id()] = {"piece": piece, "at": at}


# --- dia e noite ---

## Anfitrião: a campanha (B2) avisa a virada.
func set_night(on: bool) -> void:
	night = on
	if not on:
		for peer: int in hunters:
			film[peer] = FILM_PER_DAY
			vials[peer] = VIALS_PER_DAY
	push()


## Fim do caso: o que ficou largado volta ao carro.
func gather_items() -> void:
	for item: String in dropped.keys() + stolen.keys():
		trunk[item] = true
	dropped.clear()
	stolen.clear()
	push()


# --- estado ---

const FIELDS: Array[StringName] = [&"found", &"bags", &"dropped", &"trunk", &"film", &"film_spare", &"vials",
	&"packing", &"visited", &"night", &"lit", &"taken", &"marks", &"planted", &"stolen"]


func save_state() -> Dictionary:
	var state := {}
	for field in FIELDS:
		var value: Variant = get(field)
		state[field] = value.duplicate(true) if value is Dictionary else value
	state["fakes"] = fakes.duplicate()
	for part: RefCounted in _parts():
		var own: Dictionary = part.call(&"save")
		if not own.is_empty():
			state[String(part.get(&"key"))] = own
	return state


func load_state(state: Dictionary) -> void:
	for field in FIELDS:
		if state.has(field):
			var value: Variant = state[field]
			set(field, value.duplicate(true) if value is Dictionary else value)
	fakes = state.get("fakes", fakes).duplicate()
	_grow()
	for part: RefCounted in _parts():
		part.call(&"restore", state.get(String(part.get(&"key")), {}))
	state_changed.emit()
	board_changed.emit()


## Anfitrião: repete o estado nos dois.
func push() -> void:
	if not multiplayer.is_server():
		return
	var state := save_state()
	# O computador do parceiro não recebe quais provas são falsas.
	state.erase("fakes")
	_sync.rpc(state)
	state_changed.emit()


@rpc("authority", "call_remote", "reliable")
func _sync(state: Dictionary) -> void:
	load_state(state)


func tell(peer: int, message: String) -> void:
	if peer == multiplayer.get_unique_id():
		told.emit(peer, message)
	else:
		_tell.rpc_id(peer, message)


func tell_all(message: String) -> void:
	for peer: int in hunters:
		tell(peer, message)


@rpc("authority", "call_remote", "reliable")
func _tell(message: String) -> void:
	told.emit(multiplayer.get_unique_id(), message)


func cast(effect_name: StringName, data := {}) -> void:
	_cast.rpc(effect_name, data)


@rpc("authority", "call_local", "reliable")
func _cast(effect_name: StringName, data: Dictionary) -> void:
	if effect_name == &"flash":
		flash_fired.emit(int(data.peer), data.at)
	elif effect_name == &"vigil":
		vigil_triggered.emit(String(data.kind), data.at)
	effect.emit(effect_name, data)
