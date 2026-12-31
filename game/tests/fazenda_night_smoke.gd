## A noite da Fazenda pelo jogo de verdade. Partes independentes, para rodar juntas:
##   godot4 --headless --path game --fixed-fps 60 --script res://tests/fazenda_night_smoke.gd -- --rito
##   ... -- --perda    três noites perdidas, as manhãs, a derrota e a segunda tentativa
##   ... -- --ronda    alguém anda pela casa por alguns minutos, e ele age sozinho
##   dupla, sem --fixed-fps: ... -- --host   e, em outro processo,   ... -- --join
extends "res://tests/fazenda_day_smoke.gd"

const Night := preload("res://scripts/cases/fazenda/farm_night.gd")
const Stage := preload("res://scripts/cases/fazenda/farm_stage.gd")
const NightTexts := preload("res://scripts/cases/fazenda/farm_night_texts.gd")

var part := "rito"
var night: Night


func _run() -> void:
	for argument in OS.get_cmdline_user_args():
		if argument in ["--rito", "--perda", "--ronda"]:
			part = argument.trim_prefix("--")
	launcher = Launcher.new()
	launcher.name = "Fazenda"
	root.add_child(launcher)
	check("o mundo abriu", await until(func() -> bool: return launcher.run != null, 6000))
	world = launcher.world
	me = root.multiplayer.get_unique_id()
	if role == "join":
		await _guest()
	else:
		if role == "host":
			await until(func() -> bool: return world.hunters.size() == 2 and launcher.run.campaign.peers.size() == 2, 3000)
			await steps(60)
		await _open_day()
		if role == "host":
			await _duo()
		else:
			await call("_part_" + part)
	print("FAZENDA_NIGHT ", "OK" if failures == 0 else "FALHOU (%d)" % failures, " ", role, " ", part)
	launcher.queue_free()
	await steps(10)
	quit(mini(failures, 1))


func _open_day() -> void:
	launcher._start = "--dia"
	launcher._skip_ahead()
	await steps(3 if role == "solo" else 60)
	launcher.run._finish_scene()
	await steps(5 if role == "solo" else 60)
	case = world.case
	check("caso aberto", case != null)


## O que uma dupla atenta teria feito de dia.
func _good_day() -> void:
	for id: String in ["help_norberto", "help_caio", "scratches", "stool"]:
		case.inv.discover(id, 1)
	for entry: Array in [["lair", case.lair], ["extra", "porch"], ["who", "teresa"], ["weakness", "salt"]]:
		case.inv.board.answers[entry[0]] = entry[1]
	case.inv.push()


func dusk() -> void:
	launcher.run.campaign.end_day()
	await steps(3 if role == "solo" else 40)
	launcher.run._finish_scene()
	await steps(5 if role == "solo" else 60)
	night = case.night
	check("a noite começou", night != null and launcher.run.campaign.phase == Campaign.Phase.NIGHT)


func hush() -> void:
	night.hunt.hunt_wait = 1e9
	night.hunt.scares.silence_left = 1e9
	night.hunt._knock_wait = 1e9


func press(what: String, from: Vector3, look: Vector3, id := "") -> void:
	await stand(from, look)
	var now := case.target()
	if now.get("do", "") != what or (id != "" and now.get("id", "") != id):
		check("mira: %s %s (achou %s)" % [what, id, now], false)
		return
	case._interact()
	if not case._hold.is_empty():
		var need: float = case._hold.need
		await steps(ceili(need * 60.0) + 8)
	await steps(4 if role == "solo" else 20)


func grab_items(items: Array) -> void:
	for item: String in items:
		case.inv.trunk.erase(item)
		if not case.inv.has_item(me, item):
			case.inv.give_item(me, item)
	await steps(3)


func trunk_side() -> Vector3:
	var t: Transform3D = case.trunk_transform()
	return Vector3(t.origin.x, case.map.at(18, 12, 0.1).y, t.origin.z) + t.basis.z * 1.35


# --- o ritual, sozinho ---

func _part_rito() -> void:
	var m = case.map
	for who: String in ["teresa", "olivia", "norberto", "caio", ""]:
		for dead: Array in [[], ["norberto"], ["norberto", "olivia"], ["norberto", "olivia", "teresa"]]:
			var here := NightTexts.visitors(who, dead)
			if here.any(func(guest: String) -> bool: return guest in dead) \
					or NightTexts.scene(who, dead).any(func(line: Array) -> bool: return line[0] != "" and not line[0] in here):
				check("final com gente viva: %s %s" % [who, dead], false)
	_good_day()
	await dusk()
	hush()
	_check_ways()
	check("covil salgado", night.state.sealed == case.lair and night.hunt.sealed > 100.0)
	check("tábuas marcadas", night.state.mark == case.grave_spot)
	check("Norberto deu sal (%s)" % [night.state.ammo], night.state.ammo[Night.HANDFULS] == 4)
	check("lenha de Caio e lampiões", night.state.kitchen and case.props.kitchen_log.visible and case.props._lamps[0].visible)
	check("o gelo soltou", not m.frost.barn.visible)
	check("ele está no covil", night.stage.room_name(night.hunt.brain.at) == case.lair)
	# A porta do covil: abrir quebra o sal.
	night.use_door(1, case.lair_doors()[0])
	await steps(5)
	check("abrir solta", night.hunt.sealed == 0.0 and m.doors[case.lair_doors()[0]].open)
	# Celeiro.
	await stand(m.at(0, -48.4, 0.1), m.doors.barn.at + Vector3.UP * 1.1)
	case.act("door", "barn")
	await steps(5)
	check("celeiro abre", m.doors.barn.open)
	await _check_bodies()
	await press("examine", m.at(7.4, -60.0, 0.1), case.props.crowbar.global_position, "crowbar")
	check("pé de cabra", case.inv.has_item(1, "crowbar"))
	await press("wood", m.at(-6.0, -54.5, 0.1), case.props.pile.global_position + Vector3.UP * 0.25, "barn")
	check("três achas", night.logs(1) == 3)
	await steps(700)
	check("os nomes na parede", case.props.names_shown() and night._said.has("names"))
	# Cemitério, opcional.
	await press("coffin", m.global_position + m.grave_at() + Vector3(1.4, 0.1, 1.9), case.props.coffin_at())
	check("caixão com pedras", night.state.coffin and case.inv.found.has("stones"))
	await press("examine", m.global_position + m.grave_at() + Vector3(1.9, 0.1, 1.5), case.props.pact_at(), "pact")
	check("o pacto", case.inv.found.has("pact"))
	case.hud.close_document()
	# Fogo.
	await stand(farm(3.0, -5.6), m.at(3, -7.25, 0.45, Map.FLOOR))
	check("sem isqueiro não acende", case.target().get("do", "") == "cold")
	await grab_items(["lighter", "salt", "shotgun", "key"])
	check("carga da noite", case.loadout[1].has(Night.SHOTGUN) and case.loadout[1].has(Night.SALT))
	night.hunt.act_clock = 200.0
	await press("light", farm(3.0, -5.6), m.at(3, -7.25, 0.45, Map.FLOOR))
	check("lareira acesa", night.state.lit and case.props._flames.visible)
	await steps(5)
	check("o fogo passa ao 2º ato (%d)" % night.hunt.act, night.hunt.act == 2)
	await press("feed", farm(3.0, -5.6), m.at(3, -7.25, 0.45, Map.FLOOR))
	check("mais lenha (%.0f s)" % night.state.fuel, night.state.fuel > 45.0)
	await _weapons()
	# Tábuas: primeiro o lugar errado.
	var wrong: int = (case.grave_spot + 1) % 3
	await press("boards", farm(9.5, Map.GRAVES[wrong] + 0.9), farm(8.65, Map.GRAVES[wrong]), str(wrong))
	check("só terra", night.state.boards[wrong] and case.inv.puzzle.placed.corpse[0] == case.BURIED)
	check("marcada leva metade", night.need("boards", str(case.grave_spot)) == 3.0)
	await press("boards", farm(9.5, Map.GRAVES[case.grave_spot] + 0.9), farm(8.65, Map.GRAVES[case.grave_spot]), str(case.grave_spot))
	check("o corpo aparece", (case.inv.puzzle.placed.corpse[0] as Vector3).distance_to(farm(8.65, Map.GRAVES[case.grave_spot])) < 0.3)
	await press("unlock", farm(8.4, 0.2), m.doors.front.at + Vector3.UP * 1.05)
	check("porta da frente aberta com a chave", m.doors.front.open and night.state.unlocked)
	# O corpo.
	case.inv.request(&"scene", {"do": "grab", "piece": "corpse"})
	await stand(farm(9.0, Map.GRAVES[case.grave_spot] + 1.0), farm(8.65, Map.GRAVES[case.grave_spot]))
	case.act("grab", "corpse")
	await steps(5)
	check("corpo nos braços, 3º ato", case.inv.puzzle.held(1) == "corpse" and night.hunt.act == 3 and case.local_hunter.burden)
	hush()
	await stand(farm(3.0, -4.6), farm(3.0, -6.4))
	case.act("place", "corpse")
	await steps(5)
	check("deitado diante do fogo", night.state.laid)
	await _hold_out()
	check("ele se senta diante do fogo", night.hunt.over and night.sync.view.clip == &"sit_fire")
	check("a noite foi vencida", await until(func() -> bool: return launcher.run.campaign.phase == Campaign.Phase.DAWN, 1200))
	check("o fim foi guardado", launcher.run.campaign.state.endings.get(FARM, {}).get("who", "") == "teresa")
	await _porch()


## Todos os pontos da casa e do terreiro se alcançam a partir do covil.
func _check_ways() -> void:
	var stage: Stage = night.stage
	var far := []
	for id in stage.graph.get_point_ids():
		var steps_to := stage.path(stage.lair, stage.graph.get_point_position(id))
		if steps_to.size() == 1 and not stage.clear(stage.lair, stage.graph.get_point_position(id), true) and night.hunt.sealed <= 0.0:
			far.append(stage.graph.get_point_position(id))
	check("nenhum canto isolado %s" % [far], far.is_empty())
	for id: String in ["office", "bedroom", "dining", "barn"]:
		var there := stage._middle(id)
		check("ida e volta do palco: " + id, stage.to_stage(stage.to_world(there) + Vector3.UP * 0.05).distance_to(there) < 0.01)
	for spot in stage.body_spots:
		check("canto para o corpo fora da casa", not Stage.HOUSE.has_point(Vector2(spot.x, spot.z)) or stage.room_of(spot) < 0)


## A um passo do canto, do lado por onde se chega.
func beside(spot: Vector3) -> Vector3:
	var stage: Stage = night.stage
	var near := stage.graph.get_point_position(stage._nearest(spot))
	return stage.to_world(spot.move_toward(near, 1.2)) + Vector3.UP * 0.05


## De cada canto em que o corpo do parceiro pode cair, dá para mirar nele.
func _check_bodies() -> void:
	for spot in night.stage.body_spots:
		await stand(beside(spot), night.stage.to_world(spot) + Vector3.UP * 0.4)
		# A cada passo o anfitrião reescreve isto: vale só agora.
		night.sync.view.held = {2: [Night.Captivity.Phase.MEMORY, 90.0, spot, spot, 0.0, 0.0]}
		var found: Dictionary = night.target(case.local_hunter.head.global_position, -case.local_hunter.head.global_basis.z)
		if found.get("do", "") != "rescue":
			check("corpo ao alcance em %s (achou %s)" % [spot, found], false)
	night.sync.view.held = {}


func _weapons() -> void:
	var brain = night.hunt.brain
	for entry: Array in [[Night.SHOTGUN, &"salt", 6.0], [Night.SALT, &"salt", 2.6]]:
		await stand(farm(0.0, 0.0), farm(5, 0) + Vector3.UP * 1.6)
		brain.at = Vector3(entry[2] * 0.95, 0, 0)
		brain.show({"clip": &"idle", "seconds": 9.0, "face": Vector3.LEFT, "sure": true})
		case.kit = entry[0]
		case.cooldown[1] = 0.0
		case._send_action(case.ACT_ATTACK)
		await steps(2)
		check("arma %d o fere" % entry[0], brain.state == brain.State.HURT)
		await steps(130)
	check("munição gasta %s" % [night.state.ammo], night.state.ammo[Night.LOADED] == 1 and night.state.ammo[Night.HANDFULS] == 3)
	# Sal numa entrada.
	case.cooldown[1] = 0.0
	await stand(farm(-5.2, 5.2), farm(-7, 5.2) + Vector3.UP * 0.2)
	case._send_action(case.ACT_ATTACK)
	await steps(3)
	check("sal na porta da cozinha", night.state.salted == "kitchen_out" and case.props._salt.has("kitchen_out"))
	night.stage.set_door(night.stage.index.kitchen_out, true)
	await steps(320)
	check("porta aberta: o sal não segura", case.inv.found.has("salt_line"))
	night.stage.set_door(night.stage.index.kitchen_out, false)
	case._select_kit(0)


## Fecha o que o vento abre e não deixa o fogo morrer.
func _hold_out() -> void:
	var opened := 0
	var start := Time.get_ticks_msec()
	while not night.hunt.over and Time.get_ticks_msec() - start < 90000:
		hush()
		await steps(20)
		for id: String in night.entries_open():
			opened += 1
			if Map.DOORS.has(id):
				night.use_door(1, id)
			else:
				var w: Array = Map.WINDOWS[id]
				# A folha ainda girando taparia a mira.
				await steps(20)
				await press("pane", farm(w[0] - w[2] * 1.6, w[1]), case.map.at(w[0], w[1], 1.5, Map.FLOOR), id)
		if night.state.fuel < 30.0 and night.logs(1) > 0:
			await press("feed", farm(3.6, -5.5), case.map.at(3, -7.25, 0.45, Map.FLOOR))
		elif night.state.fuel < 20.0:
			night.state.wood[1] = 3
		await steps(10)
	check("o vento abriu %d entradas" % opened, opened >= 3)


func _porch() -> void:
	launcher.run._finish_scene()
	await steps(10)
	check("visita na varanda", case.village.people.teresa.global_position.distance_to(farm(8.7, 0)) < 1.5)
	check("sobretudo no gancho", case.props.coat.visible)
	await stand(farm(5.4, 0.0), farm(8.7, 0) + Vector3.UP * 1.5)
	check("Teresa pergunta", await until(func() -> bool: return case.morning.waiting(), 2400))
	case.morning._choose(true)
	await steps(5)
	check("a escolha fica", launcher.run.campaign.state.endings[FARM].get("told", false))
	launcher.run.campaign.leave_dawn()
	await steps(5)
	check("de volta à estrada", world.case == null and launcher.run.campaign.phase == Campaign.Phase.ROAD)
	var v = world.guest_of(FARM).village
	check("contou: Teresa na venda, portas abertas", v.people.teresa.global_position.distance_to(v.at("venda", 1.9, 0.0, 0.3)) < 0.1 and not v.leaves.olivia.has_meta(&"wall"))
	v.aftermath({"who": "teresa", "told": false, "dead": []})
	check("mentiu: as portas se fecham", v.leaves.olivia.has_meta(&"wall") and not v.leaves.venda.has_meta(&"wall"))
	v.aftermath({"who": "caio", "dead": ["norberto"]})
	check("Caio foi levado", not v.people.caio.visible and not v.people.norberto.visible and v.leaves.oficina.visible)
	v.aftermath({"who": "", "dead": []})
	world.guest_of(FARM)._news = 0.05
	check("Cida dá a notícia", await until(func() -> bool: return launcher.run.radio.speaking, 60))


# --- perder ---

func _part_perda() -> void:
	await _lose(1)
	check("manhã sem Norberto", case.inv.talk.residents.has("cida") and not case.inv.talk.residents.has("norberto") and not case.village.people.norberto.visible)
	check("Cida fala dele", String(case.inv.talk.residents.cida.greeting).begins_with("“Doze anos"))
	await stand(farm(9.2, 0.7), farm(7.75, 0.7) + Vector3.UP * 0.25)
	check("Norberto na soleira (%s)" % [case.target()], case.target().get("do", "") == "body")
	case.act("body", "norberto")
	for id: String in ["norberto_hand", "norberto_book"]:
		case.inv.request(&"exam", {"part": id})
		await steps(3)
		check("exame: " + id, case.inv.found.has(id))
	case.bench.close()
	await _lose(2)
	check("manhã sem Olívia", not case.inv.talk.residents.has("olivia"))
	check("Teresa abre o assunto só com prova", not "truth" in case.inv.talk.topics("teresa"))
	var v = case.village
	await examine("olivia_letter", v.at("olivia", -2.4, 0.03, 0.2))
	check("a carta", case.inv.found.has("olivia_letter"))
	case.act("body", "olivia")
	await stand(v.at("olivia", 1.4, 0.03, 2.0), v.at("olivia", 1.2, 0.7, 0.4))
	case.inv.request(&"exam", {"part": "olivia_chair"})
	await steps(3)
	check("Olívia examinada", case.inv.found.has("olivia_chair"))
	case.bench.close()
	await talk("teresa", ["truth"])
	check("Teresa conta a verdade", case.inv.found.has("teresa_truth"))
	await _lose(3)
	check("caso perdido", FARM in launcher.run.campaign.state.lost and world.case == null)
	# A segunda tentativa.
	launcher.run.campaign.state.call_case = FARM
	launcher.run.campaign.enter_case()
	await steps(5)
	launcher.run._finish_scene()
	await steps(5)
	case = world.case
	check("só Caio e o rádio de Cida %s" % [case.inv.talk.residents.keys()], case.inv.talk.residents.keys().size() == 2 and case.inv.talk.residents.caio.greeting == NightTexts.CAIO_AGAIN)
	await examine("simao_note", v.at("capela", 1.3, 0.05, 8.9))
	await examine("norberto_book", v.at("norberto", 2.4, 0.03, -0.9))
	check("bilhete e caderno", case.inv.found.has("simao_note") and case.inv.found.has("norberto_book"))
	var dash: Vector3 = case.inv.talk.at("cida")
	await stand(world.car.global_transform * Vector3(-2.6, 0.2, -1.4), dash)
	check("Cida pelo rádio do carro (%s)" % [case.target()], case.target().get("id", "") == "cida")


## Uma noite inteira de capturas, até amanhecer.
func _lose(number: int) -> void:
	await dusk()
	hush()
	if number == 1:
		check("sem o quadro, nada salgado nem marcado", night.state.sealed == "" and night.state.mark == -1 and night.hunt.sealed == 0.0)
	await stand(farm(0, 0), farm(5, 0) + Vector3.UP * 1.6)
	for i in range(2):
		night.hunt._advance(3)
		hush()
		var prey: Dictionary = night.hunt.hunters[0]
		prey.health = 40
		night.hunt.brain.at = Vector3(1.0, 0, 0)
		night.hunt.brain.vanish()
		night.hunt._on_struck(1)
		await steps(4)
		check("agarrado", case.local_hunter.captive == &"grabbed" and night._grabbed)
		if i == 1:
			break
		await steps(180)
		check("acorda do lado de fora", case.local_hunter.captive == &"memory" and night.memory.inside
			and case.local_hunter.global_position.distance_to(case.map.at(13.4, 0.6, 0.0)) < 1.0)
		check("a casa acesa, com cinco nas janelas", case.props._house_lights[0].visible and case.map.figures[0].get_child(0).layers == 1 and not case.map.doors.front.open)
		check("volta sozinho, ferido", await until(func() -> bool: return case.local_hunter.captive == &"", 2400) and case.health[1] == 60)
		check("e o mundo volta", not night.memory.inside and case.local_hunter.camera.environment == null)
	check("noite perdida", await until(func() -> bool: return launcher.run.campaign.phase != Campaign.Phase.NIGHT, 600))
	await steps(5)
	check("livre ao amanhecer (%s)" % case.local_hunter.captive, not case.local_hunter.captive in [&"grabbed", &"memory", &"gone"])
	launcher.run._finish_scene()
	await steps(10)
	if number < 3:
		check("outro dia", launcher.run.campaign.phase == Campaign.Phase.DAY and launcher.run.campaign.night == number + 1 and case.night == null)


# --- ele, sozinho com alguém que anda ---

func _part_ronda() -> void:
	await dusk()
	var stage: Stage = night.stage
	var log := {"acts": [], "cues": {}, "wounds": 0, "captures": 0, "floors": {}}
	night.sync.cue.connect(func(kind: StringName, _at: Vector3) -> void: log.cues[kind] = int(log.cues.get(kind, 0)) + 1)
	night.sync.event.connect(func(kind: StringName, _peer: int, value: int) -> void:
		if kind == &"act": log.acts.append(value)
		elif kind == &"wounded": log.wounds += 1
		elif kind == &"captured": log.captures += 1)
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	var spots: Array = [Vector3(0, 0, 0), stage._middle("sala"), stage._middle("kitchen"), stage._middle("bedroom"), Vector3(0, 0, -62), stage._middle("office"), stage._middle("girl"), Vector3(12.4, 0, 9.5)]
	var way := PackedVector3Array()
	var at: Vector3 = stage.to_stage(case.local_hunter.global_position)
	var wait := 0.0
	var bad := 0
	var shown_out := 0
	var start := Time.get_ticks_msec()
	for frame in range(60 * 60 * 9):
		if Time.get_ticks_msec() - start > 100000 or launcher.run.campaign.phase != Campaign.Phase.NIGHT:
			break
		await physics_frame
		if case.night == null:
			break
		var brain = night.hunt.brain
		if not (brain.at as Vector3).is_finite():
			bad += 1
		log.floors[Stage.upstairs(brain.at)] = true
		if brain.shown and ghost_gap() > 2.0 and frame % 30 == 0:
			shown_out += 1
		if case.local_hunter.captive != &"":
			at = stage.to_stage(case.local_hunter.global_position)
			way.clear()
			continue
		if wait > 0.0:
			wait -= 1.0 / 60.0
			continue
		if way.is_empty():
			way = stage.path(at, spots[rng.randi_range(0, spots.size() - 1)])
			wait = rng.randf_range(4.0, 14.0)
			continue
		var next: Vector3 = way[0]
		if Stage.upstairs(next) != Stage.upstairs(at):
			at = next
		at = at.move_toward(next, 4.1 / 60.0)
		if at.distance_to(next) < 0.1:
			way.remove_at(0)
		else:
			var to := next - at
			case.local_hunter.rotation.y = atan2(-to.x, -to.z)
		case.local_hunter.global_position = stage.to_world(at) + Vector3.UP * 0.03
		case.local_hunter.velocity = Vector3.ZERO
	print("ronda: %.0f s, ato %d, sustos %s" % [night.hunt.clock, night.hunt.act, night.hunt.scares.log_lines.map(func(line: Dictionary) -> String: return "%d:%s" % [int(line.at), line.id])])
	print("ronda: ", log)
	check("ele anda pelos dois andares", log.floors.size() == 2)
	# O sorteio varia: em sete rondas de 8 min houve de 3 a 5 sustos, e uma noite com
	# investida pode não ter batida na porta.
	check("houve sustos", night.hunt.scares.log_lines.size() >= 3)
	check("bateu na porta ou investiu", int(log.cues.get(&"knock", 0)) >= 4 or night.hunt.scares.log_lines.any(func(line: Dictionary) -> bool: return line.id in [&"hunt", &"bluff"]))
	check("posições sãs", bad == 0)
	check("o corpo visível acompanha (%d)" % shown_out, shown_out <= 4)


func ghost_gap() -> float:
	return night.ghost.global_position.distance_to(night.stage.to_world(night.hunt.brain.at))


# --- dupla ---

func _duo() -> void:
	_good_day()
	await dusk()
	hush()
	check("dois na noite", night.hunt.hunters.size() == 2 and not night.hunt.captivity.solo)
	var other: int = case.peer_ids[1]
	check("o parceiro pega lenha", await until(func() -> bool: return night.logs(other) == 1, 1500))
	night.hunt.release()
	# Captura do parceiro e resgate.
	var prey: Dictionary = night.sync._prey(other)
	prey.health = 40
	night.hunt._advance(3)
	hush()
	night.hunt._on_struck(other)
	check("o parceiro some", await until(func() -> bool: return night.hunt.captivity.phase_of(other) == Night.Captivity.Phase.MEMORY, 400))
	await steps(60)
	check("o corpo dele no lugar", night._bodies.has(other) and night._bodies[other].visible and not case.hunters[other].visible)
	var body: Vector3 = night.stage.to_world(night.hunt.captivity.held[other].body)
	await stand(beside(night.hunt.captivity.held[other].body), body + Vector3.UP * 0.4)
	check("mira no corpo (%s)" % [case.target()], case.target().get("do", "") == "rescue")
	case._interact()
	check("resgatado", await until(func() -> bool: return not night.hunt.captivity.held.has(other), 400))
	await steps(60)
	check("de pé e à vista", case.hunters[other].captive == &"" and case.hunters[other].visible)
	# O rito, pela metade: o parceiro vê.
	night.state.lit = true
	night.state.fuel = 90.0
	night.state.unlocked = true
	night.stage.set_door(night.stage.index.front, true)
	case.inv.puzzle.placed["corpse"] = [case.map.at(3, -6.2, 0.0, Map.FLOOR), 0.0]
	case.inv.push()
	night._lifted = true
	night._share()
	await steps(30)
	check("cerco em dupla: 6 entradas, 60 s", night.entries().size() == 6 and night.thaw_needed() == 60.0 and night.state.laid)
	night.state.thaw = 58.0
	check("vencida", await until(func() -> bool: return launcher.run.campaign.phase == Campaign.Phase.DAWN, 2400))
	await steps(60)
	launcher.run._finish_scene()
	await stand(farm(5.4, 0.0), farm(8.7, 0) + Vector3.UP * 1.5)
	check("o parceiro responde a Teresa", await until(func() -> bool: return case.morning._answered, 3000))
	await steps(60)


func _guest() -> void:
	check("vê a noite", await until(func() -> bool: return world.case != null and world.case.night != null and world.case.night.state.doors.size() > 0, 9000))
	case = world.case
	night = case.night
	await until(func() -> bool: return launcher.run.scene == null, 1200)
	await steps(30)
	check("mesmo covil salgado", night.state.sealed == case.lair and night.state.mark == case.grave_spot)
	await stand(farm(-5.7, 3.5), case.props.kitchen_log.global_position + Vector3.UP * 0.1)
	check("mira na lenha (%s)" % [case.target()], case.target().get("do", "") == "wood")
	case._interact()
	check("lenha nos braços", await until(func() -> bool: return night.logs(me) == 1, 300))
	check("agarrado", await until(func() -> bool: return case.local_hunter.captive == &"grabbed", 2000))
	check("na lembrança", await until(func() -> bool: return night.memory.inside, 400))
	check("do lado de fora", await until(func() -> bool: return case.local_hunter.global_position.distance_to(case.map.at(13.4, 0.6, 0.0)) < 1.0, 60))
	check("acorda", await until(func() -> bool: return case.local_hunter.captive == &"" and not night.memory.inside, 2400))
	check("onde estava o corpo", case.local_hunter.global_position.distance_to(case.map.at(13.4, 0.6, 0.0)) > 5.0)
	check("vê o fogo e a porta aberta", await until(func() -> bool: return night.state.lit and case.map.doors.front.open and night.state.laid, 1500))
	check("vê ele sentar", await until(func() -> bool: return night.sync.view.clip == &"sit_fire", 1500))
	check("amanhece", await until(func() -> bool: return launcher.run.campaign.phase == Campaign.Phase.DAWN, 2400))
	check("Teresa pergunta aos dois", await until(func() -> bool: return case.morning.waiting(), 3000))
	case.morning._choose.rpc_id(1, false)
	check("a resposta volta", await until(func() -> bool: return case.morning._answered, 300))
