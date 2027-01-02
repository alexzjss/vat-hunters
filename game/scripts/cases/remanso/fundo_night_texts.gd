## Textos da noite de Remanso Fundo, copiados de docs/secoes/C5_FALAS.md (partes 7, 8, 10 a 13), aprovados
## pelo Alex. tests/remanso_night_smoke.gd confere se cada um está no documento. As falas do carro
## ficam em ride_texts.gd.
extends RefCounted

const DUSK := ["Boa noite. Ponham o sal na curva, em volta dela, e saiam. Só isso. Eu cuido do resto."]
const UNMASKED := ["Vocês falaram com o Genésio.", "Está bem. Então sabem que eu preciso mais ainda."]
const LIE := "Ela está longe, do lado da ponte. Podem ir tranquilos."
const SHE_COMES := ["O sal acabou.", "Helena. Helena, as meninas se mudaram. Eu te disse. Com jeito…"]
const LAST := "Não tragam ela para casa."
const MARINA := ["Tem branco na curva.", "Saiu da curva. Não vi para onde."]
const WRONG := "Quem é essa?"
const AT_WALL := "É aqui."
const CHASE := ["Quem apagou a luz do quarto?", "Falem baixo.", "Aqui tinha uma porta."]
## Objeto -> [o que ela diz ao recebê-lo, e o que diz ao recuar].
const GIVE := {"ribbon": ["Ela perdeu esse. Eu disse que fazia outro.", "Não. Ela está na escola."], "doll": ["Ela não dorme sem isso.", "Por que está com vocês?"], "thimble": ["Já estou em casa.", ""]}
const BOUND := "É aqui. É aqui, não é? Abre."
const BOUND_AFTER := "Me leva para casa."
const DREAM := ["É logo ali.", "Já estamos chegando."]
const CLUES := ["Os nomes estão na escola.", "Conte as janelas.", "Ele não morreu."]
const LOST := ["Cadê você?", "Estou na estrada. Estou a pé. Quem está dirigindo?"]
const NOBODY := "Ninguém."
const STILL_ALIVE := "É o Américo. Hoje à noite, com jeito, termina."
const DRIVER_CAR := "É o carro do delegado!"
const CALLED := "Ela foi chamar a amiga."

## Morador -> [na manhã depois de Queiroz, na manhã depois de Marina].
const MORNINGS := {
	"zefa": ["“Escreveu três vezes a mesma coisa. Morreu com ela no bolso.”", "“Ela sabia um nome só. Eu devia ter dito o outro.”"],
	"sales": ["“Me pediram o óbito do doutor Augusto. Eu disse que já tinha feito.”", "“Essa eu vi nascer.”"],
	"odete": ["“Ele estava a oitocentos passos daqui. Eu escrevia para o litoral.”", "“Fechem a escola. Fechem alguma coisa nesta cidade.”"],
	"genesio": ["“Eu levava pão.”", "“Vou derrubar aquela parede. Me digam qual é o lado.”"],
	"marina": ["“Todo mundo está olhando o busto e ninguém fala. Nem agora.”", ""],
}
const NEWS := {"free": "Aqui é de Remanso Fundo. Passou um carro com janela fechada a noite inteira, e chegou.", "held": "Aqui é de Remanso Fundo. A estrada está boa. A casa é que não deixa dormir."}


## As falas do final: [quem, o quê]; quem vazio é narração.
static func scene(end: Dictionary) -> Array:
	var older: String = end.get("older", "")
	var younger: String = end.get("younger", "")
	var gone: Array = end.get("dead", [])
	match end.get("who", ""):
		"augusto": return [["queiroz", "Foi ele. Sempre se soube."], ["zefa", "Sempre se soube o quê?"]] if not "queiroz" in gone else [["zefa", "Sempre se soube o quê?"]]
		"odete": return [["odete", "Agora a frase tem fim."]]
		"helena":
			var lines := [["marina", older + "."], ["zefa", younger + "."]]
			if "marina" in gone:
				lines = [["zefa", "%s. E… não. %s. A maior era %s." % [younger, older, older]]]
			if end.get("fate", "") == "held":
				lines.append(["genesio", "Por enquanto."])
			return lines
	return [["sales", "A família se mudou."]]
