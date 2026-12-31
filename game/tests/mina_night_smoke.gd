## A noite da Mina do Corvo pelo jogo de verdade. Partes independentes, para rodar juntas:
##   godot4 --headless --path game --fixed-fps 60 --script res://tests/mina_night_smoke.gd -- --cacada
##   ... -- --iscas    Davi, carne, Nora e caçador como isca; erros de armadilha; armas
##   ... -- --perda    três noites perdidas, as manhãs, a derrota e a segunda tentativa
##   ... -- --ronda    alguém anda pelo acampamento e pela mina, e ele age sozinho
##   dupla, sem --fixed-fps: ... -- --host   e, em outro processo,   ... -- --join
extends "res://tests/mina_day_smoke.gd"

const Night := preload("res://scripts/cases/mina/mine_night.gd")
const Stage := preload("res://scripts/cases/mina/mine_stage.gd")
const NightTexts := preload("res://scripts/cases/mina/mine_night_texts.gd")
const Guest := preload("res://scripts/cases/mina/mine_guest.gd")

var part := "cacada"
var night: Night


func _run() -> void:
	for argument in OS.get_cmdline_user_args():
		if argument in ["--cacada", "--iscas", "--perda", "--ronda"]:
			part = argument.trim_prefix("--")
	launcher = Launcher.new()
	launcher.name = "Mina"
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
	print("MINA_NIGHT ", "OK" if failures == 0 else "FALHOU (%d)" % failures, " ", role, " ", part)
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


## Nada de sustos nem investidas enquanto se testa outra coisa.
func hush() -> void:
	night.hunt.hunt_wait = 1e9
	night.hunt.scares.silence_left = 1e9
	night.hunt._davi_wait = 1e9


func press(what: String, from: Vector3, look: Vector3, id := "") -> void:
	await stand(Vector3(from.x, _floor(from, from.y), from.z), look)
	var now := case.target()
	if now.get("do", "") != what or (id != "" and now.get("id", "") != id):
		check("mira: %s %s (achou %s, em %s, vê %s)" % [what, id, now, case.local_hunter.global_position - map.global_position, look - map.global_position], false)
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


func mine(x: float, d: float, lift := 0.0) -> Vector3:
	return night.stage.to_world(night.stage.mine(x, d)) + Vector3.UP * lift


func brain() -> Night.MineBrain:
	return night.hunt.brain


## A armadilha pronta, sem os passos.
func rig(soak := 2) -> void:
	night.hunt._advance(3)
	night.state.charges = [true, true, true]
	night.state.soak = soak
	night.state.wire = 2
	night._share()


func shell(slot: int, at: Vector3, ahead: Vector3) -> void:
	await stand(night.stage.to_world(at) + Vector3.UP * 0.05, night.stage.to_world(ahead) + Vector3.UP * 1.5)
	case.kit = slot
	case.cooldown[me] = 0.0
	case._send_action(case.ACT_ATTACK)
	await steps(2)


# --- a caçada inteira, sozinho ---

func _part_cacada() -> void:
	launcher.study()
	await dusk()
	hush()
	var stage: Stage = night.stage
	check("dá para mirar nele de todo canto da mina", _reach_all())
	check("paiol aberto por Baltazar, gasolina na boca, corda no respiro, Davi vigiado", night.state.paiol and night.state.mouth == 2 and night.state.rope and night.state.davi == "locked")
	check("a turma está trancada", not map.people.beto.visible)
	await grab_items(["lighter", "shotgun", "flares"])
	check("carga da noite", case.loadout[me].has(Night.SHOTGUN) and case.loadout[me].has(Night.FLARE))
	# Paiol.
	night.hunt.act_clock = 200.0
	var paiol := map.at("paiol", 0.0, 1.0, 2.1)
	var before := map.at("paiol", 0.0, 0.1, 3.6)
	await press("dyn", before, paiol + Vector3(-0.3, 0, 0))
	await steps(5)
	check("três bananas e a pistola (%s, ato %d, %s)" % [night.state.carry, night.hunt.act, case.inv.bags[me]], night.has(me, "dyn") == 3 and night.state.gun and (case.inv.has_item(me, "flaregun") or case.inv.trunk.has("flaregun")) and night.hunt.act == 2)
	hush()
	night.hunt.act_clock = 200.0
	await press("reel", before, paiol + Vector3(0.45, -0.3, 0))
	check("o fio", night.has(me, "reel") == 1)
	await press("door", map.at("refeitorio", -2.0, 0.1, 6.4), map.at("refeitorio", -2.0, 1.2, 4.6))
	await press("can", night.trap.mouth_at() + Vector3(0.2, 0.4, 1.7), night.trap.mouth_at(), "mouth")
	check("um galão", night.has(me, "can") == 1 and night.state.mouth == 1)
	# Cargas e gasolina.
	for i in range(2):
		await press("charge", mine(0.4, Tunnels.TRAP_SUPPORTS[i] - 0.4), mine(2.5, Tunnels.TRAP_SUPPORTS[i], 1.1), str(i))
	await steps(5)
	check("duas cargas, 3º ato", night.charges_set() == 2 and night.hunt.act == 3)
	hush()
	await press("soak", mine(0.0, 34.0), mine(-1.6, 36.0, 0.1))
	check("chão molhado", night.state.soak == 1)
	await press("wire", mine(0.8, 20.5), mine(2.5, 22.0, 0.5))
	var lever: Vector3 = night.trap.lever_at()
	await press("plug", lever + Vector3(0.0, 0, 1.6), lever)
	check("armada", night.armed() and not night.hunt.lured())
	# Nora.
	await stand(stage.to_world(stage.pantry) + Vector3.UP * 0.05, stage.to_world(stage.nora_spot) + Vector3.UP * 0.7)
	await press("untie", stage.to_world(stage.pantry), stage.to_world(stage.nora_spot) + Vector3.UP * 0.7)
	check("Nora solta", night.state.nora == "follow")
	await walk_out(stage.nora_spot, stage.gates[0][0] + Vector3(0, 0, 9))
	check("Nora saiu com você (%.1f m)" % night.nora.at.distance_to(stage.to_stage(case.local_hunter.global_position)), not Stage.below(night.nora.at))
	await stand(lever + Vector3(0.0, -0.5, 1.8), lever)
	check("Nora chega à alavanca", await until(func() -> bool: return not night.nora.moving and night.nora.at.distance_to(stage.to_stage(case.local_hunter.global_position)) < 2.0, 900))
	await steps(20)
	await press("nora", case.local_hunter.global_position, stage.to_world(night.nora.at) + Vector3.UP * 1.2)
	check("Nora na alavanca, com prova", night.state.nora == "lever" and not night._lever_proof().is_empty())
	# Você é a isca.
	await stand(mine(0.0, 24.0, 0.05), mine(0.0, 50.0, 1.5))
	check("ele vem", await until(func() -> bool: return night.hunt.lured(), 600))
	check("ele hesita na câmara", await until(func() -> bool: return brain().lure.get("phase", "") == "hesitate", 1500))
	check("dois escoramentos rangem", await until(func() -> bool: return brain().beams_passed() >= 2, 1500))
	await stand(mine(0.0, 14.0, 0.05), mine(0.0, 50.0, 0.5))
	check("[E] é o grito (%s)" % [case.target()], case.target().get("do", "") == "shout")
	case._interact()
	check("explodiu com ele dentro", await until(func() -> bool: return night.hunt.over, 120))
	check("a noite foi vencida", await until(func() -> bool: return launcher.run.campaign.phase == Campaign.Phase.DAWN, 1500))
	var end: Dictionary = launcher.run.campaign.state.endings.get(Guest.MINE, {})
	check("o fim foi guardado %s" % [end], end.get("who", "") == Guest.MineCase.ANSWERS.who and end.get("nora", "") == "salva")
	await _camp()


## Anda pelo caminho do palco, com quem segue atrás.
func walk_out(from: Vector3, to: Vector3) -> void:
	var stage: Stage = night.stage
	var at := from
	var way := stage.path(at, to)
	for i in range(60 * 90):
		while way.size() > 1 and at.distance_to(way[0]) < 0.2:
			way.remove_at(0)
		at = stage.step(at, way[0], 2.2 / 60.0)
		case.local_hunter.global_position = stage.to_world(at) + Vector3.UP * 0.04
		case.local_hunter.velocity = Vector3.ZERO
		await physics_frame
		if at.distance_to(to) < 0.4:
			break
	await steps(150)


func _reach_all() -> bool:
	var stage: Stage = night.stage
	var lost := []
	for id in stage.graph.get_point_ids():
		var spot := stage.graph.get_point_position(id)
		if stage.graph.get_id_path(stage._nearest(stage.lair), id).is_empty():
			lost.append(spot)
	if not lost.is_empty():
		print("isolados: ", lost)
	for at: Vector3 in [Vector3(3, 0, 20), mine_flat(0, 30), mine_flat(20, 83), stage.lair]:
		if stage.to_stage(stage.to_world(at) + Vector3.UP * 0.05).distance_to(at) > 0.02:
			lost.append(at)
			print("ida e volta: ", at)
	return lost.is_empty()


func mine_flat(x: float, d: float) -> Vector3:
	return night.stage.mine(x, d)


func _camp() -> void:
	launcher.run._finish_scene()
	await steps(10)
	check("a turma diante do refeitório", map.people.zulmira.visible)
	var stand_at := map.at("refeitorio", -1.0, 0.1, 9.0)
	await stand(Vector3(stand_at.x, _floor(stand_at, stand_at.y), stand_at.z), map.people.davi.global_position + Vector3.UP * 1.4)
	check("pedem a decisão", await until(func() -> bool: return case.morning.waiting(), 4000))
	case.morning._choose("away")
	await steps(5)
	check("a escolha fica", launcher.run.campaign.state.endings[Guest.MINE].get("fate", "") == "away")
	launcher.run.campaign.leave_dawn()
	await steps(5)
	check("de volta à estrada", world.case == null and launcher.run.campaign.phase == Campaign.Phase.ROAD)
	check("nada na mochila estática", not case.Backpack.extra.has("flares") if is_instance_valid(case) else true)
	world.guest_of(Guest.MINE)._news = 0.05
	check("Beto dá a notícia", await until(func() -> bool: return launcher.run.radio.speaking, 60))


# --- iscas, erros e armas ---

func _part_iscas() -> void:
	launcher.study()
	await dusk()
	hush()
	var stage: Stage = night.stage
	await _weapons()
	# Descer pelo respiro.
	night.hunt._advance(3)
	hush()
	await press("descend", map.vent(case.lair) + Vector3(0.9, 0.2, 1.4), map.vent(case.lair, 0.6))
	check("na câmara pela corda", stage.room_name(stage.to_stage(case.local_hunter.global_position)) == case.lair)
	await stand(map.at("refeitorio", 0, 0.1, 9), map.at("refeitorio", 0, 1.5, 4))
	# Esconderijo.
	for i in range(stage.hides.size()):
		var front: Vector3 = stage.to_world(stage.hides[i].front)
		await press("hide", front, stage.to_world(stage.hides[i].at) + Vector3.UP * 1.0, str(i))
		check("escondido %d" % i, case.local_hunter.captive == &"hidden")
		case._interact()
		await steps(6)
		check("saiu %d" % i, case.local_hunter.captive == &"")
	# Carne: ele vem, fareja e come.
	await press("meat", map.at("refeitorio", -3.5, 0.1, 6.2), map.at("refeitorio", -3.5, 1.3, 4.7))
	rig(0)
	await press("meat_down", mine(0.0, 23.0), mine(0.6, 25.0, 0.2))
	check("carne posta", night.state.meat)
	await stand(mine(0.0, 6.0, 0.05), mine(0.0, 30.0))
	check("ele vem pela carne (%s)" % [state_line()], await until(func() -> bool: return night.hunt.lured() and brain().lure.kind == &"meat", 3600))
	check("três rangem", await until(func() -> bool: return brain().beams_passed() >= 3, 3000))
	# Sem gasolina: só rocha.
	night._do("lever", "")
	check("alavanca longe não funciona", night.hunt.lured())
	var lever: Vector3 = night.trap.lever_at()
	await press("lever", lever + Vector3(0, 0, 1.6), lever)
	check("sem fogo ele cava e volta", not night.hunt.over and case.inv.found.has("dug_out") and night.charges_set() == 0)
	# Davi como isca, tarde demais.
	hush()
	brain().vanish(0.0)
	await press("davi", map.at("enfermaria", 0.0, 0.1, -5.4), map.at("enfermaria", 0.0, 1.1, -3.6))
	check("Davi vem", night.state.davi == "follow")
	rig(2)
	night.davi.at = stage.mine(0.0, 26.0)
	await stand(mine(0.0, 23.0, 0.05), mine(0.0, 26.0, 1.2))
	await steps(20)
	await press("davi", mine(0.0, 23.0), stage.to_world(night.davi.at) + Vector3.UP * 1.2)
	check("Davi fica", night.state.davi == "bait")
	await stand(lever + Vector3(0, 0, 1.6), lever)
	check("por Davi ele corre", await until(func() -> bool: return night.hunt.lured() and brain().lure.kind == &"davi" and brain().beams_passed() >= 1, 4500))
	check("ninguém disparou: ele leva Davi", await until(func() -> bool: return night.state.davi == "dead", 1500))
	check("fica na campanha", launcher.run.campaign.fact("davi", "") == "isca")
	# Nora como isca, disparo cedo: com fogo, ele só se queima.
	hush()
	night.state.nora = "follow"
	night.state.nora_with = me
	night.nora.at = stage.mine(0.0, 24.8)
	rig(2)
	brain().vanish(0.0)
	await press("nora", mine(0.0, 23.0), mine(0.0, 24.6, 1.2))
	check("Nora canta", night.state.nora == "bait")
	await stand(lever + Vector3(0, 0, 1.6), lever)
	check("ele hesita por Nora", await until(func() -> bool: return brain().lure.get("phase", "") == "hesitate", 2400))
	check("um range", await until(func() -> bool: return brain().beams_passed() == 1, 2400))
	await press("lever", lever + Vector3(0, 0, 1.6), lever)
	check("cedo demais: queimado, vivo, e Nora ferida", not night.hunt.over and not night.hunt.lured() and night.state.nora_hits == 1)
	# Pavio, sem ninguém para puxar.
	hush()
	night.state.nora = "dead"
	rig(2)
	night.state.wire = 0
	await press("fuse", mine(0.8, 20.5), mine(2.5, 22.0, 1.4))
	check("pavio aceso", night.state.fuse > 18.0)
	check("explode sozinho", await until(func() -> bool: return night.state.fuse < 0.0, 1400))


func state_line() -> String:
	return "armada %s, pode %s, ato %d, estado %d, medo %.2f, por %.0f s, isca %s" % [night.armed(), night.hunt.may_lure(), night.hunt.act, brain().state, brain().fear, brain().timer, brain().lure]


func _weapons() -> void:
	await grab_items(["shotgun", "flares", "flaregun", "lighter"])
	night.state.ammo = [2, 2, 2, 4]
	var here := Vector3(4, 0, 24)
	for entry: Array in [[Night.SHOTGUN, 9.0, "sal"], [Night.FLARE_GUN, 12.0, "pistola"]]:
		brain().at = here + Vector3(0, 0, entry[1])
		brain().show({"clip": &"idle", "seconds": 9.0, "face": Vector3.FORWARD, "sure": true})
		await shell(entry[0], here, here + Vector3(0, 0, entry[1]))
		check("%s o fere (%s)" % [entry[2], brain().state], brain().state == brain().State.HURT)
		await steps(150)
	await shell(Night.FLARE, here, here + Vector3(0, 0, 5))
	check("sinalizador no chão, munição %s" % [night.state.ammo], night.state.ammo == [1, 1, 1, 4] and night.stage.flames.size() >= 1)
	# Na luz da chama ele encolhe e espera.
	var flame: Dictionary = night.stage.flames[-1]
	flame.left = 60.0
	await stand(night.stage.to_world(flame.at) + Vector3.UP * 0.05, night.stage.to_world(flame.at + Vector3(0, 0, 10)))
	brain().at = flame.at + Vector3(0, 0, 9)
	night.hunt._advance(3)
	brain().vanish(0.0)
	brain().at = flame.at + Vector3(0, 0, 9)
	brain().hunt(me)
	await steps(420)
	check("a chama segura (%.1f m, vida %d)" % [brain().at.distance_to(flame.at), case.health[me]], brain().at.distance_to(flame.at) > float(flame.reach) - 0.3 and case.health[me] == 100)
	night.stage.flames.clear()
	brain().vanish(5.0)
	case.cooldown[me] = 0.0
	case.kit = Night.SHOTGUN
	case._send_action(case.ACT_RELOAD)
	await steps(3)
	check("recarga %s" % [night.state.ammo], night.state.ammo[Night.LOADED] == 5 and night.state.ammo[Night.SPARE] == 0)
	case._select_kit(0)
	await press("pit", map.spot(Map.FIRE.x, Map.FIRE.y + 1.9, 0.1), map.spot(Map.FIRE.x, Map.FIRE.y, 0.3))
	check("fogueira acesa", night.state.pit and not night.stage.flame_at(night.stage.to_stage(map.spot(Map.FIRE.x, Map.FIRE.y))).is_empty())
	# O refúgio, até a lenha acabar.
	var porch: Vector3 = night.stage.to_stage(map.at("refeitorio", -2.0, 0, 6.4))
	night._warm = {}
	await steps(2)
	check("a porta do refeitório protege", not night.stage.flame_at(porch).is_empty() and night._porch.visible)
	night.state.stove = 0.01
	await steps(5)
	check("sem lenha, não", night.stage.flame_at(porch).is_empty() and not night._porch.visible)
	await press("door", map.at("refeitorio", -2.0, 0.1, 6.4), map.at("refeitorio", -2.0, 1.2, 4.6))
	await steps(3)
	check("quem traz fogo reacende", night.state.stove > 300.0 and not night.stage.flame_at(porch).is_empty())
	night.stage.flames.clear()


# --- perder ---

func _part_perda() -> void:
	await _lose(1)
	check("manhã sem Baltazar %s" % [case.dead()], not case.inv.talk.residents.has("baltazar") and not map.people.baltazar.visible and map.people.beto.visible)
	check("falam dele", case.inv.talk.residents.zulmira.greeting == NightTexts.MORNINGS.zulmira[0])
	await look("fifth_day")
	await look("paiol_key")
	await _lose(2)
	check("manhã sem Inácio nem Davi", not case.inv.talk.residents.has("inacio") and not case.inv.talk.residents.has("davi"))
	check("Davi mudou", launcher.run.campaign.fact("davi", "") == "mudado")
	await look("gnawed_rope")
	await look("changed_trail")
	await _lose(3)
	check("caso perdido", Guest.MINE in launcher.run.campaign.state.lost and world.case == null)
	launcher.run.campaign.state.call_case = Guest.MINE
	launcher.run.campaign.enter_case()
	await steps(5)
	launcher.run._finish_scene()
	await steps(5)
	case = world.case
	map = case.map
	check("só Beto %s" % [case.inv.talk.residents.keys()], case.inv.talk.residents.keys() == ["beto"] and case.inv.talk.residents.beto.greeting == NightTexts.BETO_AGAIN)
	var beto: Vector3 = map.people.beto.global_position
	await stand(Vector3(beto.x + 0.3, _floor(beto + Vector3(0.3, 0, 1.7), beto.y), beto.z + 1.7), beto + Vector3.UP * 1.4)
	check("dá para falar com Beto (%s)" % [case.target()], case.target().get("id", "") == "beto")
	await look("fifth_day")
	await look("gnawed_rope")


func look(id: String) -> void:
	await examine(id, 1.3)


func _lose(number: int) -> void:
	await dusk()
	hush()
	if number == 1:
		check("sem o quadro, nada pronto", not night.state.paiol and not night.state.rope and night.state.mouth == 0)
	if number == 3:
		check("Davi mudado na noite", night.hunt.davi != null and night.state.davi == "beast")
	var stage: Stage = night.stage
	for i in range(night.hunt.captivity.limit):
		night.hunt._advance(3)
		hush()
		await stand(map.spot(0, 24, 0.05), map.spot(0, 0, 1.5))
		await steps(5)
		var prey: Dictionary = night.hunt.hunters[0]
		prey.health = 20
		brain().vanish()
		brain().at = prey.at + Vector3(1, 0, 0)
		night.hunt._on_struck(me)
		await steps(4)
		check("arrastado", case.local_hunter.captive == &"dragged")
		var from: Vector3 = brain().at
		await steps(240)
		check("ele leva (%.1f m)" % brain().at.distance_to(from), brain().at.distance_to(from) > 5.0 and case.local_hunter.global_position.distance_to(stage.to_world(brain().at)) < 3.0)
		if i == night.hunt.captivity.limit - 1:
			break
		check("acorda na despensa", await until(func() -> bool: return case.local_hunter.captive == &"caged", 400) and case.local_hunter.global_position.distance_to(stage.to_world(stage.pantry)) < 1.0)
		check("Nora ao lado %s %s %s" % [night.state.nora, night._nora_figure.visible, night._nora_figure.global_position - case.local_hunter.global_position], night._nora_figure.visible and night._nora_figure.global_position.distance_to(case.local_hunter.global_position) < 3.0)
		check("ela o solta", await until(func() -> bool: return case.local_hunter.captive == &"", 700))
	check("noite perdida", await until(func() -> bool: return launcher.run.campaign.phase != Campaign.Phase.NIGHT, 900))
	await steps(5)
	check("livre ao amanhecer (%s)" % case.local_hunter.captive, not case.local_hunter.captive in [&"caged", &"dragged", &"gone"])
	launcher.run._finish_scene()
	await steps(60)
	var hunter: Node3D = case.local_hunter if is_instance_valid(case) else null
	if hunter != null:
		check("de pé outra vez (%s, %s, %.2f, assento %s)" % [hunter.head.position, hunter.captive, hunter._settle, hunter._seat], hunter.head.position.y > 1.5 and not hunter.avatar.visible)
	if number < 3:
		check("outro dia", launcher.run.campaign.phase == Campaign.Phase.DAY and launcher.run.campaign.night == number + 1 and case.night == null)


# --- ele, sozinho com alguém que anda ---

func _part_ronda() -> void:
	await dusk()
	var stage: Stage = night.stage
	for argument in OS.get_cmdline_user_args():
		# --ato=N mede só aquele ato; juntos, os três cobrem a noite inteira.
		if argument.begins_with("--ato=") and int(argument.trim_prefix("--ato=")) > 1:
			night.hunt._advance(int(argument.trim_prefix("--ato=")))
	var log := {"acts": [], "cues": {}, "wounds": 0, "captures": 0, "below": false, "aloft": 0}
	night.sync.cue.connect(func(kind: StringName, _at: Vector3) -> void: log.cues[kind] = int(log.cues.get(kind, 0)) + 1)
	night.sync.event.connect(func(kind: StringName, _peer: int, value: int) -> void:
		if kind == &"act": log.acts.append(value)
		elif kind == &"wounded": log.wounds += 1
		elif kind == &"captured": log.captures += 1)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4 + dice + int("--outra" in OS.get_cmdline_user_args()) * 5
	var spots: Array = [Vector3(0, 0, 10), Vector3(-30, 0, 30), Vector3(34, 0, 0), Vector3(-34, 0, -17), Vector3(0, 0, 60), stage.mine(0, 30), stage.mine(-20, 83), stage.mine(26, 25), stage._inside("alojamento", 0, 0), stage._inside("chefe", 0, 0)]
	var way := PackedVector3Array()
	var at: Vector3 = stage.to_stage(case.local_hunter.global_position)
	var wait := 0.0
	var bad := 0
	var start := Time.get_ticks_msec()
	for frame in range(60 * 60 * 9):
		if Time.get_ticks_msec() - start > 90000 or launcher.run.campaign.phase != Campaign.Phase.NIGHT:
			break
		await physics_frame
		if case.night == null:
			break
		if not (brain().at as Vector3).is_finite():
			bad += 1
		if Stage.below(brain().at):
			log.below = true
		if brain().shown and brain().clip in Night.MineBrain.ALOFT:
			log.aloft += 1
		if case.local_hunter.captive != &"":
			at = stage.to_stage(case.local_hunter.global_position)
			way.clear()
			continue
		# Parado, ele olha para cima metade do tempo.
		case.local_hunter.head.rotation.x = 0.4 if wait > 0.0 and frame % 240 < 120 else 0.0
		if wait > 0.0:
			wait -= 1.0 / 60.0
			continue
		if way.is_empty():
			way = stage.path(at, spots[rng.randi_range(0, spots.size() - 1)])
			wait = rng.randf_range(3.0, 9.0)
			continue
		var was := at
		at = stage.step(at, way[0], 4.1 / 60.0)
		if at.distance_to(way[0]) < 0.1:
			way.remove_at(0)
		elif at.distance_to(was) < 1.0:
			var to := at - was
			case.local_hunter.rotation.y = atan2(-to.x, -to.z)
		case.local_hunter.global_position = stage.to_world(at) + Vector3.UP * 0.03
		case.local_hunter.velocity = Vector3.ZERO
	print("ronda: %.0f s, ato %d, sustos %s" % [night.hunt.clock, night.hunt.act, night.hunt.scares.log_lines.map(func(line: Dictionary) -> String: return "%d:%s" % [int(line.at), line.id])])
	print("ronda: ", log)
	var last := 0.0
	var longest := 0.0
	for line: Dictionary in night.hunt.scares.log_lines + [{"at": night.hunt.clock}]:
		longest = maxf(longest, float(line.at) - last)
		last = line.at
	print("ronda: maior intervalo %.0f s" % longest)
	check("houve sustos", night.hunt.scares.log_lines.size() >= 3)
	check("posições sãs", bad == 0)


# --- dupla ---

func _duo() -> void:
	launcher.study()
	await dusk()
	hush()
	var stage: Stage = night.stage
	check("dois na noite, três cargas", night.hunt.hunters.size() == 2 and night.charges_needed() == 3 and night.soak_needed() == 2)
	var other: int = case.peer_ids[1]
	check("o parceiro pega as cargas", await until(func() -> bool: return night.has(other, "dyn") == 3, 2400))
	# Captura do parceiro e resgate.
	var prey: Dictionary = night.sync._prey(other)
	prey.health = 20
	night.hunt._advance(3)
	hush()
	brain().vanish()
	brain().at = prey.at + Vector3(1, 0, 0)
	night.hunt._on_struck(other)
	check("o parceiro acorda preso", await until(func() -> bool: return night.hunt.captivity.phase_of(other) == Night.Captivity.Phase.MEMORY, 900))
	await steps(60)
	check("o corpo dele na despensa", night._bodies.has(other) and night._bodies[other].visible and not case.hunters[other].visible)
	await until(func() -> bool: return night.state.heard, 300)
	check("o grito ficou guardado", night.state.heard)
	await stand(stage.to_world(stage.pantry + Vector3(-0.3, 0, 1.4)) + Vector3.UP * 0.05, stage.to_world(stage.pantry) + Vector3.UP * 0.5)
	check("mira no parceiro (%s)" % [case.target()], case.target().get("do", "") == "rescue")
	case._interact()
	check("resgatado", await until(func() -> bool: return not night.hunt.captivity.held.has(other), 500))
	await steps(60)
	check("de pé e à vista", case.hunters[other].captive == &"" and case.hunters[other].visible)
	# O parceiro é a isca; você dispara.
	hush()
	rig(2)
	var lever: Vector3 = night.trap.lever_at()
	await stand(lever + Vector3(0, 0, 1.6), lever)
	check("ele vem pelo parceiro", await until(func() -> bool: return night.hunt.lured() and brain().beams_passed() >= 2, 4000))
	await press("lever", lever + Vector3(0, 0, 1.6), lever)
	check("vencida", await until(func() -> bool: return launcher.run.campaign.phase == Campaign.Phase.DAWN, 2400))
	await steps(60)
	launcher.run._finish_scene()
	var stand_at := map.at("refeitorio", -1.0, 0.1, 9.0)
	await stand(Vector3(stand_at.x, _floor(stand_at, stand_at.y), stand_at.z), map.people.davi.global_position + Vector3.UP * 1.4)
	check("o parceiro decide", await until(func() -> bool: return case.morning._answered, 4500))
	await steps(60)


func _guest() -> void:
	check("vê a noite", await until(func() -> bool: return world.case != null and world.case.night != null and world.case.night.state.paiol, 9000))
	case = world.case
	map = case.map
	night = case.night
	await until(func() -> bool: return launcher.run.scene == null, 1200)
	await steps(30)
	check("mesma mesa", night.state.mouth == 2 and night.state.rope)
	await press("dyn", map.at("paiol", 0.0, 0.1, 3.6), map.at("paiol", -0.3, 1.0, 2.1))
	check("cargas nas mãos", await until(func() -> bool: return night.has(me, "dyn") == 3, 300))
	check("arrastado", await until(func() -> bool: return case.local_hunter.captive == &"dragged", 3000))
	check("na despensa", await until(func() -> bool: return case.local_hunter.captive == &"caged", 900))
	await steps(20)
	check("[E] chama (%s)" % [case.target()], case.target().get("do", "") == "shout")
	case._interact()
	check("solto", await until(func() -> bool: return case.local_hunter.captive == &"", 1800))
	check("armadilha pronta", await until(func() -> bool: return night.state.wire == 2 and night.charges_set() == 3, 900))
	await stand(mine(0.0, 25.0, 0.05), mine(0.0, 50.0, 1.4))
	check("vê ele na galeria", await until(func() -> bool: return night.sync.view.shown and Stage.in_gallery(night.sync.view.at), 4000))
	await steps(330)
	await stand(mine(0.0, 9.0, 0.05), mine(0.0, 40.0, 0.5))
	check("vê o fim", await until(func() -> bool: return night.sync.view.over, 3000))
	check("amanhece", await until(func() -> bool: return launcher.run.campaign.phase == Campaign.Phase.DAWN, 2400))
	check("a decisão chega aos dois", await until(func() -> bool: return case.morning.waiting(), 5000))
	case.morning._choose.rpc_id(1, "deliver")
	check("a resposta volta", await until(func() -> bool: return case.morning._answered, 300))
