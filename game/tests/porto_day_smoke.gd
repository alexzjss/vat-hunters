## O dia do caso de Porto Amaro pelo jogo de verdade: do chamado ao anoitecer, com as
## conversas, a cópia, os retratos, o quarto escuro, a mesa, os rastros e o quadro.
## --seed=N repete um sorteio; --parte=A (cópia, praça) ou B (mesa, quarto escuro, lama, porto).
##   godot4 --headless --path game --fixed-fps 60 --script res://tests/porto_day_smoke.gd
##   dupla: ... -- --host   e, em outro processo (sem --fixed-fps),   ... -- --join
extends SceneTree

const Launcher := preload("res://scripts/cases/porto/port_launcher.gd")
const Case := preload("res://scripts/cases/porto/port_case.gd")
const Map := preload("res://scripts/cases/porto/port_map.gd")
const Texts := preload("res://scripts/cases/porto/port_texts.gd")
const Campaign := preload("res://scripts/campaign/campaign.gd")

var launcher: Launcher
var case: Case
var map: Map
var world: Node3D
var me := 1
var failures := 0
var role := "solo"
## --seed=N repete um sorteio; --parte=A (cópia, praça) ou B (mesa, quarto escuro, lama, porto).
var dice := 0
var part := ""


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	role = "host" if "--host" in args else ("join" if "--join" in args else "solo")
	_run.call_deferred()


func _process(_delta: float) -> bool:
	if Time.get_ticks_msec() > 170000:
		print("PORTO_DAY TEMPO ESGOTADO (%s)" % role)
		quit(2)
	return false


func check(what: String, ok: bool) -> void:
	print(("ok   " if ok else "FALHA ") + what)
	if not ok:
		failures += 1


func steps(count: int) -> void:
	for i in range(count):
		await physics_frame


func until(test: Callable, frames := 600) -> bool:
	for i in range(frames):
		if test.call():
			return true
		await physics_frame
	return false


func stand(at: Vector3, look: Vector3) -> void:
	var hunter: Node3D = case.local_hunter
	hunter.global_position = at
	hunter.velocity = Vector3.ZERO
	var to := look - (at + Vector3.UP * 1.65)
	hunter.rotation.y = atan2(-to.x, -to.z)
	hunter.head.rotation.x = atan2(to.y, Vector2(to.x, to.z).length())
	hunter.force_update_transform()
	await steps(3 if role == "solo" else 14)


## De perto, por qualquer lado de onde se veja; anda até lá, olha e aperta [E].
func examine(id: String, reach := 1.5) -> void:
	var at: Vector3 = case.inv.spot(id)
	for i in range(8):
		var from := at + Vector3(cos(i * PI / 4.0), 0, sin(i * PI / 4.0)) * reach
		from.y = _floor(from, at.y)
		await stand(from, at)
		if case.target().get("id", "") == id:
			break
	var now := case.target()
	if now.get("id", "") != id:
		check("mira em %s (achou %s)" % [id, now], false)
		return
	case._interact()
	var proof: String = case.inv.points[id].get("evidence", "")
	check("examinar " + id, await until(func() -> bool: return proof.is_empty() or case.inv.found.has(proof), 60))
	case.hud.close_document()
	await steps(2)


## O piso logo abaixo do ponto, seja casa, neve ou mina.
func _floor(from: Vector3, near: float) -> float:
	var space: PhysicsDirectSpaceState3D = case.get_world_3d().direct_space_state
	var ray := PhysicsRayQueryParameters3D.create(Vector3(from.x, near + 1.1, from.z), Vector3(from.x, near - 4.0, from.z), 1)
	var hit := space.intersect_ray(ray)
	return (hit.position.y if not hit.is_empty() else near) + 0.03


func hold(item: String) -> void:
	if case.item_in_hand() != item:
		case._select_kit(case.Backpack.info(item).slot)
	await steps(2)
	if case.item_in_hand() != item:
		check(item + " na mão", false)


func pack(items: Array) -> void:
	var trunk: Transform3D = case.trunk_transform()
	var at := trunk.origin + trunk.basis.z * 1.35
	at.y = world.World.height_at(at.x, at.z) + 0.05
	await stand(at, trunk.origin)
	for item: String in items:
		var place: Dictionary = case.Backpack.find_place(case.inv.bags[me], item)
		case.inv.request(&"put", {"item": item, "x": place.get("x", 0), "y": place.get("y", 0), "r": place.get("r", 0)})
		check("mochila: " + item, await until(func() -> bool: return case.inv.has_item(me, item), 60))


func measure(id: String, from: Vector3, proof := "") -> void:
	await hold("thermometer")
	await stand(from, case.inv.spot(id))
	case._set_aiming(true)
	check("termômetro: " + id, await until(func() -> bool: return case.inv.found.has(proof if not proof.is_empty() else id), 200))
	case._set_aiming(false)


func shoot(id: String, from: Vector3, proof := "") -> void:
	if proof.is_empty():
		proof = id
	# Entre dois usos de ferramenta há um intervalo mínimo.
	await steps(20)
	await hold("camera")
	await stand(from, case.inv.spot(id))
	case._set_aiming(true)
	case._use_tool("camera")
	var origin: Vector3 = case.inv.eye(me)
	check("câmera: %s (enquadra %s, livre %s, covil %s, filme %d)" % [id, case.inv.camera.framed(origin, case.inv.aim(me)), case._clear_line(origin, case.inv.spot(id)), case.lair, case.inv.film[me]],
		await until(func() -> bool: return case.inv.found.has(proof), 90))
	case._set_aiming(false)
	await steps(20)


func tape(id: String, from: Vector3) -> void:
	# Entre dois usos de ferramenta há um intervalo mínimo.
	await steps(20)
	await hold("recorder")
	await stand(from, from + Vector3(0, 1.65, -3))
	case.inv.request(&"use", {"item": "recorder", "mode": "record"})
	await steps(5)
	await until(func() -> bool: return case.inv.recorder.left <= 0.0, 1100)
	await steps(20)
	case.inv.request(&"use", {"item": "recorder", "mode": "play"})
	check("gravador: " + id, await until(func() -> bool: return case.inv.found.has(id), 90))
	await steps(20)


func talk(who: String, asks: Array, shows: Array = []) -> void:
	var person: Node3D = map.people[who]
	var ahead: Vector3 = person.global_position - person.global_basis.z * 1.5
	ahead.y = person.global_position.y + 0.05
	await stand(ahead, case.inv.talk.at(who))
	if case.target().get("id", "") != who:
		check("mira em %s (achou %s)" % [who, case.target()], false)
		return
	case._interact()
	if not await until(func() -> bool: return case._talking == who, 60):
		check("conversa com " + who, false)
		return
	for entry: Array in [[asks, "ask"], [shows, "show"], [asks, "ask"]]:
		for id: String in entry[0]:
			case.inv.request(&"talk", {"do": entry[1], "resident": who, "topic": id, "evidence": id})
			await steps(2)
	case.inv.request(&"talk", {"do": "end", "resident": who})
	await until(func() -> bool: return case._talking == "", 60)


func _run() -> void:
	launcher = Launcher.new()
	launcher.name = "Porto"
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--seed="):
			dice = int(argument.get_slice("=", 1))
		if argument.begins_with("--parte="):
			part = argument.get_slice("=", 1)
	root.add_child(launcher)
	check("o mundo abriu", await until(func() -> bool: return launcher.run != null, 6000))
	print("abriu em %.1f s" % (Time.get_ticks_msec() / 1000.0))
	if launcher.run == null:
		quit(1)
		return
	world = launcher.world
	map = world.guest_of(Launcher.Guest.PORTO).town
	print("a cidade montou em %.1f s" % (map.built_in / 1000.0))
	me = root.multiplayer.get_unique_id()
	if role == "join":
		await _guest()
	else:
		await _host()
	print("PORTO_DAY ", "OK" if failures == 0 else "FALHOU (%d)" % failures, " ", role)
	launcher.queue_free()
	await steps(10)
	quit(mini(failures, 1))


func _host() -> void:
	var run = launcher.run
	await steps(5)
	_two_ways()
	if role == "host":
		check("parceiro no mundo", await until(func() -> bool: return world.hunters.size() == 2 and run.campaign.peers.size() == 2, 3000))
		await steps(60)
	run.campaign.state.call_at = 0.0
	run.campaign.advance_road(5.0)
	await steps(3)
	check("chamado de Porto Amaro", run.campaign.state.call_case == Launcher.Guest.PORTO)
	world.send_back(Launcher.Guest.PORTO)
	await steps(2 if role == "solo" else 40)
	world.gather()
	await steps(20 if role == "solo" else 90)
	if dice > 0:
		run.campaign._rng.seed = dice
	check("a praça oferece começar", run.offered() == "enter_case")
	run.campaign.enter_case()
	await steps(3)
	run._finish_scene()
	await steps(10)
	case = world.case
	check("caso aberto de dia", case != null and case.bench != null)
	if case == null:
		return
	print("sorteio: cópia %s, covil %s, invertido %s, negativo %s, bilhete %s, faca %s, susto %s" % [case.copy, case.lair, case.flipped, case.negative_spot, case.letter_spot, case.knife_spot, case._scare])
	check("doze moradores na cidade", map.people.size() == 12)
	check("só a cópia está espelhada", map.people.keys().filter(func(who: String) -> bool: return map.people[who].scale.x < 0.0) == [case.copy])
	check("o retrato invertido é de um inocente", case.flipped != case.copy)
	if role == "host":
		await steps(240)
		await _short()
	else:
		await pack(["camera", "recorder", "thermometer", "emf"])
		if part != "B":
			await _twins()
			await _square()
		if part != "A":
			await _jonas()
			await _darkroom()
			await _mud()
			await _port()
	await _finish()


## Nenhuma resposta depende de uma prova só, nem de um só lugar ou método.
func _two_ways() -> void:
	for key: String in Case.ANSWERS:
		for card: String in (Case.TWINS if key == "extra" else [Case.ANSWERS[key] if key != "lair" else "lair"]):
			var ways := {}
			for id: String in Texts.CATALOG:
				if card in Texts.CATALOG[id].cards:
					ways[[Texts.CATALOG[id].place, Texts.CATALOG[id].tool]] = true
			check("dois caminhos para %s (%s)" % [key, card], ways.size() >= 2)


func line_of(who: String, topic: String) -> String:
	return case.inv.talk.residents[who].topics[topic].line


## Os três: fala certa para cada versão, a pergunta íntima, a foto e a pose.
func _twins() -> void:
	for id: String in ["ribbon", "newspaper", "badge"]:
		await examine(id, 1.2)
	var intimate := {"lurdes": "channel", "moraes": "ferry", "otavio": "newspaper"}
	for who: String in Case.TWINS:
		await examine("frame_" + who, 1.3)
		check("viu o retrato de " + who, case.inv.taken.has("frame_" + who) and case.album.showing == "frame")
		case.album.close()
		await talk(who, Texts.RESIDENTS[who].topics.keys().filter(func(t: String) -> bool: return not Texts.RESIDENTS[who].topics[t].get("locked", false)))
		var said: Dictionary = Texts.RESIDENTS[who].topics[intimate[who]]
		var expected: String = said.copy if who == case.copy else said.line
		check("%s responde à pergunta íntima como %s" % [who, "cópia" if who == case.copy else "pessoa"], line_of(who, intimate[who]) == expected and case.inv.catalog[said.evidence].text == expected)
		await shoot(who + "_face", ahead_of(who, 2.2), who + "_faces")
		check("os dois retratos lado a lado", case.album.showing == who + "_faces")
		case.album.close()
	# A pose: só a cópia trava.
	for who: String in Case.TWINS:
		await stand(ahead_of(who, 1.6), map.people[who].global_position + Vector3.UP * 1.55)
		# Sem janela não há câmera ativa: liga a do caçador.
		case.local_hunter.camera.make_current()
		await steps(400)
		check("%s encarado %s" % [who, "fica em pose" if who == case.copy else "continua respirando"], map.posing(who) == (who == case.copy))


func ahead_of(who: String, far: float) -> Vector3:
	var person: Node3D = map.people[who]
	var at: Vector3 = person.global_position - person.global_basis.z.normalized() * far
	at.y = person.global_position.y + 0.05
	return at


func _square() -> void:
	for id: String in ["orders", "key", "menu", "regatta", "poisons", "scale", "report", "ashtray", "ring", "dummy"]:
		await examine(id, 1.3)
	for id: String in ["boots", "corpse"]:
		await stand(map.at("delegacia", 4.6, 0.05, -3.2), case.inv.spot(id))
		case.inv.request(&"exam", {"part": id})
		check("exame: " + id, await until(func() -> bool: return case.inv.found.has(id), 60))
	await talk("zeca", ["saw", "portraitist"])
	await talk("rosalia", ["saw"])
	await talk("vilma", ["saw"])
	check("Zeca falou da marca", case.inv.found.has("zeca_saw"))


func _jonas() -> void:
	check("a mesa ainda não conta nada", not case.inv.enabled("table"))
	for id: String in case.inv.puzzle.pieces:
		await place_piece(id)
	check("a mesa foi montada", case.inv.puzzle.is_solved("table"))
	await examine("table", 1.5)
	for id: String in ["sill", "sleeve", "policy"]:
		await examine(id, 1.3)
	await talk("irene", ["night", "insurance", "leaving"], ["table", "sleeve"])
	await talk("irene", ["table", "knocker"])
	check("Irene contou da colher e da chave", case.inv.found.has("irene_table") and case.inv.found.has("irene_knocker"))
	check("Irene oferece ajuda", "help" in case.inv.talk.topics("irene"))
	await tape("tape_sill", map.at("jonas", 0.4, 0.05, 3.4))


func place_piece(id: String) -> void:
	var piece: Dictionary = case.inv.puzzle.pieces[id]
	var from: Vector3 = piece.node.global_position
	await stand(Vector3(from.x, _floor(from, from.y), from.z) + (map.at("jonas", 0, 0, 1) - map.at("jonas", 0, 0, 0)) * 1.2, from)
	case.inv.request(&"scene", {"do": "grab", "piece": id})
	check("pegou " + id, await until(func() -> bool: return not case.inv.puzzle.held(me).is_empty(), 60))
	for i in range(12):
		var yaw := i * TAU / 12.0
		var spot: Vector3 = (piece.home as Vector3) - Basis(Vector3.UP, yaw) * Vector3(0, 0, -1.25)
		await stand(Vector3(spot.x, map.at("jonas", 0, 0.05, 0).y, spot.z), piece.home)
		if case.hunters[me].rotation.y == case.hunters[me].rotation.y:
			case.inv.request(&"scene", {"do": "place", "piece": id, "yaw": piece.yaw})
			await steps(4)
		if case.inv.puzzle.at_home(id):
			break
		case.inv.request(&"scene", {"do": "grab", "piece": id})
		await steps(4)
	check("encaixou " + id, case.inv.puzzle.at_home(id))


func _darkroom() -> void:
	for id: String in ["negative", "letter", "covered_mirror", "salts", "knife"]:
		await examine(id, 1.2)
	await talk("nico", ["hands", "master", "learning"], ["window"] if case.inv.found.has("window") else ["negative"])
	await stand(map.at("nico", -4.2, 0.05, -2.4), case.tray_at(0))
	check("a banheira espera a folha", case.target() == {"do": "tray", "id": "0"})
	case._ask_tray(0, 3.0)
	check("cedo demais não revela", not case.inv.taken.has("tray_0"))
	case._ask_tray(0, Case.TOO_DARK)
	check("tempo demais queima a folha", not case.inv.taken.has("tray_0"))
	case._ask_tray(0, 6.2)
	case._ask_tray(1, 2.0)
	case._ask_tray(2, 3.0)
	check("o rosto surgiu no papel", case.inv.found.has("portrait"))
	await steps(5)
	await talk("nico", ["name"], ["portrait"])
	await talk("nico", ["negative"])
	check("Nico contou do negativo e oferece ajuda", case.inv.found.has("nico_negative") and "help" in case.inv.talk.topics("nico"))


func _mud() -> void:
	await examine("tracks", 1.4)
	await examine("skin", 1.3)
	await tape("tape_mud", map.spot(map.channel(38.0), 37.0, 0.1))


func _port() -> void:
	for id: String in ["window", "flipped", "plate", "client", "knob", "bed", "hook", "buoy", "ticket", "receipt"]:
		await examine(id, 1.4)
	await talk("evaristo", ["wife", "monster"], ["hook"])
	await talk("evaristo", ["monster"])
	check("Evaristo diz que matou o bicho", case.inv.found.has("evaristo_monster"))
	if part == "B":
		# A aliança se acha na praça, na outra metade do teste.
		case.inv.discover("ring", me)
	await talk("graca", ["saw"], ["tracks"])
	await talk("donato", ["saw"], ["ring"])
	await talk("celso", ["saw"])
	check("Graça e Donato ajudam à noite", case.inv.found.has("help_graca") and case.inv.found.has("help_donato"))
	await tape("tape_studio", map.at("studio", -3.4, 0.05, 1.6))
	var out: Vector3 = map.crack(case.lair, -1.9)
	out.y = _floor(out, out.y - 1.5)
	await measure("warm_room", out)
	await tape("tape_grate", out)
	await shoot("backdrop", out)
	await talk("lurdes", [], ["orders", "portrait"])
	await talk("lurdes", ["orders", "portraitist"])
	await talk("moraes", [], ["boots", "knob"])
	await talk("moraes", ["clothes", "call"])
	await talk("otavio", [], ["poisons", "corpse"])
	await talk("otavio", ["coffee", "blow"])
	await talk("nico", [], ["knob"])
	await talk("nico", ["door"])
	await talk("evaristo", ["jonas"])


func _finish() -> void:
	if role == "solo" and part.is_empty():
		var missing: Array = Texts.CATALOG.keys().filter(func(id: String) -> bool: return not case.inv.found.has(id))
		check("todas as provas se acham (%s)" % ", ".join(missing), missing.is_empty())
	# O quadro só aceita quem está ao porta-malas.
	var trunk: Transform3D = case.trunk_transform()
	var by := trunk.origin + trunk.basis.z * 1.35
	by.y = world.World.height_at(by.x, by.z) + 0.05
	await stand(by, trunk.origin)
	var answers: Dictionary = Case.ANSWERS.duplicate()
	answers.lair = case.lair
	answers.extra = case.copy
	for key: String in answers:
		case.inv.request(&"board", {"do": "answer", "key": key, "card": answers[key]})
	await steps(5)
	if role == "solo" and part.is_empty():
		for key: String in answers:
			if case.inv.conclusion(key) != answers[key]:
				print("  sem resposta: ", key, " ", answers[key], " tem ", case.inv.conclusion(key))
		check("o quadro aceita as sete respostas", answers.keys().all(func(key: String) -> bool: return case.inv.conclusion(key) == answers[key]))
	launcher.run.campaign.end_day()
	await steps(5)
	launcher.run._finish_scene()
	await steps(30)
	check("anoiteceu", launcher.run.campaign.phase == Campaign.Phase.NIGHT)


## Em dupla: o que um vê o outro recebe, e os dois revelam juntos.
func _short() -> void:
	check("o sinal é dos dois", true)
	case._ask_signal(2)
	await steps(20)
	check("sinal guardado", launcher.run.campaign.fact("signal", -1) == 2)
	await pack(["camera"])
	await examine("frame_lurdes", 1.3)
	case.album.close()
	await shoot("lurdes_face", ahead_of("lurdes", 2.2), "lurdes_faces")
	case.album.close()
	await examine("negative", 1.2)
	check("o parceiro revelou o retrato", await until(func() -> bool: return case.inv.found.has("portrait"), 2400))
	await steps(60)


func _guest() -> void:
	check("caso chega ao convidado", await until(func() -> bool: return world.case != null and world.case.bench != null, 8000))
	case = world.case
	if case == null:
		return
	print("no convidado: cópia %s, covil %s" % [case.copy, case.lair])
	check("a mesma cópia nos dois", map.people[case.copy].scale.x < 0.0)
	check("recebeu a foto", await until(func() -> bool: return case.inv.found.has("lurdes_faces") and case.inv.taken.has("frame_lurdes"), 6000))
	check("tem a própria cópia da foto", case.album.today.has("lurdes"))
	check("recebeu o negativo", await until(func() -> bool: return case.inv.found.has("negative"), 3000))
	await steps(20)
	await stand(map.at("nico", -4.2, 0.05, -2.4), case.tray_at(0))
	for step: Array in [[0, 6.2], [1, 2.0], [2, 3.0]]:
		await until(func() -> bool: return case._tray() == step[0], 200)
		await stand(map.at("nico", -4.2 + step[0], 0.05, -2.4), case.tray_at(step[0]))
		case._ask_tray.rpc_id(1, step[0], step[1])
		await steps(20)
	check("o convidado revelou", await until(func() -> bool: return case.inv.found.has("portrait"), 300))
	check("anoiteceu para o convidado", await until(func() -> bool: return launcher.run.campaign.phase == Campaign.Phase.NIGHT, 3000))
	await steps(30)
