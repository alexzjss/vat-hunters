## A noite de Remanso Fundo pelo jogo de verdade.
## --parte=A objetos, ela a pé, aceitar, a casa, libertar; B rio, sonho, segunda captura, a manhã; C prender com sal; D os textos e as portas; E a carona ao volante.
##   godot4 --headless --path game --fixed-fps 60 --script res://tests/remanso_night_smoke.gd -- --parte=A
##   dupla: ... -- --host   e, em outro processo (sem --fixed-fps),   ... -- --join
extends SceneTree

const Launcher := preload("res://scripts/cases/remanso/fundo_launcher.gd")
const Case := preload("res://scripts/cases/remanso/fundo_case.gd")
const Night := preload("res://scripts/cases/remanso/fundo_night.gd")
const Map := preload("res://scripts/cases/remanso/fundo_map.gd")
const Ride := preload("res://scripts/cases/remanso/ride.gd")
const Texts := preload("res://scripts/cases/remanso/fundo_night_texts.gd")
const Campaign := preload("res://scripts/campaign/campaign.gd")

var launcher: Launcher
var run: Node
var case: Case
var night: Night
var map: Map
var world: Node3D
var me := 1
var failures := 0
var role := "solo"
var part := "A"


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	role = "host" if "--host" in args else ("join" if "--join" in args else "solo")
	_run.call_deferred()


func _process(_delta: float) -> bool:
	if Time.get_ticks_msec() > 150000:
		print("REMANSO_NIGHT TEMPO ESGOTADO (%s)" % role)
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


## Chega perto, mira e faz o gesto pelo caminho de quem joga.
func use(id: String) -> void:
	var at: Vector3 = night.marks()[id][0] if night.marks().has(id) else Vector3.INF
	if not at.is_finite():
		check("existe " + id, false)
		return
	for i in range(12):
		var from := at + Basis(Vector3.UP, i * TAU / 12.0) * Vector3(0, 0, 1.2)
		from.y = _floor(from, at.y)
		await stand(from, at)
		if case.target().get("id", "") == id:
			break
	var now := case.target()
	check("mira em %s%s" % [id, "" if now.get("id", "") == id else " (achou %s)" % now], now.get("id", "") == id)
	if now.get("id", "") == id:
		case._interact()
		check("o gesto leva tempo: " + id, case._hold.get("need", 0.0) > 0.0)
		case._hold = {}
		case.act(now.do, now.id)
		await steps(4 if role == "solo" else 30)


func _floor(from: Vector3, near: float) -> float:
	var ray := PhysicsRayQueryParameters3D.create(Vector3(from.x, near + 1.1, from.z), Vector3(from.x, near - 4.0, from.z), 1)
	var hit := case.get_world_3d().direct_space_state.intersect_ray(ray)
	return (hit.position.y if not hit.is_empty() else near) + 0.03


func inside(building: String, x: float, z: float, look: Vector3) -> void:
	await stand(map.at(building, x, 0.05, z), look)


func _run() -> void:
	launcher = Launcher.new()
	launcher.name = "Remanso"
	launcher._knowing = true
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--parte="):
			part = argument.get_slice("=", 1)
	root.add_child(launcher)
	await until(func() -> bool: return launcher.run != null, 6000)
	run = launcher.run
	world = launcher.world
	map = world.guest_of(Launcher.Guest.REMANSO).town
	me = root.multiplayer.get_unique_id()
	if role == "join":
		await _guest()
	else:
		await _host()
	print("REMANSO_NIGHT ", "OK" if failures == 0 else "FALHOU (%d)" % failures, " ", role, " ", part)
	launcher.queue_free()
	await steps(10)
	quit(mini(failures, 1))


func _nightfall(knowing: bool) -> void:
	case = world.case
	if knowing:
		launcher.study()
	# De dia, ESPAÇO só encerra na vaga.
	world._next_seats([me, 0] as Array[int])
	await steps(10)
	check("na vaga o dia se encerra", run.offered() == "end_day")
	world.put_car(Map.trip(0).translated(Vector3(0, 0.2, 0)))
	await steps(20)
	check("na estrada, ESPAÇO é só o freio de mão", run.offered() == "")
	world.send_back(Launcher.Guest.REMANSO)
	await steps(5)
	run.campaign.end_day()
	await steps(3)
	run._finish_scene()
	await steps(20)
	night = case.night
	check("a noite começou", night != null and run.campaign.phase == Campaign.Phase.NIGHT)
	world.gather()
	await steps(20)


func _host() -> void:
	await steps(5)
	if role == "host":
		check("parceiro no mundo", await until(func() -> bool: return world.hunters.size() == 2 and run.campaign.peers.size() == 2, 3000))
		await steps(60)
	launcher._skip_ahead()
	await steps(3)
	run._finish_scene()
	await steps(10 if role == "solo" else 200)
	await _nightfall(part != "B")
	night._seen_wait = 1e9
	if role == "host":
		await _duo()
		return
	match part:
		"A":
			await _act_one()
			await _on_foot()
			await _to_house()
			await _free_her()
		"B": await _river()
		"C":
			await _act_one()
			await _to_house()
			await _bind_her()
		"D": await _rules()
		"E": await _carona()


func _act_one() -> void:
	check("1º ato", night.act == 1 and run.radio.speaking or not night._lines.is_empty())
	await use("salt")
	check("sal do piso mais o de Odete", night.state.salt == 5)
	await use("hammer")
	check("Genésio entregou a marreta certa", night.state.hammer and night.need() == 2)
	for id: String in ["ribbon", "doll"]:
		await use(id)
	check("no 1º ato não se pode aceitá-la", night.act == 2 or not night.may_accept())
	await use("thimble")
	check("com o dedal vem o 2º ato e Augusto morre", night.act == 2 and night.state.augusto and night._augusto.visible or night.act == 2 and night.state.augusto)
	check("agora ela pode ser levada", night.may_accept())


## Ela a pé: anda, fere, para com o nome, recua com a espingarda.
func _on_foot() -> void:
	await stand(map.spot(Vector2(-90, 8), 0.1), map.spot(Vector2(-60, 20), 1.5))
	night._appear()
	check("ela aparece a pé", night.her.on)
	var far: float = night.her.at.distance_to(case.local_hunter.global_position)
	await steps(200)
	check("e se aproxima", night.her.at.distance_to(case.local_hunter.global_position) < far)
	case._input(_key(KEY_N))
	await steps(5)
	check("um nome a faz parar", night.her.mode == "still" and night.state.said.has("older2"))
	var at: Vector3 = night.her.at
	await steps(60)
	check("parada mesmo", at.is_equal_approx(night.her.at))
	night.call_name("older")
	check("cada nome vale uma vez por ato", night.state.said.size() == 1)
	night._still_left = 0.0
	night.her.mode = "hunt"
	night.her.at = case.local_hunter.global_position + Vector3(0, 0, -6)
	night.attack(me, Night.SHOTGUN, Vector3(0, 0, -1))
	check("a espingarda a afasta", night.her.mode == "back" and night.state.ammo[0] == 3)
	night._still_left = 0.0
	night._touch_wait = 0.0
	check("ela fere", await until(func() -> bool: return night.state.health[me] < 100, 600))
	night.state.health[me] = 100
	night._vanish()


func _key(code: Key) -> InputEventKey:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = true
	return event


## Parar na curva, aceitar, e a viagem até o portão (o meio do caminho é pulado).
func _to_house() -> void:
	world._next_seats([me, 0] as Array[int])
	world.put_car(Map.trip(0).translated(Vector3(0, 0.2, 0)))
	await steps(30)
	night.ride.on_curve = true
	world._offer()
	check("a porta se abre para ela", world.offer.get("kind", "") == "accept")
	night.ride.ask("accept")
	await steps(30)
	check("ela leva o carro", night.ride.phase == Ride.Phase.TRIP)
	night.ride._metres = night.ride._trip_from + 500.0
	var gate := night.Ground.pose(night.Ground.mark(night.Ground.GATE) - 30.0 * 1.0)
	world.put_car(gate.translated(Vector3(0, 0.2, 0)))
	night.ride._last_along = night.Ground.along(gate.origin).x
	night.ride._plan = ""
	night.ride._pilot = null
	check("chegam ao portão", await until(func() -> bool: return night.ride.phase == Ride.Phase.GATE or night.state.house, 1500))
	check("3º ato, a pé", await until(func() -> bool: return night.act == 3 and night.state.house, 900))
	check("fora do carro", not world.is_seated(me))


func _free_her() -> void:
	# Da porta ao corredor, com ela atrás e sal na entrada.
	await inside("manor", 0.8, 4.6, map.at("manor", 0.8, 0.3, 6.0))
	night.her.at = map.at("manor", 0.8, 0.0, 10.0)
	night.her.mode = "hunt"
	night._still_left = 0.0
	await use("door:front")
	await inside("manor", 0.6, -1.1, map.at("manor", 0.5, 1.4, -1.9))
	await steps(240)
	check("o sal a segura na porta", night.room_of(night.her.at) == "out")
	check("sem sal ela entra pela porta", await until(func() -> bool: return night.room_of(night.her.at) != "out", 1200))
	night.her.at = map.at("manor", 0.8, 0.0, 30.0)
	night.her.mode = "still"
	night._still_left = 1e9
	for i in range(night.need()):
		await use("wall:corridor")
	check("a parede caiu", "corridor" in night.state.broken and map.plugs.corridor[1].visible)
	# Atravessa o vão andando.
	await inside("manor", 0.5, -0.9, map.at("manor", 0.5, 1.4, -3.4))
	check("dá para passar", await walk(map.at("manor", 0.5, 0.0, -3.4)))
	check("está no quarto", night.room_of(case.local_hunter.global_position) == "sewing")
	night._still_left = 0.0
	night.her.mode = "hunt"
	night.her.at = map.at("manor", 0.8, 0.0, 3.0)
	for id: String in Night.OBJECTS:
		check("ela chega ao quarto", await until(func() -> bool: return not is_instance_valid(night) or night.can_give(me) == id, 1500))
		night.state.health[me] = 100
		await steps(3)
		check("ela hesita", night._touch_wait > 1.0 or id == "ribbon")
		night.her.mode = "still"
		night._still_left = 2.0
		night.her.at = map.at("manor", 1.2, 0.0, -2.6)
		await inside("manor", 0.5, -4.0, night.her.at + Vector3.UP * 1.2)
		check("pôr nas mãos dela: " + id, case.target() == {"do": "give", "id": id})
		case.act("give", id)
		await steps(3)
		check("entregue: " + id, id in night.state.given)
	check("Já estou em casa", night.state.free and night.her.mode == "sit")
	await _dawn("free")


func _dawn(fate: String) -> void:
	check("amanhece vencido", await until(func() -> bool: return run.campaign.phase == Campaign.Phase.DAWN, 1500))
	check("vitória", run.campaign.state.dawn == "victory")
	var end: Dictionary = run.campaign.state.endings[Launcher.Guest.REMANSO]
	check("o mundo lembra: %s" % end, end.fate == fate and end.who == "helena")
	run._finish_scene()
	await steps(20)
	await stand(map.spot(Map.STONES[0] + Vector2(0, -6), 0.1), map.spot(Map.STONES[0], 1.0))
	check("os dois nomes diante das pedras", await until(func() -> bool: return case.morning._lines.is_empty(), 1500))
	check("a noite saiu do mundo", case.night == null and world.ride == null and not map.plugs.corridor[1].visible)


func walk(goal: Vector3) -> bool:
	var hunter: Node3D = case.local_hunter
	for i in range(500):
		var way := (goal - hunter.global_position) * Vector3(1, 0, 1)
		if way.length() < 0.3:
			return true
		hunter.velocity = way.normalized() * 3.0 + Vector3(0, hunter.velocity.y - 0.3, 0)
		hunter.move_and_slide()
		await physics_frame
	print("  parou em ", map.in_manor(hunter.global_position), " toca ", hunter.get_slide_collision_count(), " ", hunter.get_slide_collision(0).get_position() * 1.0 - goal if hunter.get_slide_collision_count() > 0 else "")
	return false


func _bind_her() -> void:
	await inside("manor", 0.6, -0.9, map.at("manor", 0.5, 0.1, -1.05))
	check("sem ela por perto não há círculo", not night.marks().has("circle"))
	night.her.at = map.at("manor", 0.8, 0.0, 2.6)
	night.her.mode = "still"
	night._still_left = 1e9
	await use("circle")
	check("o círculo fecha", night.state.bound and night._circle.visible)
	await _dawn("held")


## Cai no rio com ela, acorda na estrada dela, sai; na segunda, a noite se perde e Queiroz some.
func _river() -> void:
	check("sem saber os nomes", night.state.names.is_empty())
	await stand(map.at("mill", 0.0, 0.05, 3.0), map.at("mill", 0, 1.5, 0))
	await steps(10)
	check("entrar na serraria traz o 2º ato", night.act == 2)
	world._next_seats([me, 0] as Array[int])
	world.put_car(Ride.Ground.pose(Ride.Ground.mark(Ride.Ground.BRIDGE) + 40.0).translated(Vector3(0, 0.2, 0)))
	await steps(20)
	night.ride.target = me
	night.ride._enter(Ride.Phase.DRAG)
	night.ride.plunge()
	check("o rio conta como captura", await until(func() -> bool: return night.state.held.has(me), 600))
	await steps(5)
	check("acorda na estrada dela", night.dreaming() and case.local_hunter.captive == &"caged")
	var good := false
	for i in range(3):
		if not night.dreaming():
			break
		night._dream.choose(1 if night._dream.right_way() else -1)
		good = await until(func() -> bool: return not night.dreaming() or night.state.held.get(me, {"done": 9}).done > 0, 1200)
		await steps(5)
	print("  sonho: ", state_of())
	check("pela placa de 3 km se sai", good and not night.dreaming())
	check("ferido, no pátio, e livre", night.state.health[me] == 60 and case.local_hunter.captive == &"")
	night._capture(me)
	check("a segunda perde a noite", await until(func() -> bool: return run.campaign.phase == Campaign.Phase.DAWN and run.campaign.state.dawn == "failed", 200))
	run._finish_scene()
	check("outra manhã", await until(func() -> bool: return run.campaign.phase == Campaign.Phase.DAY, 600))
	run._finish_scene()
	await steps(20)
	case = world.case
	check("Queiroz se perdeu", case.dead() == ["queiroz"] and not map.people.queiroz.visible and not case.inv.talk.residents.has("queiroz"))
	check("a queixa ficou", case.inv.points.has("complaint"))
	check("as falas mudaram", case.inv.talk.residents.zefa.greeting.contains("Escreveu três vezes"))
	check("Augusto continua morto", run.campaign.fact("augusto", false))


func state_of() -> String:
	return "%s %s, água %s, metros %s, %s" % [night.state.held, night.dreaming(), night._dream.water if night._dream != null else -1.0, night._dream._metres if night._dream != null else -1.0, night.state.health]


## Ao volante de verdade: passa pela curva, ela entra, fala, e um nome a tira do banco. No 2º ato o motor
## morre e, no solo, ela toma o volante.
func _carona() -> void:
	night.state.has = {"salt": true}
	await _drive_past()
	check("ela entrou", night.ride.phase in [Ride.Phase.WARN, Ride.Phase.TALK])
	check("e fala", await until(func() -> bool: return not night.ride.question.is_empty(), 900))
	check("no 1º ato, só o que é do 1º", night.ride.act() == 1)
	night.call_name("younger")
	check("o nome a tira do banco", await until(func() -> bool: return night.ride.phase == Ride.Phase.IDLE, 60))
	night._second()
	night._seen_wait = 1e9
	night.ride._pass_cool = 0.0
	night.ride.on_curve = true
	await _drive_past()
	check("2º ato: o motor morre", await until(func() -> bool:
		if not night.ride.question.is_empty() and not night.ride.question.get("sent", false):
			night.ride.answer(not night.ride.question.hot_left)
		return night.ride.phase == Ride.Phase.STALL, 2400))
	night.ride.ask("crank")
	check("pega de novo", await until(func() -> bool: return night.ride.phase == Ride.Phase.TALK, 60))
	check("ela toma o volante", await until(func() -> bool: return night.ride.phase == Ride.Phase.THROWN, 1800))
	check("e você está a pé", not world.is_seated(me))
	night.call_name("older")
	check("o nome devolve o carro", await until(func() -> bool: return night.ride.phase == Ride.Phase.IDLE, 60))
	pilot = null
	world.test_input = null


var pilot: RefCounted


func _drive_past() -> void:
	world._next_seats([me, 0] as Array[int])
	var start := Ride.Ground.mark(Ride.Ground.CURVE) - 30.0
	world.put_car(Ride.Ground.pose(start).translated(Vector3(0, 0.2, 0)))
	await steps(20)
	pilot = Ride.Pilot.new()
	var path := PackedVector3Array()
	for i in range(200):
		path.append(Ride.Ground.pose(start + 4.0 + i * 4.0).origin)
	pilot.path = path
	pilot.top_speed = 8.0
	world.test_input = {}
	if not physics_frame.is_connected(_steer):
		physics_frame.connect(_steer)
	await until(func() -> bool: return night.ride.phase != Ride.Phase.IDLE, 2400)


func _steer() -> void:
	if pilot != null and world != null and world.is_seated(me):
		pilot.drive(world.car)
		world.test_input = {"throttle": world.car.throttle, "brake": world.car.brake, "steer": world.car.steer, "handbrake": false}


## Os textos são os do documento, e ela alcança cada cômodo só por porta aberta.
func _rules() -> void:
	var doc := FileAccess.get_file_as_string(ProjectSettings.globalize_path("res://").path_join("../docs/secoes/C5_FALAS.md")).replace("\n", " ")
	var all: Array = []
	for value: Variant in (Texts as Script).get_script_constant_map().values():
		_gather(value, all)
	for line: String in all:
		for piece: String in line.replace("“", "").split("”", false):
			if piece.strip_edges().length() > 3 and not piece.strip_edges() in doc:
				check("no documento: " + piece, false)
	check("textos conferidos: %d" % all.size(), all.size() > 30)
	night._hunt_left = INF
	night.state.house = true
	night.her.on = true
	for there: String in ["hall", "dining", "corridor", "music", "office", "stairs"]:
		var spot: Array = Night.ROOMS[there]
		await inside("manor", spot[0], spot[1], map.at("manor", 0, 1.5, 0))
		night.her.at = map.at("manor", 0.8, 0.0, 10.0)
		night.her.mode = "hunt"
		night._hunt_left = INF
		night._touch_wait = 1e9
		check("ela chega a " + there, await until(func() -> bool: return night.her.at.distance_to(case.local_hunter.global_position) < 1.0, 900))
	await stand(map.at("manor", 3.6, 3.15, -3.0), map.at("manor", 3.6, 4.5, -5.0))
	check("e sobe a escada", await until(func() -> bool: return night.her.at.distance_to(case.local_hunter.global_position) < 1.2, 1500))
	night.her.on = false
	# A pé, longe do carro e de tudo, a névoa devolve.
	await stand(map.spot(Vector2(-20, 105), 0.1), map.spot(Vector2(0, 100), 1.0))
	check("a estrada a pé devolve à cidade", await until(func() -> bool: return case.local_hunter.global_position.distance_to(map.spot(Map.Paths.STREET_END)) < 4.0, 600))
	# Recuo: só na vaga.
	world._next_seats([me, 0] as Array[int])
	await steps(5)
	check("na vaga se recua", run.offered() == "retreat")
	world.put_car(Map.trip(1).translated(Vector3(0, 0.2, 0)))
	await steps(10)
	check("na estrada, não", run.offered() == "")


func _gather(value: Variant, into: Array) -> void:
	if value is String:
		into.append(value)
	elif value is Array or value is Dictionary:
		for one: Variant in (value if value is Array else value.values()):
			_gather(one, into)


## Em dupla: um é pego, o outro o acha no carro; e a vitória é dos dois.
func _duo() -> void:
	var other: int = launcher.partner
	check("o convidado tem a noite", await until(func() -> bool: return case.hunters.has(other), 300))
	await steps(200)
	night._second()
	night._capture(me)
	await steps(4)
	check("o anfitrião está preso", night.dreaming())
	check("o parceiro o tirou do carro", await until(func() -> bool: return not night.state.held.has(me), 3000))
	check("inteiro", night.state.health[me] == 100)
	night._capture(other)
	check("o convidado saiu sozinho pela estrada dela", await until(func() -> bool: return not night.state.held.has(other), 3000))
	await steps(30)
	night.at_gate()
	night.her.mode = "still"
	night._still_left = 1e9
	night.her.at = map.at("manor", 0.8, 0.0, 2.6)
	night._share()
	check("o convidado fechou o círculo", await until(func() -> bool: return night.state.bound, 3000))
	check("vitória", await until(func() -> bool: return run.campaign.phase == Campaign.Phase.DAWN and run.campaign.state.dawn == "victory", 3000))
	await steps(120)


func _guest() -> void:
	check("a noite chega ao convidado", await until(func() -> bool: return world.case != null and world.case.night != null and world.case.night.state.get("health", {}).size() == 2, 9000))
	case = world.case
	night = case.night
	check("vê o parceiro preso", await until(func() -> bool: return night.state.held.has(1), 3000))
	check("ouve o motor do carro dele", await until(func() -> bool: return night._engine.playing, 120))
	await use("rescue:1")
	check("solto", await until(func() -> bool: return not night.state.held.has(1), 300))
	check("agora é ele quem sonha", await until(func() -> bool: return night.dreaming(), 2000))
	for i in range(6):
		if not night.dreaming():
			break
		var done: int = night.state.held.get(me, {"done": 0}).done
		night._dream.choose(1 if night._dream.right_way() else -1)
		await until(func() -> bool: return not night.dreaming() or night.state.held.get(me, {"done": 9}).done > done, 1200)
		await steps(10)
	check("acordou", not night.dreaming())
	check("a casa", await until(func() -> bool: return night.state.house and night.her.on, 2000))
	await inside("manor", 0.6, -0.9, map.at("manor", 0.5, 0.1, -1.05))
	await until(func() -> bool: return night.marks().has("circle"), 300)
	await use("circle")
	check("amanhece para o convidado", await until(func() -> bool: return run.campaign.phase == Campaign.Phase.DAWN, 3000))
	check("com a vitória", run.campaign.state.dawn == "victory")
	await steps(60)
