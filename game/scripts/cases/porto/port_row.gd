## A última fotografia: a fila de iguais, o retrato diante de um deles, o disparo e o escuro entre
## um flash e outro. Só as regras; quem desenha e quem leva os pedidos é a noite (port_night.gd).
## Roda no anfitrião, sobre um dicionário que vai para os dois computadores.
extends RefCounted

const DARK := 6.0
const PINNED := 5.0

signal flashed(seat: int, kind: String)
signal dark_began(seat: int)
signal lit()
signal laughed()
signal won()

var rng := RandomNumberGenerator.new()
var state: Dictionary


## `people`: originais ainda presos. `faces`: o rosto de cada flash, em ordem.
func begin(into: Dictionary, solo: bool, people: Array, faces: Array) -> void:
	state = into
	state.merge({"on": true, "seats": [], "faces": faces, "hits": 0, "need": 2 if solo else 3, "aim": -1, "framer": 0, "named": false, "right": false, "mocked": false,
		"dark": 0.0, "pinned": 0.0, "deal": 0, "size": 4 if solo else 5, "people": people.duplicate()}, true)
	_deal()


func face() -> String:
	return state.faces[mini(state.hits, (state.faces as Array).size() - 1)]


func him() -> int:
	for i in range((state.seats as Array).size()):
		if state.seats[i][0] == "him":
			return i
	return -1


## Ele nunca fica na mesma cadeira duas vezes seguidas.
func _deal() -> void:
	var before := him()
	var seats := [["him", ""]]
	for who: String in (state.people as Array).slice(0, int(state.size) - 2):
		seats.append(["human", who])
	while seats.size() < int(state.size):
		seats.append(["doll", ""])
	for attempt in range(12):
		for i in range(seats.size() - 1, 0, -1):
			var j := rng.randi_range(0, i)
			var keep: Array = seats[i]
			seats[i] = seats[j]
			seats[j] = keep
		state.seats = seats
		if him() != before:
			break
	state.aim = -1
	state.framer = 0
	state.deal += 1


func last() -> bool:
	return int(state.hits) == int(state.need) - 1


func frame(seat: int, peer: int) -> void:
	if state.dark <= 0.0:
		state.aim = seat
		state.framer = peer


## Vira o retrato e mostra o verso.
func show_name(right: bool) -> void:
	state.named = true
	state.right = right
	if not right:
		_mock()


func _mock() -> void:
	if not state.mocked:
		state.mocked = true
		state.need += 1
		laughed.emit()


## Devolve o que o clarão pegou: "him", "human" ou "doll"; "" se ainda não dá.
func shoot() -> String:
	if state.dark > 0.0 or state.aim < 0:
		return ""
	var seat: int = state.aim
	var kind: String = state.seats[seat][0]
	if kind == "him" and last() and not state.named:
		# Sem o nome, o último clarão não o prende.
		_mock()
		state.named = true
	flashed.emit(seat, kind)
	if kind == "him":
		state.hits += 1
		if state.hits >= state.need:
			state.on = false
			won.emit()
			return kind
	state.dark = DARK
	dark_began.emit(him())
	return kind


## A prata o prende na cadeira: no próximo escuro ele demora a levantar.
func pin(seat: int) -> bool:
	if state.dark > 0.0 or seat != him():
		return false
	state.pinned = PINNED
	return true


func tick(delta: float) -> void:
	if not state.get("on", false) or state.dark <= 0.0:
		return
	state.dark -= delta
	if state.dark <= 0.0:
		state.dark = 0.0
		state.pinned = 0.0
		_deal()
		lit.emit()
