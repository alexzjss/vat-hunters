## Mundo aberto e Maverick, sem tela.
##   godot4 --headless --fixed-fps 60 --path game --script res://tests/world_smoke.gd
##   dupla: ... --script res://tests/world_smoke.gd -- --host   e, em outro processo, -- --guest
extends SceneTree

const World := preload("res://scripts/world/world_data.gd")
const Locations := preload("res://scripts/world/locations.gd")
const OpenWorld := preload("res://scripts/world/open_world.gd")
const Builder := preload("res://scripts/world/builder.gd")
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


## O pátio do hospital segura a água, os planos são planos, e o nível muda.
func _hospital_ground() -> void:
	var dry := true
	var shape: PackedVector2Array = World.ponds["patio_hospital"].shape
	for p: Vector2 in Geometry2D.offset_polygon(shape, 3.0)[0]:
		dry = dry and World.height_at(p.x, p.y) > World.ponds["patio_hospital"].level + 0.1
	check("pátio segura a água", dry and World.water_level_at(960, -690) > World.height_at(960, -690) + 0.6 and World.surface_at(960, -690) == World.Surface.WATER)
	var flat := true
	for spot: Vector2 in [Vector2(880, -619), Vector2(897, -654), Vector2(887, -641)]:
		for turn in range(8):
			var p := spot + Vector2.from_angle(turn * PI / 4.0) * 4.5
			flat = flat and absf(World.height_at(p.x, p.y) - World.height_at(spot.x, spot.y)) < 0.25
	check("planos do hospital", flat)
	world.set_pond("patio_hospital", 40.2)
	check("nível da água muda", is_equal_approx(World.water_level_at(960, -690), 40.2))
	world.set_pond("patio_hospital", -INF)
	check("pátio esvazia", World.water_level_at(960, -690) < 1.0 and not world.water.get_node("pond_patio_hospital").visible)
	world.set_pond("patio_hospital", 40.7)
	check("pontos da represa", world.mark("represa_volante").origin.y > World.lake.level and world.mark("represa_livro") != Transform3D.IDENTITY)


## Porto Amaro: duas margens, canal, mar no cais e a maré que sobe o mar junto.
func _harbour_ground() -> void:
	var level := true
	for x in range(1450, 1516, 6):
		for z in range(970, 1119, 6):
			level = level and absf(World.height_at(x, z) - 6.0) < 0.3
	for x in range(1576, 1635, 6):
		for z in range(958, 1097, 6):
			level = level and absf(World.height_at(x, z) - 3.0) < 0.3 or (x < 1580 and absf(z - 1042) < 5)
	check("praça a 6 m e porto a 3 m", level)
	check("canal seco de dia e mar no cais", World.water_level_at(1550, 1016) < World.height_at(1550, 1016) and World.surface_at(1642, 1040) == World.Surface.WATER)
	world.set_pond("canal_porto", 2.8)
	check("maré cheia", World.water_level_at(1552, 1042) > World.height_at(1552, 1042) + 1.9 and World.water_level_at(1640, 1040) > 2.7
		and World.surface_at(1592, 1060) != World.Surface.WATER and is_equal_approx(world.water.sea.position.y, World.sea_level))
	world.set_pond("canal_porto", 0.4)
	check("maré volta", World.water_level_at(1642, 1040) < 0.5)
	world.bring_back("case_04_porto_amaro")
	await steps(30)
	check("vaga na praça", absf(world.car.global_position.y - 6.0) < 0.6)


## Remanso Fundo: o circuito fechado, a ponte sobre o braço de água e o círculo do caso,
## que não pega a estrada vizinha.
func _backwater_ground() -> void:
	const PLACE := "case_05_mulher_de_branco"
	var place := Locations.find(PLACE)
	var loop: Dictionary = World.roads.filter(func(road: Dictionary) -> bool: return road.loop)[0]
	var line: PackedVector3Array = loop.points
	var long := 0.0
	var inside := true
	for i in range(line.size() - 1):
		long += Vector2(line[i].x - line[i + 1].x, line[i].z - line[i + 1].z).length()
		inside = inside and Locations.at(line[i]).get("id") == PLACE
	check("circuito fechado de 944 m, dentro do caso", absf(long - 944.0) < 3.0 and line[0].distance_to(line[-1]) < 0.1 and inside)
	var outside := true
	for road: Dictionary in World.roads:
		if not road.loop:
			for p: Vector3 in road.points:
				outside = outside and Locations.at(p).get("id") != PLACE
	check("estrada vizinha não começa o caso", outside)
	var over := World.water_level_at(-1140, 1536)
	check("ponte sobre o remanso", World.height_at(-1140, 1536) < over - 2.0 and (loop.bridge as String).contains("1") and World.surface_at(-1186, 1532) == World.Surface.WATER)
	check("queda sem mata", World.forest_at(-1135, 1502) < 0.05 and World.forest_at(-1180, 1562) < 0.05)
	check("mata na beira do circuito", World.forest_at(-1409, 1376) > 0.3 or World.forest_at(-1378, 1318) > 0.3)
	check("vaga na rua", World.height_at(-1212, 1399) > 3.5 and place.parking.basis.z.x > 0.9)


## Anda em linha reta pelos pontos (x, z); falso se algo barra.
func _stroll(path: Array[Vector2]) -> bool:
	world.bring_back("case_04_porto_amaro")
	world.car.place(Transform3D(Basis.IDENTITY, Locations.ground(1480, 1090) + Vector3(0, 0.3, 0)))
	world.hunters[1].global_position = Locations.ground(path[0].x, path[0].y - 3.0) + Vector3(0, 0.3, 0)
	var center := Locations.ground(path[0].x, path[0].y)
	world.terrain.collide_around([center, world.car.global_position] as Array[Vector3], true)
	var base := Node3D.new()
	base.name = "poi_passeio"
	world.places.add_child(base)
	base.global_position = center
	var local := PackedVector3Array()
	for i in range(path.size() - 1):
		var parts := ceili(path[i].distance_to(path[i + 1]) / 8.0)
		for k in range(parts):
			var p := path[i].lerp(path[i + 1], float(k) / parts)
			local.append(base.to_local(Locations.ground(p.x, p.y)))
	local.append(base.to_local(Locations.ground(path[-1].x, path[-1].y)))
	var arrived := await _climb("passeio", local)
	base.free()
	return arrived


## Todo triângulo das peças convexas olha para fora, como no cilindro do Godot.
func _shapes_face_out() -> void:
	var made := Builder.new(world)
	made.tube(0.5, 2.0, Vector3.ZERO, "rust")
	var tube := made.finish()
	var mesh := (tube.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh
	check("tubo virado para fora", _turned_in(mesh) == 0 and _turned_in(CylinderMesh.new()) == 0)
	tube.queue_free()


func _turned_in(mesh: Mesh) -> int:
	var faces := mesh.get_faces()
	var bad := 0
	for i in range(0, faces.size(), 3):
		var front := (faces[i + 2] - faces[i]).cross(faces[i + 1] - faces[i])
		if front.length() > 0.000001 and front.dot(faces[i] + faces[i + 1] + faces[i + 2]) < 0.0:
			bad += 1
	return bad


## A Mina do Corvo: alturas da planta e aberturas que só existem depois que o caso assume.
func _mine_ground() -> void:
	const MINE := "case_02_galeria_fechada"
	check("três alturas da mina", absf(World.height_at(-330, -1450) - 175.0) < 1.0 and absf(World.height_at(-330, -1534) - 185.0) < 1.0 and World.height_at(-330, -1650) > 194.0)
	var spots: Array[Vector2] = [Vector2(-330, -1549), Vector2(-304, -1554), Vector2(-377, -1631), Vector2(-329, -1647), Vector2(-283, -1631)]
	# O carro vai para o meio da área: longe de todos o jogo descarrega a colisão.
	world.bring_back(MINE)
	world.car.place(Transform3D(Basis.IDENTITY, Vector3(-350, World.height_at(-350, -1590) + 0.3, -1590)))
	await steps(40)
	check("chão inteiro antes do caso", spots.all(func(at: Vector2) -> bool: return _ground_under(at)))
	world.places.hand_over(MINE)
	await steps(3)
	check("aberturas da mina", spots.all(func(at: Vector2) -> bool: return not _ground_under(at)))
	check("chão firme em volta", spots.all(func(at: Vector2) -> bool: return _ground_under(at + Vector2(3.4, 0)) and _ground_under(at + Vector2(0, 4.4))))


func _ground_under(at: Vector2) -> bool:
	var top := World.height_at(at.x, at.y)
	var ray := PhysicsRayQueryParameters3D.create(Vector3(at.x, top + 6.0, at.y), Vector3(at.x, top - 6.0, at.y), 1)
	var hit := world.get_world_3d().direct_space_state.intersect_ray(ray)
	return not hit.is_empty() and absf(hit.position.y - top) < 0.1


## O mundo não gira de novo quem está a pé: isso é do próprio caçador.
func _mouse_once() -> void:
	var hunter: Node3D = world.hunters[1]
	var before := hunter.rotation.y
	var mode := Input.mouse_mode
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	var event := InputEventMouseMotion.new()
	event.relative = Vector2(40, 0)
	event.screen_relative = event.relative
	world._unhandled_input(event)
	# Sem tela o mouse não é capturado e não há o que medir.
	if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		check("mundo não gira quem está a pé", is_equal_approx(hunter.rotation.y, before))
	Input.mouse_mode = mode


## Nenhuma pista debaixo d'água, nem nada fixo em cima dela.
func _roads_clear() -> void:
	var wet := 0
	var blocked := 0
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = BoxShape3D.new()
	(query.shape as BoxShape3D).size = Vector3(4.6, 0.9, 3.6)
	query.exclude = [world.car.get_rid(), world.hunters[1].get_rid()]
	var space := world.get_world_3d().direct_space_state
	for road: Dictionary in World.roads:
		for i in range(1, road.points.size() - 1):
			var at: Vector3 = road.points[i]
			if World.water_level_at(at.x, at.z) > at.y - 1.0:
				wet += 1
			query.transform = Transform3D(Basis.looking_at((road.points[i + 1] - road.points[i - 1]) * Vector3(1, 0, 1)), at + Vector3(0, 1.1, 0))
			if not space.intersect_shape(query, 1).is_empty():
				blocked += 1
	check("pistas acima da água", wet == 0)
	check("pistas sem obstáculo fixo", blocked == 0)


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
			and World.water_level_at(place.center.x, place.center.z) < place.center.y + 1.0)
	await steps(40)
	check("chegou no posto", "posto" in entered)
	_roads_clear()
	_shapes_face_out()
	_mouse_once()
	await _mine_ground()
	_hospital_ground()
	await _harbour_ground()
	_backwater_ground()
	world.bring_back("motel")
	await steps(5)
	check("começa perto do motel", world.car.global_position.distance_to(Locations.ground(900, 560)) < 350.0)
	world.bring_back("posto")
	await steps(40)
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

	# Danos: batida marca a lataria sem mudar a direção, e o posto limpa.
	world.bring_back("posto")
	await steps(20)
	for i in range(12):
		world._request_wear(9.0, Vector3(0.85, 0.7, -2.0 + i * 0.3))
	await steps(3)
	check("amassados no limite", world.car.dents.size() <= 8 and world.car.wear > 0.9 and world.car.dead_beam)
	beside(1, Vector3(0, 0, 2.8))
	world.ask("pump")
	await steps(3)
	check("posto conserta", world.car.dents.is_empty() and world.car.wear == 0.0 and not world.car.dead_beam)

	# Os 8 lugares: tudo o que há para ler e pegar está ao alcance de quem está em pé.
	var kinds := {}
	for i in range(world.places.finds.size()):
		var find: Dictionary = world.places.finds[i]
		kinds[find.place] = kinds.get(find.place, 0) + 1
	check("8 lugares com achados", kinds.size() == 8 and kinds.values().min() >= 4)
	var opened: Array[String] = []
	world.paper_opened.connect(func(title: String, _text: String) -> void: opened.append(title))
	var unreachable: Array[String] = []
	for i in range(world.places.finds.size()):
		var find: Dictionary = world.places.finds[i]
		if not await _reach(i):
			unreachable.append("%s %s %d" % [find.place, find.kind, find.index])
		elif find.kind == "paper":
			world.read(i)
		else:
			world.ask("take", i)
			await steps(2)
	check("achados ao alcance: fora %s" % [unreachable], unreachable.is_empty())
	check("papéis abrem", opened.size() == world.places.finds.filter(func(f: Dictionary) -> bool: return f.kind == "paper").size())
	check("8 lembranças no carro", world.keepsakes.size() == 8 and world.car.dash._hung.size() == 8)

	check("atravessa a rua baixa a pé", await _stroll([Vector2(1500, 1042), Vector2(1530, 1042), Vector2(1552, 1042), Vector2(1575, 1042), Vector2(1592, 1042)]))
	check("barranco do canal não se sobe", not await _stroll([Vector2(1550, 1016), Vector2(1572, 1016)]) and not await _stroll([Vector2(1550, 1016), Vector2(1528, 1016)]) and not await _stroll([Vector2(1562, 1092), Vector2(1584, 1087)]))
	check("da casa do operador à comporta, a pé", await _climb("represa", _dam_steps()))
	check("sobe a torre a pé", await _climb("torre", _tower_steps()))
	check("sobe o farol a pé", await _climb("farol", _spiral_steps()))

	# Encontros e trânsito: cada um começa, acaba sozinho e não deixa nada.
	put_on_road(4, 200)
	beside(1, Vector3(-1.5, 0, 0.1))
	await steps(3)
	world.ask("sit", 0)
	await steps(3)
	for kind: String in OpenWorld.Encounters.KINDS:
		put_on_road(4, 200)
		world.encounters.begin(kind, world.car)
		var ride := Pilot.new()
		ride.path = World.roads[4].points.slice(200)
		var over := await until(func() -> bool:
			ride.drive(world.car)
			world.test_input = {"throttle": world.car.throttle, "brake": world.car.brake, "steer": world.car.steer}
			return world.encounters.active == "", 41)
		await steps(2)
		check("encontro %s acaba" % kind, over and world.encounters.get_child_count() == 0 and not world.car._engine_ghost and not world.car._lights_ghost)
	put_on_road(4, 200)
	world.test_input = {"handbrake": true}
	world.traffic.pass_by({"road": 4, "forward": false, "truck": true, "from": 260})
	await steps(5)
	check("caminhão passa", world.traffic.active())
	check("e vai embora", await until(func() -> bool: return not world.traffic.active(), 90))
	check("sem bater no Maverick", world.car.wear < 0.02)
	world.ask("leave")
	await steps(3)

	# Guardar e abrir de novo.
	world.fuel.left = 123.0
	world.mark_visited("farol")
	var saved := bytes_to_var(var_to_bytes(world.save_state())) as Dictionary
	var where := world.car.global_position
	world.keepsakes.clear()
	world.bring_back("case_04_porto_amaro")
	world.fuel.left = 500.0
	world.load_state(saved)
	check("salva e carrega", world.fuel.left == 123.0 and world.visited.has("farol") and world.keepsakes.size() == 8 and world.car.global_position.distance_to(where) < 0.5)
	finish()


## Há um ponto em pé, com chão e sem parede no meio, de onde a mão alcança o achado.
func _reach(index: int) -> bool:
	var at: Vector3 = world.places.finds[index].at
	# O chão só fica montado em volta de quem está ali.
	world.hunters[1].global_position = at + Vector3(0, 0.3, 0)
	world.terrain.collide_around([at] as Array[Vector3], true)
	await steps(1)
	var space := world.get_world_3d().direct_space_state
	var body := CapsuleShape3D.new()
	body.radius = 0.3
	body.height = 1.6
	for ring: float in [0.7, 1.1, 1.5]:
		for k in range(12):
			var spot := at + Vector3(cos(TAU * k / 12.0), 0, sin(TAU * k / 12.0)) * ring
			var down := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(spot.x, at.y + 0.9, spot.z), Vector3(spot.x, at.y - 1.9, spot.z), 1))
			if down.is_empty() or down.normal.y < 0.7:
				continue
			var stand := PhysicsShapeQueryParameters3D.new()
			stand.shape = body
			stand.transform.origin = down.position + Vector3(0, 0.95, 0)
			stand.collision_mask = 1
			if not space.intersect_shape(stand, 1).is_empty():
				continue
			var eye: Vector3 = down.position + Vector3(0, 1.65, 0)
			if eye.distance_to(at) > 2.25:
				continue
			var sight := space.intersect_ray(PhysicsRayQueryParameters3D.create(eye, at + (eye - at).normalized() * 0.12, 1))
			if sight.is_empty():
				world.hunters[1].global_position = down.position + Vector3(0, 0.05, 0)
				return true
	return false


func _tower_steps() -> PackedVector3Array:
	var out := PackedVector3Array([Vector3(-1.75, 0, 1.85)])
	var corners: Array[Vector2] = [Vector2(-1.75, 1.85), Vector2(1.75, 1.85), Vector2(1.75, -1.85), Vector2(-1.75, -1.85)]
	for i in range(1, 9):
		out.append(Vector3(corners[i % 4].x, i * 17.0 / 8.0, corners[i % 4].y))
	out.append(Vector3(-1.75, 17.0, 2.9))
	return out


func _spiral_steps() -> PackedVector3Array:
	var out := PackedVector3Array([Vector3(0, 0, 2.9)])
	for i in range(1, 96):
		var t := i / 96.0
		var angle := PI * 0.5 + 0.9 + TAU * 4.0 * t
		out.append(Vector3(cos(angle) * 1.75, 21.0 * t, sin(angle) * 1.75))
	return out


## Anda como o caçador anda (mesma cápsula e gravidade) por uma lista de pontos.
## Da margem, em frente à casa, pelos degraus até a comporta.
func _dam_steps() -> PackedVector3Array:
	var gate: Transform3D = world.mark("represa_volante")
	var base := world.places.get_node("poi_represa") as Node3D
	var out := PackedVector3Array()
	# No eixo da barragem, a partir da comporta: x para o lado da margem, z para o lago.
	for step: Vector3 in [Vector3(30, 0, 60), Vector3(30, 0, 50), Vector3(31, 0, 40), Vector3(31, 0, 29), Vector3(32, 0, 18), Vector3(32, 0, 7), Vector3(32, 0, 2.3), Vector3(20, 0, 2.3), Vector3(9, 0, 2.3), Vector3(0, 0, 1.2)]:
		out.append(base.to_local(gate * step))
	return out


func _climb(place: String, path: PackedVector3Array) -> bool:
	var base := world.places.get_node("poi_" + place) as Node3D
	world.hunters[1].global_position = base.to_global(Vector3(9, 0.5, 9))
	world.terrain.collide_around([base.global_position] as Array[Vector3], true)
	await steps(2)
	var walker := CharacterBody3D.new()
	var holder := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.34
	capsule.height = 1.75
	holder.shape = capsule
	holder.position.y = 0.88
	walker.add_child(holder)
	walker.collision_layer = 0
	world.add_child(walker)
	walker.global_position = base.to_global(path[0]) + Vector3(0, 0.6, 0)
	var last := 0
	for i in range(1, path.size()):
		var goal := base.to_global(path[i])
		for k in range(240):
			var way := (goal - walker.global_position) * Vector3(1, 0, 1)
			if way.length() < 0.12:
				last = i
				break
			walker.velocity = Vector3(way.normalized().x * 3.4, walker.velocity.y - 17.0 / 60.0, way.normalized().z * 3.4)
			await physics_frame
			walker.move_and_slide()
			if walker.is_on_floor():
				walker.velocity.y = 0.0
		if last != i:
			break
	var high := walker.global_position.y - base.global_position.y
	print("     %s: chegou a %.1f m, ponto %d de %d" % [place, high, last, path.size() - 1])
	walker.free()
	return last == path.size() - 1 and high > path[path.size() - 1].y - 1.0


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
