extends RefCounted

## Nota do caso: parte de 100 e perde por quedas, demora e tiros; a dificuldade ajusta.

const GRADES := ["C", "B", "A", "S"]
const PAR_SECONDS := 15.0 * 60.0
const FREE_SHOTS := 8
const FALL_COST := 20.0
const MINUTE_COST := 3.0
const SHOT_COST := 1.5
const DIFFICULTY_BONUS := [-10.0, 0.0, 10.0]


static func score(seconds: float, falls: int, shots: int, difficulty: int) -> float:
	return 100.0 + DIFFICULTY_BONUS[difficulty] - falls * FALL_COST \
		- maxf(0.0, seconds - PAR_SECONDS) / 60.0 * MINUTE_COST - maxi(0, shots - FREE_SHOTS) * SHOT_COST


static func grade(seconds: float, falls: int, shots: int, difficulty: int) -> String:
	var points := score(seconds, falls, shots, difficulty)
	return "S" if points >= 95.0 else ("A" if points >= 75.0 else ("B" if points >= 50.0 else "C"))


## Posição na escala; -1 para quem ainda não tem nota.
static func rank(value: String) -> int:
	return GRADES.find(value)
