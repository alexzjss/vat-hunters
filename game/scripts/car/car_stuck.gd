## Atolamento. Quem empurra e quem acelera precisam acertar o balanço do carro; no solo,
## uma tábua ou galho sob o pneu faz o papel de quem empurra. Só regras.
extends RefCounted

const World := preload("res://scripts/world/world_data.gd")
## Abaixo desta velocidade dentro da lama ou da neve alta, o carro afunda.
const SINK_SPEED := 1.6
const SINK_TIME := 0.7
const ROCK_PERIOD := 1.7
const EFFORT := 2.6
const PLANK_TIME := 3.0

var stuck := false
var progress := 0.0
var plank := false
## Relógio do balanço, igual para os dois lados.
var clock := 0.0
var _slow := 0.0
## Trecho de onde acabou de sair: não prende de novo até deixar o lugar.
var _released := false


## O carro está no alto do balanço: é a hora de acelerar.
func window() -> bool:
	return sin(clock * TAU / ROCK_PERIOD) > 0.15


## -1 a 1, para o corpo do carro balançar.
func rock() -> float:
	return sin(clock * TAU / ROCK_PERIOD) if stuck else 0.0


## Devolve true no instante em que o carro se solta.
func advance(delta: float, surface: World.Surface, speed: float, throttle: float, pushing: bool) -> bool:
	var deep := surface == World.Surface.MUD or surface == World.Surface.DRIFT
	if not stuck:
		if not deep:
			_released = false
			_slow = 0.0
			return false
		_slow = _slow + delta if absf(speed) < SINK_SPEED else 0.0
		if _slow > SINK_TIME and not _released:
			stuck = true
			progress = 0.0
			clock = 0.0
		return false
	clock += delta
	var trying := throttle > 0.5
	if plank and trying:
		progress += delta / EFFORT
	elif pushing and trying:
		progress = clampf(progress + (delta / EFFORT * 2.0 if window() else -delta / 9.0), 0.0, 1.0)
	else:
		progress = maxf(0.0, progress - delta / 14.0)
	if progress < 1.0:
		return false
	stuck = false
	plank = false
	progress = 0.0
	_slow = 0.0
	_released = true
	return true
