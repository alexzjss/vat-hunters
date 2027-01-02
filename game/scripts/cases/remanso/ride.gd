## PROVA DA ESTRADA (C5). Ela pede carona, entra, fala, puxa o volante, troca de lugar e, se
## alguém aceita, leva o carro. O anfitrião decide a fase e quanto se cedeu; a força no
## volante e o caminho dela rodam em quem já simula o carro.
extends Node3D

const World := preload("res://scripts/world/world_data.gd")
const Ground := preload("res://scripts/cases/remanso/ride_ground.gd")
const Texts := preload("res://scripts/cases/remanso/ride_texts.gd")
const Lady := preload("res://scripts/cases/remanso/ride_lady.gd")
const Ui := preload("res://scripts/cases/remanso/ride_ui.gd")
const Pilot := preload("res://scripts/car/road_pilot.gd")
const Measure := preload("res://scripts/cases/remanso/ride_measure.gd")
const Input_ := preload("res://scripts/car/car_input.gd")

## IDLE sem ela; WARN o aviso de 2 s; TALK no banco; STALL motor morto, ela lá fora; DRAG ela
## leva o carro para a água; THROWN no solo, você a pé e ela ao volante; WHEEL em dupla, sumiu
## o motorista; TRIP a viagem aceita; GATE o portão; DARK a queda no rio.
enum Phase { IDLE, WARN, TALK, STALL, DRAG, THROWN, WHEEL, TRIP, GATE, DARK }

const WARN_TIME := 2.2
## Quanto ela espera por uma resposta antes de tomar o silêncio por uma.
const PATIENCE := 7.5
const PAUSE := Vector2(4.0, 6.5)
const LOOKING := 0.085
const EASE := 0.045
const WINDOW := 0.075
const RADIO := 0.05
const HOT := 0.24
const COLD := 0.17
const SILENT := 0.09
const DRAG_LIMIT := 70.0
const CRANK := 2.5
const RETAKE := 2.0
## Força máxima no volante, de 0 a 1. Sempre menos que o curso do jogador.
const PULL := 0.5

var world: Node3D
## A noite do caso (fundo_night.gd); nula na prova da estrada.
var night: Node
## Desligada quando a noite passa para dentro da casa.
var idle := false
var lady: Lady
var ui: Ui
var measure: Measure
var phase := Phase.IDLE
var target := 0
## Quem ficou a pé, longe do carro.
var missing := 0
## Banco dela: -1 atrás, 0 volante, 1 carona.
var seat := 1
var given := 0.0
var refusals := 0
var lap := 0
var window := false
var braking := false
var on_curve := true
## {token, line, gesture, left, right, hot_left}; vazio sem pergunta aberta.
var question: Dictionary = {}
## Testes: olhar forçado (-1 usa a câmera).
var force_look := -1.0

var _clock := 0.0
var _wait := 0.0
var _token := 0
var _open_for := 0.0
var _used: Dictionary = {}
var _rides := 0
var _swapped := false
var _stalled := false
## Perguntas respondidas ou deixadas em silêncio nesta carona.
var _heard := 0
var _metres := 0.0
var _last_along := 0.0
var _pass_cool := 0.0
var _enter_in := -1.0
var _met := false
var _look := 0.0
var _send := 0.0
var _hold := 0.0
var _hold_kind := ""
var _trip_line := 0
var _window_left := 0.0
var _radio_left := 0.0
var _creep := 0.0
var _flights := 0
var _pilot: Pilot
var _plan := ""
var _fog_wait := 0.0


func build(on: Node3D) -> void:
	world = on
	for entry: Array in [["ride_left", MOUSE_BUTTON_LEFT, KEY_1, JOY_BUTTON_LEFT_SHOULDER], ["ride_right", MOUSE_BUTTON_RIGHT, KEY_2, JOY_BUTTON_RIGHT_SHOULDER]]:
		if not InputMap.has_action(entry[0]):
			var click := InputEventMouseButton.new()
			click.button_index = entry[1]
			var key := InputEventKey.new()
			key.physical_keycode = entry[2]
			var pad := InputEventJoypadButton.new()
			pad.button_index = entry[3]
			for event: InputEvent in [click, key, pad]:
				event.device = -1 if event is InputEventJoypadButton else event.device
				Input_._bind(entry[0], event)
	lady = Lady.new()
	add_child(lady)
	lady.build(world.car)
	ui = Ui.new()
	add_child(ui)
	measure = Measure.new()
	add_child(measure)
	measure.watch(self)
	_last_along = Ground.along(world.car.global_position).x
	_show()


func solo() -> bool:
	return world.peer_ids.size() < 2


func act() -> int:
	if night != null:
		return clampi(night.act, 1, 2)
	return 1 if _rides <= 1 else 2


func me() -> int:
	return multiplayer.get_unique_id()


func holds_wheel() -> bool:
	return phase in [Phase.WHEEL, Phase.THROWN]


func _other(peer: int) -> int:
	for id: int in world.peer_ids:
		if id != peer:
			return id
	return 0


# --- No computador de quem dirige -------------------------------------------------

## Chamado depois dos comandos do jogador, só onde o carro é simulado.
func steer(car: RigidBody3D) -> void:
	match phase:
		Phase.TALK:
			car.steer = clampf(car.steer + pull(), -1.0, 1.0)
			car.brake *= 1.0 - given * 0.45
		Phase.STALL:
			car.throttle = 0.0
		Phase.DRAG, Phase.TRIP, Phase.WHEEL, Phase.THROWN:
			if phase == Phase.THROWN and _flights <= 0 or phase == Phase.WHEEL and braking:
				car.throttle = 0.0
				car.steer = 0.0
				car.brake = 1.0
				car.handbrake = true
				return
			_follow(car)
		Phase.GATE, Phase.DARK:
			car.throttle = 0.0
			car.brake = 1.0
			car.handbrake = true


## Para o lado do rio, com um vaivém: dá para sentir e corrigir.
func pull() -> float:
	if phase != Phase.TALK or absf(world.car.speed) < 1.5:
		return 0.0
	var water := Ground.ground_at(Ground.BRIDGE)
	var side := signf((world.car as Node3D).to_local(water).x)
	return side * PULL * smoothstep(0.08, 1.0, given) * (0.78 + 0.22 * sin(_clock * 1.7))


func _follow(car: RigidBody3D) -> void:
	var plan := "%d" % phase
	if _pilot == null or _plan != plan:
		_plan = plan
		_pilot = Pilot.new()
		_pilot.path = _route(car)
		_pilot.top_speed = 12.6 if phase != Phase.WHEEL else 8.5
		_pilot.index = 0
	_pilot.drive(car)
	if _pilot.index >= _pilot.path.size() - 2 and phase != Phase.DRAG:
		car.throttle = 0.0
		car.brake = 1.0


## O caminho dela. Aceita, a volta inteira até o portão; senão, até sair da pista na ponte.
func _route(car: RigidBody3D) -> PackedVector3Array:
	var at := Ground.along(car.global_position).x
	var out := PackedVector3Array()
	var ahead := 1.0 if (-car.global_basis.z).dot(-Ground.pose(at).basis.z) >= 0.0 else -1.0
	var goal := Ground.mark(Ground.GATE) if phase == Phase.TRIP else Ground.mark(Ground.PLUNGE[ahead][0])
	var far := fposmod((goal - at) * ahead, Ground.length)
	if phase == Phase.THROWN:
		far = 62.0
	var metres := 4.0
	while metres < far:
		out.append(Ground.pose(at + ahead * metres).origin)
		metres += 4.0
	if phase in [Phase.DRAG, Phase.WHEEL]:
		for spot: Vector2 in Ground.PLUNGE[ahead]:
			out.append(Ground.ground_at(spot))
	while out.size() < 4:
		out.append(Ground.pose(at + ahead * (metres + out.size() * 4.0)).origin)
	return out


# --- Nos dois -----------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	if world == null or world.car == null:
		return
	_clock += delta
	_gaze(delta)
	if multiplayer.is_server():
		_host(delta)
	if phase == Phase.STALL:
		# O farol tenta voltar: é nesses clarões que se vê quanto ela andou.
		world.car.haunt_lights(fmod(_clock, 1.7) > 0.3)
	lady.advance(delta, self)
	ui.advance(delta, self)


## Quanto quem ela escolheu está olhando para ela, medido na câmera dele.
func _gaze(delta: float) -> void:
	_send += delta
	if me() != target or phase != Phase.TALK or _send < 0.1:
		return
	_send = 0.0
	var amount := force_look
	if amount < 0.0:
		var eye: Camera3D = world.seats.camera
		var way: Vector3 = lady.face() - eye.global_position
		amount = clampf(inverse_lerp(0.62, 0.9, (-eye.global_basis.z).dot(way.normalized())), 0.0, 1.0)
		var mirror: Vector3 = world.car.global_transform * Vector3(0.0, 1.38, -0.33) - eye.global_position
		amount = maxf(amount, 0.7 * clampf(inverse_lerp(0.972, 0.99, (-eye.global_basis.z).dot(mirror.normalized())), 0.0, 1.0))
	_looked.rpc_id(1, amount)


@rpc("any_peer", "call_local", "unreliable_ordered")
func _looked(amount: float) -> void:
	if multiplayer.is_server() and _sender() == target and is_finite(amount):
		_look = clampf(amount, 0.0, 1.0)


func _sender() -> int:
	var id := multiplayer.get_remote_sender_id()
	return id if id != 0 else 1


# --- Anfitrião ------------------------------------------------------------------------

func _host(delta: float) -> void:
	if idle:
		return
	_wait = maxf(0.0, _wait - delta)
	_pass_cool = maxf(0.0, _pass_cool - delta)
	_track()
	match phase:
		Phase.IDLE:
			if _enter_in >= 0.0:
				_enter_in -= delta
				if _enter_in < 0.0:
					_warn()
		Phase.WARN:
			if _wait <= 0.0:
				_sit()
		Phase.TALK:
			_talk(delta)
		Phase.STALL:
			_stall_step(delta)
		Phase.DRAG:
			if _clock > DRAG_LIMIT:
				# Nunca passa disso: se não chegou à água, devolve.
				_leave("")
		Phase.WHEEL:
			if braking and absf(world.car.speed) < 0.6 and _wait <= 0.0:
				_wait = 0.5
		Phase.THROWN:
			_thrown()
		Phase.TRIP:
			_trip()
		Phase.GATE:
			if _wait <= 0.0:
				_leave("")
				if night != null:
					night.at_gate()
		Phase.DARK:
			if _wait <= 0.0:
				_ashore()
	# Ela só existe para quem ficou se alguém voltou a entrar.
	if missing != 0 and world.seats.seat_of(missing) >= 0:
		missing = 0
		_share()
	elif missing != 0 and phase == Phase.TALK and world.position_of(missing).distance_to(world.car.global_position) < 9.0 and absf(world.car.speed) < 2.5:
		_leave("")
	_fog_wait = maxf(0.0, _fog_wait - delta)
	if night == null and phase == Phase.IDLE and _fog_wait <= 0.0 and Ground.along(world.car.global_position).y > 42.0 and World.road_distance(world.car.global_position.x, world.car.global_position.z) < 4.0:
		# Toda saída devolve à curva.
		_fog_wait = 6.0
		_fog_back()
	if phase == Phase.TALK:
		_tick.rpc(given)


func _fog_back() -> void:
	_all(&"_curtain", [2.4, "fog"])
	await get_tree().create_timer(1.1).timeout
	world.put_car(Ground.pose(Ground.mark(Ground.CURVE) - 70.0).translated(Vector3(0, 0.2, 0)))
	_last_along = Ground.mark(Ground.CURVE) - 70.0


@rpc("authority", "call_remote", "unreliable_ordered")
func _tick(amount: float) -> void:
	given = amount


## Voltas dadas e a passagem pela curva.
func _track() -> void:
	var now := Ground.along(world.car.global_position)
	var step := now.x - _last_along
	if absf(step) > Ground.length * 0.5:
		step -= signf(step) * Ground.length
	if absf(step) > 40.0:
		step = 0.0
	_last_along = now.x
	_metres += step
	var done := int(absf(_metres) / Ground.length)
	if done > lap:
		lap = done
		world.fuel.left = world.fuel.TANK
		_share()
	var gap := world.car.global_position.distance_to(Ground.pose(Ground.mark(Ground.CURVE)).origin) as float
	if phase != Phase.IDLE or not on_curve or _pass_cool > 0.0:
		_met = false
	elif gap < 14.0:
		_met = true
	elif _met and gap > 19.0 and _enter_in < 0.0 and missing == 0 and world.seats.peers[0] != 0:
		# Só depois de passar por ela: quem freia para parar ainda pode aceitar.
		_met = false
		_pass_cool = 25.0
		_enter_in = randf_range(3.0, 6.0)
		on_curve = false
		_share()
	# A curva fica vazia enquanto ela está com vocês; volta quando o carro está longe.
	if not on_curve and phase == Phase.IDLE and _enter_in < 0.0 and gap > 170.0:
		on_curve = true
		_share()


func _warn() -> void:
	if world.seats.peers[0] == 0 or absf(world.car.speed) < 1.5:
		# Ela só entra em carro que anda.
		_enter_in = 2.0
		return
	_rides += 1
	given = 0.0
	refusals = 0
	_look = 0.0
	_heard = 0
	_stalled = false
	_swapped = _rides < 2
	var riders: Array = world.seats.peers.filter(func(id: int) -> bool: return id != 0)
	target = world.seats.peers[0]
	seat = -1 if riders.size() > 1 else 1
	_enter(Phase.WARN, WARN_TIME + (night.head_start() if night != null and _rides == 1 else 0.0))


func _sit() -> void:
	_enter(Phase.TALK, 2.6)
	_say(Texts.ENTER[(_rides - 1) % Texts.ENTER.size()] if missing == 0 else Texts.BESIDE[0], target)


func _enter(next: Phase, wait := 0.0) -> void:
	phase = next
	_clock = 0.0
	_wait = wait
	if next != Phase.TALK:
		question = {}
	_share()


func _talk(delta: float) -> void:
	if world.seats.seat_of(target) < 0:
		# Quem ela queria saiu do carro.
		if absf(world.car.speed) < 1.6:
			_leave("")
		return
	given += (_look * LOOKING - (1.0 - _look) * EASE) * delta
	if window:
		given -= WINDOW * delta
	if world.car.dash.radio_on:
		given -= RADIO * delta
	given = clampf(given, 0.0, 1.0)
	_window_left = maxf(0.0, _window_left - delta)
	if window and _window_left <= 0.0:
		# Ela fecha o vidro e desliga o rádio: são folgas, não defesas.
		window = false
		_share()
	_radio_left = _radio_left + delta if world.car.dash.radio_on else 0.0
	if _radio_left > 9.0:
		_radio_left = 0.0
		world.car.dash.set_radio(false)
		world._broadcast()
	# Um fio abaixo de 1: quem acabou de ceder tudo não escapa pelo alívio do próprio quadro.
	if given >= 0.985:
		_say(Texts.YIELDED, target)
		_enter(Phase.DRAG)
		return
	if absf(world.car.speed) < 0.3 and _clock > 3.0 and world.car.handbrake and world.car.throttle < 0.05 and not world.car.lights_on:
		# Parado, freio de mão e farol apagado: o mais perto de "chave fora" que a prova tem.
		_leave("")
		return
	if not question.is_empty():
		_open_for += delta
		if _open_for > PATIENCE:
			given = minf(1.0, given + SILENT)
			_say(question.silence, target)
			_close(-1)
		return
	if _wait > 0.0:
		return
	if refusals >= 3:
		_leave(Texts.REFUSED)
	elif act() == 2 and not _stalled and _heard >= 1:
		_stalled = true
		_creep = 15.0
		_enter(Phase.STALL)
	elif act() == 2 and _stalled and not _swapped and missing == 0 and absf(world.car.speed) > 3.0:
		_swapped = true
		_swap()
	else:
		_ask()


func _ask() -> void:
	var pool: Array[Array] = []
	pool.append_array(Texts.FIRST if act() == 1 else Texts.SECOND)
	if solo():
		pool.append_array(Texts.ALONE)
	var left := pool.filter(func(entry: Array) -> bool: return not _used.has(entry[0]))
	if left.is_empty():
		_used.clear()
		left = pool
	var pick: Array = left.pick_random()
	_used[pick[0]] = true
	_token += 1
	var hot_left := randf() < 0.5
	question = {"token": _token, "line": pick[0], "gesture": pick[1] if solo() else Texts.FROM_BEHIND.get(pick[1], pick[1]), "left": pick[2] if hot_left else pick[3], "right": pick[3] if hot_left else pick[2],
		"hot_left": hot_left, "silence": pick[4]}
	_open_for = 0.0
	_share()


func answer(left: bool) -> void:
	if question.is_empty() or me() != target or question.get("sent", false):
		return
	question["sent"] = true
	measure.answered()
	ui.answered(left)
	_answer.rpc_id(1, int(question.token), left)


@rpc("any_peer", "call_local", "reliable")
func _answer(token: int, left: bool) -> void:
	if not multiplayer.is_server() or _sender() != target or question.is_empty() or token != int(question.token):
		return
	var hot: bool = left == question.hot_left
	given = clampf(given + (HOT if hot else -COLD), 0.0, 1.0)
	if not hot:
		refusals += 1
	_close(1 if hot else 0)


func _close(_kind: int) -> void:
	question = {}
	_heard += 1
	_wait = randf_range(PAUSE.x, PAUSE.y)
	_share()


func _leave(line: String) -> void:
	if line != "":
		_say(line, target)
	_enter_in = -1.0
	_pass_cool = 25.0
	given = 0.0
	window = false
	braking = false
	on_curve = false
	_enter(Phase.IDLE)


# Motor morto: ela sai do banco e fica no limite do farol, andando para o carro.
func _stall_step(delta: float) -> void:
	if absf(world.car.speed) > 1.0:
		return
	# O carona com a lanterna nela a segura no lugar.
	var lit: bool = not solo() and world.seats.peers[1] != 0 and _lamp_on
	if not lit:
		_creep -= delta * 1.15
	if _creep < 2.0:
		given = minf(0.9, given + 0.3)
		_enter(Phase.TALK, 1.5)
	elif int(_creep * 4.0) != int((_creep + delta) * 4.0):
		_far.rpc(_creep)


@rpc("authority", "call_remote", "unreliable_ordered")
func _far(metres: float) -> void:
	_creep = metres


func creep() -> float:
	return _creep


var _lamp_on := false


# A troca: um pisca dos faróis, e quem está no banco é ela.
func _swap() -> void:
	question = {}
	if night != null and not night.may_swap():
		_wait = 1.0
		return
	_all(&"_blink", [])
	var at := Ground.along(world.car.global_position).x
	var ahead := 1.0 if (-world.car.global_basis.z).dot(-Ground.pose(at).basis.z) >= 0.0 else -1.0
	if solo():
		missing = me()
		_flights = 1
		seat = 0
		world.seat_all([0, 0] as Array[int])
		var spot := Ground.pose(at - ahead * 8.0)
		world.put_person(me(), spot.origin + Vector3(0, 0.2, 0), world.car.global_rotation.y)
		_enter(Phase.THROWN)
		return
	var driver: int = world.seats.peers[0]
	var rider: int = world.seats.peers[1]
	if rider == 0:
		_wait = 3.0
		return
	# Uma vez some o carona; na seguinte, o motorista.
	var lose_driver := _rides % 2 == 1
	missing = driver if lose_driver else rider
	var back := Ground.pose(at - ahead * 150.0)
	if lose_driver:
		seat = 0
		target = rider
		braking = false
		world.seat_all([0, rider] as Array[int])
		_enter(Phase.WHEEL, 1.0)
	else:
		seat = 1
		world.seat_all([driver, 0] as Array[int])
		_enter(Phase.TALK, 3.0)
	world.put_person(missing, back.origin + back.basis.x * 2.4 + Vector3(0, 0.3, 0), world.car.global_rotation.y)


## No solo: chega-se por trás. À frente do carro, ela acelera e para mais adiante.
func _thrown() -> void:
	var me_at: Vector3 = world.position_of(1)
	var local: Vector3 = world.car.to_local(me_at)
	if _flights == 1 and _clock > 3.0 and absf(world.car.speed) < 0.6:
		_flights = 0
		_share()
	elif _flights == 0 and local.z < -2.5 and local.length() < 24.0 and _clock > 8.0 and _hold_used < 2:
		_hold_used += 1
		_flights = 1
		_plan = ""
		_clock = 0.0
		_share()
	elif local.length() < 12.0 and _flights == 0 and not _called:
		_called = true
		_say(Texts.AT_WHEEL, 1)


var _hold_used := 0
var _called := false


func _trip() -> void:
	if _trip_line < Texts.TRIP.size() and absf(_metres - _trip_from) > Texts.TRIP[_trip_line][0]:
		_say(Texts.TRIP[_trip_line][1], 0)
		_trip_line += 1
	var goal := Ground.pose(Ground.mark(Ground.GATE)).origin
	if absf(_metres - _trip_from) > 400.0 and world.car.global_position.distance_to(goal) < 12.0 and absf(world.car.speed) < 1.5 or _clock > 110.0:
		measure.note("viagem aceita: %.1f s" % _clock)
		_say(Texts.GATE, 0)
		_enter(Phase.GATE, 7.0)


var _trip_from := 0.0


func _accept() -> void:
	target = world.seats.peers[0]
	seat = -1 if world.seats.peers[1] != 0 else 1
	on_curve = false
	_trip_line = 0
	_trip_from = _metres
	_say(Texts.WILLING[1 if solo() else 0], 0)
	var at := Ground.along(world.car.global_position).x
	if (-world.car.global_basis.z).dot(-Ground.pose(at).basis.z) < 0.0:
		# Virado para o lado curto: os faróis piscam, e o carro já está do outro lado.
		_all(&"_blink", [])
		world.put_car(Ground.pose(at).translated(Vector3(0, 0.2, 0)))
	_enter(Phase.TRIP)


# O rio: preto, água, e a beira da estrada.
func plunge() -> void:
	if phase == Phase.DARK or not multiplayer.is_server():
		return
	measure.note("queda no rio (fase %s)" % Phase.keys()[phase])
	_sunk = target if phase in [Phase.DRAG, Phase.WHEEL] or phase == Phase.TALK and given > 0.5 else 0
	_all(&"_curtain", [4.6, "water"])
	_enter(Phase.DARK, 2.2)


func _ashore() -> void:
	missing = 0
	world.put_car(Ground.pose(Ground.mark(Ground.BRIDGE) + 46.0).translated(Vector3(0, 0.25, 0)))
	_last_along = Ground.mark(Ground.BRIDGE) + 46.0
	world.seat_all([0, 0] as Array[int])
	world.gather()
	world.harm(0.15)
	_leave("")
	if night != null and _sunk != 0:
		night.drowned(_sunk)
	_sunk = 0


## Quem ela levou para a água, contado como captura.
var _sunk := 0


func accepts() -> bool:
	if night != null:
		return night.may_accept()
	return _rides >= (2 if solo() else 3)


## Alguém disse um nome. Certo, ela some do banco no meio da palavra; errado, chega mais perto.
func named(good: bool) -> void:
	if not phase in [Phase.WARN, Phase.TALK, Phase.STALL, Phase.DRAG, Phase.THROWN, Phase.WHEEL]:
		return
	if good:
		if phase == Phase.THROWN:
			missing = 0
		elif phase == Phase.WHEEL:
			braking = true
			_share()
			return
		_leave("")
	else:
		given = minf(0.95, given + 0.3)
		_say(Texts.WRONG, 0)


# --- Pedidos de quem joga ----------------------------------------------------------------

## Acrescenta ao que a B1 oferece; o que é dela vem antes.
func offer_to(peer: int) -> void:
	var sat: int = world.seats.seat_of(peer)
	var car: RigidBody3D = world.car
	var mine := {}
	match phase:
		Phase.IDLE:
			if sat == 0 and on_curve and accepts() and missing == 0 and absf(car.speed) < 1.0 and car.global_position.distance_to(Ground.pose(Ground.mark(Ground.CURVE)).origin) < 16.0:
				mine = {"kind": "accept", "text": "Segure [E] para abrir a porta", "hold": 1.6}
		Phase.STALL:
			if sat == 0 and absf(car.speed) < 1.5:
				mine = {"kind": "crank", "text": "Segure [E] para dar partida", "hold": CRANK}
		Phase.DRAG:
			if sat >= 0 and _clock > 3.0:
				mine = {"kind": "retake", "text": "Segure [E] para retomar o volante", "hold": RETAKE}
		Phase.WHEEL:
			if sat == 1 and not braking:
				mine = {"kind": "handbrake", "text": "[E] Puxar o freio de mão", "hold": 0.0}
			elif sat == 1 and absf(car.speed) < 1.5:
				mine = {"kind": "wheel", "text": "[E] Assumir o volante", "hold": 0.0}
		Phase.THROWN:
			if sat < 0 and _flights == 0 and car.to_local(world.position_of(peer)).distance_to(Vector3(-1.55, 0, 0.1)) < 1.8:
				mine = {"kind": "key", "text": "Segure [E] para tirar a chave", "hold": 0.8}
	if not mine.is_empty():
		world.offer = mine
	elif not idle and phase in [Phase.TRIP, Phase.GATE, Phase.DARK, Phase.DRAG, Phase.WHEEL, Phase.THROWN]:
		world.offer = {}


## true quando a ação é daqui e a B1 não deve tratá-la.
func interact(delta: float, offer: Dictionary) -> bool:
	if not offer.has("hold"):
		_hold = 0.0
		return false
	if world.test_input != null:
		return true
	var pressed := Input.is_action_pressed("interact")
	if offer.hold == 0.0:
		world.hold_progress = 0.0
		if Input.is_action_just_pressed("interact"):
			ask(offer.kind)
		return true
	if not pressed or _hold_kind != offer.kind:
		_hold = 0.0
		_hold_kind = offer.kind
	elif _hold >= 0.0:
		_hold += delta / float(offer.hold)
		if _hold >= 1.0:
			_hold = -1.0
			ask(offer.kind)
	world.hold_progress = clampf(_hold, 0.0, 1.0)
	return true


func ask(kind: String) -> void:
	_want.rpc_id(1, kind)


@rpc("any_peer", "call_local", "reliable")
func _want(kind: String) -> void:
	if not multiplayer.is_server():
		return
	var id := _sender()
	var sat: int = world.seats.seat_of(id)
	match kind:
		"accept":
			if phase == Phase.IDLE and sat == 0 and on_curve and absf(world.car.speed) < 1.5 and (night == null or night.may_accept()):
				_accept()
		"crank":
			if phase == Phase.STALL and sat == 0:
				_enter(Phase.TALK, 4.0)
				refusals = mini(refusals, 1)
		"retake":
			if phase == Phase.DRAG and sat >= 0:
				measure.note("volante retomado: %.1f s" % _clock)
				_leave(Texts.REFUSED)
		"handbrake":
			if phase == Phase.WHEEL and sat == 1:
				measure.note("freio de mão puxado: %.1f s" % _clock)
				braking = true
				_share()
		"wheel":
			if phase == Phase.WHEEL and sat == 1 and braking and absf(world.car.speed) < 1.8:
				world.seat_all([id, 0] as Array[int])
				_leave("")
		"key":
			if phase == Phase.THROWN and sat < 0:
				missing = 0
				_leave("")
		"window":
			if sat >= 0 and phase == Phase.TALK and not window:
				window = true
				_window_left = 8.0
				given = maxf(0.0, given - 0.05)
				_share()
		"lamp_on", "lamp_off":
			if sat == 1:
				_lamp_on = kind == "lamp_on"


var _lamp_told := false


func _process(_delta: float) -> void:
	if world == null or world.car == null:
		return
	# A lanterna do carona só importa com o motor morto.
	var shining: bool = phase == Phase.STALL and world.seats.seat_of(me()) == 1 and world.seats.wants_lamp()
	if shining != _lamp_told:
		_lamp_told = shining
		ask("lamp_on" if shining else "lamp_off")


func _unhandled_input(event: InputEvent) -> void:
	if world == null or world.busy:
		return
	if event.is_action_pressed("ride_left"):
		answer(true)
	elif event.is_action_pressed("ride_right"):
		answer(false)
	elif event.is_action_pressed("car_window") and world.seats.seat_of(me()) >= 0:
		ask("window")


# --- Rede ------------------------------------------------------------------------------------

func _all(method: StringName, arguments: Array) -> void:
	for peer: int in world.peer_ids:
		if peer != me() and peer in multiplayer.get_peers():
			rpc_id.callv([peer, method] + arguments)
	callv(method, arguments)


func _share() -> void:
	_all(&"_apply", [{"phase": phase, "target": target, "missing": missing, "seat": seat, "given": given, "lap": lap, "window": window,
		"braking": braking, "curve": on_curve, "question": question, "flights": _flights, "creep": _creep, "rides": _rides}])


@rpc("authority", "call_local", "reliable")
func _apply(state: Dictionary) -> void:
	if not multiplayer.is_server():
		if phase != state.phase:
			_clock = 0.0
		phase = state.phase
		target = state.target
		missing = state.missing
		seat = state.seat
		given = state.given
		lap = state.lap
		window = state.window
		braking = state.braking
		on_curve = state.curve
		_flights = state.flights
		_creep = state.creep
		_rides = state.rides
		if (state.question as Dictionary).get("token", 0) != question.get("token", 0):
			question = state.question
	_show()


## O que muda no mundo com a fase, igual nos dois.
func _show() -> void:
	_plan = "" if phase not in [Phase.DRAG, Phase.TRIP, Phase.WHEEL, Phase.THROWN] else _plan
	world.car.haunt_engine(phase == Phase.STALL)
	world.car.haunt_lights(phase == Phase.STALL)
	world._apply_drive()
	if world.blocks != null:
		world.blocks.set_lap(lap)
	ui.ask(question if me() == target else {})
	measure.opened(question if me() == target else {})


## `peer` 0: todos ouvem.
func _say(line: String, peer: int) -> void:
	_all(&"_hear", [line, peer])


@rpc("authority", "call_local", "reliable")
func _hear(line: String, peer: int) -> void:
	if peer == 0 or peer == me():
		ui.say(line)
		lady.murmur(line)


@rpc("authority", "call_local", "reliable")
func _curtain(seconds: float, kind: String) -> void:
	ui.curtain(seconds, kind)
	lady.splash(kind)


@rpc("authority", "call_local", "reliable")
func _blink() -> void:
	ui.curtain(0.45, "blink")
	world.car.haunt_lights(true)
	await get_tree().create_timer(0.4).timeout
	world.car.haunt_lights(phase == Phase.STALL)
