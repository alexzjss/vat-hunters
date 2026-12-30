## O que a criatura aprendeu com a dupla. Guarda tudo, passa inteiro de uma noite
## para a outra, e devolve só os hábitos mais fortes para ela responder.
extends RefCounted

## Quantas vezes algo precisa acontecer para virar hábito.
const NOTICED := 2
## A quantos hábitos ela responde por noite.
const ANSWERS := 2

## tipo -> {chave: vezes}. Tipos: "hide", "route", "item", "alone".
var counts: Dictionary = {}
## Hábitos a que já respondeu nesta noite.
var answered: Array[String] = []


func note(kind: StringName, key: Variant, amount := 1.0) -> void:
	var of_kind: Dictionary = counts.get_or_add(String(kind), {})
	of_kind[str(key)] = float(of_kind.get(str(key), 0.0)) + amount


func times(kind: StringName, key: Variant) -> float:
	return float((counts.get(String(kind), {}) as Dictionary).get(str(key), 0.0))


## Chave mais repetida de um tipo, ou "" se nada virou hábito.
func strongest(kind: StringName) -> String:
	var best := ""
	var most := float(NOTICED) - 0.001
	for key: String in counts.get(String(kind), {}):
		if float(counts[String(kind)][key]) > most:
			best = key
			most = counts[String(kind)][key]
	return best


## Pode responder a este hábito agora? No máximo ANSWERS diferentes por noite.
func answer(kind: StringName, key: Variant) -> bool:
	if times(kind, key) < NOTICED:
		return false
	var label := "%s:%s" % [kind, key]
	if label in answered:
		return true
	if answered.size() >= ANSWERS:
		return false
	answered.append(label)
	return true


func new_night() -> void:
	answered.clear()


func to_data() -> Dictionary:
	return counts.duplicate(true)


func from_data(data: Dictionary) -> void:
	counts = data.duplicate(true)
