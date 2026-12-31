extends SceneTree

## Regras da investigação num processo só, sem cenário: mochila, provas, quadro,
## conversa, cena e as sete ferramentas.

const Investigation := preload("res://scripts/investigation/investigation.gd")
const Backpack := preload("res://scripts/investigation/backpack.gd")

class Dummy extends Node3D:
	var downed := false
	var captive := &""
	var head := Node3D.new()

	func _init() -> void:
		head.position.y = 1.65
		add_child(head)

var inv: Investigation
var me: Dummy
var mate: Dummy
var notes: Array[String] = []
var checks := 0
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func check(ok: bool, what: String) -> bool:
	checks += 1
	if not ok:
		printerr("INVESTIGATION FAIL: ", what)
		failures += 1
	return ok


func look(who: Dummy, at: Vector3) -> void:
	var to := at - (who.position + Vector3.UP * 1.65)
	who.rotation.y = atan2(-to.x, -to.z)
	who.head.rotation.x = atan2(to.y, Vector2(to.x, to.z).length())
	who.force_update_transform()
	who.head.force_update_transform()


func use(item: String, mode := "") -> void:
	inv._cooldown.clear()
	inv.request(&"use", {"item": item, "mode": mode})


func _run() -> void:
	_backpack()
	_build()
	for i in range(3):
		await physics_frame
	_carry()
	_find()
	_board()
	_talk()
	_scene()
	_tools()
	_vigil()
	_requests()
	_save()
	print("INVESTIGATION %s: " % ("PASS" if failures == 0 else "FAIL"), checks)
	quit(mini(failures, 1))


func _backpack() -> void:
	var bag := {}
	for step: Array in [["shotgun", 0, 0, 0], ["emf", 0, 1, 0], ["salt", 0, 2, 0], ["iron", 1, 2, 0]]:
		var place := {"x": step[1], "y": step[2], "r": step[3]}
		check(Backpack.fits(bag, step[0], place), "%s devia caber" % step[0])
		bag[step[0]] = place
	check(Backpack.used(bag) == 12 and Backpack.find_place(bag, "uv").is_empty(), "mochila cheia")
	check(not Backpack.fits({}, "emf", {"x": 2, "y": 0, "r": 0}), "EMF não pode sair da grade")
	check(Backpack.fits({}, "emf", {"x": 3, "y": 0, "r": 1}), "EMF girado cabe em pé")
	# Um caçador nunca leva seis ferramentas; a soma mínima já passa de 12.
	var sizes := Backpack.TOOLS.map(func(item: String) -> int: return Backpack.info(item).cells.size())
	sizes.sort()
	check(sizes.slice(0, 6).reduce(func(a: int, b: int) -> int: return a + b, 0) > 12, "seis ferramentas não cabem")


func _build() -> void:
	inv = Investigation.new()
	inv.name = "Investigation"
	me = Dummy.new()
	mate = Dummy.new()
	mate.position = Vector3(1.5, 0, 0)
	root.add_child(me)
	root.add_child(mate)
	inv.catalog = {
		"note": {"side": "case", "tool": "", "place": "house", "title": "Bilhete", "text": "x", "cards": ["ana", "barn"]},
		"voice": {"side": "creature", "tool": "recorder", "place": "barn", "cards": ["ghost"]},
		"hand": {"side": "creature", "tool": "uv", "place": "barn", "cards": []},
		"cold": {"side": "creature", "tool": "thermometer", "place": "barn"},
		"photo": {"side": "case", "tool": "camera", "place": "barn"},
		"salt_reacts": {"side": "creature", "tool": "samples", "place": "barn", "cards": ["salt"]},
		"lie": {"side": "case", "tool": "", "place": "house"},
		"drawer": {"side": "case", "tool": "", "place": "house"},
		"flour": {"side": "creature", "tool": "vigil", "place": "barn"},
	}
	inv.cards = {"ana": "Ana", "barn": "o galpão", "ghost": "fantasma", "salt": "sal"}
	inv.points = {
		"note": {"kind": "paper", "at": Vector3(0, 1.2, -1.5), "evidence": "note"},
		"neutral": {"kind": "paper", "at": Vector3(0, 1.2, 1.5)},
		"mark": {"kind": "emf", "at": Vector3(0, 1, -6)},
		"radio": {"kind": "noise", "at": Vector3(-2, 1, 0)},
		"lamp": {"kind": "light", "at": Vector3(10, 2, 0), "reach": 5.0},
		"hand": {"kind": "uv", "at": Vector3(10, 1.4, -2), "evidence": "hand", "photo": "photo", "photo_uv": true},
		"cold": {"kind": "heat", "at": Vector3(-10, 1.4, -4), "celsius": -6.0, "evidence": "cold"},
		"voice": {"kind": "voice", "at": Vector3(20, 0, 0), "evidence": "voice", "line": "ele não foi embora ele está no galpão com a corda no pescoço"},
		"blood": {"kind": "sample", "at": Vector3(0, 1.2, -1.8), "reactions": {"salt": {"text": "Ferve.", "evidence": "salt_reacts"}}},
		"drawer": {"kind": "paper", "at": Vector3(30, 1.2, -1.5), "evidence": "drawer", "needs": {"scene": "room"}},
	}
	inv.places = {"house": {"at": Vector3.ZERO, "radius": 3.0}, "well": {"at": Vector3(90, 0, 0), "radius": 3.0, "hint": "Rádio: “E o poço?”"}}
	inv.talk.residents = {"ana": {"name": "Ana", "at": Vector3(40, 0, -2), "greeting": "“Oi.”", "closed": "“Saiam.”", "refusal": "“E daí?”",
		"topics": {"son": {"name": "O filho", "line": "“Viajou.”"}, "truth": {"name": "A noite", "line": "“Eu vi.”", "locked": true, "evidence": "lie"}},
		"proofs": {"note": {"line": "“Onde acharam?”", "unlock": "truth"}}}}
	var chair := Node3D.new()
	chair.position = Vector3(30, 0, 0)
	root.add_child(chair)
	inv.puzzle.pieces = {"chair": {"node": chair, "scene": "room", "home": Vector3(32, 0, 0), "yaw": 0.0}}
	inv.vigil.evidence = {"flour": "flour"}
	inv.told.connect(func(_peer: int, message: String) -> void: notes.append(message))
	root.add_child(inv)
	inv.setup({1: me, 2: mate}, Backpack.TOOLS + ["shotgun", "iron", "salt"])
	# O segundo caçador é só um corpo aqui: nada de RPC para ele.
	inv.hunters.erase(2)


func _carry() -> void:
	inv.trunk_at = Vector3(50, 0, 0)
	inv.request(&"put", {"item": "emf", "x": 0, "y": 0, "r": 0})
	check(inv.bags[1].is_empty(), "longe do carro não se pega nada")
	inv.trunk_at = Vector3.ZERO
	inv.request(&"put", {"item": "emf", "x": 0, "y": 0, "r": 0})
	inv.request(&"put", {"item": "camera", "x": 0, "y": 0, "r": 0})
	check(inv.bags[1].keys() == ["emf"] and "Não coube aqui." in notes, "encaixe ocupado é recusado")
	inv.request(&"put", {"item": "camera", "x": 0, "y": 1, "r": 0})
	inv.request(&"put", {"item": "recorder", "x": 2, "y": 1, "r": 0})
	check(inv.bags[1].size() == 3 and not inv.trunk.has("camera"), "três itens na mochila")
	inv.request(&"drop", {"item": "emf"})
	check(inv.dropped.has("emf") and not inv.bags[1].has("emf"), "largar no chão")
	inv.request(&"pick", {"item": "emf"})
	check(inv.bags[1].has("emf") and inv.dropped.is_empty(), "pegar do chão")
	inv.hunters[2] = mate
	inv._give(1, "emf")
	check(inv.bags[2].has("emf"), "entregar ao parceiro")
	inv._loot(1, "emf")
	check(inv.bags[2].has("emf"), "não se mexe na mochila de quem está de pé")
	mate.downed = true
	inv._loot(1, "emf")
	check(inv.bags[1].has("emf"), "pegar do parceiro caído")
	mate.downed = false
	inv.hunters.erase(2)
	inv.request(&"pack", {"open": true})
	check(inv.is_packing(1), "mochila aberta")
	inv.request(&"pack", {"open": false})


func _find() -> void:
	look(me, Vector3(0, 1.2, 1.5))
	inv.request(&"examine")
	check(inv.found.is_empty(), "neutro não entra")
	look(me, Vector3(0, 1.2, -1.5))
	inv.request(&"examine")
	check(inv.found.keys() == ["note"] and inv.evidence("note").side == "case", "bilhete achado")
	check(inv.visited.has("house") and not inv.visited.has("well"), "lugares visitados")
	inv._quiet = Investigation.HINT_AFTER
	inv._physics_process(0.01)
	check("Rádio: “E o poço?”" in notes, "comentário cita lugar não visitado")


func _board() -> void:
	check(inv.board.pieces.has("note"), "prova entra no quadro")
	inv.request(&"board", {"do": "answer", "key": "who", "card": "ghost"})
	check(inv.conclusion("who") == "", "cartão que ninguém achou não vale")
	inv.request(&"board", {"do": "answer", "key": "who", "card": "ana"})
	inv.request(&"board", {"do": "string", "piece": "note", "key": "who"})
	check(inv.conclusion("who") == "ana" and inv.board.strings == [["note", "who"]], "resposta e barbante")
	inv.request(&"board", {"do": "hold", "piece": "note"})
	inv.request(&"board", {"do": "move", "piece": "note", "x": 0.5, "y": 0.7})
	check(inv.board.pieces.note.is_equal_approx(Vector2(0.5, 0.7)) and inv.board.holds.is_empty(), "mover peça")
	inv.request(&"board", {"do": "remove", "piece": "note"})
	check(inv.board.strings.is_empty() and inv.board.envelope == ["note"], "tirar da frente solta o barbante")
	inv.request(&"board", {"do": "restore", "piece": "note"})
	inv.request(&"board", {"do": "answer", "key": "extra", "card": "ana"})
	check(inv.conclusion("extra") == "", "sem pergunta própria, não há resposta própria")


func _talk() -> void:
	me.position = Vector3(40, 0, 0)
	inv.request(&"talk", {"do": "start", "resident": "ana"})
	check(inv.talk.of(1) == "ana" and inv.talk.topics("ana") == ["son"], "conversa aberta")
	inv.request(&"talk", {"do": "ask", "resident": "ana", "topic": "truth"})
	check(not inv.found.has("lie"), "assunto trancado")
	inv.request(&"talk", {"do": "show", "resident": "ana", "evidence": "note"})
	inv.request(&"talk", {"do": "ask", "resident": "ana", "topic": "truth"})
	check(inv.found.has("lie"), "prova certa abre o assunto")
	inv.request(&"talk", {"do": "show", "resident": "ana", "evidence": "lie"})
	inv.request(&"talk", {"do": "show", "resident": "ana", "evidence": "lie"})
	check(inv.talk.mood("ana") == inv.Talk.Mood.CLOSED, "prova errada fecha a pessoa")
	inv.discover("cold", 1)
	check(inv.talk.mood("ana") == inv.Talk.Mood.WARY, "algo novo reabre")
	inv.request(&"talk", {"do": "end", "resident": "ana"})
	inv.found.erase("cold")


func _scene() -> void:
	me.position = Vector3(30, 0, 1.0)
	check(not inv.enabled("drawer"), "gaveta presa")
	inv.request(&"scene", {"do": "grab", "piece": "chair"})
	check(inv.puzzle.held(1) == "chair", "cadeira na mão")
	me.position = Vector3(32.2, 0, 1.25)
	me.rotation.y = 0.0
	inv.request(&"scene", {"do": "place", "piece": "chair", "yaw": PI})
	check(not inv.puzzle.is_solved("room"), "virada para trás não encaixa")
	inv.request(&"scene", {"do": "grab", "piece": "chair"})
	inv.request(&"scene", {"do": "place", "piece": "chair", "yaw": 0.2})
	check(inv.puzzle.is_solved("room") and inv.enabled("drawer"), "cena montada abre a gaveta")


func _tools() -> void:
	me.position = Vector3.ZERO
	inv.request(&"stow", {"item": "emf"})
	for step: Array in [["uv", 3, 0], ["thermometer", 2, 0], ["samples", 0, 0]]:
		inv.request(&"put", {"item": step[0], "x": step[1], "y": step[2], "r": 0})
	check(inv.bags[1].size() == 5, "cinco ferramentas no solo")
	# EMF: apontar importa; aparelho ligado engana e se desliga.
	inv.lit.radio = false
	look(me, Vector3(0, 1, -6))
	var facing: int = inv.emf.reading(inv.eye(1), inv.aim(1)).level
	var away: int = inv.emf.reading(inv.eye(1), -inv.aim(1)).level
	check(facing > away, "EMF sobe ao apontar (%d x %d)" % [facing, away])
	inv.lit.radio = true
	look(me, Vector3(-2, 1, 0))
	check(inv.emf.reading(inv.eye(1), inv.aim(1)).noise, "rádio dá leitura falsa")
	inv.request(&"switch")
	check(not inv.lit.radio and not inv.emf.reading(inv.eye(1), inv.aim(1)).noise, "desligar limpa")
	# Termômetro.
	me.position = Vector3(-10, 0, 0)
	look(me, Vector3(-10, 1.4, -4))
	check(inv.thermometer.target(inv.eye(1), inv.aim(1)) == -6.0, "lê o ponto frio")
	use("thermometer")
	check(inv.found.has("cold"), "ponto frio anotado")
	# Ultravioleta: de perto e no escuro; a foto precisa dele.
	me.position = Vector3(10, 0, 0)
	look(me, Vector3(10, 1.4, -2))
	use("uv")
	check(not inv.ultraviolet.reveals("hand"), "com a luz acesa não aparece")
	inv.lit.lamp = false
	check(inv.ultraviolet.reveals("hand"), "no escuro aparece")
	inv.request(&"examine")
	check(inv.found.has("hand"), "marca examinada sob a luz")
	use("uv")
	use("camera")
	check(not inv.found.has("photo") and inv.film[1] == 7, "sem ultravioleta a foto se perde")
	use("uv")
	use("camera")
	check(inv.found.has("photo") and inv.film[1] == 6 and inv.camera.shots.has("photo"), "foto com ultravioleta")
	# Gravador.
	me.position = Vector3(20, 0, 1)
	use("recorder", "record")
	inv.recorder.tick(20.0)
	use("recorder", "play")
	check(inv.found.has("voice"), "voz na fita")
	var first: String = inv.recorder.heard.voice
	use("recorder", "play")
	check(inv.recorder.heard.voice.length() > first.length(), "ouvir de novo completa")
	check(inv.recorder.transcript("a b c d e f g h", 1.0, 5).contains("…"), "fita suja nunca fica inteira")
	# Amostras.
	me.position = Vector3.ZERO
	look(me, Vector3(0, 1.2, -1.8))
	use("samples")
	use("samples", "iron")
	check(not inv.found.has("salt_reacts") and "Nada acontece no frasco." in notes, "reagente errado gasta o frasco")
	use("samples")
	use("samples", "battery")
	check(inv.samples.holding.has(1), "teste de outro caso não existe aqui")
	inv.samples.extra = {"battery": "polos da pilha"}
	check(inv.samples.tests().size() == 5 and inv.samples.title("battery") == "polos da pilha", "teste próprio do caso")
	use("samples", "battery")
	check(not inv.samples.holding.has(1), "teste próprio gasta a amostra")
	inv.samples.extra = {}
	use("samples")
	use("samples", "salt")
	check(inv.found.has("salt_reacts") and inv.vials[1] == 3, "sal reage")


func _vigil() -> void:
	inv.request(&"stow", {"item": "recorder"})
	inv.request(&"stow", {"item": "camera"})
	inv.request(&"put", {"item": "vigil", "x": 0, "y": 1, "r": 0})
	var fired := []
	inv.vigil_triggered.connect(func(kind: String, _at: Vector3) -> void: fired.append(kind))
	look(me, Vector3(0, 0, -1.5))
	for i in range(3):
		use("vigil", "flour")
	check(inv.vigil.traps.size() == 2, "só duas de cada")
	inv.creature_at = inv.vigil.traps[0].at
	inv.vigil.tick()
	check(fired.is_empty(), "de dia não dispara")
	inv.set_night(true)
	inv.vigil.tick()
	check("flour" in fired, "à noite dispara")
	look(me, inv.vigil.traps[0].at + Vector3.UP * 0.15)
	inv.request(&"examine")
	check(not inv.found.has("flour"), "de noite ainda não é prova")
	inv.set_night(false)
	inv.request(&"examine")
	check(inv.found.has("flour") and inv.film[1] == 8, "de manhã vira prova e o filme volta")


func _requests() -> void:
	# Mochila pelas outras bases, com objeto próprio do caso.
	Backpack.extra["crowbar"] = {"name": "Pé de cabra", "cells": Backpack.LINE_2}
	check(inv.give_item(1, "crowbar") and Backpack.info("crowbar").cells.size() == 2 and not inv.give_item(1, "crowbar"), "dar item")
	check(inv.take_item(1, "crowbar") and not inv.has_item(1, "crowbar"), "tirar item")
	var used := []
	inv.item_used.connect(func(_p: int, item: String, _at: Vector3, dropped: bool) -> void: used.append([item, dropped]))
	inv.request(&"drop", {"item": "samples"})
	check(["samples", true] in used and inv.steal_dropped("samples") and inv.dropped.is_empty(), "largar avisa e a criatura leva")
	# Prova plantada: vale para quem joga e não conta no progresso.
	var before := inv.progress()
	inv.plant("lure", {"side": "case", "tool": "", "place": "house", "title": "Isca", "text": "x", "cards": ["ana"]},
		{"kind": "mark", "at": me.position + Vector3(0, 1.2, -1.2), "evidence": "lure"}, true)
	look(me, me.position + Vector3(0, 1.2, -1.2))
	inv.request(&"examine")
	check(inv.found.has("lure") and inv.is_fake("lure") and is_equal_approx(inv.progress(), before), "prova plantada")
	# Peso: mãos ocupadas, larga e retoma.
	var body := Node3D.new()
	body.position = me.position
	root.add_child(body)
	inv.puzzle.pieces["remains"] = {"node": body, "heavy": true}
	inv.puzzle.placed["remains"] = [body.position, 0.0]
	inv.request(&"scene", {"do": "grab", "piece": "remains"})
	inv.request(&"drop", {"item": "uv"})
	check(inv.puzzle.burdened(1) and inv.has_item(1, "uv"), "com peso não se usa item")
	me.captive = &"dragged"
	inv._physics_process(0.01)
	me.captive = &""
	check(not inv.puzzle.burdened(1), "quem é pego larga o peso")
	inv.puzzle.pieces.erase("remains")
	inv.puzzle.placed.erase("remains")
	me.captive = &"hidden"
	inv.request(&"drop", {"item": "uv"})
	check(inv.has_item(1, "uv"), "escondido não mexe em item")
	me.captive = &"seated"
	inv.request(&"mark", {"id": "lure", "word": 0, "on": true})
	inv.request(&"drop", {"item": "uv"})
	check(not inv.marks.get("lure", {}).is_empty() and inv.has_item(1, "uv"), "sentado só grifa")
	me.captive = &""
	# Parceiro entra e sai no meio.
	var mate: Node3D = me.get_script().new()
	mate.position = me.position
	root.add_child(mate)
	inv.add_hunter(7, mate)
	check(inv.film[7] == inv.FILM_PER_DAY and inv.give_item(7, "crowbar"), "parceiro entra no meio")
	inv.puzzle.pieces["guest"] = {"node": body, "heavy": true}
	inv.puzzle.carried["guest"] = 7
	inv.remove_hunter(7)
	check(inv.trunk.has("crowbar") and not inv.bags.has(7) and inv.puzzle.carried.is_empty(), "ao sair, a mochila vai ao porta-malas")
	inv.trunk.erase("crowbar")
	inv.puzzle.pieces.erase("guest")
	inv.puzzle.placed.erase("guest")
	mate.free()
	var kept := inv.stock()
	inv.film[1] = 0
	inv.set_stock(kept)
	check(inv.film[1] == kept.film[1], "guardar e repor filme")


func _save() -> void:
	var saved: Dictionary = bytes_to_var(var_to_bytes(inv.save_state()))
	var answers: Dictionary = inv.board.answers.duplicate()
	inv.found.clear()
	inv.board.answers.clear()
	inv.bags[1] = {}
	inv.load_state(saved)
	check(inv.found.has("flour") and inv.board.answers == answers and inv.bags[1].has("uv"), "salvar e carregar")
	check(inv.puzzle.is_solved("room"), "cena continua montada")
	inv.request(&"drop", {"item": "uv"})
	inv.gather_items()
	check(inv.trunk.has("samples"), "o que ela levou volta")
	check(inv.trunk.has("uv"), "fim do caso devolve ao carro")
