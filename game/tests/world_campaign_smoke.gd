## O Vale de Alkor dentro da campanha da B2: fases, névoa que devolve, bilhete no mapa,
## passagens e parceiro que entra e sai no meio.
##   godot4 --headless --path game --script res://tests/world_campaign_smoke.gd
##   dupla: ... -- --host   e, em outro processo, -- --guest
extends SceneTree

const World := preload("res://scripts/world/campaign_world.gd")
const Run := preload("res://scripts/campaign/campaign_run.gd")
const Campaign := preload("res://scripts/campaign/campaign.gd")
const Locations := preload("res://scripts/world/locations.gd")
const PORT := 24691
const FARM := "case_01_peao_sem_nome"

var run: Run
var world: World
var failures := 0
var _seen := {}


func _process(_delta: float) -> bool:
	if Time.get_ticks_msec() > 80000:
		print("WORLD_CAMPAIGN TEMPO ESGOTADO")
		quit(2)
	return false


func check(what: String, ok: bool) -> void:
	print(("ok   " if ok else "FALHA ") + what)
	if not ok:
		failures += 1


func steps(count: int) -> void:
	for i in range(count):
		await physics_frame


func until(test: Callable, seconds: float) -> bool:
	var end := Time.get_ticks_msec() + int(seconds * 1000.0)
	while not test.call():
		if Time.get_ticks_msec() > end:
			return false
		await physics_frame
	return true


func build() -> void:
	run = Run.new()
	root.add_child(run)
	world = World.new()
	world.test_input = {}
	run.build(world)
	run.campaign.playable.assign([FARM])


func _initialize() -> void:
	await process_frame
	var args := OS.get_cmdline_user_args()
	if "--guest" in args:
		await _guest()
	else:
		await _host("--host" in args)
	check("o mundo abriu", world != null and not world.hunters.is_empty())
	print("WORLD_CAMPAIGN ", "OK" if failures == 0 else "FALHOU (%d)" % failures)
	quit(mini(failures, 1))


## Em dupla o anfitrião só segue quando o convidado confirma que viu a fase.
func _pace(duo: bool, stage: String) -> void:
	if duo:
		check("convidado confirma: " + stage, await until(func() -> bool: return _seen.has(stage), 40))


func _hear(_peer: int, bytes: PackedByteArray) -> void:
	_seen[bytes.get_string_from_utf8()] = true


func _confirm(stage: String) -> void:
	(root.multiplayer as SceneMultiplayer).send_bytes(stage.to_utf8_buffer(), 1, MultiplayerPeer.TRANSFER_MODE_RELIABLE)


func _host(duo: bool) -> void:
	build()
	run.begin(Campaign.fresh(1))
	await steps(10)
	check("caçador escolhido pelo anfitrião", world.lead == 1 and world.hunters[1].avatar_asset.ends_with("hunter_2") and world.hunters[1].camera.current)
	check("começa no posto", Locations.at(world.car.global_position).get("id") == "posto")
	check("estrada viva", world.roads_alive and run.campaign.phase == Campaign.Phase.ROAD)
	run.campaign.state.call_at = 0.0
	run.campaign.advance_road(5.0)
	await steps(5)
	check("chamado da Fazenda", run.campaign.state.call_case == FARM)
	check("bilhete no mapa de papel", world.ui.map.notes.has(FARM))
	check("fora do lugar não oferece", run.offered() == "")
	world.send_back(FARM)
	await steps(5)
	check("no lugar oferece entrar", run.offered() == "enter_case")

	if duo:
		var peer := ENetMultiplayerPeer.new()
		peer.create_server(PORT, 1)
		root.multiplayer.multiplayer_peer = peer
		(root.multiplayer as SceneMultiplayer).peer_packet.connect(_hear)
		world.fuel.left = 222.0
		world.mark_visited("farol")
		check("parceiro conecta", await until(func() -> bool: return root.multiplayer.get_peers().size() == 1, 20))
		var other := root.multiplayer.get_peers()[0]
		await _pace(true, "mundo montado")
		run.partner_joined(other, false)
		await steps(20)
		check("parceiro no mundo", world.person(other) != null and world.hunters.size() == 2)
		check("parceiro perto do carro", await until(func() -> bool: return world.person(other).global_position.distance_to(world.car.global_position) < 6.0, 5))

	# Começa pela vila: a segunda área da Fazenda não pode ser desfeita.
	var village: Vector3 = world.case_place(FARM).areas[1].center
	world.terrain.collide_around([village] as Array[Vector3], true)
	world.car.place(Transform3D(Basis.IDENTITY, village + Vector3(0, 0.3, 0)))
	world.gather()
	await steps(5)
	run.campaign.enter_case()
	await steps(5)
	check("começar pela vila deixa a dupla nela", world.car.global_position.distance_to(village) < 40.0)
	check("dia começou", run.campaign.phase == Campaign.Phase.DAY and not world.roads_alive)
	run._finish_scene()
	await steps(5)
	world.send_back(FARM)
	await steps(3)
	check("controles de volta", not world.busy and (world.local_person() as Node).captive == &"")
	await _pace(duo, "dia")
	world.hunters[1].global_position = world.car.global_transform * Vector3(-1.5, 0.3, 0.1)
	await steps(3)
	world.ask("sit", 0)
	await steps(5)
	check("sentado para encerrar o dia", world.is_seated(1) and (duo or run.offered() == "end_day"))
	check("quem senta vai com o carro", world.person(1).global_position.distance_to(world.car.global_position) < 1.5)
	await _pace(duo, "sentado")
	run.campaign.end_day()
	await steps(5)
	check("noite, e todos fora do carro", run.campaign.phase == Campaign.Phase.NIGHT and not world.is_seated(1))
	await _pace(duo, "noite")
	world.show_car(false)
	check("some na passagem", not world.car.visible and not world.local_person().visible)
	world.show_car(true)
	run._finish_scene()
	await steps(5)
	# A névoa: quem anda para fora é virado e nunca passa do limite.
	var place: Dictionary = world.case_place(FARM)
	var far: float = place.radius + run.mist.FADE + run.mist.DEEP + 40.0
	world.terrain.collide_around([place.center + Vector3(0, 0, far)] as Array[Vector3], true)
	world.hunters[1].global_position = place.center + Vector3(0, 3, far)
	await steps(3)
	var gap: Vector3 = (world.hunters[1].global_position - place.center) * Vector3(1, 0, 1)
	check("névoa segura a pé", gap.length() < far - 20.0)
	world.car.place(Transform3D(Basis.IDENTITY, place.center + Vector3(0, 3, -far)))
	await steps(3)
	gap = (world.car.global_position - place.center) * Vector3(1, 0, 1)
	check("névoa segura o carro", gap.length() < far - 20.0)
	world.gather()
	await steps(2)
	check("todos acordam no carro", world.person(1).global_position.distance_to(world.car.global_position) < 4.0)
	run.campaign.win_night()
	await steps(5)
	check("amanheceu com vitória", run.campaign.phase == Campaign.Phase.DAWN)
	run._finish_scene()
	if duo:
		var other: int = world.hunters.keys().filter(func(id: int) -> bool: return id != 1)[0]
		await _pace(true, "amanhecer")
		run.partner_gone(other)
		await steps(5)
		check("parceiro saiu e o mundo segue", world.hunters.size() == 1 and world.peer_ids.size() == 1)
		root.multiplayer.multiplayer_peer.close()
	else:
		world.hunters[1].global_position = world.case_place("posto").center
		check("sair do lugar volta à estrada", await until(func() -> bool: return run.campaign.phase == Campaign.Phase.ROAD, 5))
		check("estrada viva de novo", world.roads_alive)
		var saved: Dictionary = bytes_to_var(var_to_bytes(world.save_state()))
		world.fuel.left = 11.0
		world.load_state(saved)
		check("estado cabe na pasta", world.fuel.left > 100.0)


func _guest() -> void:
	var peer := ENetMultiplayerPeer.new()
	check("procura o anfitrião", await _connect(peer))
	build()
	world.add_person(1)
	_confirm("mundo montado")
	check("recebe o mundo", await until(func() -> bool: return world.fuel.left < 223.0, 20))
	check("lugares visitados", world.visited.has("farol"))
	check("mesmo carro", await until(func() -> bool: return Locations.at(world.car.global_position).get("id") == FARM, 3))
	check("vê o dia", await until(func() -> bool: return run.campaign.state != null and run.campaign.phase == Campaign.Phase.DAY, 40))
	_confirm("dia")
	check("vê o anfitrião sentar", await until(func() -> bool: return world.is_seated(1), 40))
	_confirm("sentado")
	check("vê a noite", await until(func() -> bool: return run.campaign.phase == Campaign.Phase.NIGHT and not world.is_seated(1), 40))
	_confirm("noite")
	check("vê o amanhecer", await until(func() -> bool: return run.campaign.phase == Campaign.Phase.DAWN, 40))
	_confirm("amanhecer")
	# O aviso precisa sair antes de o processo fechar.
	await create_timer(0.5).timeout


func _connect(peer: ENetMultiplayerPeer) -> bool:
	for attempt in range(12):
		peer.close()
		peer.create_client("127.0.0.1", PORT)
		root.multiplayer.multiplayer_peer = peer
		if await until(func() -> bool: return peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED, 2):
			return true
	return false
