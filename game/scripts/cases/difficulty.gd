extends RefCounted

## As três dificuldades mudam a criatura e os recursos; as pistas são iguais.
## "Caçada" é o jogo de referência.

enum { INVESTIGACAO, CACADA, PESADELO }

const NAMES := ["Investigação", "Caçada", "Pesadelo"]
const BLURBS := [
	"A aparição é mais lenta e fere menos. Há mais cartuchos e sal.",
	"A noite como ela é.",
	"Mais rápida, mais faminta, menos munição. Sozinho, sem segundo fôlego.",
]
## Velocidade da criatura, descanso entre golpes, dano por golpe e cartuchos a mais na maleta.
const PACE := [0.85, 1.0, 1.12]
const REST := [1.35, 1.0, 0.8]
const DAMAGE := [20, 25, 34]
const SHELLS := [12, 0, -8]


static func clamped(level: int) -> int:
	return clampi(level, INVESTIGACAO, PESADELO)
