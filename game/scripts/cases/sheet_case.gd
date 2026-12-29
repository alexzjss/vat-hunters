## Base dos casos com documentos, grifo e ficha sobre o hunt_case. O Caso 3 da
## campanha tem a sua própria ficha, por isso isto não mora na base comum.
extends "res://scripts/cases/hunt_case.gd"

const MarkedText := preload("res://scripts/ui/marked_text.gd")
const SheetRules := preload("res://scripts/case_sheet_rules.gd")

const SHEET_COOLDOWN := 30.0
const SHEET_WRONG := "Algo não fecha. E ele ouviu."

var found_docs: Dictionary = {}
var marks: Dictionary = {}
var answers: Dictionary = {}
var solved_stages: Dictionary = {}
var sheet_cooldown := 0.0


## Documentos do caso: {name, title, text, hand, stage, key}. Vazio: sem ficha.
func documents() -> Array:
	return []


## Ficha: um vetor de campos {id, label, accept, reject} por etapa.
func sheet_stages() -> Array:
	return []


func stage_titles() -> Array:
	return []


## Só no anfitrião, depois que a ficha de uma etapa confere.
func _stage_solved(_stage: int) -> void:
	pass


## Só no anfitrião, na primeira leitura de um documento.
func _document_found(_id: int, _index: int) -> void:
	pass


## Só no anfitrião: a dupla conferiu a ficha errada.
func _sheet_failed(_id: int) -> void:
	pass


func _build_hud() -> void:
	super()
	if documents().is_empty():
		return
	hud.reader_toggled.connect(_sync_cursor)
	hud.mark_requested.connect(_send_mark)
	hud.document_requested.connect(_open_from_journal)
	hud.enable_documents()
	hud.enable_sheet()
	hud.case_sheet.answer_requested.connect(_send_answer)
	hud.case_sheet.check_requested.connect(_send_check)


func _physics_process(delta: float) -> void:
	if outcome == 0 and multiplayer.is_server():
		sheet_cooldown = maxf(0.0, sheet_cooldown - delta)
	super(delta)


func _update_hud() -> void:
	super()
	if not documents().is_empty():
		hud.set_clue_page(_clue_page())
		hud.case_sheet.refresh(_sheet_state())


func _has_overlay() -> bool:
	return super() or hud.reader.visible


# --- investigação: documentos, grifo e ficha ---

func stage_done(stage: int) -> bool:
	return solved_stages.has(stage)


## Primeira etapa em aberto; a última continua valendo depois de tudo conferido.
func current_stage() -> int:
	var total := sheet_stages().size()
	for stage in range(1, total + 1):
		if not stage_done(stage):
			return stage
	return total


func investigation_done() -> bool:
	return solved_stages.size() == sheet_stages().size()


## Anfitrião: caçador `id` examina o documento `index`.
func read_document(id: int, index: int) -> bool:
	var doc: Dictionary = documents()[index]
	if int(doc.stage) > current_stage():
		_notify(id, "Isto ainda não faz sentido.")
		return false
	var first := not found_docs.has(index)
	if first:
		_sync_found.rpc(index)
		_notify(id, "Anotado no dossiê.")
	if id == multiplayer.get_unique_id():
		_show_document(index)
	else:
		_show_document.rpc_id(id, index)
	if first:
		_document_found(id, index)
	return true


@rpc("authority", "call_local", "reliable")
func _sync_found(index: int) -> void:
	found_docs[index] = true
	hud.flag_clue()


@rpc("authority", "call_remote", "reliable")
func _show_document(index: int) -> void:
	var docs := documents()
	if index < 0 or index >= docs.size():
		return
	var doc: Dictionary = docs[index]
	hud.show_document(index, doc.title, doc.text, marks.get(index, []), doc.get("hand", ""))


## Reabre pelo dossiê um documento que a dupla já achou.
func _open_from_journal(index: int) -> void:
	if outcome == 0 and not local_hunter.downed and found_docs.has(index):
		hud.set_journal_open(false)
		_show_document(index)


func _send_mark(document: int, word: int, on: bool) -> void:
	if multiplayer.is_server():
		_apply_mark(1, document, word, on)
	else:
		_request_mark.rpc_id(1, document, word, on)


@rpc("any_peer", "call_remote", "reliable")
func _request_mark(document: int, word: int, on: bool) -> void:
	if multiplayer.is_server():
		_apply_mark(multiplayer.get_remote_sender_id(), document, word, on)


func _apply_mark(id: int, document: int, word: int, on: bool) -> void:
	if not hunters.has(id) or outcome != 0 or health[id] == 0:
		return
	if not found_docs.has(document) or word < 0 or word >= MarkedText.words(documents()[document].text).size():
		return
	var words: Array = (marks.get(document, []) as Array).duplicate()
	if on == (word in words):
		return
	if on:
		words.append(word)
		words.sort()
	else:
		words.erase(word)
	_sync_marks.rpc(document, words)


@rpc("authority", "call_local", "reliable")
func _sync_marks(document: int, words: Array) -> void:
	marks[document] = words
	if hud.reader_document == document:
		hud.set_document_marks(words)


## Trechos curtos grifados pela dupla: as únicas respostas que a ficha aceita.
func sheet_options() -> PackedStringArray:
	var options := PackedStringArray()
	var docs := documents()
	for i in range(docs.size()):
		for excerpt: String in MarkedText.excerpts(docs[i].text, marks.get(i, [])):
			var option := SheetRules.option(excerpt)
			if not option.is_empty() and not option in options:
				options.append(option)
	return options


func _stage_of_field(field: String) -> int:
	var sheet := sheet_stages()
	for i in range(sheet.size()):
		if (sheet[i] as Array).any(func(entry: Dictionary) -> bool: return entry.id == field):
			return i + 1
	return 0


func _send_answer(field: String, text: String) -> void:
	if multiplayer.is_server():
		_apply_answer(1, field, text)
	else:
		_request_answer.rpc_id(1, field, text)


@rpc("any_peer", "call_remote", "reliable")
func _request_answer(field: String, text: String) -> void:
	if multiplayer.is_server():
		_apply_answer(multiplayer.get_remote_sender_id(), field, text)


func _apply_answer(id: int, field: String, text: String) -> void:
	if not hunters.has(id) or outcome != 0 or health[id] == 0:
		return
	var stage := _stage_of_field(field)
	if stage == 0 or stage > current_stage() or stage_done(stage) or not text in sheet_options():
		return
	var chosen := answers.duplicate()
	chosen[field] = text
	_sync_sheet.rpc(chosen, solved_stages.duplicate())


func _send_check(stage: int) -> void:
	if multiplayer.is_server():
		_apply_check(1, stage)
	else:
		_request_check.rpc_id(1, stage)


@rpc("any_peer", "call_remote", "reliable")
func _request_check(stage: int) -> void:
	if multiplayer.is_server():
		_apply_check(multiplayer.get_remote_sender_id(), stage)


## Confere a etapa inteira: nunca diz qual campo está errado.
func _apply_check(id: int, stage: int) -> void:
	if not hunters.has(id) or outcome != 0 or health[id] == 0:
		return
	if stage < 1 or stage > sheet_stages().size() or stage != current_stage() or stage_done(stage):
		return
	var fields: Array = sheet_stages()[stage - 1]
	var options := sheet_options()
	for entry: Dictionary in fields:
		if not answers.get(entry.id, "") in options:
			_notify(id, "A ficha desta etapa está incompleta.")
			return
	if sheet_cooldown > 0.0:
		_notify(id, "Respirem. Releiam antes de conferir de novo.")
		return
	for entry: Dictionary in fields:
		if not SheetRules.correct(entry, answers[entry.id]):
			sheet_cooldown = SHEET_COOLDOWN
			_notify(id, SHEET_WRONG)
			_sheet_failed(id)
			return
	var closed := solved_stages.duplicate()
	closed[stage] = true
	_sync_sheet.rpc(answers, closed)
	_stage_solved(stage)
	_send_state()


@rpc("authority", "call_local", "reliable")
func _sync_sheet(chosen: Dictionary, closed: Dictionary) -> void:
	answers = chosen.duplicate()
	solved_stages = closed.duplicate()


func _sheet_state() -> Dictionary:
	var stages := []
	var sheet := sheet_stages()
	for i in range(sheet.size()):
		var fields := []
		for entry: Dictionary in sheet[i]:
			fields.append({"id": entry.id, "label": entry.label, "value": answers.get(entry.id, "")})
		stages.append({"title": stage_titles()[i], "solved": stage_done(i + 1),
			"open": i + 1 <= current_stage(), "fields": fields})
	return {"stages": stages, "options": Array(sheet_options())}


func _clue_page() -> String:
	var blocks := PackedStringArray()
	var docs := documents()
	for i: int in found_docs:
		blocks.append("[url=%d][color=#%s]%s  ▸ abrir[/color][/url]\n%s" % [i, PilotUI.UI.STAMP_RED.to_html(false),
			docs[i].title, MarkedText.bbcode(docs[i].text, marks.get(i, []))])
	return "\n\n".join(blocks) if not blocks.is_empty() else "Nenhum documento recolhido."
