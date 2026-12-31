extends RefCounted

## Uma campanha em dados simples: o que vai para o arquivo e para o parceiro.

const VERSION := 1
const FIRST_CASE := "case_01_peao_sem_nome"
const NIGHTS := 3
const MOST_FOUND := 3.0

## Quem o anfitrião escolheu ao criar (0 Renato, 1 Anderson).
var hunter := 0
## Campaign.Phase; aqui é só um número para não haver dependência circular.
var phase := 0
var night := 1
## Resultado da última noite, para o amanhecer: "", "victory", "failed" ou "lost".
var dawn := ""
var active_case := ""
var solved: Array[String] = []
var lost: Array[String] = []
var unlocked_items: Array[String] = []
## Último caso perdido: o chamado dele espera a vez de outro.
var resting_case := ""
## Chamado em curso e quantas transmissões já foram ouvidas.
var call_case := ""
var call_heard := 0
## Segundos de estrada desde o último caso, quando o chamado chega e quando se repete.
var road_seconds := 0.0
var call_at := 90.0
var next_repeat := 0.0
## Quanto das provas do caso já se achou: 1 é o do primeiro dia, e as perdas somam mais.
var found := 0.0
## Quanto já se tinha achado quando este dia começou: cada dia nasce de manhã.
var found_at_dawn := 0.0
## Consumíveis que sobraram no caso (nome para quantidade).
var supplies := {}
## Semente do caso: muda a cada tentativa nova, não a cada noite.
var case_seed := 0
## Quem se perdeu em cada caso ({caso: [nomes]}). Continua valendo na segunda vez.
var fallen := {}
## Como cada caso vencido terminou, nas palavras da seção dele ({caso: dicionário}).
var endings := {}
## O que o caso aberto precisa lembrar de uma noite para a outra, além das perdas (quem foi
## salvo, quem fugiu), nas palavras da seção dele. Some quando o caso acaba.
var facts := {}
## Quem se perdeu na última noite falha; vazio se já tinha morrido antes.
var fresh_loss := ""
## Segundos de dia sem achar nada, e quantas vezes o rádio já ajudou neste caso.
var quiet := 0.0
var nudges := 0
## O que as outras seções guardam, por dono ("world", "investigation") e por criatura.
var blobs := {}
var memories := {}
var saved_at := 0


func to_dict(with_blobs := true) -> Dictionary:
	var data := {
		"version": VERSION, "hunter": hunter, "phase": phase, "night": night, "dawn": dawn, "active_case": active_case,
		"solved": solved.duplicate(), "lost": lost.duplicate(), "unlocked_items": unlocked_items.duplicate(),
		"resting_case": resting_case, "call_case": call_case, "call_heard": call_heard, "road_seconds": road_seconds,
		"call_at": call_at, "next_repeat": next_repeat, "found": found, "found_at_dawn": found_at_dawn, "supplies": supplies.duplicate(),
		"case_seed": case_seed, "fallen": fallen.duplicate(true), "endings": endings.duplicate(true), "facts": facts.duplicate(true), "fresh_loss": fresh_loss, "quiet": quiet, "nudges": nudges,
		"saved_at": saved_at,
	}
	if with_blobs:
		data.blobs = blobs.duplicate(true)
		data.memories = memories.duplicate(true)
	return data


## Lê o que veio do arquivo ou da rede; null se não for uma campanha que esta versão entende.
static func from_dict(data: Variant) -> RefCounted:
	if not data is Dictionary or not data.get("version") is int or data.version < 1 or data.version > VERSION:
		return null
	var state: RefCounted = (load("res://scripts/campaign/campaign_state.gd") as GDScript).new()
	var plain: Dictionary = state.to_dict()
	for key: String in plain:
		if key == "version" or not data.has(key):
			continue
		var value: Variant = data[key]
		if plain[key] is Array:
			if not value is Array:
				return null
			var names: Array[String] = []
			for entry: Variant in value:
				if not entry is String:
					return null
				names.append(entry)
			state.set(key, names)
		elif typeof(value) != typeof(plain[key]):
			return null
		else:
			state.set(key, value)
	if state.phase < 0 or state.phase > 3 or state.night < 1 or state.night > NIGHTS or state.hunter < 0 or state.hunter > 1:
		return null
	# Fora da estrada sempre há um caso aberto.
	if state.phase != 0 and state.active_case.is_empty():
		return null
	state.found = clampf(state.found, 0.0, MOST_FOUND)
	state.found_at_dawn = clampf(state.found_at_dawn, 0.0, state.found)
	return state
