## Porto Amaro: a dupla separada pelo canal, as travessias, o banho e o resgate de quem foi
## capturado na outra margem. --seed=N escolhe o covil; --balsa faz o resgate vir pela água.
##   godot4 --headless --path game --fixed-fps 60 --script res://tests/porto_split_smoke.gd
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
		print("PORTO_SPLIT TEMPO ESGOTADO (%s)" % role)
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


## O piso logo abaixo do ponto, seja casa, neve ou mina.
func _floor(from: Vector3, near: float) -> float:
	var space: PhysicsDirectSpaceState3D = case.get_world_3d().direct_space_state
	var ray := PhysicsRayQueryParameters3D.create(Vector3(from.x, near + 1.1, from.z), Vector3(from.x, near - 4.0, from.z), 1)
	var hit := space.intersect_ray(ray)
	return (hit.position.y if not hit.is_empty() else near) + 0.03



## Anda pela mesma física do caçador. Sem janela os comandos não valem.
func walk(points: Array, speed := 4.2) -> bool:
	var hunter: CharacterBody3D = case.local_hunter
	for point: Vector3 in points:
		if not await until(func() -> bool:
				var to := (point - hunter.global_position) * Vector3(1, 0, 1)
				if to.length() < 0.5:
					return true
				var way := to.normalized() * speed
				hunter.velocity = Vector3(way.x, hunter.velocity.y - 0.28, way.z)
				hunter.move_and_slide()
				return false, 1500):
			print("  parou em ", hunter.global_position - map.global_position, " indo a ", point - map.global_position)
			return false
	return true


func plan(x: float, z: float) -> Vector3:
	return map.spot(x, z)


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
	print("PORTO_SPLIT ", "OK" if failures == 0 else "FALHOU (%d)" % failures, " ", role)
	launcher.queue_free()
	await steps(10)
	quit(mini(failures, 1))


func _host() -> void:
	var run = launcher.run
	check("parceiro no mundo", role == "solo" or await until(func() -> bool: return world.hunters.size() == 2 and run.campaign.peers.size() == 2, 3000))
	await steps(60)
	run.campaign.state.call_at = 0.0
	run.campaign.advance_road(5.0)
	world.send_back(Launcher.Guest.PORTO)
	await steps(40)
	world.gather()
	await steps(90)
	if dice > 0:
		run.campaign._rng.seed = dice
	run.campaign.enter_case()
	await steps(3)
	run._finish_scene()
	await steps(120)
	case = world.case
	run.campaign.end_day()
	await steps(5)
	run._finish_scene()
	check("noite com maré", await until(func() -> bool: return case.tide != null, 300))
	await steps(60)
	# Só as travessias: sem investidas, sem gente armada e com o covil já aberto.
	case.night.hunt.hunt_wait = 1e9
	case.night.hunt.scares.silence_left = 1e9
	for who: String in case.night.mob.people.keys():
		case.night.mob.remove(who)
	case.night.state.open = true
	case.night._share()
	_apart(case.Tide.Bank.SQUARE)
	await _wash()
	if role == "solo":
		await _cross(case.Tide.Bank.PORT, "--balsa" in OS.get_cmdline_user_args())
		return
	# Prende quem está do lado do covil? Não: prende quem obriga o outro a atravessar.
	var far: int = case.peer_ids[1]
	var victim: int = far if case.tide.bank_of(_cell()) == case.Tide.Bank.PORT else 1
	print("covil %s; preso %d" % [case.lair, victim])
	var night = case.night
	night.hunt.captured.emit(victim)
	night.hunt.captivity.take(night._who(victim), night.hunt.hunters)
	check("capturado", await until(func() -> bool: return case.night.is_held(victim) and case.night.sync.view.held[victim][0] == 1, 400))
	await steps(10)
	if victim == 1:
		check("preso no covil", case.local_hunter.captive == &"caged" and case.local_hunter.global_position.distance_to(_cell()) < 1.0)
		check("o parceiro atravessou e soltou", await until(func() -> bool: return not case.night.is_held(1), 7000))
		check("livre de novo", case.local_hunter.captive == &"")
	else:
		await _go_rescue(victim)
	await steps(200)


## De que lado cada um começou.
func _apart(bank: int) -> void:
	check("este caçador ficou na própria margem", case.tide.bank_of(case.local_hunter.global_position) == bank)
	if role != "solo":
		var other: int = Array(case.peer_ids).filter(func(id: int) -> bool: return id != me)[0]
		check("o outro está na margem oposta", case.tide.bank_of(case.hunters[other].global_position) == 1 - bank)
	check("a rua baixa está debaixo d'água", world.World.water_level_at(map.spot(24, -8).x, map.spot(24, -8).z) - map.spot(24, -8).y > 1.6)


## Entrar na água pela rua baixa devolve à margem.
func _wash() -> void:
	var bank: int = case.tide.bank_of(case.local_hunter.global_position)
	var wet := [false]
	case.tide.washed.connect(func(_peer: int) -> void: wet[0] = true)
	var from := plan(-16, -8) if bank == case.Tide.Bank.SQUARE else plan(50, -8)
	await stand(from, plan(24, -8))
	await steps(30)
	case.local_hunter.velocity = Vector3.ZERO
	await until(func() -> bool:
		var hunter: CharacterBody3D = case.local_hunter
		var way := (plan(24, -8) - hunter.global_position) * Vector3(1, 0, 1)
		hunter.velocity = way.normalized() * 4.0 + Vector3(0, hunter.velocity.y - 0.28, 0)
		hunter.move_and_slide()
		return wet[0], 1200)
	await steps(5)
	check("a corrente devolve à mesma margem, vivo", wet[0] and case.tide.bank_of(case.local_hunter.global_position) == bank and not case.local_hunter.downed)


func _cross(to: int, by_raft: bool) -> void:
	var from := 1 - to
	if by_raft:
		await stand(case.tide.shore(from), case.tide.shore(from) + Vector3(2.0 if from == 0 else -2.0, 1.2, 0))
		check("a balsa se oferece", case.target().get("do", "") == "raft")
		if roundi(case.tide.share) != from:
			case.act("raft", "")
			check("a balsa vazia veio", await until(func() -> bool: return roundi(case.tide.share) == from and case.tide.rider == 0 and case.tide.share == case.tide.goal, 900))
			await steps(10)
		case.act("raft", "")
		check("embarcou", await until(func() -> bool: return case.tide.rider == me, 120))
		check("desembarcou do outro lado", await until(func() -> bool: return case.tide.rider == 0 and case.tide.bank_of(case.local_hunter.global_position) == to, 1600))
		return
	if from == case.Tide.Bank.SQUARE and not case.tide.gate:
		await stand(plan(0, -56), plan(44, -56))
		check("trancado deste lado, não abre", case.target().get("do", "") != "gate")
		check("o portão barra a passarela", not await _quiet_walk([plan(44, -56)]))
		await _cross(to, true)
		return
	if not case.tide.gate:
		await stand(map.gate_handle() + Vector3(1.6, -0.9, 0), map.gate_handle())
		check("o portão abre por dentro", case.target().get("do", "") == "gate")
		case.act("gate", "")
		check("portão aberto", await until(func() -> bool: return case.tide.gate, 120))
		await steps(20)
	check("atravessou pela passarela", await walk([plan(46, -56), plan(-2, -56)] if to == case.Tide.Bank.SQUARE else [plan(-2, -56), plan(46, -56)]) and case.tide.bank_of(case.local_hunter.global_position) == to)


func _quiet_walk(points: Array) -> bool:
	var hunter: CharacterBody3D = case.local_hunter
	return await until(func() -> bool:
		var to: Vector3 = (points[0] - hunter.global_position) * Vector3(1, 0, 1)
		hunter.velocity = to.normalized() * 4.0 + Vector3(0, hunter.velocity.y - 0.28, 0)
		hunter.move_and_slide()
		return to.length() < 1.0, 900)


## Onde o preso acorda: na sala do fundo do covil.
func _cell() -> Vector3:
	return case.night.stage.to_world(case.night.stage.body_spots[0])


func _held_at(peer: int) -> Vector3:
	return case.night.stage.to_world(case.night.sync.view.held[peer][2])


func _go_rescue(victim: int) -> void:
	var goal: int = case.tide.bank_of(_held_at(victim))
	await _cross(goal, "--balsa" in OS.get_cmdline_user_args() or goal == case.Tide.Bank.PORT)
	var cell: Vector3 = _held_at(victim)
	# Pela porta da frente e pela do fundo, a pé.
	var size: Vector3 = map.places[case.lair].size
	var door := size.x * 0.28
	check("entrou no covil a pé", await walk(([plan(-50, -50), plan(-50, Map.BUILDINGS.cinema[1])] if case.lair == "cinema" else [plan(62, 48), plan(62, Map.BUILDINGS[case.lair][1])]) + [map.at(case.lair, 0, 0, size.z * 0.5 + 4.0), map.at(case.lair, 0, 0, size.z * 0.5 - 1.2)] + _inner(door, size) + [map.at(case.lair, 2.6, 0, -size.z * 0.5 + 6.2)]))
	await stand(cell + (case.local_hunter.global_position - cell).normalized() * 1.3, cell + Vector3.UP * 1.1)
	check("o preso está ao alcance", case.target() == {"do": "rescue", "id": str(victim)})
	case._interact()
	check("soltou o parceiro na outra margem", await until(func() -> bool: return not case.night.is_held(victim), 600))


func _inner(door: float, size: Vector3) -> Array:
	var back := -size.z * 0.5 + map.BACK
	if case.lair == "cinema":
		return [map.at("cinema", -3.6, 0, 8.4), map.at("cinema", -3.6, 0, 6.2), map.at("cinema", -0.6, 0, 6.2), map.at("cinema", -0.6, 0, -1.9), map.at("cinema", door, 0, -2.0), map.at("cinema", door, 0, -4.0)]
	return [map.at(case.lair, door, 0, back + 1.4), map.at(case.lair, door, 0, back - 1.2)]


func _guest() -> void:
	check("noite no convidado", await until(func() -> bool: return world.case != null and world.case.tide != null, 9000))
	case = world.case
	if case == null or case.tide == null:
		return
	await steps(60)
	_apart(case.Tide.Bank.PORT)
	await _wash()
	check("alguém foi capturado", await until(func() -> bool: return not case.night.sync.view.held.is_empty() and case.night.sync.view.held.values()[0][0] == 1, 4000))
	var victim: int = case.night.sync.view.held.keys()[0]
	if victim == me:
		check("preso no covil", case.local_hunter.captive == &"caged")
		check("o parceiro atravessou e soltou", await until(func() -> bool: return not case.night.is_held(me), 7000))
		check("livre de novo", case.local_hunter.captive == &"")
	else:
		await _go_rescue(victim)
	await steps(60)
