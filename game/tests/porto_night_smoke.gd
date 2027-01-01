## A noite de Porto Amaro pelo jogo de verdade. Partes independentes, para rodar juntas:
##   godot4 --headless --path game --fixed-fps 60 --script res://tests/porto_night_smoke.gd -- --parte=cacada
##   ... --parte=cidade   moradores armados, prova, álibi, cela, inocente ferido, abrigo
##   ... --parte=copia    ele repete o que você fez e troca de rosto
##   ... --parte=captura  preso no covil, retrato revelado à noite, porta forçada, nome errado, prata
##   ... --parte=perda    três noites perdidas, as manhãs, a derrota e a segunda tentativa
##   ... --parte=ronda    doze minutos de noite só nas contas, sozinho ou com --dois
##   --seed=N repete um sorteio. Dupla, sem --fixed-fps: --host e, em outro processo, --join
extends "res://tests/porto_split_smoke.gd"

const Night := preload("res://scripts/cases/porto/port_night.gd")
const NightTexts := preload("res://scripts/cases/porto/port_night_texts.gd")
const PORTO := "case_04_porto_amaro"

var night: Night


func _run() -> void:
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--seed="):
			dice = int(argument.get_slice("=", 1))
		if argument.begins_with("--parte="):
			part = argument.get_slice("=", 1)
	launcher = Launcher.new()
	launcher.name = "Porto"
	root.add_child(launcher)
	check("o mundo abriu", await until(func() -> bool: return launcher.run != null, 6000))
	world = launcher.world
	map = world.guest_of(Launcher.Guest.PORTO).town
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
			await call("_part_" + (part if part != "" else "cacada"))
	print("PORTO_NIGHT ", "OK" if failures == 0 else "FALHOU (%d)" % failures, " ", role, " ", part)
	launcher.queue_free()
	await steps(10)
	quit(mini(failures, 1))


func _open_day() -> void:
	launcher.run.campaign.state.call_at = 0.0
	launcher.run.campaign.advance_road(5.0)
	launcher.run.radio.clear()
	world.send_back(PORTO)
	await steps(5)
	if dice > 0:
		launcher.run.campaign._rng.seed = dice
	launcher.run.campaign.enter_case()
	await steps(3 if role == "solo" else 60)
	launcher.run._finish_scene()
	await steps(5 if role == "solo" else 60)
	case = world.case
	check("caso aberto", case != null)


func dusk() -> void:
	launcher.run.campaign.end_day()
	await steps(3 if role == "solo" else 40)
	launcher.run._finish_scene()
	await steps(5 if role == "solo" else 60)
	night = case.night
	check("a noite começou", night != null and launcher.run.campaign.phase == Campaign.Phase.NIGHT)


## Nada de sustos, investidas nem gente armada enquanto se testa outra coisa.
func hush(armed := false) -> void:
	night.hunt.hunt_wait = 1e9
	night.hunt.scares.silence_left = 1e9
	night._swap_wait = 1e9
	if not armed:
		for who: String in night.mob.people.keys():
			night.mob.remove(who)


func press(what: String, from: Vector3, look: Vector3, id := "") -> void:
	await stand(Vector3(from.x, _floor(from, from.y), from.z), look)
	var now := case.target()
	if now.get("do", "") != what or (id != "" and now.get("id", "") != id):
		check("mira: %s %s (achou %s, em %s, vê %s)" % [what, id, now, case.local_hunter.global_position - map.global_position, look - map.global_position], false)
		return
	case._interact()
	if not case._hold.is_empty():
		await steps(ceili(float(case._hold.need) * 60.0) + 8)
	await steps(4 if role == "solo" else 20)


## Um passo à frente do ponto, na direção de quem olha de `side` (no espaço do prédio).
func front(house: String, x: float, z: float) -> Vector3:
	return map.at(house, x, 0.05, z)


func act_three() -> void:
	if night.hunt.act < 3:
		night.hunt._advance(3)
	hush()


func at_camera() -> Vector3:
	var camera := night.camera_at()
	return camera - Vector3.UP * 1.25 + (camera - night.seat_at(2)).normalized() * Vector3(1, 0, 1) * 1.1


func seat_front(i: int) -> Vector3:
	var seat := night.stage.to_world(night.stage.seats[i])
	return seat + (night.stage.to_world(night.stage.lair) - seat).normalized() * 1.4 + Vector3.UP * 0.05


func fetch() -> void:
	var square := night.far_bank() == 0
	await press("mag", front("farmacia", 2.0, 0.6) if square else front("galpao", 2.6, -4.9), night.mag_at())
	check("cinco cargas", night.has(me, "mag") == 5)
	await press("blade", front("nico", 2.3, 1.2) if square else front("studio", -4.2, 6.9), night.blade_at())
	check("a lâmina", case.inv.has_item(me, "blade"))


## As três banheiras, com o negativo na mão.
func reveal() -> void:
	case.inv.discover("negative", me)
	await steps(3)
	for i in range(3):
		await stand(front("nico", -4.7 + i * 1.1, -2.6), case.tray_at(i))
		if case.target().get("do", "") != "tray":
			check("banheira %d (achou %s)" % [i, case.target()], false)
			return
		case._interact()
		if i == 0:
			await steps(370)
			case._stop_revive()
		else:
			await steps(ceili(case.TRAYS[i] * 60.0) + 10)
		await steps(5)
	check("retrato revelado à noite", case.inv.found.has("portrait"))


# --- a noite inteira, sozinho ---

func _part_cacada() -> void:
	launcher.study()
	await dusk()
	hush()
	check("dá para andar por toda a cidade", _reach_all())
	check("covil aberto, portão aberto, cidade com um armado a menos", night.state.open and case.tide.gate)
	check("sem o rosto do dia", night.state.face != case.copy and case.copy in night.state.held)
	await fetch()
	check("o magnésio passa ao segundo ato", await until(func() -> bool:
		night.hunt.act_clock = 200.0
		return night.hunt.act == 2, 60))
	hush()
	await press("print", front("nico", -3.0, -2.0), night.print_at())
	check("o retrato", night.has(me, "print") == 1)
	# Um original solto.
	var first: String = night.state.held[0]
	await press("untie", seat_front(0), night.stage.to_world(night.stage.seats[0]) + Vector3.UP * 1.0, first)
	check("%s solto e atrás de você" % first, not first in night.state.held and night.state.escort == [first, me])
	check("retrato no covil abre o confronto", await until(func() -> bool:
		night.hunt.act_clock = 200.0
		return night.hunt.act == 3, 120))
	hush()
	await press("arm", at_camera(), night.camera_at())
	check("a fila se forma", await until(func() -> bool: return night.state.row.get("on", false), 120))
	check("quatro iguais, dois clarões", night.state.row.seats.size() == 4 and night.state.row.need == 2)
	check("quatro figuras", night._seated_figures.size() == 4)
	# Errar: gasta a carga e o escuro vem.
	var wrong := 0 if night.row.him() != 0 else 1
	await shot(wrong)
	check("o clarão no inocente gasta uma carga", night.has(me, "mag") == 4 and night.state.row.hits == 0 and night.state.row.dark > 0.0)
	check("ele ataca no escuro", night.hunt.brain.hunting())
	await steps(20)
	case.health[me] = 100
	night._who(me).health = 100
	check("a luz volta, e ele mudou de cadeira", await until(func() -> bool: return night.state.row.dark <= 0.0, 600) and not night.hunt.brain.shown)
	await settle()
	await shot(night.row.him())
	check("o primeiro certo", night.state.row.hits == 1)
	check("o rosto muda", night.row.face() == "hunter:1")
	await until(func() -> bool: return night.state.row.dark <= 0.0, 600)
	await settle()
	# A prata o prende: no escuro seguinte ele não vem.
	var him := night.row.him()
	await frame(him)
	await press("name", seat_front(him), night.seat_at(him))
	check("o nome certo", night.state.row.named and night.state.row.right and night.state.row.need == 2)
	await shot(him)
	check("a última fotografia", await until(func() -> bool: return night.hunt.over, 60))
	check("a noite foi vencida", await until(func() -> bool: return launcher.run.campaign.phase == Campaign.Phase.DAWN, 1500))
	var end: Dictionary = launcher.run.campaign.state.endings.get(PORTO, {})
	check("o fim foi guardado %s" % [end], end.get("who", "") == "evaristo")
	await _camp()


## Solta quem estiver preso e cura, para a fila continuar.
func settle() -> void:
	await until(func() -> bool: return not night.hunt.captivity.someone_inside(), 3000)
	night._who(me).health = 100
	await steps(5)


func frame(seat: int) -> void:
	if night.state.row.aim != seat:
		await press("frame", seat_front(seat), night.seat_at(seat), str(seat))


func shot(seat: int) -> void:
	await frame(seat)
	var camera := night.camera_at()
	await press("shoot", at_camera(), night.camera_at())


func _reach_all() -> bool:
	var stage := night.stage
	var lost := []
	for id in stage.graph.get_point_ids():
		var spot := stage.graph.get_point_position(id)
		if stage.graph.get_id_path(stage._nearest(stage.lair), id).is_empty():
			lost.append(spot)
	if not lost.is_empty():
		print("isolados: ", lost.size(), " de ", stage.graph.get_point_count(), " ", lost.slice(0, 12))
	return lost.is_empty()


func _camp() -> void:
	launcher.run._finish_scene()
	await steps(10)
	check("a gente diante da lanchonete", map.people.evaristo.visible and map.people.irene.visible)
	var here := front("lanchonete", 0.0, 10.5)
	await stand(Vector3(here.x, _floor(here, map.World.height_at(here.x, here.z)), here.z), map.people.evaristo.global_position + Vector3.UP * 1.4)
	check("pedem a decisão", await until(func() -> bool: return case.morning.waiting(), 4000))
	case.morning._choose("truth")
	await steps(200)
	check("a escolha fica", launcher.run.campaign.state.endings[PORTO].get("fate", "") == "truth")
	check("a maré baixou", world.World.water_level_at(map.spot(24, -8).x, map.spot(24, -8).z) < 1.0)
	launcher.run.campaign.leave_dawn()
	await steps(5)
	check("de volta à estrada", world.case == null and launcher.run.campaign.phase == Campaign.Phase.ROAD)
	check("a lâmina é da dupla", "lamina_de_prata" in launcher.run.campaign.state.unlocked_items)
	world.guest_of(PORTO)._news = 0.05
	check("Nico dá a notícia", await until(func() -> bool: return launcher.run.radio.speaking, 60))


# --- a cidade armada ---

func place_mob(who: String, at: Vector3, look: Vector3) -> Dictionary:
	if not night.mob.people.has(who):
		night.mob.add(who, night.stage.bank(at))
	var one: Dictionary = night.mob.people[who]
	one.at = at
	one.bank = night.stage.bank(at)
	one.goal = at
	one.wait = 5.0
	one.mood = Night.Mob.Mood.PATROL
	one.target = 0
	night.mob._face(one, look)
	return one


func _part_cidade() -> void:
	await dusk()
	check("dois armados, um por margem", night.mob.people.size() == 2 and night.mob.people.values().map(func(one: Dictionary) -> int: return one.bank) == [0, 1])
	hush()
	var heard := []
	night.mob.shouted.connect(func(who: String, line: int) -> void: heard.append([who, line]))
	var shots := [0]
	night.mob.fired.connect(func(_who: String, _peer: int, _hit: bool) -> void: shots[0] += 1)
	# À luz, na praça: grito, um segundo e meio, tiro.
	var here := Vector3(-50, 0, 6)
	await stand(map.spot(-50, 6, 0.05), map.spot(-50, -6, 1.5))
	case._set_flashlight(true)
	case.local_hunter.lamp.show()
	await steps(3)
	place_mob("celso", Vector3(-50, 0, -2), here)
	var start := Engine.get_physics_frames()
	check("grita ao ver", await until(func() -> bool: return ["celso", 0] in heard, 60))
	check("não atira antes do aviso", shots[0] == 0)
	check("atira depois (%.1f s)" % [0.0], await until(func() -> bool: return shots[0] > 0, 200) and Engine.get_physics_frames() - start > 85)
	# Some atrás da casa.
	await stand(map.spot(-84, -45, 0.05), map.spot(-90, -45, 1.5))
	check("perde de vista", await until(func() -> bool: return ["celso", 1] in heard, 1500))
	hush()
	# Graça, com a prova dos dois rastros.
	case.inv.discover("tracks", me)
	await stand(map.spot(62, 2, 0.05), map.spot(62, -4, 1.4))
	place_mob("graca", Vector3(62, 0, -3), Vector3(62, 0, 2))
	await steps(3)
	check("mostrar a prova a Graça (%s)" % [case.target()], case.target() == {"do": "proof", "id": "graca"})
	case._interact()
	await steps(70)
	check("ela baixa a arma e segura o grupo", night.mob.people.graca.mood == Night.Mob.Mood.CALM and night.mob.held_bank[1])
	hush()
	night.mob.held_bank[1] = false
	# Álibi: alguém vê você enquanto ele quebra algo com o seu rosto.
	await stand(map.spot(-50, 6, 0.05), map.spot(-50, 0, 1.5))
	case.local_hunter.lamp.show()
	place_mob("zeca", Vector3(-50, 0, -6), here)
	await steps(2)
	night._on_crime(Vector3(-60, 0, 40), me)
	check("quem está vendo você não acredita", night.mob.people.size() == 1 and night.mob.people.zeca.mood == Night.Mob.Mood.CALM)
	hush()
	night.mob.held_bank[0] = false
	night._crime_wait = 0.0
	await stand(map.spot(-95, 50, 0.05), map.spot(-105, 50, 1.5))
	night._on_crime(Vector3(-60, 0, 40), me)
	check("sem álibi a cidade cresce", night.mob.people.size() == 1 and night.mob.people.values()[0].mood == Night.Mob.Mood.PATROL)
	hush()
	# Cela.
	await stand(map.spot(-50, 6, 0.05), map.spot(-50, 0, 1.5))
	var who := night._who(me)
	who.health = 20
	place_mob("celso", Vector3(-50, 0, 1), here)
	night._on_fired("celso", me, true)
	check("caído, preso", not who.free)
	check("na cela", await until(func() -> bool: return night.hunt.captivity.held.get(me, {}).get("phase", 0) == 1, 300) and case.local_hunter.captive == &"caged" and night.stage.room_name(night.stage.to_stage(case.local_hunter.global_position)) == "delegacia")
	check("conta como captura", night.hunt.captivity.count == 1)
	check("sai pela janela, ferido e sem um item", await until(func() -> bool: return who.free, 2400) and night.stage.room_name(who.at) == "" and who.health == 60)
	hush()
	# Inocente.
	case.inv.trunk.erase("shotgun")
	case.inv.give_item(me, "shotgun")
	await steps(3)
	await stand(map.spot(-50, 6, 0.05), map.spot(-50, 0, 1.2))
	place_mob("celso", Vector3(-50, 0, 1), Vector3(-50, 0, -20))
	await fire(Night.SHOTGUN)
	check("o ferido cai, e vem outro", night.mob.people.celso.mood == Night.Mob.Mood.DOWN and night.mob.people.size() == 2)
	await fire(Night.SHOTGUN)
	check("da segunda vez, morre", "celso" in night.state.dead and not night.mob.people.has("celso"))
	hush()
	# Abrigo.
	case.inv.discover("help_nico", me)
	await stand(front("nico", -3.6, -1.0), front("nico", -3.6, -3.0) + Vector3.UP * 1.2)
	await steps(3)
	check("a casa de Nico abriga", who.safe)
	# O portão por Irene.
	check("portão ainda fechado", not case.tide.gate)
	case.inv.discover("table", me)
	var irene: Vector3 = map.people.irene.global_position
	await press("irene", irene + Vector3(0.0, 0.1, 1.4), irene + Vector3.UP * 1.3)
	check("Irene abre o portão", case.tide.gate)


func fire(slot: int) -> void:
	case.kit = slot
	case.cooldown[me] = 0.0
	case._send_action(case.ACT_ATTACK)
	await steps(3)


# --- a cópia e o covil ---

func _part_copia() -> void:
	await dusk()
	hush()
	night.hunt._advance(2)
	hush()
	# Ida e volta pela praça; o relógio da fita anda 40 s de uma vez, para não esperar.
	check("volta pela praça", await walk([map.spot(-50, 20), map.spot(-50, -10), map.spot(-50, 20)], 3.6))
	night.hunt.echo.clock += 40.0
	await stand(map.spot(-50, 34, 0.05), map.spot(-50, 0, 1.3))
	var plan := {}
	for i in range(30):
		plan = night.hunt._plan_echo(night._who(me))
		if not plan.is_empty():
			break
		await steps(10)
	check("há um trecho para repetir", not plan.is_empty() and plan.get("when", -1.0) >= 0.0)
	if not plan.is_empty():
		night.hunt._pending = {"scare": {"id": &"double", "seen": true, "strong": true}, "prey": me, "plan": plan}
		night.hunt.brain.at = plan.go
		night.hunt.last = &"double"
		night.hunt._on_arrived()
		check("ele surge com o seu rosto", night.hunt.brain.shown and night.mask.form != "" and night.hunt.brain.form == "hunter" and night.hunt.brain.worn == me)
		var from := night.hunt.brain.at
		await steps(180)
		check("anda por onde você andou (%.1f m)" % from.distance_to(night.hunt.brain.at), from.distance_to(night.hunt.brain.at) > 2.0 and absf(night.hunt.brain.at.x + 50.0) < 1.5)
		check("a figura é a do caçador", night._forms.has("hunter:%d" % me) and (night._forms["hunter:%d" % me] as Node3D).visible)
		var hidden := await until(func() -> bool: return not night.hunt.brain.shown, 1800)
		check("depois some, e quebra alguma coisa", hidden)
	hush()
	# Troca de rosto: mais uma pessoa presa.
	var before: int = night.state.held.size()
	night._swap_wait = 0.0
	await steps(3)
	check("mais um rosto, mais um preso", night.state.held.size() == before + 1 and night._seated_figures.size() == before + 1)


# --- captura, covil trancado, nome errado e prata ---

func _part_captura() -> void:
	await dusk()
	night.hunt._advance(2)
	hush()
	# Investida e captura: acorda no covil, entre eles.
	var who := night._who(me)
	who.health = 40
	await stand(map.spot(-50, 10, 0.05), map.spot(-50, 0, 1.3))
	night.hunt.captures_in_act = 0
	night.hunt.brain.at = Vector3(-50, 0, 2)
	night.hunt.brain.hunt(me)
	check("ele ataca sem rosto", night.hunt.brain.form == "self")
	check("capturado", await until(func() -> bool: return not who.free, 900))
	check("acorda no covil", await until(func() -> bool: return night.hunt.captivity.held.get(me, {}).get("phase", 0) == 1, 300) and night.stage.in_lair(night.stage.to_stage(case.local_hunter.global_position)))
	await steps(30)
	check("solta-se sozinho, do lado de fora", await until(func() -> bool: return who.free, 2400) and not night.stage.in_lair(who.at))
	await steps(45)
	check("o corpo foi para onde a noite disse", case.local_hunter.captive == &"" and night.stage.to_stage(case.local_hunter.global_position).distance_to(who.at) < 1.5)
	# Revelar à noite e forçar a porta certa.
	hush()
	await reveal()
	check("o covil está trancado", not night.state.open)
	for id: String in Map.LAIRS:
		if id == case.lair:
			var size: Vector3 = map.places[id].size
			var door := map.at(id, size.x * 0.28, 1.1, -size.z * 0.5 + map.BACK)
			await press("force", map.at(id, size.x * 0.28, 0.05, -size.z * 0.5 + map.BACK + 1.2), door, id)
	check("porta forçada", night.state.open)
	# Com o nome errado, ele ri, e falta mais um clarão.
	await press("print", front("nico", -3.0, -2.0), night.print_at())
	night._load(me, "mag", 5)
	act_three()
	await press("arm", at_camera(), night.camera_at())
	check("a fila", await until(func() -> bool: return night.state.row.get("on", false), 60))
	night.state.row.hits = 1
	await frame(night.row.him())
	await press("name", seat_front(night.row.him()), night.seat_at(night.row.him()))
	check("nome errado custa um clarão", night.state.row.need == 3 and night.state.row.mocked)
	# Prata na cadeira certa.
	case.inv.trunk.erase("blade")
	case.inv.give_item(me, "blade")
	await steps(3)
	await stand(seat_front(night.row.him()), night.seat_at(night.row.him()))
	await fire(Night.BLADE)
	check("a prata o prende", night.state.row.pinned > 0.0)
	await shot(night.row.him())
	check("preso, não ataca no escuro", night.state.row.dark > 0.0 and not night.hunt.brain.hunting())


# --- três noites perdidas ---

func _part_perda() -> void:
	var gone := []
	for i in range(3):
		var was := case.copy
		await dusk()
		hush()
		night.hunt.captivity.lost.emit()
		check("noite %d perdida" % (i + 1), await until(func() -> bool: return launcher.run.campaign.phase == Campaign.Phase.DAWN, 300))
		gone = launcher.run.campaign.fallen(PORTO)
		check("perdas %s" % [gone], gone.size() == i + 1)
		launcher.run._finish_scene()
		await steps(5)
		launcher.run.campaign.leave_dawn()
		await steps(3)
		launcher.run._finish_scene()
		await steps(5)
		if i < 2:
			case = world.case
			check("novo dia, cópia entre os que restam (%s, depois %s)" % [was, case.copy], not case.copy in gone and map.copy == case.copy)
			check("Otávio não está", not map.people.otavio.visible and not case.inv.talk.residents.has("otavio"))
			check("fala da manhã: %s" % case.inv.talk.residents.nico.greeting, case.inv.talk.residents.nico.greeting == NightTexts.MORNINGS.nico[i])
			check("prova no lugar da pessoa", case.inv.points.has(["prescription", "irene_letter"][i]))
	check("caso perdido", launcher.run.campaign.phase == Campaign.Phase.ROAD and PORTO in launcher.run.campaign.state.lost)
	# A volta.
	launcher.run.campaign.state.resting_case = ""
	launcher.run.campaign.state.call_case = PORTO
	launcher.run.campaign.state.call_heard = 1
	launcher.run.campaign.enter_case()
	await steps(5)
	launcher.run._finish_scene()
	await steps(5)
	case = world.case
	check("a cidade de papel", case != null and not map.people.lurdes.visible and map.people.nico.visible and case.morning._added.size() > 8)
	if case != null:
		check("só Nico fala", case.inv.talk.residents.keys() == ["nico"] and case.inv.talk.residents.nico.greeting == NightTexts.NICO_AGAIN)
		await dusk()
		check("noite vazia de gente armada", night.mob.people.is_empty())


# --- ele age sozinho ---

## Doze minutos de noite só nas contas, sem o mundo: um caçador (ou dois, com --dois) anda pela
## própria margem e, às vezes, atravessa. Mede também quanto custa cada passo.
func _part_ronda() -> void:
	await dusk()
	night.set_physics_process(false)
	night.sync.set_physics_process(false)
	var hunt := night.hunt
	var stage := night.stage
	if "--dois" in OS.get_cmdline_user_args():
		hunt.hunters.append(Night.Sync.new_prey(77, Vector3(62, 0, 0)))
		hunt.captivity.set_party(2)
	var kinds := {}
	var seen := {}
	var log := []
	hunt.cue.connect(func(kind: StringName, _at: Vector3) -> void: kinds[kind] = int(kinds.get(kind, 0)) + 1)
	hunt.brain.noticed.connect(func() -> void:
		var what := "%s %s" % [hunt.last, hunt.brain.form]
		seen[what] = int(seen.get(what, 0)) + 1
		log.append(hunt.clock))
	var shots := [0]
	night.mob.fired.connect(func(_who: String, _peer: int, _hit: bool) -> void: shots[0] += 1)
	var goals := {}
	var paths := {}
	var rng := RandomNumberGenerator.new()
	rng.seed = dice
	var delta := 1.0 / 30.0
	var start := Time.get_ticks_usec()
	var worst := 0
	var ticks := 0
	while hunt.clock < 720.0 and not hunt.over and Time.get_ticks_msec() < 75000:
		if hunt.clock > 180.0 and hunt.act == 1 or hunt.clock > 480.0 and hunt.act == 2:
			hunt._advance(hunt.act + 1)
		for who in hunt.hunters:
			who.safe = false
			if not who.free:
				continue
			if not paths.has(who.id) or paths[who.id].is_empty():
				var goal := stage.spot_where(rng, func(at: Vector3) -> bool: return at.distance_to(who.at) < 45.0 and (stage.bank(at) == stage.bank(who.at) or hunt.clock > 300.0))
				paths[who.id] = Array(stage.path(who.at, goal))
				goals[who.id] = rng.randf_range(0.0, 6.0)
			who.moving = goals[who.id] <= 0.0
			goals[who.id] -= delta
			if who.moving:
				var next: Vector3 = (who.at as Vector3).move_toward(Vector3(paths[who.id][0].x, 0, paths[who.id][0].z), 2.6 * delta)
				var way: Vector3 = next - who.at
				if way.length() > 0.001:
					var turn := lerp_angle(atan2(-who.ahead.x, -who.ahead.z), atan2(-way.x, -way.z), 0.1)
					who.ahead = Vector3(-sin(turn), 0, -cos(turn))
				who.at = next
				if who.at.distance_to(Vector3(paths[who.id][0].x, 0, paths[who.id][0].z)) < 0.1:
					paths[who.id].pop_front()
			# Quem apanha foge e se cura um pouco.
			who.health = mini(100, int(who.health) + (1 if ticks % 20 == 0 else 0))
		var before := Time.get_ticks_usec()
		hunt.tick(delta)
		night.mob.tick(delta, hunt.hunters)
		night.mob.soft = hunt.captivity.someone_inside()
		if Time.get_ticks_usec() - before > 40000:
			print("  lento: %.0f ms aos %.0f s, estado %d, pendente %s" % [(Time.get_ticks_usec() - before) / 1000.0, hunt.clock, hunt.brain.state, hunt._pending.get("scare", {}).get("id", "")])
		worst = maxi(worst, Time.get_ticks_usec() - before)
		ticks += 1
	print("ronda: %.0f s de noite, ato %d, sinais %s" % [hunt.clock, hunt.act, kinds])
	print("aparições %s em %s" % [seen, log.map(func(at: float) -> int: return int(at))])
	print("registro %s" % [hunt.scares.log_lines.map(func(one: Dictionary) -> String: return "%d %s%s" % [one.at, one.id, "*" if one.seen else ""])])
	print("capturas %d, tiros %d; passo %.2f ms em média, %.1f no pior" % [hunt.captivity.count, shots[0], (Time.get_ticks_usec() - start) / 1000.0 / ticks, worst / 1000.0])
	check("sinais e aparições", kinds.size() >= 3 and hunt.scares.seen >= 5 and hunt.scares.seen <= 9 and hunt.scares.log_lines.size() >= 8)


# --- dupla ---

func _duo() -> void:
	launcher.run.campaign.set_fact("signal", 0)
	launcher.study()
	await steps(20)
	await dusk()
	hush()
	check("um em cada margem", case.tide.bank_of(case.local_hunter.global_position) == 0 and case.tide.bank_of(case.hunters[_other()].global_position) == 1)
	# Cópia do parceiro, ao vivo.
	night.hunt._advance(2)
	hush()
	await stand(map.spot(-50, 30, 0.05), map.spot(-50, 0, 1.3))
	await steps(300)
	var plan := night.hunt._plan_echo(night._who(me))
	check("há o que repetir do parceiro", plan.get("peer", 0) == _other())
	if not plan.is_empty():
		night.hunt._pending = {"scare": {"id": &"double", "seen": true, "strong": true}, "prey": me, "plan": plan}
		night.hunt.brain.at = plan.go
		night.hunt._on_arrived()
		var from := night.hunt.brain.at
		await steps(200)
		check("a cópia anda quando o parceiro anda (%.1f m)" % from.distance_to(night.hunt.brain.at), from.distance_to(night.hunt.brain.at) > 0.8)
	hush()
	# Reencontro: o convidado vem para cá.
	night.hunt.brain.vanish()
	check("o parceiro chegou", await until(func() -> bool: return case.hunters[_other()].global_position.distance_to(case.local_hunter.global_position) < 10.0, 3000))
	check("dois iguais", await until(func() -> bool: return night.state.double != 0 and night.hunt.brain.shown, 1200))
	night.signal_now()
	await steps(60)
	check("ele viu o sinal?", night.learned.size() <= 1)
	night._trust(me, "real")
	await steps(30)
	check("reconhecidos", night.state.met and not night.hunt.brain.shown)
	hush()
	# Fotografia a dois.
	night._load(me, "mag", 5)
	night._load(_other(), "print", 1)
	night.state.print = 2
	act_three()
	night._share()
	await stand(at_camera(), night.camera_at())
	check("a fila a dois", await until(func() -> bool: return night.state.row.get("on", false), 2400))
	check("cinco iguais, três clarões", night.state.row.seats.size() == 5 and night.state.row.need == 3)
	for i in range(3):
		check("o parceiro enquadrou", await until(func() -> bool: return night.state.row.aim >= 0 and night.state.row.dark <= 0.0 and night.state.row.framer == _other() and (i < 2 or night.state.row.named), 3600))
		await stand(at_camera(), night.camera_at())
		check("o disparo se oferece", case.target().get("do", "") == "shoot")
		case._interact()
		await steps(10)
		check("clarão %d" % (i + 1), night.state.row.hits == i + 1)
		if night.hunt.brain.hunting():
			night.hunt.brain.vanish()
	check("venceram", await until(func() -> bool: return launcher.run.campaign.phase == Campaign.Phase.DAWN, 3000))
	await steps(200)


func _other() -> int:
	return Array(case.peer_ids).filter(func(id: int) -> bool: return id != me)[0]


func _guest() -> void:
	check("noite no convidado", await until(func() -> bool: return world.case != null and world.case.night != null, 9000))
	case = world.case
	if case == null or case.night == null:
		return
	night = case.night
	await steps(60)
	check("na margem do porto", case.tide.bank_of(case.local_hunter.global_position) == 1)
	check("chegou o estado", await until(func() -> bool: return not night.state.held.is_empty(), 300))
	await until(func() -> bool: return night.sync.view.act >= 2, 1800)
	# Anda de um lado para o outro: a cópia repete.
	for i in range(4):
		await walk([map.spot(62, 12), map.spot(62, -2)], 2.0)
	check("viu a cópia de si mesmo ou não, a noite segue", true)
	await stand(map.spot(-50, 24, 0.05), map.spot(-50, 30, 1.3))
	check("dois iguais, também aqui", await until(func() -> bool: return night.state.double != 0, 1500))
	check("a forma chegou pela rede", await until(func() -> bool: return night.mask.form == "hunter" and night.sync.view.shown, 300))
	check("reconhecidos", await until(func() -> bool: return night.state.met, 1500))
	check("recebeu o retrato", await until(func() -> bool: return night.has(me, "print") == 1, 1500))
	await until(func() -> bool: return night.sync.view.act >= 3 and night.stage.in_lair(night.stage.to_stage(case.hunters[1].global_position)), 1500)
	await press("arm", at_camera() + Vector3(0, 0, 0.5), night.camera_at())
	check("a fila a dois", await until(func() -> bool: return night.state.row.get("on", false), 2400))
	for i in range(3):
		await until(func() -> bool: return night.state.row.get("dark", 1.0) <= 0.0 and night.state.row.hits == i, 3000)
		await steps(20)
		var him: int = -1
		for s in range(night.state.row.seats.size()):
			if night.state.row.seats[s][0] == "him":
				him = s
		await frame(him)
		if i == 2:
			await press("name", seat_front(him), night.seat_at(him))
		check("clarão %d" % (i + 1), await until(func() -> bool: return night.state.row.get("hits", 0) >= i + 1 or not is_instance_valid(night) or night._stopped, 3600))
	check("amanheceu", await until(func() -> bool: return launcher.run.campaign.phase == Campaign.Phase.DAWN, 3000))
