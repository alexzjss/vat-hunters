## Gasolina do Maverick, em segundos de estrada. Só regras; o anfitrião decide.
extends RefCounted

const TANK := 600.0
## Meio tanque é o máximo que uma bomba velha completa.
const PUMP_FILL := 300.0
const CAN := 180.0
## Consumo parado com o motor ligado, em relação ao de cruzeiro.
const IDLE := 0.18

var left := TANK
var spare := true


func burn(delta: float, throttle: float) -> void:
	left = maxf(0.0, left - delta * lerpf(IDLE, 1.0, clampf(throttle, 0.0, 1.0)))


func empty() -> bool:
	return left <= 0.0


func share() -> float:
	return left / TANK


func add(amount: float) -> void:
	left = minf(TANK, left + amount)


## Posto: completa. Bomba velha: só leva até meio tanque.
func pump(full: bool) -> bool:
	var before := left
	left = TANK if full else maxf(left, PUMP_FILL)
	return left > before + 0.5


func use_spare() -> bool:
	if not spare or left > TANK - CAN * 0.5:
		return false
	spare = false
	add(CAN)
	return true
