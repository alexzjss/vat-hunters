extends RefCounted

## Ajustes de quem caça sozinho: os mesmos quatro casos, sem parceiro para reanimar.

## A criatura se move e pensa um pouco mais devagar.
const PACE := 0.85
## E descansa mais entre um golpe e outro.
const ATTACK_REST := 1.4
const SECOND_WIND_HEALTH := 50
const SECOND_WIND_NOTICE := "Segundo fôlego! Você se levanta cambaleando. É a última chance."
const LOADOUT_LIMIT := 4


static func pace(solo: bool) -> float:
	return PACE if solo else 1.0


static func attack_rest(seconds: float, solo: bool) -> float:
	return seconds * ATTACK_REST if solo else seconds
