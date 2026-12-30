## Mundo aberto e Maverick, sem tela.
##   godot4 --headless --fixed-fps 60 --path game --script res://tests/world_smoke.gd
##   dupla: ... --script res://tests/world_smoke.gd -- --host   e, em outro processo, -- --guest
extends SceneTree

const World := preload("res://scripts/world/world_data.gd")
const Locations := preload("res://scripts/world/locations.gd")
const OpenWorld := preload("res://scripts/world/open_world.gd")
const Pilot := preload("res://scripts/car/road_pilot.gd")
const Catalog := preload("res://scripts/cases/case_catalog.gd")
const Fuel := preload("res://scripts/car/car_fuel.gd")
const PORT := 24689

var world: OpenWorld
var failures := 0
var entered: Array[String] = []


func _initialize() -> void:
	await process_frame
	var args := OS.get_cmdline_user_args()
	if "--host" in args or "--guest" in args:
		_duo("--host" in args)
	else:
		_solo()


## Um erro no meio do teste nunca deixa o processo preso. Tempo de relógio, porque com
## --fixed-fps o do jogo corre mais rápido.
func _process(_delta: float) -> bool:
	if Time.get_ticks_msec() > 100000:
		print("WORLD_SMOKE TEMPO ESGOTADO")
		quit(2)
	return false


func check(what: String, ok: bool) -> void:
	print(("ok   " if ok else "FALHA ") + what)
	if not ok:
		failures += 1


func finish() -> void:
	print("WORLD_SMOKE ", "OK" if failures == 0 else "FALHOU (%d)" % failures)
	quit(mini(failures, 1))


func steps(count: int) -> void:
	for i in range(count):
		await physics_frame


func until(test: Callable, seconds: float) -> bool:
	var end := Time.get_ticks_msec() + int(seconds * 1000.0)
	var frames := int(seconds * 60.0)
	while not test.call():
		frames -= 1
		if frames < 0 and Time.get_ticks_msec() > end:
			return false
		await physics_frame
	return true


func beside(id: int, local: Vector3) -> void:
	var at: Vector3 = world.car.global_transform * local
	at.y = maxf(at.y, World.height_at(at.x, at.z)) + 0.1
	world.hunters[id].global_position = at
	world.hunters[id].velocity = Vector3.ZERO


func open(peers: PackedInt32Array) -> void:
	world = OpenWorld.new()
	world.name = "OpenWorld"
	root.add_child(world)
	world.test_input = {}
	check("mundo abre", world.setup(peers))
	world.location_entered.connect(func(id: String, _peer: int) -> void: entered.append(id))


## Estaciona de frente num ponto da estrada.
func put_on_road(road: int, index: int) -> void:
	var points: PackedVector3Array = World.roads[road].points
	var along := (points[index + 1] - points[index]) * Vector3(1, 0, 1)
	world._put_car(Transform3D(Basis.looking_at(along.normalized()), points[index] + Vector3(0, 0.3, 0)))


func _solo() -> void:
	open(PackedInt32Array([1]))
	for entry: Dictionary in Catalog.CASES:
		var place := Locations.find(entry.id)
		check("lugar de %s" % entry.id, not place.is_empty() and place.parking is Transform3D
			and World.water_level_at(place.center.x, place.center.z) < place.center.y)
	await steps(40)
	check("chegou no posto", "posto" in entered)
	check("carro em pé no chão", absf(world.car.global_position.y - world.height_at(world.car.global_position.x, world.car.global_position.z)) < 0.25)

	beside(1, Vector3(-1.5, 0, 0.1))
	await steps(3)
	check("oferece o volante", world.offer.get("kind") == "sit" and world.offer.get("value") == 0)
	world.ask("sit", 0)
	await steps(3)
	check("sentou e ligou", world.seats.peers[0] == 1 and world.car.engine_on)
	world.ask("swap")
	await steps(3)
	check("passou para o carona", world.seats.peers == ([0, 1] as Array[int]))
	world.ask("swap")
	await steps(3)

	# Do posto até Barro Preto, com ponte de regras completa: gasolina e chegada.
	put_on_road(3, 4)
	var pilot := Pilot.new()
	pilot.path = World.roads[3].points.slice(4)
	var before := world.fuel.left
	var clock := 0
	var sank := false
	while not pilot.done() and clock < 60 * 200:
		await physics_frame
		clock += 1
		pilot.drive(world.car)
		sank = sank or world.stuck.stuck
		world.test_input = {"throttle": world.car.throttle, "brake": world.car.brake, "steer": world.car.steer}
	check("dirigiu até Barro Preto em %d s" % (clock / 60), pilot.done())
	check("passou embalado pela lama", not sank)
	print("     gasolina gasta: %d s de tanque" % int(before - world.fuel.left))
	check("gastou gasolina na medida", before - world.fuel.left > clock / 60.0 * 0.35 and before - world.fuel.left <= clock / 60.0 + 1.0)
	world.test_input = {"handbrake": true, "brake": 1.0}
	await steps(180)
	check("freou", absf(world.car.speed) < 0.3)

	# Atolar e sair sozinho, com o pneu calçado.
	var trap: Dictionary = World.traps[2]
	world._put_car(Transform3D(Basis.looking_at(trap.along * Vector3(1, 0, 1)), trap.at + Vector3(0, 0.3, 0)))
	world.test_input = {"throttle": 1.0}
	check("atola parado na lama", await until(func() -> bool: return world.stuck.stuck, 6))
	await steps(240)
	check("acelerar sozinho não basta", world.stuck.stuck)
	world.test_input = {}
	world.ask("leave")
	await steps(3)
	beside(1, Vector3(0, 0, 2.8))
	await steps(3)
	check("oferece calçar", world.offer.get("kind") == "plank")
	world.ask("plank")
	beside(1, Vector3(-1.5, 0, 0.1))
	await steps(3)
	world.ask("sit", 0)
	await steps(3)
	world.test_input = {"throttle": 1.0}
	check("sai com a tábua", await until(func() -> bool: return not world.stuck.stuck, 8))
	await steps(240)
	check("deixou a lama", world.car.global_position.distance_to(trap.at) > World.TRAP_RADIUS)

	# Sem gasolina: galão reserva, galão achado e bomba.
	world.fuel.left = 0.2
	check("motor morre sem gasolina", await until(func() -> bool: return not world.car.engine_on, 4))
	world.test_input = {"handbrake": true}
	await steps(400)
	world.ask("leave")
	await steps(3)
	beside(1, Vector3(0, 0, 2.8))
	await steps(3)
	check("oferece o galão reserva", world.offer.get("kind") == "spare")
	world.ask("spare")
	await steps(3)
	check("galão reserva", absf(world.fuel.left - Fuel.CAN) < 1.0 and not world.fuel.spare)
	var can: Dictionary = world.places.cans[0]
	world.terrain.collide_around([can.at] as Array[Vector3], true)
	world.hunters[1].global_position = can.at + Vector3(0.6, 0.2, 0)
	await steps(3)
	check("oferece o galão achado", world.offer.get("kind") == "can")
	world.ask("can", 0)
	await steps(3)
	world.terrain.collide_around([world.car.global_position] as Array[Vector3], true)
	beside(1, Vector3(0, 0, 2.8))
	world.ask("pour")
	await steps(3)
	check("pôs o galão achado", world.fuel.left > Fuel.CAN * 1.9 and world.carrying.is_empty())
	world.car.wear = 0.5
	world.bring_back("posto")
	await steps(20)
	beside(1, Vector3(0, 0, 2.8))
	await steps(3)
	check("oferece abastecer no posto", world.offer.get("kind") == "pump")
	world.ask("pump")
	await steps(3)
	check("tanque cheio e conserto", world.fuel.left > Fuel.TANK - 1.0 and world.car.wear == 0.0)

	world.bring_back("case_06_lobisomem")
	await steps(30)
	check("chegou em Barro Preto", "case_06_lobisomem" in entered)

	# Capotado e na água.
	world.car.place(Transform3D(Basis(Vector3.FORWARD, PI * 0.95), world.car.global_position + Vector3(0, 1.8, 0)))
	await steps(120)
	beside(1, Vector3(2.4, 0, 0))
	await steps(3)
	check("oferece desvirar", world.offer.get("kind") == "lift_car")
	world.ask("lift_car")
	await steps(60)
	check("desvirou", world.car.global_basis.y.y > 0.9)
	put_on_road(0, 60)
	await steps(30)
	world.car.place(Transform3D(Basis.IDENTITY, World.river[World.river.size() / 2] + Vector3(0, 0.2, 0)))
	world.terrain.collide_around([world.car.global_position] as Array[Vector3], true)
	check("resgata do rio", await until(func() -> bool: return World.road_distance(world.car.global_position.x, world.car.global_position.z) < 3.0, 6))

	# Guardar e abrir de novo.
	world.fuel.left = 123.0
	world.mark_visited("farol")
	var saved := bytes_to_var(var_to_bytes(world.save_state())) as Dictionary
	var where := world.car.global_position
	world.bring_back("case_04_porto_amaro")
	world.fuel.left = 500.0
	world.load_state(saved)
	check("salva e carrega", world.fuel.left == 123.0 and world.visited.has("farol") and world.car.global_position.distance_to(where) < 0.5)
	finish()


func _duo(host: bool) -> void:
	var peer := ENetMultiplayerPeer.new()
	if host:
		peer.create_server(PORT, 1)
	else:
		peer.create_client("127.0.0.1", PORT)
	root.multiplayer.multiplayer_peer = peer
	check("dupla conectada", await until(func() -> bool: return root.multiplayer.get_peers().size() == 1, 20))
	var other := root.multiplayer.get_peers()[0] if root.multiplayer.get_peers().size() > 0 else 0
	var me := root.multiplayer.get_unique_id()
	open(PackedInt32Array([1, other if host else me]))
	var guest := other if host else me
	await create_timer(1.5).timeout
	if host:
		# O convidado dirige; o anfitrião vai de carona.
		check("convidado ao volante", await until(func() -> bool: return world.seats.peers[0] == guest, 15))
		check("anfitrião não simula o carro", not world.car.driving)
		beside(1, Vector3(1.5, 0, 0.1))
		await steps(5)
		world.ask("sit", 1)
		check("anfitrião de carona", await until(func() -> bool: return world.seats.peers[1] == 1, 5))
		var from := world.car.global_position
		check("carro anda aqui também", await until(func() -> bool: return world.car.global_position.distance_to(from) > 40.0, 25))
		check("gasolina corre no anfitrião", await until(func() -> bool: return world.fuel.left < Fuel.TANK - 2.0, 15))
		check("parou", await until(func() -> bool: return absf(world.car.speed) < 0.3, 20))
		world.ask("leave")
		await steps(10)
		# Atolado: o anfitrião empurra, o convidado acelera no balanço.
		var trap: Dictionary = World.traps[2]
		world._put_car.rpc(Transform3D(Basis.looking_at(trap.along * Vector3(1, 0, 1)), trap.at + Vector3(0, 0.3, 0)))
		check("atolou", await until(func() -> bool: return world.stuck.stuck, 15))
		beside(1, Vector3(0, 0, 2.8))
		await steps(5)
		check("oferece empurrar", world.offer.get("kind") == "push")
		world.ask("push", 1)
		check("saiu com os dois", await until(func() -> bool: return not world.stuck.stuck, 25))
		check("chegou longe da lama", await until(func() -> bool: return world.car.global_position.distance_to(trap.at) > 25.0, 15))
		# O convidado para e desce; o anfitrião o atropela de leve e o levanta.
		check("convidado desceu", await until(func() -> bool: return world.seats.peers[0] == 0, 20))
		beside(1, Vector3(-1.5, 0, 0.1))
		await steps(5)
		world.ask("sit", 0)
		check("anfitrião ao volante", await until(func() -> bool: return world.seats.peers[0] == 1 and world.car.driving, 5))
		var straight: PackedVector3Array = World.roads[3].points
		world._put_car.rpc(Transform3D(Basis.looking_at((straight[62] - straight[60]) * Vector3(1, 0, 1)), straight[60] + Vector3(0, 0.3, 0)))
		await create_timer(1.5).timeout
		world.car.linear_velocity = -world.car.global_basis.z * 9.0
		check("parceiro cai", await until(func() -> bool: return world.fallen[guest], 5))
		world.test_input = {"brake": 1.0, "handbrake": true}
		await until(func() -> bool: return absf(world.car.speed) < 0.3, 6)
		world.ask("leave")
		await steps(5)
		world.hunters[1].global_position = world.hunters[guest].global_position + Vector3(0.8, 0.2, 0)
		world.terrain.collide_around([world.hunters[1].global_position] as Array[Vector3], true)
		await steps(5)
		check("oferece levantar", world.offer.get("kind") == "revive")
		world.ask("revive", guest)
		check("levantou", await until(func() -> bool: return not world.fallen[guest], 3))
		await create_timer(1.5).timeout
	else:
		beside(me, Vector3(-1.5, 0, 0.1))
		await steps(20)
		world.ask("sit", 0)
		check("volante", await until(func() -> bool: return world.seats.peers[0] == me and world.car.driving, 8))
		check("carona entrou", await until(func() -> bool: return world.seats.peers[1] == 1, 10))
		put_on_road(3, 6)
		var pilot := Pilot.new()
		pilot.path = World.roads[3].points.slice(6, 40)
		var limit := Time.get_ticks_msec() + 22000
		while not pilot.done() and Time.get_ticks_msec() < limit:
			await physics_frame
			pilot.drive(world.car)
			world.test_input = {"throttle": world.car.throttle, "brake": world.car.brake, "steer": world.car.steer}
		check("percorreu o trecho", pilot.done())
		world.test_input = {"brake": 1.0, "handbrake": true}
		check("viu o atolamento", await until(func() -> bool: return world.stuck.stuck, 40))
		var end := Time.get_ticks_msec() + 25000
		while world.stuck.stuck and Time.get_ticks_msec() < end:
			await physics_frame
			world.test_input = {"throttle": 1.0 if world.stuck.window() else 0.0}
		check("saiu acelerando no balanço", not world.stuck.stuck)
		world.test_input = {"throttle": 0.8}
		var trap: Dictionary = World.traps[2]
		await until(func() -> bool: return world.car.global_position.distance_to(trap.at) > 30.0, 15)
		world.test_input = {"brake": 1.0, "handbrake": true}
		await until(func() -> bool: return absf(world.car.speed) < 0.3, 8)
		await create_timer(0.5).timeout
		world.ask("leave")
		check("desceu", await until(func() -> bool: return world.seats.peers[0] == 0, 5))
		var straight: PackedVector3Array = World.roads[3].points
		await until(func() -> bool: return world.seats.peers[0] == 1 and world.car.global_position.distance_to(straight[60]) < 3.0, 15)
		await create_timer(0.5).timeout
		beside(me, Vector3(0, 0, -8.0))
		check("caiu atropelado", await until(func() -> bool: return world.fallen.get(me, false), 20))
		check("foi levantado", await until(func() -> bool: return not world.fallen.get(me, false), 20))
	finish()
