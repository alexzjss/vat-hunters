## A noite do Hospital São Lázaro pelo jogo de verdade. Partes independentes, para rodar juntas:
##   godot4 --headless --path game --fixed-fps 60 --script res://tests/hospital_night_smoke.gd -- --cacada
##   ... -- --rodadas  as quatro trapaças, parar a tempo, luz, iscas, espingarda
##   ... -- --captura  nós, ser visto, item perdido, soltar-se
##   ... -- --erros    banheira errada, fusíveis, Dalva na água (prova, puxão e morte)
##   ... -- --quatro   a última rodada só abre com quatro; a caixa chama ele; trapaças variadas; captura no meio
##   ... -- --perda    três noites perdidas, as manhãs, a derrota e a segunda tentativa
##   ... -- --ronda    (--devagar: abre todas as portas; --baixo: só a segunda metade; --sem-dia: quadro vazio) alguém faz a noite inteira andando, e ele age sozinho: mede a duração
##   dupla, sem --fixed-fps: ... -- --host   e, em outro processo,   ... -- --join
extends "res://tests/hospital_day_smoke.gd"

const Night := preload("res://scripts/cases/hospital/ward_night.gd")
const Stage := preload("res://scripts/cases/hospital/ward_stage.gd")
const Hunt := preload("res://scripts/cases/hospital/ward_hunt.gd")
const Captivity := preload("res://scripts/cases/hospital/ward_captivity.gd")
const NightTexts := preload("res://scripts/cases/hospital/ward_night_texts.gd")
const Guest := preload("res://scripts/cases/hospital/ward_guest.gd")

var scene := "cacada"
var night: Night


func _run() -> void:
	for argument in OS.get_cmdline_user_args():
		if argument in ["--cacada", "--rodadas", "--captura", "--erros", "--perda", "--ronda", "--quatro"]:
			scene = argument.trim_prefix("--")
	launcher = Launcher.new()
	launcher.name = "Hospital"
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
			await call("_part_" + scene)
	print("HOSPITAL_NIGHT ", "OK" if failures == 0 else "FALHOU (%d)" % failures, " ", role, " ", scene)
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
	map = case.map
	check("caso aberto", case != null)


func dusk() -> void:
	launcher.run.campaign.end_day()
	await steps(3 if role == "solo" else 40)
	launcher.run._finish_scene()
	await steps(5 if role == "solo" else 60)
	night = case.night
	check("a noite começou", night != null and launcher.run.campaign.phase == Campaign.Phase.NIGHT)


## Nada de sustos, rodadas nem investidas enquanto se testa outra coisa.
func hush() -> void:
	night.hunt.hunt_wait = 1e9
	night.hunt.scares.silence_left = 1e9
	night.hunt._round_wait = 1e9


func wake() -> void:
	night.hunt.scares.silence_left = 0.0
	night.hunt.scares.gap_left = 1e9
	night.hunt.hunt_wait = 1e9


func press(what: String, from: Vector3, look: Vector3, id := "") -> void:
	await stand(Vector3(from.x, _floor(from, from.y), from.z), look)
	var now := case.target()
	if now.get("do", "") != what or (id != "" and now.get("id", "") != id):
		check("mira: %s %s (achou %s)" % [what, id, now], false)
		return
	case._interact()
	if not case._hold.is_empty():
		var need: float = case._hold.need
		await steps(ceili(need * 60.0) + 8)
	await steps(4 if role == "solo" else 20)


func brain() -> Hunt.WardBrain:
	return night.hunt.brain


func hunt() -> Hunt:
	return night.hunt


func prey() -> Dictionary:
	return night.sync._prey(me)


func pace(by: Vector3, frames: int) -> void:
	for i in range(frames):
		case.local_hunter.global_position += by / 60.0
		await physics_frame


## Anda pelo caminho do palco até `to`.
func travel(to: Vector3, speed := 4.0, patience := 60 * 120) -> bool:
	var stage := night.stage
	var at := stage.to_stage(case.local_hunter.global_position)
	var way := stage.path(at, to)
	for i in range(patience):
		while way.size() > 1 and at.distance_to(way[0]) < 0.2:
			way.remove_at(0)
		var before := at
		at = stage.step(at, way[0], speed / 60.0)
		var to_next := at - before
		if to_next.length() < 1.0 and to_next.length() > 0.001:
			case.local_hunter.rotation.y = atan2(-to_next.x, -to_next.z)
		case.local_hunter.global_position = stage.to_world(at) + Vector3.UP * 0.05
		case.local_hunter.velocity = Vector3.ZERO
		await physics_frame
		if night == null or case.night == null or case.local_hunter.captive != &"":
			return false
		if at.distance_to(to) < 0.3:
			return true
	return false


func power_on() -> void:
	await press("start", map.at("power", 1.8, 0.35, 0.6), map.at("power", 1.8, 1.2, 1.7))
	check("gerador e ala de serviço", night.state.power and night.state.lit == ["servico"])


func _choose(ward: String, by_phone := false) -> void:
	night._do.rpc_id(1, "call" if by_phone else "flip", ward)
	await steps(200 if by_phone else 4)


# --- a noite inteira, sozinho ---

func _part_cacada() -> void:
	launcher.study()
	await dusk()
	hush()
	check("dá para mirar em todo canto", _reach_all())
	check("fusíveis na galeria, giz, Prates e Ivone nos telefones", night.state.panel == 3 and night._chalk.visible and night.state.prates == "phone" and night.state.ivone == "phone")
	check("tudo apagado e grades fechadas", night.state.lit.is_empty() and map.gates.visible)
	await stand(Map.DOOR_OUT, map.inn(1, 29.0, 1.3, 1.0) * Vector3(1, 0, 1) + Vector3.UP * 42.3)
	await press("key", map.people.prates.global_position + Vector3(0, 0, -1.3), map.people.prates.global_position + Vector3.UP * 1.3)
	check("chave da grade", night.state.key)
	await power_on()
	await press("panel", map.at("power", -3.6, 0.35, 2.4), map.at("power", -3.6, 1.7, 3.76))
	check("pergunta a ala", case.field.choosing())
	case.field.close_list()
	await _choose("consultas")
	check("duas alas %s" % [night.state.lit], night.state.lit == ["servico", "consultas"])
	check("lâmpadas acompanham", map.lamps.consultas[0].visible and not map.lamps.abrigo[0].visible)
	await press("phone", map.inn(1, 22.8, 0.05, 9.9), night.phone_at(1), "1")
	check("Prates atende", case.field.choosing())
	case.field.close_list()
	await _choose("subsolo", true)
	check("ele troca, e a mais antiga morre %s" % [night.state.lit], night.state.lit == ["consultas", "subsolo"])
	check("o quarto dele não acende", map.lamps.subsolo.any(func(lamp: Node3D) -> bool: return not lamp.visible) and map.lamps.subsolo.any(func(lamp: Node3D) -> bool: return lamp.visible))
	await press("unlock", map.inn(0, 25.6, 0.05, 10.0), night.grate_at(0), "0")
	check("grade aberta, sem ruído de cadeado", night.state.gate and not map.gates.visible)
	await stand(map.inn(0, 20.0, 0.05, 10.0), map.inn(0, 10.0, 1.2, 10.0))
	await steps(5)
	check("segundo ato", hunt().act == 2)
	hush()
	await press("osorio", night.osorio_at() + Vector3(-1.3, 0.05, 0), night.osorio_at() + Vector3.UP * 1.3)
	check("Osório", case.inv.found.has("osorio"))
	var box := night.box_at()
	await press("box", Vector3(box.x - 0.3, Map.LEVELS[0] + 0.05, box.z + (1.4 if Map.ROOMS[case.lair][2] > 10.0 else -1.4)), box)
	check("caixa de música, terceiro ato", night.state.box_with == me and hunt().act == 3)
	hush()
	await finale(true)
	check("a noite foi vencida", await until(func() -> bool: return launcher.run.campaign.phase == Campaign.Phase.DAWN, 1800))
	var end: Dictionary = launcher.run.campaign.state.endings.get(Guest.HOSPITAL, {})
	check("o fim foi guardado %s" % [end], end.get("who", "") == "dalva" and end.get("dalva", "") == "viva")
	await _porch("deliver")


## Chave geral, música, contar e procurar.
func finale(right: bool) -> void:
	hunt().played = 4
	night.state.score = 4
	night._share()
	var tubs: Night.Tubs = night.tubs
	await press("master", map.at("gallery", 2.0, 1.2, -2.2), tubs.master_at())
	check("o prédio inteiro apaga", night.state.lit.is_empty() and night.state.tubs.phase == "dark")
	await wind()
	await count()
	check("ele se escondeu", night.state.tubs.phase == "seek")
	check("banheiras no solo: %s" % [tubs.usable()], tubs.usable().size() == (3 if case.sluice_shut() else 4) and night.state.tubs.spot in tubs.usable())
	check("EMF e termômetro apontam", case.inv.creature_at.distance_to(tubs.center(night.state.tubs.spot)) < 1.2 and case.inv.points["tub_%d" % night.state.tubs.spot].celsius > 20.0)
	if right:
		await throw(night.state.tubs.spot)
		check("no solo, oito segundos", night.state.tubs.armed >= 0 and night.state.tubs.armed_left > 6.0)
		check("acabou", await until(func() -> bool: return night.state.over, 700))
		await steps(60)
		check("ele fica em pé na banheira", night.creature.visible)


func wind() -> void:
	var i: int = night.tubs.usable()[0]
	await press("wind", night.stage.to_world(night.tubs.beside(i)) + Vector3(0.3, 0.05, 0.1), night.tubs.center(i))
	check("a caixa toca e ele escuta", night.state.tubs.phase == "music" and night.sync.view.shown)
	await steps(440)


func count(gap := 36) -> void:
	var pipe: Vector3 = night.tubs.pipe_at()
	await stand(Vector3(pipe.x, _floor(pipe + Vector3(0, 0, -1.3), Map.LEVELS[0]), pipe.z - 1.3), pipe)
	for i in range(10):
		if case.target().get("do", "") != "tap":
			check("mira no cano (%s)" % [case.target()], false)
			return
		case._interact()
		await steps(gap)


func throw(i: int) -> void:
	await press("throw", map.at("gallery", 1.0 - i * 0.4, 1.2, -2.4), night.tubs.switch_at(i), str(i))


func _reach_all() -> bool:
	var stage := night.stage
	var lost := []
	for id in stage.graph.get_point_ids():
		if stage.graph.get_id_path(stage._nearest(stage.lair), id).is_empty():
			lost.append(stage.graph.get_point_position(id))
	for at: Vector3 in [stage.lair, stage.spot(1, 29, 5), stage.spot(2, 5, 15), stage.spot(0, 52, 5)]:
		if stage.to_stage(stage.to_world(at) + Vector3.UP * 0.05).distance_to(at) > 0.02:
			lost.append(at)
	if not lost.is_empty():
		print("isolados: ", lost)
	return lost.is_empty()


func _porch(fate: String) -> void:
	launcher.run._finish_scene()
	await steps(10)
	check("estão na porta", map.people.lia.visible and map.people.lia.global_position.distance_to(Map.DOOR_OUT) < 4.0)
	await stand(Map.DOOR_OUT + Vector3(0, 0.05, 0.6), map.people.lia.global_position + Vector3.UP * 1.1)
	check("pedem a decisão", await until(func() -> bool: return case.morning.waiting(), 3000))
	case.morning._choose(fate)
	await steps(30)
	check("a escolha fica", launcher.run.campaign.state.endings[Guest.HOSPITAL].get("fate", "") == fate)
	check("o barco leva as duas", await until(func() -> bool: return case.morning._sailing > 1.0 and case.morning._aboard.size() == 2, 3000) == (fate == "deliver"))
	launcher.run.campaign.leave_dawn()
	await steps(5)
	check("de volta à estrada", world.case == null and launcher.run.campaign.phase == Campaign.Phase.ROAD)
	check("todos de volta ao lugar", map.people.ivone.get_parent() == map.floors[2] and map.people.dalva.get_parent() == map.floors[2])
	world.guest_of(Guest.HOSPITAL)._news = 0.05
	check("a notícia no rádio", await until(func() -> bool: return launcher.run.radio.speaking, 60))


# --- as quatro rodadas ---

## Para quando ele para, até a rodada acabar.
func outlast() -> void:
	await until(func() -> bool: return hunt().playing(), 3000)
	var hole: Vector3 = Vector3.INF
	if hunt().step == Hunt.Step.HIDDEN:
		hole = night.stage.to_world(brain().at)
		case.local_hunter.lamp.visible = true
		await stand(Vector3(hole.x + 1.4, hole.y + 0.05, hole.z), hole)
	await until(func() -> bool: return not hunt().playing(), 2600)


func _part_quatro() -> void:
	launcher.study()
	await dusk()
	hush()
	night.state.power = true
	night.state.gate = true
	hunt().report(&"box")
	hush()
	night.state.box = "held"
	night.state.box_with = me
	night._share()
	check("placar vazio", night.tubs._marks.size() == 2 and not night.tubs._marks[0][0].visible)
	await press("master", map.at("gallery", 2.0, 1.2, -2.2), night.tubs.master_at())
	var i: int = night.tubs.usable()[0]
	var tricks := []
	for n in range(4):
		await press("wind", night.stage.to_world(night.tubs.beside(i)) + Vector3(0.3, 0.05, 0.1), night.tubs.center(i))
		check("cedo demais: ele vem jogar (%d)" % n, night.state.tubs.phase == "dark" and night.state.box_with == me and (hunt().called or hunt().playing()))
		if n == 1:
			# Preso no meio da contagem: a rodada não vale, e nada trava.
			await until(func() -> bool: return hunt().step == Hunt.Step.COUNT or hunt().step == Hunt.Step.HIDDEN, 2000)
			var one := prey()
			one.health = 20
			hunt()._on_struck(me)
			await steps(6)
			check("a rodada para", not hunt().playing() and hunt().played == 1)
			await until(func() -> bool: return hunt().captivity.ropes.has(me) and hunt().captivity.phase_of(me) == Captivity.Phase.MEMORY, 400)
			hunt().captivity._release(one, one.at, 100, false)
			await steps(6)
			hunt()._used.pop_back()
			await press("wind", night.stage.to_world(night.tubs.beside(i)) + Vector3(0.3, 0.05, 0.1), night.tubs.center(i))
		check("espera livre (%d)" % n, await until(func() -> bool: return hunt().playing(), 2400))
		tricks.append(hunt().trick)
		await outlast()
		check("valeu (%d)" % hunt().played, hunt().played == n + 1 and night.state.score == n + 1 and night.tubs._marks[0][n].visible)
	check("quatro diferentes %s" % [tricks], tricks[0] == &"" and tricks.size() == 4 and tricks[1] != tricks[2] and tricks[2] != tricks[3] and tricks[1] != tricks[3] and not &"" in tricks.slice(1))
	await until(func() -> bool: return not brain().busy(), 1800)
	await press("wind", night.stage.to_world(night.tubs.beside(i)) + Vector3(0.3, 0.05, 0.1), night.tubs.center(i))
	check("agora ele senta e escuta", night.state.tubs.phase == "music" and night.sync.view.shown)


# --- as rodadas ---

func _part_rodadas() -> void:
	launcher.study()
	await dusk()
	hush()
	await stand(map.inn(1, 20.0, 0.05, 10.0), map.inn(1, 5.0, 1.4, 10.0))
	# Parado durante a rodada inteira: não acha, e bate com raiva.
	wake()
	hunt()._begin_round(&"")
	check("ele chama", hunt().step == Hunt.Step.CALL)
	check("conta dez batidas", await until(func() -> bool: return hunt().step == Hunt.Step.COUNT, 400) and hunt()._beats.size() == 10)
	check("está ali, contando", night.sync.view.shown and night.sync.view.clip == &"count")
	check("para", await until(func() -> bool: return hunt().step == Hunt.Step.STOP, 1400))
	check("não acha quem está parado", await until(func() -> bool: return hunt().step == Hunt.Step.OFF, 1100) and hunt().round_log[-1].found == 0 and hunt()._tense)
	# Correr na contagem pode; andar na parada, não. No primeiro ato é só susto.
	hunt()._begin_round(&"")
	await until(func() -> bool: return hunt().step == Hunt.Step.COUNT, 400)
	await pace(Vector3(-2.5, 0, 0), 90)
	check("na contagem pode andar", hunt().step == Hunt.Step.COUNT)
	await until(func() -> bool: return hunt().step == Hunt.Step.STOP, 1400)
	await steps(70)
	await pace(Vector3(1.6, 0, 0), 60)
	check("acha quem anda", hunt().round_log[-1].found == me)
	check("ele aparece na cara (%.1f m)" % brain().at.distance_to(prey().at), night.sync.view.shown and brain().at.distance_to(prey().at) < 4.5)
	check("no primeiro ato não fere", case.health[me] == 100 and not brain().hunting())
	await steps(300)
	hush()
	# Virar devagar pode; depressa, não.
	for fast: bool in [false, true]:
		wake()
		brain().vanish()
		hunt()._begin_round(&"")
		await until(func() -> bool: return hunt().step == Hunt.Step.STOP, 1900)
		await steps(70)
		for i in range(60):
			case.local_hunter.rotation.y += (4.0 if fast else 0.8) / 60.0
			await physics_frame
		check("cabeça %s" % ("depressa: achou" if fast else "devagar: não achou"), (hunt().round_log[-1].found == me) == fast)
		await until(func() -> bool: return hunt().step == Hunt.Step.OFF, 1100)
		await steps(200)
	# Espia no meio da contagem.
	hunt()._advance(2)
	hush()
	wake()
	brain().vanish()
	hunt()._begin_round(&"peek")
	await until(func() -> bool: return hunt()._peek.x > 0.0 and hunt()._time > hunt()._peek.x, 1400)
	var step_then := hunt().step
	await pace(Vector3(-1.6, 0, 0), 45)
	check("quem anda na espiada é achado", step_then == Hunt.Step.COUNT and hunt().round_log[-1].found == me)
	check("no segundo ato ele vem (%s)" % [brain().state], brain().hunting() or not hunt()._entrance(prey()).is_finite())
	# Parado a tempo, ele fareja em volta e desiste.
	brain().vanish()
	brain().at = prey().at + Vector3(9, 0, 0)
	await steps(60)
	brain().hunt(me)
	await pace(Vector3(-0.8, 0, 0), 20)
	check("procura, sem achar", await until(func() -> bool: return brain().state == brain().State.SEARCH, 300))
	check("e desiste", await until(func() -> bool: return not brain().hunting(), 900) and case.health[me] == 100)
	brain().at = prey().at + Vector3(9, 0, 0)
	brain().hunt(me)
	var health: int = case.health[me]
	for i in range(420):
		await pace(Vector3(-3.0 if i % 120 < 60 else 3.0, 0, 0), 1)
	check("quem não para apanha (%d)" % case.health[me], case.health[me] < health)
	# Pula números.
	hush()
	wake()
	brain().vanish()
	hunt()._begin_round(&"skip")
	await until(func() -> bool: return hunt().step == Hunt.Step.COUNT, 400)
	check("de quatro vai a nove", hunt()._beats.size() == 6)
	hunt()._end_round(false)
	# Provoca.
	hunt()._begin_round(&"provoke")
	await until(func() -> bool: return hunt().step == Hunt.Step.STOP and hunt()._provoked, 2400)
	check("provoca de perto (%.1f m)" % brain().at.distance_to(prey().at), brain().at.distance_to(prey().at) < 1.5)
	await until(func() -> bool: return hunt().step == Hunt.Step.OFF, 1100)
	check("aguentou", hunt().round_log[-1].found == 0)
	# Troca de papel.
	hunt()._begin_round(&"swap")
	check("escondido num ralo", hunt().step == Hunt.Step.HIDDEN)
	var hole := night.stage.to_world(brain().at)
	case.local_hunter.lamp.visible = true
	await stand(Vector3(hole.x + 1.6, hole.y + 0.05, hole.z), hole)
	check("achá-lo o assusta", await until(func() -> bool: return hunt().step == Hunt.Step.OFF, 60) and hunt().round_log[-1].get("won", false))
	await _light_and_lures()


func _light_and_lures() -> void:
	hush()
	night.state.power = true
	night.state.lit = ["consultas", "servico"]
	night._share()
	brain().vanish()
	brain().at = night.stage.spot(1, 10.0, 10.0)
	await steps(4)
	check("foge da ala que acendeu", not night.stage.lit_at(brain().at))
	brain().vanish()
	await stand(map.inn(1, 20.0, 0.05, 10.0), map.inn(1, 5.0, 1.4, 10.0))
	brain().at = night.stage.spot(1, 29.0, 16.0) if false else night.stage.spot(0, 26.6, 18.9)
	brain().hunt(me)
	for i in range(500):
		if not brain().hunting():
			break
		await pace(Vector3(-0.8 if i % 120 < 60 else 0.8, 0, 0), 1)
	check("não entra na luz", not night.stage.lit_at(brain().at) and case.health[me] > 0)
	# O alto-falante, e a ala vazia que o engana uma vez.
	night._dalva_wait = 0.0
	await steps(3)
	check("Dalva dá boa noite", night._said.has("told_first"))
	await stand(map.inn(2, 20.0, 0.05, 10.0), map.inn(2, 5.0, 1.4, 10.0))
	await steps(5)
	night._dalva_wait = 0.0
	await steps(3)
	check("ala vazia engana", night.state.tricked and night._fooled > 0.0)
	# Tampa de panela.
	night.state.lit = []
	night._share()
	await steps(3)
	await press("lure", map.at("kitchen", 0.05, 0.05, 2.0), night.lure_at("pan"), "pan")
	check("tampa na mochila", case.inv.has_item(me, "pan"))
	hush()
	case.inv.request(&"drop", {"item": "pan"})
	var at := prey().at as Vector3
	check("toca e ele vem", await until(func() -> bool: return night.state.lures.get("pan", 0) == 1, 300) and night.stage.far(brain().at, at) < 14.0)
	check("gasta-se", await until(func() -> bool: return not case.inv.dropped.has("pan"), 800))
	check("não se pega outra", not night._offers().any(func(entry: Dictionary) -> bool: return entry.do == "lure" and entry.get("id", "") == "pan"))
	# Espingarda.
	case.inv.trunk.erase("shotgun")
	case.inv.give_item(me, "shotgun")
	await steps(3)
	hush()
	brain().vanish()
	await stand(map.inn(1, 20.0, 0.05, 10.0), map.inn(1, 5.0, 1.65, 10.0))
	brain().at = night.stage.spot(1, 13.0, 10.0)
	brain().show({"clip": &"stare", "seconds": 9.0, "face": Vector3.RIGHT, "sure": true, "hold": 9.0})
	case.kit = Night.SHOTGUN
	case.cooldown[me] = 0.0
	var shells: int = night.state.ammo[0]
	case._send_action(case.ACT_ATTACK)
	await steps(2)
	check("sal dói, gasta e se ouve", brain().state == brain().State.HURT and night.state.ammo[0] == shells - 1 and hunt().loud.has(me))
	case._select_kit(0)


# --- a captura ---

func capture() -> void:
	brain().vanish()
	hunt()._advance(3)
	hush()
	var one := prey()
	one.health = 20
	brain().at = one.at + Vector3(1, 0, 0)
	hunt()._on_struck(me)
	await steps(4)
	check("agarrado", case.local_hunter.captive == &"bound")


func _part_captura() -> void:
	await dusk()
	hush()
	await stand(map.inn(1, 20.0, 0.05, 10.0), map.inn(1, 5.0, 1.4, 10.0))
	var ropes := hunt().captivity as Captivity
	await capture()
	check("acorda no subsolo, de pé junto ao cano", await until(func() -> bool: return ropes.phase_of(me) == Captivity.Phase.MEMORY, 300))
	await steps(20)
	var spot := night.stage.to_stage(case.local_hunter.global_position)
	check("no lugar certo (%s)" % night.stage.room_name(spot), Stage.level_of(spot) == 0 and night.stage.room_name(spot) in Map.LAIRS and night.stage.room_name(spot) != case.lair)
	check("três nós, e ele em volta", night.rope().knots == 3 and night._shade.visible)
	check("[E] é o nó", case.target().get("do", "") == "knot")
	# Soltar com ele olhando custa.
	ropes.ropes[me].looking = true
	ropes.ropes[me].left = 5.0
	ropes.ropes[me].knots = 2
	var left: float = ropes.held[me].left
	case._interact()
	await steps(50)
	check("visto: um nó de volta, menos tempo", ropes.ropes[me].knots == 3 and ropes.held[me].left < left - 14.0)
	case._hold = {}
	var things: int = case.inv.bags[me].size()
	if things == 0:
		case.inv.trunk.erase("lighter")
		things = int(case.inv.give_item(me, "lighter"))
	check("tem o que perder", things > 0)
	for i in range(3):
		check("nó %d" % (i + 1), await until(func() -> bool: return ropes.ropes.has(me) and not ropes.ropes[me].looking and ropes.ropes[me].left > 1.6, 1500))
		case._interact()
		await steps(90)
	check("solto, ferido", case.local_hunter.captive == &"" and case.health[me] == 60)
	check("um item ficou com ele", case.inv.bags[me].size() == things - 1 and case.inv.dropped.size() == 1)
	check("e está no quarto", map.room_at(case.inv.dropped.values()[0]) == case.lair)
	await capture()
	check("a segunda perde a noite", await until(func() -> bool: return launcher.run.campaign.phase != Campaign.Phase.NIGHT, 600))
	await steps(5)
	check("livre e do lado de fora (%s, %s)" % [case.local_hunter.captive, case.local_hunter.global_position], not case.local_hunter.captive in [&"bound", &"gone"] and map.level_at(case.local_hunter.global_position) < 0)


# --- erros nas banheiras e Dalva ---

func _part_erros() -> void:
	launcher.study()
	await dusk()
	hush()
	night.state.power = true
	night.state.gate = true
	hunt().report(&"box")
	hush()
	night.state.box = "held"
	night.state.box_with = me
	night.state.panel = 1
	night.state.dalva_heard = []
	night._share()
	await finale(false)
	# Errar queima o fusível, dá choque em quem encosta e o solta.
	var spot: int = night.state.tubs.spot
	var wrong: int = night.tubs.usable().filter(func(i: int) -> bool: return i != spot)[0]
	await throw(wrong)
	await stand(night.stage.to_world(night.tubs.beside(wrong)) + Vector3(0, 0.05, 0), night.tubs.center(wrong))
	check("choque em quem encosta", await until(func() -> bool: return case.health[me] == 60, 600))
	check("queimou o fusível e ele persegue", night.state.panel == 0 and night.state.tubs.phase == "chase" and brain().hunting())
	check("depois aceita outra", await until(func() -> bool: return night.state.tubs.phase == "music", 2400))
	prey().health = 100
	# Mais fusíveis na casa de força.
	await press("fuses", map.at("power", -5.2, 0.35, 0.9), night.fuses_at())
	check("três na mão", night.state.fuse_in.get(me, 0) == 3)
	await press("fit", map.at("gallery", -1.9, 1.2, -2.4), night.tubs.sockets_at())
	check("três no quadro", night.state.panel == 3)
	await steps(300)
	await count()
	check("segunda procura", night.state.tubs.phase == "seek" and night.state.tubs.seeks == 2)
	check("Dalva entra e vai à certa", await until(func() -> bool: return night.state.dalva == "tub", 2400) and night._dalva.distance_to(night.tubs.beside(night.state.tubs.spot)) < 0.5)
	await steps(20)
	var her := night.dalva_at()
	await stand(Vector3(her.x + 1.2, her.y + 0.05, her.z + 0.2), her + Vector3.UP * 1.5)
	check("dá para falar com ela (%s)" % [case.target()], case.target().get("do", "") == "plea")
	check("com as provas certas %s" % [night.pleas_left()], "tape_room" in night.pleas_left() and "request" in night.pleas_left())
	await stand(Vector3(her.x + 1.2, her.y + 0.05, her.z + 0.2), her + Vector3.UP * 0.8)
	check("ou puxá-la (%s)" % [case.target()], case.target().get("do", "") == "pull")
	night._do("plea", "request")
	check("ela solta a borda", night.state.dalva == "out")
	check("e se afasta", await until(func() -> bool: return night._dalva.distance_to(night.stage.spot(0, 46.0, 9.2)) < 0.4, 900))
	# De novo na borda: ligar mata os dois.
	night.state.dalva = "tub"
	night._dalva = night.tubs.beside(night.state.tubs.spot)
	await throw(night.state.tubs.spot)
	check("ligar com ela ali", await until(func() -> bool: return night.state.over, 700) and night.state.dalva == "dead")
	check("vencida", await until(func() -> bool: return launcher.run.campaign.phase == Campaign.Phase.DAWN, 1800))
	check("Dalva morta no final", launcher.run.campaign.state.endings[Guest.HOSPITAL].dalva == "morta" and not map.people.dalva.visible)


# --- perder ---

func _part_perda() -> void:
	await _lose(1)
	check("manhã sem Ivone", not case.inv.talk.residents.has("ivone") and not map.people.ivone.visible)
	check("falam dela", case.inv.talk.residents.dalva.greeting == NightTexts.MORNINGS.dalva[0])
	check("famílias no galpão", map.people.lia.global_position.distance_to(Vector3(Map.BARN.x, map.people.lia.global_position.y, Map.BARN.y)) < 10.0)
	var lia: Vector3 = map.people.lia.global_position
	await stand(Vector3(lia.x + 1.6, _floor(lia + Vector3(1.6, 0, 0), lia.y), lia.z), lia + Vector3.UP * 1.45)
	check("dá para falar com Lia (%s)" % [case.target()], case.target().get("id", "") == "lia")
	await examine("ivone_hand", 1.3)
	await _lose(2)
	check("manhã sem Prates", not case.inv.talk.residents.has("prates"))
	await examine("confession", 1.3)
	await _lose(3)
	check("caso perdido", Guest.HOSPITAL in launcher.run.campaign.state.lost and world.case == null)
	launcher.run.campaign.state.call_case = Guest.HOSPITAL
	launcher.run.campaign.enter_case()
	await steps(5)
	launcher.run._finish_scene()
	await steps(5)
	case = world.case
	map = case.map
	check("só Amadeu %s" % [case.inv.talk.residents.keys()], case.inv.talk.residents.keys() == ["amadeu"])
	var amadeu: Vector3 = map.people.amadeu.global_position
	await stand(Vector3(amadeu.x - 1.6, _floor(amadeu + Vector3(-1.6, 0, 0), amadeu.y), amadeu.z), amadeu + Vector3.UP * 1.45)
	check("dá para falar com Amadeu (%s)" % [case.target()], case.target().get("id", "") == "amadeu")
	await dusk()
	check("ninguém atende, só a fita", night.state.prates == "gone" and night.state.dalva == "tape" and not map.people.dalva.visible)


func _lose(number: int) -> void:
	await dusk()
	hush()
	if number == 1:
		check("sem o quadro, nada pronto", night.state.panel == 0 and not night._chalk.visible and night.state.prates == "here" and night.state.ivone == "walk")
	if number == 2:
		check("a chave que estava na mão de Ivone", night.state.key and night.state.ivone == "gone")
	await stand(map.inn(1, 20.0, 0.05, 10.0), map.inn(1, 5.0, 1.4, 10.0))
	await steps(5)
	hunt().captivity.count = hunt().captivity.limit - 1
	await capture()
	check("noite perdida", await until(func() -> bool: return launcher.run.campaign.phase != Campaign.Phase.NIGHT, 900))
	await steps(5)
	launcher.run._finish_scene()
	await steps(60)
	if number < 3:
		check("outro dia", launcher.run.campaign.phase == Campaign.Phase.DAY and launcher.run.campaign.night == number + 1 and case.night == null)


# --- a noite inteira, com ele solto ---

## Um jogador de mentira: anda, para quando ele para, procura o quarto e termina. Mede o relógio.
func _part_ronda() -> void:
	if not "--sem-dia" in OS.get_cmdline_user_args():
		launcher.study()
	await dusk()
	hunt().rng.seed = 11 + dice
	var log := {"rounds": 0, "wounds": 0, "captures": 0, "acts": []}
	night.sync.event.connect(func(kind: StringName, _peer: int, value: int) -> void:
		if kind == &"act": log.acts.append([value, int(hunt().clock)])
		elif kind == &"wounded": log.wounds += 1
		elif kind == &"captured": log.captures += 1)
	var stage := night.stage
	var goals: Array = [stage.spot(1, 29.0, 3.0), stage.in_room("lobby", 0, 0), stage.in_room("power", 1.8, 1.0), "power", "servico", "consultas"]
	if not night.state.chalk:
		goals.append_array([stage.in_room("kitchen", 0, -2.0), stage.in_room("archive", 0, 0)])
	goals.append_array([stage.spot(0, 26.0, 12.3), "gate"])
	for id: String in (Map.LAIRS if not night.state.chalk else [case.lair]):
		if id != case.lair:
			goals.append_array([stage.in_room(id, 0, 0.6), "look"])
	var slow := "--devagar" in OS.get_cmdline_user_args()
	if slow:
		# Quem não conhece o prédio: abre todas as portas do térreo e do subsolo.
		for id: String in ["xray", "dressings", "lab", "archive", "phones", "chapel"]:
			goals.insert(goals.find("servico") + 1, "look")
			goals.insert(goals.find("servico") + 1, stage.in_room(id, 0, 0.4))
		for id: String in ["lockers", "linen", "laundry", "boiler", "cold", "baths"]:
			goals.append_array([stage.in_room(id, 0.6 if id != "baths" else 5.0, 0.6), "look"])
	goals.append_array([stage.in_room("store", 1.0, 1.0), "look", stage.in_room(case.lair, 0.0, 0.8), "box", "play", stage.in_room("gallery", 2.0, -2.0), "master"])
	case.local_hunter.global_position = map.inn(1, 29.0, 0.05, 1.3)
	if "--baixo" in OS.get_cmdline_user_args():
		# Só a segunda metade: a noite começa com a grade aberta.
		goals = goals.slice(goals.find("gate") + 1)
		night.state.power = true
		night.state.gate = true
		case.local_hunter.global_position = map.inn(0, 26.0, 0.05, 12.3)
	var way := PackedVector3Array()
	var wait := 0.0
	var start := Time.get_ticks_msec()
	var at := stage.to_stage(case.local_hunter.global_position)
	var stops := 0.0
	while not goals.is_empty():
		if Time.get_ticks_msec() - start > 125000 or case.night == null:
			break
		await physics_frame
		if case.night == null:
			break
		if case.local_hunter.captive != &"":
			var rope: Dictionary = night.rope()
			if not rope.is_empty() and not rope.looking and case._hold.is_empty() and hunt().captivity.ropes.has(me) and hunt().captivity.ropes[me].left > 1.7:
				case._interact()
			at = stage.to_stage(case.local_hunter.global_position)
			way.clear()
			continue
		var still: bool = hunt().step == Hunt.Step.STOP or hunt().step == Hunt.Step.COUNT and hunt()._peek.x > 0.0 and hunt()._time > hunt()._peek.x - 0.3 and hunt()._time < hunt()._peek.y or brain().hunting()
		if still:
			stops += 1.0 / 60.0
			continue
		if wait > 0.0:
			wait -= 1.0 / 60.0
			continue
		var goal: Variant = goals[0]
		if goal is String:
			if goal == "play" and hunt().played < Hunt.LEAST:
				# A caixa chama a próxima rodada.
				hunt().called = true
				wait = 2.0
				continue
			match goal:
				"power": night._do("start", "")
				"servico", "consultas": night._do("flip", goal)
				"gate":
					night._do("key", "")
					night._do("unlock" if night.state.key else "cut", "0")
				"box": night._do("box", "")
				"master": night._do("master", "")
			goals.remove_at(0)
			# Quem joga olha em volta, lê, hesita.
			wait = {"look": 14.0, "gate": 8.0}.get(goal, 5.0)
			continue
		if way.is_empty():
			way = stage.path(at, goal)
		var before := at
		at = stage.step(at, way[0], ((1.8 if slow else 2.0) if stage.depth(at) > 0.3 else (2.4 if slow else 3.2)) / 60.0)
		if at.distance_to(way[0]) < 0.15:
			way.remove_at(0)
			if way.is_empty():
				goals.remove_at(0)
				wait = 3.0
			elif hunt().rng.randf() < 0.3:
				wait = 2.5
		var to := at - before
		if to.length() < 1.0 and to.length() > 0.001:
			case.local_hunter.rotation.y = lerp_angle(case.local_hunter.rotation.y, atan2(-to.x, -to.z), 0.1)
		case.local_hunter.global_position = stage.to_world(at) + Vector3.UP * 0.03
		case.local_hunter.velocity = Vector3.ZERO
	var reached := goals.is_empty()
	var clock: float = hunt().clock
	log.rounds = hunt().rounds
	print("levou %d s" % ((Time.get_ticks_msec() - start) / 1000))
	print("ronda: %.1f min até a chave geral, parado %.0f s, ato %d, %d rodadas %s" % [clock / 60.0, stops, hunt().act, hunt().rounds, hunt().round_log.map(func(one: Dictionary) -> String: return "%d:%s%s" % [int(one.at), one.trick, "!" if one.found else ""])])
	print("sustos: ", hunt().scares.log_lines.map(func(line: Dictionary) -> String: return "%d:%s%s" % [int(line.at), line.id, "*" if line.seen else ""]))
	print("ronda: ", log)
	check("chegou ao fim ou perdeu", reached or case.night == null)
	check("houve rodadas", log.rounds >= 1)


# --- dupla ---

func _duo() -> void:
	launcher.study()
	await dusk()
	hush()
	var other: int = case.peer_ids[1]
	check("dois na noite, seis banheiras", hunt().hunters.size() == 2 and night.tubs.usable().size() == 6)
	check("o parceiro liga o gerador", await until(func() -> bool: return night.state.power, 2400))
	# O parceiro é preso; você o acha.
	var one: Dictionary = night.sync._prey(other)
	hunt().report(&"box")
	hush()
	one.health = 20
	brain().vanish()
	brain().at = one.at + Vector3(1, 0, 0)
	hunt()._on_struck(other)
	check("o parceiro acorda preso", await until(func() -> bool: return hunt().captivity.phase_of(other) == Captivity.Phase.MEMORY, 900))
	check("cinco nós", hunt().captivity.ropes[other].knots == 5)
	check("o parceiro solta um sozinho", await until(func() -> bool: return hunt().captivity.ropes[other].knots == 4, 3000))
	var spot := night.stage.to_world(hunt().captivity.held[other].body)
	check("o corpo dele está lá", case.hunters[other].visible and case.hunters[other].global_position.distance_to(spot) < 1.0)
	var way: Vector3 = hunt().captivity.facing(hunt().captivity.held[other].body)
	await stand(spot + way * 1.3 + Vector3.UP * 0.05, spot + Vector3.UP * 1.1)
	check("mira no parceiro (%s)" % [case.target()], case.target().get("do", "") == "rescue")
	case._interact()
	check("resgatado, inteiro", await until(func() -> bool: return not hunt().captivity.held.has(other), 500) and one.health == 100)
	# Última rodada: o parceiro conta e diz qual; você liga.
	night.state.gate = true
	night.state.box = "held"
	night.state.box_with = me
	hunt().played = 4
	night.state.score = 4
	hush()
	night._share()
	await press("master", map.at("gallery", 2.0, 1.2, -2.2), night.tubs.master_at())
	await press("wind", night.stage.to_world(night.tubs.beside(0)) + Vector3(0.3, 0.05, 0.1), night.tubs.center(0))
	check("o parceiro conta até dez", await until(func() -> bool: return night.state.tubs.phase == "seek", 4000))
	await steps(60)
	await throw(night.state.tubs.spot)
	check("em dupla é na hora", await until(func() -> bool: return night.state.over, 120))
	check("vencida", await until(func() -> bool: return launcher.run.campaign.phase == Campaign.Phase.DAWN, 2400))
	await steps(60)
	launcher.run._finish_scene()
	await stand(Map.DOOR_OUT + Vector3(0, 0.05, 0.6), map.people.lia.global_position + Vector3.UP * 1.1)
	check("o parceiro decide", await until(func() -> bool: return case.morning._answered, 4500))
	await steps(60)


func _guest() -> void:
	check("vê a noite", await until(func() -> bool: return world.case != null and world.case.night != null and world.case.night.state.panel == 3, 9000))
	case = world.case
	map = case.map
	night = case.night
	await until(func() -> bool: return launcher.run.scene == null, 1200)
	await steps(30)
	check("mesma mesa", night._chalk.visible and map.gates.visible and night.state.prates == "phone")
	await press("start", map.at("power", 1.8, 0.35, 0.6), map.at("power", 1.8, 1.2, 1.7))
	check("a luz chega aqui", await until(func() -> bool: return night.state.power and map.lamps.servico[0].visible, 300))
	check("preso", await until(func() -> bool: return case.local_hunter.captive == &"bound" and night.sync.view.held.has(me) and night.sync.view.held[me][0] == Captivity.Phase.MEMORY, 3000))
	await steps(30)
	check("vê ele em volta e o nó (%s)" % [case.target()], night._shade.visible and case.target().get("do", "") == "knot")
	for i in range(8):
		await until(func() -> bool: return not night.rope().get("looking", true), 900)
		if night.rope().get("knots", 0) < 5:
			break
		case._interact()
		await steps(110)
	check("um nó a menos", night.rope().get("knots", 5) < 5 or case.local_hunter.captive == &"")
	check("solto", await until(func() -> bool: return case.local_hunter.captive == &"", 3000))
	check("vê ele escutar a caixa", await until(func() -> bool: return night.state.tubs.phase == "music" and night.creature.visible, 3000))
	await steps(480)
	await count(40)
	check("contou", await until(func() -> bool: return night.state.tubs.phase in ["seek", "won"], 300))
	check("vê o fim", await until(func() -> bool: return night == null or not is_instance_valid(night) or night.state.over, 3000))
	check("amanhece", await until(func() -> bool: return launcher.run.campaign.phase == Campaign.Phase.DAWN, 3000))
	check("decide", await until(func() -> bool: return case.morning.waiting(), 5000))
	case.morning._choose.rpc_id(1, "keep")
	# O anfitrião fecha a sala logo depois.
	await steps(20)
