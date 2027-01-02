## A prova da estrada do C5, sem tela.
##   solo:  godot4 --headless --fixed-fps 60 --path game --script res://tests/ride_smoke.gd
##     -- --ritmo     quatro voltas com um motorista que responde em 2,5 s, e o que acontece quando
##     -- --desvio    quanto tempo se pode largar o volante em cada ponto, com e sem o puxão
##     -- --comandos  mouse, teclado e controle de verdade, pela tela da prova
##   dupla: ... --script res://tests/ride_smoke.gd -- --host [--dirige=convidado]
##          e, em outro processo, as mesmas opções com --guest no lugar de --host
##          --parte=carona | motorista | viagem | rio faz só um pedaço (cerca de 1 min cada)
##   atraso de rede: tools/atraso_udp.py no meio, e --port=N no convidado
extends SceneTree

const RideWorld := preload("res://scripts/cases/remanso/ride_world.gd")
const Ground := preload("res://scripts/cases/remanso/ride_ground.gd")
const Texts := preload("res://scripts/cases/remanso/ride_texts.gd")
const Pilot := preload("res://scripts/car/road_pilot.gd")
const PORT := 24691
const LIMIT := 420000

var world: RideWorld
var failures := 0
var pilot := Pilot.new()
var driving := false
var pace := 8.6
## Guardados por quadro: maior salto do carro entre dois quadros e maior distância da pista.
var jump := 0.0
var _was := Vector3.INF
var part := ""


func _initialize() -> void:
	await process_frame
	if DirAccess.dir_exists_absolute("res://../docs"):
		_texts()
	var args := OS.get_cmdline_user_args()
	if "--host" in args or "--guest" in args:
		await _duo("--host" in args, "--dirige=convidado" in args)
	elif "--ritmo" in args:
		await _rhythm()
	elif "--desvio" in args:
		await _drift()
	elif "--comandos" in args:
		await _controls()
	else:
		await _solo()


func check(what: String, ok: bool) -> void:
	print(("ok   " if ok else "FALHA ") + what)
	if not ok:
		failures += 1


func finish() -> void:
	print(world.ride.measure.report())
	print("RIDE_SMOKE ", "OK" if failures == 0 else "FALHOU (%d)" % failures)
	quit(mini(failures, 1))


func _process(_delta: float) -> bool:
	if Time.get_ticks_msec() > LIMIT:
		print("RIDE_SMOKE TEMPO ESGOTADO fase %s" % (world.ride.Phase.keys()[world.ride.phase] if world != null and world.ride != null else "?"))
		quit(2)
	return false


func _texts() -> void:
	var said := FileAccess.get_file_as_string("res://../docs/secoes/C5_FALAS.md")
	if said.is_empty():
		return
	var lost: Array[String] = []
	var all: Array = []
	for entry: Array in Texts.FIRST + Texts.SECOND + Texts.ALONE:
		all.append_array(entry)
	all.append_array(Texts.ENTER + Texts.BESIDE + Texts.WILLING + Texts.LOST + [Texts.YIELDED, Texts.REFUSED, Texts.AT_WHEEL, Texts.GATE, Texts.WINDOW, Texts.PARTNER, Texts.CRANK])
	for entry: Array in Texts.TRIP:
		all.append(entry[1])
	for line: String in all:
		if line != "" and not said.contains(line):
			lost.append(line)
	check("falas iguais às aprovadas %s" % [lost], lost.is_empty())


## O motorista de mentira: segue a pista no sentido da planta e corrige o puxão.
func _steer() -> void:
	var car := world.car
	var at := Ground.along(car.global_position).x
	pilot.path = PackedVector3Array()
	for i in range(1, 40):
		pilot.path.append(Ground.pose(at + i * 4.0).origin)
	pilot.index = 0
	pilot.top_speed = pace
	var was := [car.throttle, car.brake, car.steer, car.handbrake]
	pilot.drive(car)
	world.test_input = {"throttle": car.throttle, "brake": car.brake, "steer": car.steer, "handbrake": false}
	car.throttle = was[0]
	car.brake = was[1]
	car.steer = was[2]
	car.handbrake = was[3]


func step() -> void:
	if world != null and world.car != null:
		if driving and world.seats.peers[0] == world._me:
			_steer()
		elif driving:
			world.test_input = {}
		if _was != Vector3.INF and world.ride.phase != world.ride.Phase.DARK:
			jump = maxf(jump, world.car.global_position.distance_to(_was))
		_was = world.car.global_position
	await physics_frame


func until(test: Callable, seconds: float) -> bool:
	var left := seconds * 60.0
	while not test.call():
		left -= 1.0
		if left < 0.0:
			return false
		await step()
	return true


func park() -> void:
	driving = false
	world.test_input = {"brake": 1.0, "handbrake": true}
	await until(func() -> bool: return absf(world.car.speed) < 0.4, 8.0)


func near_curve(metres: float) -> void:
	world.put_car(Ground.pose(Ground.mark(Ground.CURVE) - metres).translated(Vector3(0, 0.15, 0)))
	world.ride._last_along = Ground.mark(Ground.CURVE) - metres
	_was = Vector3.INF
	for i in range(4):
		await step()


func cold() -> void:
	var ride := world.ride
	if not ride.question.is_empty() and not ride.question.get("sent", false):
		ride.answer(not ride.question.hot_left)


func hot() -> void:
	var ride := world.ride
	if not ride.question.is_empty() and not ride.question.get("sent", false):
		ride.answer(ride.question.hot_left)


func _solo() -> void:
	world = RideWorld.new()
	world.name = "OpenWorld"
	root.add_child(world)
	check("mundo abre", world.setup(PackedInt32Array([1])))
	var ride := world.ride
	var P: Dictionary = ride.Phase
	check("circuito de 944 m", absf(Ground.length - 944.0) < 3.0)
	world.test_input = {}
	await until(func() -> bool: return world.terrain.has_ground(world.car.global_position), 2.0)
	for i in range(30):
		await step()
	world.seat_all([1, 0] as Array[int])
	ride.force_look = 0.0
	driving = true
	ride.on_curve = false
	ride._pass_cool = 200.0
	var start := Ground.along(world.car.global_position).x
	var clock := 0.0
	var farthest := 0.0
	while ride.lap < 1 and clock < 240.0:
		await step()
		clock += 1.0 / 60.0
		farthest = maxf(farthest, Ground.along(world.car.global_position).y)
	check("uma volta inteira a uns 31 km/h: %.0f s, no máximo a %.1f m do meio" % [clock, farthest], ride.lap == 1 and farthest < 3.3)
	check("ponte: sem cair", world.car.global_position.y > 2.5 and start >= 0.0)

	# Primeira carona: três recusas.
	ride._pass_cool = 0.0
	ride.on_curve = true
	await near_curve(90.0)
	check("ela entra depois da curva", await until(func() -> bool: return ride.phase == P.TALK, 60.0))
	check("sem ninguém na curva enquanto ela está no carro", not ride.on_curve)
	var asked := 0
	while ride.phase == P.TALK and asked < 2000:
		cold()
		await step()
		asked += 1
	check("três recusas, e ela vai embora", ride.phase == P.IDLE and ride.refusals >= 3)

	# Segunda: motor morto e a troca.
	check("ela volta à curva longe dos olhos", await until(func() -> bool: return ride.on_curve, 120.0))
	ride._pass_cool = 0.0
	await near_curve(80.0)
	await until(func() -> bool: return ride.phase == P.TALK, 60.0)
	check("o motor morre", await until(func() -> bool:
		cold()
		return ride.phase == P.STALL, 60.0))
	await until(func() -> bool: return absf(world.car.speed) < 0.9, 30.0)
	var far: float = ride.creep()
	for i in range(120):
		await step()
	check("parados, ela vem andando", ride.creep() < far - 1.5)
	ride.ask("crank")
	check("o motor pega", ride.phase == P.TALK)
	check("a troca no solo", await until(func() -> bool: return ride.phase == P.THROWN, 60.0))
	await until(func() -> bool: return ride._flights == 0, 40.0)
	var gap: float = world.position_of(1).distance_to(world.car.global_position)
	check("a pé, com o carro parado adiante: %.0f m" % gap, world.seats.seat_of(1) < 0 and gap > 35.0 and gap < 95.0)
	world.put_person(1, world.car.global_transform * Vector3(-1.5, 0.2, 0.3), 0.0)
	await step()
	await step()
	check("oferece a chave", world.offer.get("kind", "") == "key")
	ride.ask("key")
	await step()
	check("a chave resolve", ride.phase == P.IDLE and ride.missing == 0)
	world.ask("sit", 0)
	await step()
	check("volta ao volante", world.seats.seat_of(1) == 0)

	# Ceder: ela leva o carro até a água.
	ride.on_curve = true
	ride._pass_cool = 0.0
	ride._rides = 0
	await near_curve(80.0)
	await until(func() -> bool: return ride.phase == P.TALK, 60.0)
	ride.force_look = 1.0
	check("ceder tudo entrega o volante", await until(func() -> bool:
		hot()
		return ride.phase == P.DRAG, 90.0))
	clock = 0.0
	while ride.phase == P.DRAG and clock < 80.0:
		await step()
		clock += 1.0 / 60.0
	check("ela o leva à água em %.0f s" % clock, ride.phase == P.DARK and clock <= 70.0)
	check("e vocês acordam na margem", await until(func() -> bool: return ride.phase == P.IDLE, 10.0) and world.seats.peers == [0, 0] and world.car.global_position.y > 2.5)
	world.ask("sit", 0)
	for i in range(10):
		await step()

	# Retomar o volante no meio do caminho.
	ride.on_curve = true
	ride._pass_cool = 0.0
	ride._rides = 0
	await near_curve(80.0)
	await until(func() -> bool:
		hot()
		return ride.phase == P.DRAG, 120.0)
	for i in range(240):
		await step()
	check("dá para retomar", world.offer.get("kind", "") == "retake")
	ride.ask("retake")
	check("retomado", ride.phase == P.IDLE)

	# Dizer sim.
	ride.force_look = 0.0
	ride.on_curve = true
	ride._pass_cool = 200.0
	ride._rides = 2
	await near_curve(0.0)
	await park()
	check("aceitar na curva", world.offer.get("kind", "") == "accept")
	ride.ask("accept")
	check("ela leva", ride.phase == P.TRIP)
	driving = true
	clock = 0.0
	while ride.phase == P.TRIP and clock < 120.0:
		await step()
		clock += 1.0 / 60.0
	check("a viagem até o portão: %.0f s" % clock, ride.phase == P.GATE and clock > 50.0 and clock < 90.0)
	finish()


# --- Dupla -------------------------------------------------------------------------------

func _duo(host: bool, guest_drives: bool) -> void:
	var port := PORT
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--parte="):
			part = arg.trim_prefix("--parte=")
		elif arg.begins_with("--port="):
			port = int(arg.trim_prefix("--port="))
	var peer := ENetMultiplayerPeer.new()
	if host:
		peer.create_server(port, 1)
	else:
		peer.create_client("127.0.0.1", port)
	var api := root.multiplayer
	api.multiplayer_peer = peer
	while api.get_peers().is_empty():
		await process_frame
	var guest := api.get_peers()[0] if host else api.get_unique_id()
	world = RideWorld.new()
	world.name = "OpenWorld"
	world.hide()
	# Os dois montam juntos; a rede espera.
	for link: ENetPacketPeer in [peer.get_peer(guest if host else 1)]:
		link.set_timeout(0, 90000, 120000)
	await create_timer(0.5).timeout
	root.add_child(world)
	check("mundo abre", world.setup(PackedInt32Array([1, guest])))
	var ride := world.ride
	var P: Dictionary = ride.Phase
	world.test_input = {}
	ride.force_look = 0.0
	driving = true
	var wheel := guest if guest_drives else 1
	var rider := 1 if guest_drives else guest
	await create_timer(6.0).timeout
	if not host:
		await _guest(ride, P)
		return
	world.seat_all([wheel, rider] as Array[int])
	check("os dois sentados", await until(func() -> bool: return world.seats.peers[0] == wheel, 4.0))
	if part in ["", "carona"]:
		await _duo_rider(ride, P, guest_drives, wheel, rider)
	if part in ["", "motorista"]:
		await _duo_driver(ride, P, guest_drives, wheel, rider)
	if part in ["", "viagem"]:
		await _duo_trip(ride, P, guest_drives, wheel)
	if part in ["", "rio"]:
		await _duo_river(ride, P)
	_tell_guest("end")
	await create_timer(1.5).timeout
	finish()


func _duo_rider(ride: Node3D, P: Dictionary, guest_drives: bool, wheel: int, rider: int) -> void:
	# Primeira carona, curta, e a força no volante de quem dirige.
	ride._rides = 0
	await near_curve(60.0)
	check("ela entra", await until(func() -> bool: return ride.phase == P.TALK, 60.0) and ride.target == wheel and ride.seat == -1)
	var worst := 0.0
	ride.given = 0.6
	for i in range(420):
		ride.given = maxf(ride.given, 0.55)
		await step()
		worst = maxf(worst, Ground.along(world.car.global_position).y)
	check("com o puxão, o motorista ainda segura a pista: até %.1f m do meio" % worst, worst < 4.2)
	check("três recusas", await until(func() -> bool:
		if ride.target == 1:
			cold()
		return ride.phase == P.IDLE, 60.0))

	# Some o carona.
	ride._rides = 1
	ride.on_curve = true
	ride._pass_cool = 0.0
	await near_curve(60.0)
	check("o motor morre", await until(func() -> bool:
		if ride.target == 1:
			cold()
		return ride.phase == P.STALL, 90.0))
	await until(func() -> bool: return absf(world.car.speed) < 0.9, 20.0)
	_tell_guest("crank" if guest_drives else "")
	if not guest_drives:
		ride.ask("crank")
	check("pega de novo", await until(func() -> bool: return ride.phase == P.TALK, 6.0))
	check("some o carona", await until(func() -> bool: return ride.missing == rider, 60.0))
	await until(func() -> bool: return world.seats.seat_of(rider) < 0, 3.0)
	var gap: float = world.position_of(rider).distance_to(world.car.global_position)
	check("ele acorda na estrada, a %.0f m" % gap, gap > 90.0)
	# O motorista dá a volta e o encontra.
	var metres := Ground.along(world.position_of(rider)).x
	world.put_car(Ground.pose(metres - 60.0).translated(Vector3(0, 0.15, 0)))
	_was = Vector3.INF
	await until(func() -> bool: return world.car.global_position.distance_to(world.position_of(rider)) < 8.0, 40.0)
	_tell_guest("brake")
	await park()
	check("ao encontrá-lo, ela some", await until(func() -> bool: return ride.phase == P.IDLE, 8.0))
	world.seat_all([wheel, rider] as Array[int])
	await until(func() -> bool: return ride.missing == 0, 4.0)
	check("os dois de novo", ride.missing == 0)


func _duo_driver(ride: Node3D, P: Dictionary, guest_drives: bool, wheel: int, rider: int) -> void:
	# Some o motorista.
	_tell_guest("drive")
	driving = true
	ride._rides = 2
	ride.on_curve = true
	ride._pass_cool = 0.0
	await near_curve(60.0)
	await until(func() -> bool: return ride.phase == P.TALK, 60.0)
	ride._stalled = true
	jump = 0.0
	check("some o motorista", await until(func() -> bool: return ride.phase == P.WHEEL, 60.0) and ride.missing == wheel and world.seats.peers[0] == 0)
	check("quem simula agora é o anfitrião", world.car.driving)
	var held := 999.0
	for i in range(240):
		await step()
		held = minf(held, world.car.speed)
	check("o carro segue andando na passagem: mínimo %.1f m/s" % held, held > 2.0)
	check("o carro não salta: %.2f m num quadro" % jump, jump < 1.2)
	if guest_drives:
		ride.ask("handbrake")
	else:
		_tell_guest("handbrake")
	check("o freio de mão para o carro", await until(func() -> bool: return ride.braking and absf(world.car.speed) < 1.0, 10.0))
	if guest_drives:
		ride.ask("wheel")
	else:
		_tell_guest("wheel")
	check("o carona assume", await until(func() -> bool: return world.seats.peers[0] == rider, 6.0))
	check("e ela some", ride.phase == P.IDLE)
	world.seat_all([wheel, rider] as Array[int])
	await until(func() -> bool: return ride.missing == 0 and world.seats.peers[0] == wheel, 4.0)


func _duo_trip(ride: Node3D, P: Dictionary, guest_drives: bool, wheel: int) -> void:
	# A viagem aceita, com quem dirige simulando o caminho dela.
	var worst := 0.0
	ride.on_curve = true
	ride._pass_cool = 500.0
	ride._rides = 3
	_tell_guest("brake")
	driving = false
	world.test_input = {"brake": 1.0, "handbrake": true}
	await near_curve(0.0)
	for i in range(90):
		await step()
	if guest_drives:
		_tell_guest("accept")
	else:
		ride.ask("accept")
	check("aceitam", await until(func() -> bool: return ride.phase == P.TRIP, 5.0))
	check("a autoridade não muda: simula quem está ao volante", world.car.driving == (wheel == 1))
	jump = 0.0
	var clock := 0.0
	while ride.phase == P.TRIP and clock < 110.0:
		await step()
		clock += 1.0 / 60.0
		if ride._clock > 1.0:
			worst = maxf(worst, Ground.along(world.car.global_position).y)
	check("a viagem: %.0f s, até %.1f m do meio, salto de %.2f m" % [clock, worst, jump], ride.phase == P.GATE and worst < 4.0 and jump < 1.2)

	await until(func() -> bool: return ride.phase == P.IDLE, 12.0)


func _duo_river(ride: Node3D, P: Dictionary) -> void:
	# Ceder, com quem dirige simulando até a água.
	_tell_guest("drive")
	driving = true
	ride._rides = 0
	ride.on_curve = true
	ride._pass_cool = 0.0
	await near_curve(60.0)
	await until(func() -> bool: return ride.phase == P.TALK, 60.0)
	var clock := 0.0
	ride.given = 1.0
	check("ela toma o volante", await until(func() -> bool: return ride.phase == P.DRAG, 5.0))
	while ride.phase == P.DRAG and clock < 80.0:
		await step()
		clock += 1.0 / 60.0
	check("até a água em %.0f s" % clock, ride.phase == P.DARK)
	check("os dois na margem", await until(func() -> bool: return ride.phase == P.IDLE and world.seats.peers == [0, 0], 8.0) and world.car.global_position.y > 2.5)


## Os recados do teste vão pelo próprio jogo: um texto a uma só pessoa.
func _tell_guest(what: String) -> void:
	if what != "":
		world.ride._hear.rpc_id(world.peer_ids[1], "#" + what, world.peer_ids[1])


func _guest(ride: Node3D, P: Dictionary) -> void:
	var stretch := 0.0
	var order := ""
	while true:
		await step()
		var said: String = ride.ui._line.text
		if said.begins_with("“#"):
			order = said.trim_prefix("“#").trim_suffix("”")
			ride.ui._line.text = ""
			match order:
				"brake":
					driving = false
					world.test_input = {"brake": 1.0, "handbrake": true}
				"drive":
					driving = true
				"end":
					await create_timer(0.3).timeout
					check("o convidado termina na mesma fase", ride.phase == P.IDLE)
					check("nenhum salto do carro na tela dele: %.2f m" % stretch, stretch < 1.6)
					finish()
					return
				_:
					ride.ask(order)
		if ride.phase == P.TALK and ride.target == world._me and ride.given < 0.5:
			cold()
		if ride.phase in [P.TRIP, P.WHEEL, P.DRAG] and ride._clock > 1.0 and _was != Vector3.INF:
			stretch = maxf(stretch, jump)
		else:
			jump = 0.0
		if multiplayer_gone():
			check("o anfitrião saiu antes do fim", false)
			finish()
			return


func multiplayer_gone() -> bool:
	return root.multiplayer.get_peers().is_empty()


# --- Medidas ------------------------------------------------------------------------------

func _alone() -> void:
	world = RideWorld.new()
	world.name = "OpenWorld"
	root.add_child(world)
	world.setup(PackedInt32Array([1]))
	world.test_input = {}
	for i in range(40):
		await step()
	world.seat_all([1, 0] as Array[int])


## Quatro voltas como alguém jogaria: responde em 2,5 s, recusa quase sempre, dá partida, vai
## a pé até o carro e, na última, aceita.
func _rhythm() -> void:
	await _alone()
	var ride := world.ride
	var P: Dictionary = ride.Phase
	var clock := 0.0
	var spent := {}
	var was := -1
	var open := 0.0
	var hold := 0.0
	ride.force_look = 0.12
	driving = true
	while clock < 560.0 and ride.phase != P.GATE:
		await step()
		clock += 1.0 / 60.0
		var phase: int = ride.phase
		if phase != was:
			print("  %3.0f s  volta %d  %s" % [clock, ride.lap, P.keys()[phase]])
			was = phase
			hold = 0.0
		spent[phase] = spent.get(phase, 0.0) + 1.0 / 60.0
		open = open + 1.0 / 60.0 if not ride.question.is_empty() else 0.0
		if open > 2.5:
			if randf() < 0.25:
				hot()
			else:
				cold()
			open = 0.0
		hold += 1.0 / 60.0
		if phase == P.STALL and absf(world.car.speed) < 0.8 and hold > 6.0:
			ride.ask("crank")
		elif phase == P.THROWN and ride._flights == 0 and hold > 16.0:
			# O tempo de andar até lá, e a porta.
			world.put_person(1, world.car.global_transform * Vector3(-1.5, 0.2, 0.3), 0.0)
			await step()
			ride.ask("key")
			world.ask("sit", 0)
		elif phase == P.DRAG and hold > 6.0:
			ride.ask("retake")
		elif phase == P.IDLE and ride.lap >= 2 and ride.on_curve and ride._rides >= 2 and world.car.global_position.distance_to(Ground.pose(Ground.mark(Ground.CURVE)).origin) < 30.0:
			pace = 3.0 if world.car.global_position.distance_to(Ground.pose(Ground.mark(Ground.CURVE)).origin) > 11.0 else 0.0
			if absf(world.car.speed) < 0.9:
				ride.ask("accept")
				pace = 8.6
	for phase: int in spent:
		print("  %s: %.0f s, %.0f%%" % [P.keys()[phase], spent[phase], spent[phase] / clock * 100.0])
	check("chega ao portão em %.0f s, %d caronas" % [clock, ride._rides], ride.phase == P.GATE)
	finish()


## Solta o volante onde está e conta até a roda sair da pista.
func _drift() -> void:
	await _alone()
	var ride := world.ride
	driving = true
	for given: float in [0.0, 0.3, 0.6, 0.9]:
		var times: Array[float] = []
		for k in range(14):
			ride.phase = ride.Phase.IDLE
			ride._pass_cool = 999.0
			world.put_car(Ground.pose(k * Ground.length / 14.0 + 12.0).translated(Vector3(0, 0.15, 0)))
			driving = true
			for i in range(200):
				await step()
			driving = false
			ride.phase = ride.Phase.TALK
			ride.target = 1
			var time := 0.0
			world.test_input = {"throttle": 0.35, "steer": (world.test_input as Dictionary).get("steer", 0.0)}
			while time < 8.0 and Ground.along(world.car.global_position).y < 4.2:
				ride.given = given
				ride._wait = 9.0
				ride.refusals = 0
				await step()
				time += 1.0 / 60.0
			times.append(time)
		times.sort()
		print("  cedeu %.0f%%: o pior ponto dá %.1f s, o do meio %.1f s" % [given * 100.0, times[0], times[7]])
		if given == 0.0:
			check("sem o puxão, dá tempo de ler uma resposta curta no ponto médio", times[7] > 1.4)
	finish()


func _controls() -> void:
	var Launcher: GDScript = load("res://scripts/cases/remanso/ride_launcher.gd")
	var launcher: Node = Launcher.new()
	root.add_child(launcher)
	if launcher.world == null:
		launcher.begin(PackedInt32Array([1]))
	world = launcher.world
	var ride := world.ride
	for i in range(40):
		await step()
	world.seat_all([1, 0] as Array[int])
	world.car.lights_on = true
	var throttle := InputEventJoypadMotion.new()
	throttle.axis = JOY_AXIS_TRIGGER_RIGHT
	throttle.axis_value = 1.0
	Input.parse_input_event(throttle)
	for i in range(120):
		await step()
	check("gatilho do controle acelera: %.1f m/s" % world.car.speed, world.car.speed > 3.0)
	ride._rides = 0
	ride._warn()
	ride.force_look = 0.0
	for entry: Array in [["botão esquerdo", InputEventMouseButton.new(), true], ["botão direito", InputEventMouseButton.new(), false], ["tecla 1", InputEventKey.new(), true], ["LB", InputEventJoypadButton.new(), true], ["RB", InputEventJoypadButton.new(), false]]:
		ride.refusals = 0
		ride.given = 0.5
		world.put_car(Ground.pose(300.0).translated(Vector3(0, 0.15, 0)))
		await until(func() -> bool: return not ride.question.is_empty(), 20.0)
		var event: InputEvent = entry[1]
		if event is InputEventMouseButton:
			event.button_index = MOUSE_BUTTON_LEFT if entry[2] else MOUSE_BUTTON_RIGHT
		elif event is InputEventKey:
			event.physical_keycode = KEY_1
		else:
			event.button_index = JOY_BUTTON_LEFT_SHOULDER if entry[2] else JOY_BUTTON_RIGHT_SHOULDER
		event.pressed = true
		var hot_left: bool = ride.question.get("hot_left", false)
		var before: float = ride.given
		Input.parse_input_event(event)
		await step()
		await step()
		check("%s responde" % entry[0], ride.question.is_empty() and (ride.given > before) == (hot_left == entry[2]))
	world.put_car(Ground.pose(300.0).translated(Vector3(0, 0.15, 0)))
	var glass := InputEventJoypadButton.new()
	glass.button_index = JOY_BUTTON_DPAD_LEFT
	glass.pressed = true
	Input.parse_input_event(glass)
	await step()
	await step()
	check("direcional abre o vidro", ride.window)
	throttle = throttle.duplicate()
	throttle.axis_value = 0.0
	Input.parse_input_event(throttle)
	ride._enter(ride.Phase.STALL)
	await until(func() -> bool: return absf(world.car.speed) < 1.0, 20.0)
	var hand := InputEventKey.new()
	hand.physical_keycode = KEY_E
	hand.pressed = true
	Input.parse_input_event(hand)
	check("segurar E dá a partida", await until(func() -> bool: return ride.phase == ride.Phase.TALK, 4.0))
	check("a tecla aparece na tela", launcher.ui.prompt != null)
	finish()
