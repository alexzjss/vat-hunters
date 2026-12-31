extends Node

signal status_changed(message: String)
signal room_ready(code: String)
signal pair_ready(peer_id: int)
signal session_lost(message: String)
## Com `persistent`, o parceiro saiu mas a partida continua e a sala segue aberta.
signal partner_left(peer_id: int)

const Signaling := preload("res://scripts/network/signaling_client.gd")
const PORT := 24680
const GUEST_ID := 2
const HOST_ID := 1
const RTC_UNRELIABLE_LIFETIME_MS := 100
const WAIT_SECONDS := 140.0
const ROOM_RETRY_DELAYS := [1.0, 3.0, 8.0, 18.0, 33.0]

var signaling: Signaling
var generation := 0
var occupied := false
var host := false
var connection: WebRTCPeerConnection
var local_sdp := ""
var local_candidates: Array[Dictionary] = []
var negotiation_failed := false
var connected_pair := false
var pair_timer: Timer
var timeout_message := ""
## Na campanha o anfitrião continua sozinho quando o parceiro cai, com a sala aberta.
var persistent := false
var room_code := ""
var _room_token := ""


func _ready() -> void:
	signaling = Signaling.new()
	add_child(signaling)
	pair_timer = Timer.new()
	pair_timer.one_shot = true
	pair_timer.timeout.connect(func() -> void: _fail(timeout_message))
	add_child(pair_timer)
	multiplayer.peer_connected.connect(_peer_connected)
	multiplayer.peer_disconnected.connect(_peer_disconnected)
	multiplayer.connection_failed.connect(_connection_failed)
	multiplayer.server_disconnected.connect(_server_disconnected)


## `keep`: a sala é de uma partida em curso e não a derruba se algo falhar.
func host_lan(keep := false) -> void:
	stop()
	persistent = keep
	var peer := ENetMultiplayerPeer.new()
	if peer.create_server(PORT, 1) != OK:
		status_changed.emit("Não foi possível abrir a porta UDP %d." % PORT)
		return
	host = true
	occupied = true
	multiplayer.multiplayer_peer = peer
	status_changed.emit("LAN: esperando o segundo caçador na porta UDP %d…" % PORT)


func join_lan(address: String) -> void:
	stop()
	var peer := ENetMultiplayerPeer.new()
	if peer.create_client(address.strip_edges(), PORT) != OK:
		status_changed.emit("Endereço LAN inválido ou indisponível.")
		return
	occupied = true
	multiplayer.multiplayer_peer = peer
	status_changed.emit("Conectando à sala LAN…")
	_arm_timeout(12.0, "A conexão LAN expirou. Confira o endereço e a porta UDP do host.")


func start_online(url: String, code: String, hosting: bool, keep := false) -> void:
	stop()
	persistent = keep
	if not signaling.configure(url):
		status_changed.emit("Informe a URL HTTPS do Worker.")
		return
	code = code.strip_edges().to_upper()
	if not hosting:
		var format := RegEx.new()
		format.compile("^[A-HJ-NP-Z2-9]{6}$")
		if format.search(code) == null:
			status_changed.emit("O código da sala precisa ter seis caracteres válidos.")
			return
	var error := _create_rtc(hosting)
	if not error.is_empty():
		_fail(error)
		return
	var attempt := generation
	if hosting:
		await _publish_room(attempt)
	else:
		await _answer_room(attempt, code)


func _create_rtc(hosting: bool) -> String:
	connection = _new_connection()
	if connection == null:
		return "WebRTC indisponível. Instale a extensão webrtc-native para usar o online."
	var peer := WebRTCMultiplayerPeer.new()
	var error := peer.create_server() if hosting else peer.create_client(GUEST_ID)
	var remote_id := GUEST_ID if hosting else HOST_ID
	if error != OK or peer.add_peer(connection, remote_id, RTC_UNRELIABLE_LIFETIME_MS) != OK:
		return "Não foi possível preparar o transporte WebRTC."
	host = hosting
	occupied = true
	multiplayer.multiplayer_peer = peer
	return ""


func _new_connection() -> WebRTCPeerConnection:
	var made := WebRTCPeerConnection.new()
	if made.initialize({"iceServers": [{"urls": ["stun:stun.l.google.com:19302", "stun:stun.cloudflare.com:3478"]}]}) != OK:
		return null
	made.session_description_created.connect(_description_created)
	made.ice_candidate_created.connect(_candidate_created)
	return made


func _description_created(kind: String, sdp: String) -> void:
	if connection.set_local_description(kind, sdp) != OK:
		negotiation_failed = true
		return
	local_sdp = sdp


func _candidate_created(media: String, index: int, candidate: String) -> void:
	if local_candidates.size() < 64:
		local_candidates.append({"media": media, "index": index, "candidate": candidate})


func _gather(attempt: int) -> bool:
	var expires := Time.get_ticks_msec() + 10000
	while generation == attempt and Time.get_ticks_msec() < expires and not negotiation_failed:
		if not local_sdp.is_empty() and connection.get_gathering_state() == WebRTCPeerConnection.GATHERING_STATE_COMPLETE:
			return true
		await get_tree().create_timer(0.1).timeout
	return generation == attempt and not local_sdp.is_empty() and not negotiation_failed


func _apply_signal(payload: Dictionary, kind: String) -> bool:
	if not (payload.get("sdp") is String and payload.get("candidates") is Array):
		return false
	if connection.set_remote_description(kind, payload.sdp) != OK:
		return false
	for candidate in payload.candidates:
		if not candidate is Dictionary or not candidate.get("media") is String or not candidate.get("candidate") is String:
			push_warning("Ignorando candidato ICE inválido.")
			continue
		var index: Variant = candidate.get("index")
		if not (index is int or index is float) or not is_finite(float(index)) or index < 0 or index > 16 or index != int(index):
			push_warning("Ignorando candidato ICE com índice inválido.")
			continue
		var error := connection.add_ice_candidate(candidate.media, int(index), candidate.candidate)
		if error != OK:
			push_warning("Não foi possível adicionar um candidato ICE (erro %d)." % error)
	return true


func _publish_room(attempt: int) -> void:
	status_changed.emit("Reunindo endereços WebRTC…")
	if connection.create_offer() != OK:
		_fail("Falha ao criar a oferta WebRTC.")
		return
	var gathered := await _gather(attempt)
	if generation != attempt:
		return
	if not gathered:
		_fail("Não foi possível preparar a oferta WebRTC.")
		return
	var response := await signaling.send("/rooms", HTTPClient.METHOD_POST, {"sdp": local_sdp, "candidates": local_candidates})
	if generation != attempt:
		return
	if response.status != 201 or not (response.data.get("code") is String and response.data.get("token") is String):
		_fail("O Worker não conseguiu criar a sala (HTTP %d)." % response.status)
		return
	room_code = response.data.code
	_room_token = response.data.token
	room_ready.emit(room_code)
	status_changed.emit("Esperando o segundo caçador pelo código da sala…")
	await _await_answer(attempt)


## Espera a resposta do convidado. Numa campanha não há prazo: renova a oferta e segue.
func _await_answer(attempt: int) -> void:
	var code := room_code
	var token := _room_token
	var response: Dictionary
	var expires := Time.get_ticks_msec() + int(WAIT_SECONDS * 1000)
	while generation == attempt and Time.get_ticks_msec() < expires:
		await get_tree().create_timer(4.0).timeout
		if generation != attempt:
			return
		response = await signaling.send("/rooms/" + code + "/answer", HTTPClient.METHOD_GET, {}, token)
		if generation != attempt:
			return
		if response.status == 200:
			if not _apply_signal(response.data, "answer"):
				_fail("Resposta WebRTC inválida.")
				return
			_wait_for_pair()
			return
		if response.status not in [0, 204] and response.status < 500:
			_fail("O Worker não retornou a resposta da sala (HTTP %d)." % response.status)
			return
	if generation == attempt:
		if persistent:
			_reopen.call_deferred()
		else:
			_fail("Ninguém entrou a tempo. Crie outra sala.")


## Troca a conexão do convidado por uma nova, com o mesmo código, sem tocar na partida.
func _reopen() -> void:
	generation += 1
	var attempt := generation
	pair_timer.stop()
	connected_pair = false
	local_sdp = ""
	local_candidates.clear()
	negotiation_failed = false
	var peer := multiplayer.multiplayer_peer as WebRTCMultiplayerPeer
	if peer == null:
		return
	if peer.has_peer(GUEST_ID):
		peer.remove_peer(GUEST_ID)
	if connection != null:
		connection.close()
	connection = _new_connection()
	if connection == null or peer.add_peer(connection, GUEST_ID, RTC_UNRELIABLE_LIFETIME_MS) != OK or connection.create_offer() != OK:
		status_changed.emit("Não foi possível reabrir a frequência.")
		return
	var gathered := await _gather(attempt)
	if generation != attempt or not gathered:
		return
	var offer := {"sdp": local_sdp, "candidates": local_candidates}
	for wait: float in [0.0, 2.0, 6.0, 15.0, 30.0]:
		if wait > 0.0:
			await get_tree().create_timer(wait).timeout
		if generation != attempt:
			return
		var response := await signaling.send("/rooms/" + room_code, HTTPClient.METHOD_PUT, offer, _room_token)
		if generation != attempt:
			return
		if response.status in [404, 405]:
			# Worker sem a renovação: uma sala nova, com outro código.
			response = await signaling.send("/rooms", HTTPClient.METHOD_POST, offer)
			if generation != attempt:
				return
		if response.status in [200, 201] and response.data.get("code") is String and response.data.get("token") is String:
			room_code = response.data.code
			_room_token = response.data.token
			room_ready.emit(room_code)
			status_changed.emit("Frequência aberta: %s" % room_code)
			await _await_answer(attempt)
			return
	status_changed.emit("Sem resposta do servidor de salas. O parceiro ainda não consegue voltar.")


func _answer_room(attempt: int, code: String) -> void:
	status_changed.emit("Buscando a sala no Worker…")
	var response := await signaling.send("/rooms/" + code)
	if generation != attempt:
		return
	for delay in ROOM_RETRY_DELAYS:
		if response.status != 404:
			break
		status_changed.emit("Aguardando a sala aparecer no Worker…")
		await get_tree().create_timer(delay).timeout
		if generation != attempt:
			return
		response = await signaling.send("/rooms/" + code)
		if generation != attempt:
			return
	if response.status != 200:
		_fail("Sala indisponível (HTTP %d). Confira o código ou tente novamente." % response.status)
		return
	var offer_id := str(response.data.get("id", ""))
	if not _apply_signal(response.data, "offer"):
		_fail("Oferta WebRTC inválida.")
		return
	var gathered := await _gather(attempt)
	if generation != attempt:
		return
	if not gathered:
		_fail("Não foi possível preparar a resposta WebRTC.")
		return
	response = await signaling.send("/rooms/" + code + "/answer", HTTPClient.METHOD_POST, {"sdp": local_sdp, "candidates": local_candidates, "offer": offer_id})
	if generation != attempt:
		return
	if response.status != 201:
		_fail("O Worker não aceitou a resposta (HTTP %d)." % response.status)
		return
	_wait_for_pair()


func _wait_for_pair() -> void:
	if connected_pair:
		return
	status_changed.emit("Negociando a conexão P2P…")
	_arm_timeout(WAIT_SECONDS, "Conexão P2P indisponível entre estas redes, ou sala já ocupada. Tente outra rede ou LAN.")


func _arm_timeout(seconds: float, message: String) -> void:
	timeout_message = message
	pair_timer.start(seconds)


func stop() -> void:
	generation += 1
	pair_timer.stop()
	occupied = false
	host = false
	persistent = false
	room_code = ""
	_room_token = ""
	connected_pair = false
	var peer := multiplayer.multiplayer_peer
	if peer != null and not peer is OfflineMultiplayerPeer:
		peer.close()
	# Um peer nulo deixa o jogo sem autoridade (id 0, is_server falso); o offline restaura o servidor local.
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	if connection != null:
		connection.close()
	connection = null
	local_sdp = ""
	local_candidates.clear()
	negotiation_failed = false


func _peer_connected(id: int) -> void:
	if not occupied:
		return
	wait_for_loading(id if host else HOST_ID, false)
	pair_timer.stop()
	connected_pair = true
	if host:
		pair_ready.emit(id)


## Montar o mundo prende o jogo por vários segundos, e quem está preso não responde: nessa
## hora a rede local espera bem mais antes de dar o outro por perdido.
func wait_for_loading(id: int, loading: bool) -> void:
	var lan_peer := multiplayer.multiplayer_peer as ENetMultiplayerPeer
	if lan_peer == null or not id in multiplayer.get_peers():
		return
	var packet_peer := lan_peer.get_peer(id)
	if packet_peer != null:
		packet_peer.set_timeout(32, 90000 if loading else 15000, 120000 if loading else 45000)


## Manda já o que está na fila, antes de um trabalho que prende o jogo.
func flush() -> void:
	var lan_peer := multiplayer.multiplayer_peer as ENetMultiplayerPeer
	if lan_peer != null and lan_peer.host != null:
		lan_peer.host.flush()


func _peer_disconnected(id: int) -> void:
	if occupied and host and persistent:
		if not connected_pair:
			return
		connected_pair = false
		partner_left.emit(id)
		if multiplayer.multiplayer_peer is WebRTCMultiplayerPeer:
			_reopen.call_deferred()
		return
	if occupied:
		_connection_failed("O outro caçador saiu.")


func _server_disconnected() -> void:
	if occupied:
		_connection_failed("O host saiu.")


func _connection_failed(message := "Não foi possível conectar ao host.") -> void:
	if occupied:
		_finish_disconnect.call_deferred(generation, message)


func _finish_disconnect(attempt: int, message: String) -> void:
	if attempt == generation and occupied:
		_fail(message)


func _fail(message: String) -> void:
	# Uma tentativa de volta que não deu certo não derruba quem está jogando.
	if persistent:
		status_changed.emit(message)
		if multiplayer.multiplayer_peer is WebRTCMultiplayerPeer:
			_reopen.call_deferred()
		return
	stop()
	session_lost.emit(message)
	status_changed.emit(message)
