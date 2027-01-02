## PROVA DA ESTRADA (C5): só o circuito de Remanso Fundo, à noite, e a carona. Não entra no
## menu, não grava campanha.
##   godot4 --path game res://scenes/estrada.tscn               pergunta na tela: sozinho ou dupla
##   ... -- --solo | --host | --join=ENDEREÇO                   direto
extends "res://scripts/world/world_run.gd"

const RideWorld := preload("res://scripts/cases/remanso/ride_world.gd")
const TITLE := "Me Leva para Casa: prova da estrada"
const HOW := "WASD dirigir · botões do mouse respondem a ela (esquerdo e direito) · V abre o vidro · R rádio · F farol · E agir · F5 medidas · F6 recomeça\nControle: gatilhos e analógico dirigem · LB e RB respondem · direcional: esquerda vidro, baixo rádio, cima farol · A agir"

var _shown := false


func _ready() -> void:
	_hour = 22.0
	super._ready()


func _open(mode: String, address: String) -> void:
	super._open(mode, address)
	if network != null:
		network.partner_left.connect(func(_peer: int) -> void: say("O parceiro saiu.", 30.0))


func begin(peers: PackedInt32Array) -> void:
	if world != null:
		return
	# Os dois montam o mapa ao mesmo tempo, e a rede espera.
	var other := 0
	for peer in peers:
		if peer != multiplayer.get_unique_id():
			other = peer
	if network != null and other != 0:
		network.wait_for_loading(other, true)
		network.flush()
		get_tree().create_timer(25.0).timeout.connect(func() -> void:
			if other in multiplayer.get_peers():
				network.wait_for_loading(other, false))
	world = RideWorld.new()
	world.name = "OpenWorld"
	add_child(world)
	if not world.setup(peers):
		say("O mapa não abriu. Rode tools/build_world.py.", 60.0)
		return
	world.notice.connect(func(text: String) -> void: say(text, 4.0))
	ui = WorldUi.new()
	add_child(ui)
	ui.build(world)
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	say(HOW, 16.0)


func _process(delta: float) -> void:
	super._process(delta)
	_gauges.visible = _debug


func _unhandled_input(event: InputEvent) -> void:
	super._unhandled_input(event)
	if event is InputEventKey and event.pressed and not event.echo and world != null:
		if event.keycode == KEY_F5:
			_shown = not _shown
			say(world.ride.measure.report() if _shown else "", 60.0 if _shown else 0.0)
		elif event.keycode == KEY_F6 and network == null:
			get_tree().reload_current_scene()
