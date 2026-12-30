extends SceneTree
## Área de teste em dupla por ENet: pose, pedidos do convidado, esconderijo,
## captura, lembrança e resgate. Um processo com -- --host e outro com -- --join.

const Captivity := preload("res://scripts/ai/captivity.gd")

var lab: Node3D
var seen: Array[String] = []


func _initialize() -> void:
	_run.call_deferred()


func _until(done: Callable, what: String, seconds := 20.0) -> void:
	var limit := Time.get_ticks_msec() + int(seconds * 1000)
	while not done.call():
		if Time.get_ticks_msec() > limit:
			print("FALHOU: ", what)
			quit(1)
			await create_timer(5.0).timeout
			return
		await physics_frame
	print("ok: ", what)


func _run() -> void:
	lab = load("res://scenes/ai_lab.tscn").instantiate()
	root.add_child(lab)
	lab.sync.event.connect(func(kind: StringName, peer: int, value: int) -> void:
		seen.append("%s %s %d" % [kind, "eu" if peer == lab.me.id else "outro", value]))
	if "--host" in OS.get_cmdline_user_args():
		await _host()
	else:
		await _join()


func _host() -> void:
	await _until(func() -> bool: return lab.director.hunters.size() == 2, "parceiro entrou")
	var director: RefCounted = lab.director
	var guest: Dictionary = director.hunters[1]
	_check(not director.captivity.solo, "não percebeu a dupla")
	await _until(func() -> bool: return lab.stage.own[0].holder == guest.id, "convidado pegou um objeto")
	_check(director._wanted == 2, "pegar o objeto não pediu o segundo ato")
	await _until(func() -> bool: return guest.hidden == 0, "convidado se escondeu")
	await _until(func() -> bool: return guest.hidden == -1, "convidado saiu do esconderijo")
	await _until(func() -> bool: return lab.sync.salt[guest.id] == 5, "sal gasto no anfitrião")
	director._advance(3)
	director._on_struck(guest.id)
	director._on_struck(guest.id)
	_check(not guest.free, "não capturou o convidado")
	await _until(func() -> bool: return director.captivity.phase_of(guest.id) == Captivity.Phase.MEMORY, "convidado na lembrança")
	await create_timer(1.5).timeout
	var body: Vector3 = director.captivity.held[guest.id].body
	lab.body.position = body + Vector3(0.6, 0.1, 0)
	await create_timer(0.3).timeout
	_check(lab.body_near(), "corpo fora de alcance")
	lab.sync.ask(&"rescue", 1)
	await _until(func() -> bool: return guest.free, "resgate de 3 s", 6.0)
	await create_timer(1.5).timeout
	director.report(&"rite_done")
	await _until(func() -> bool: return "banished outro 0" in seen, "banido", 20.0)
	await create_timer(1.0).timeout
	print("AI_DUO_OK host")
	quit()


func _join() -> void:
	await _until(func() -> bool: return lab.director.hunters.size() == 2 and lab.sync.salt.get(lab.me.id, 0) == 6, "recebeu o estado")
	var own: Vector3 = lab.stage.own[0].at
	await _walk_to(own + Vector3(0.6, 0, 0.6))
	lab._interact()
	await _until(func() -> bool: return lab.stage.own[0].holder == lab.me.id, "objeto na mão")
	lab._interact()
	await _until(func() -> bool: return lab.stage.own[0].holder == 0, "objeto largado")
	await _walk_to(lab.stage.hides[0].front)
	lab.sync.ask(&"hide", 0)
	await _until(func() -> bool: return lab.me.hidden == 0, "escondido")
	await create_timer(0.5).timeout
	lab._interact()
	await _until(func() -> bool: return lab.me.hidden == -1, "fora do esconderijo")
	lab.sync.ask(&"salt")
	await _until(func() -> bool: return lab.sync.salt[lab.me.id] == 5, "sal gasto")
	await _until(func() -> bool: return "captured eu 0" in seen, "capturado")
	await _until(func() -> bool: return lab.memory.inside, "dentro da lembrança")
	var body: Vector3 = lab.sync.view.held[lab.me.id][2]
	await _until(func() -> bool: return "freed eu 1" in seen, "acordado pelo parceiro")
	await create_timer(0.3).timeout
	_check(not lab.memory.inside and lab.me.free, "a lembrança não terminou")
	_check(lab.body.position.distance_to(body) < 1.5, "não acordou onde estava o corpo")
	await _until(func() -> bool: return "banished outro 0" in seen, "viu o banimento", 25.0)
	print("AI_DUO_OK join")
	quit()


## Anda em passos curtos, como um jogador, para o anfitrião aceitar a pose.
func _walk_to(goal: Vector3) -> void:
	# Sem colisão: aqui interessa a rede, não esbarrar na porta aberta.
	lab.body.collision_mask = 0
	lab.body.axis_lock_linear_y = true
	for point in lab.stage.path(lab.me.at, goal):
		while Vector2(lab.body.position.x - point.x, lab.body.position.z - point.z).length() > 0.15:
			lab.body.position = lab.body.position.move_toward(Vector3(point.x, lab.body.position.y, point.z), 0.12)
			await physics_frame
	await create_timer(0.3).timeout


func _check(condition: bool, message: String) -> void:
	if not condition:
		print("FALHOU: ", message)
		quit(1)
