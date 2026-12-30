extends Control

## As três pastas de campanha, sobre o mapa do carro. Vazia, cria uma nova e pede quem
## vai ao volante; ocupada, mostra como a campanha está. O convidado só olha.

const UI := preload("res://scripts/ui_theme.gd")
const Style := preload("res://scripts/ui/car_style.gd")
const Dossier := preload("res://scripts/ui/dossier.gd")

const SLOTS := 3
const HUNTERS := ["Renato", "Anderson"]

signal opened(slot: int)
signal created(slot: int, hunter: int, carry: bool)
signal erased(slot: int)
signal back_requested

var guest := false
## Numa sala: voltar desliga a conexão.
var online := false
var can_carry := false
var _carry := false
## Resumo de cada pasta; {} é uma pasta vazia. Chaves: hunter, solved, lost, where, night, saved.
var folders: Array[Dictionary] = [{}, {}, {}]
var _row: HBoxContainer
var _title: Label
## Pasta vazia em que se escolhe o caçador, ou pasta com o apagar à espera de confirmação.
var _choosing := -1
var _erasing := -1


func build() -> void:
	theme = UI.shared()
	var paper := TextureRect.new()
	paper.texture = Style.texture("paper")
	paper.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(paper)
	paper.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var frame := MarginContainer.new()
	add_child(frame)
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		frame.add_theme_constant_override("margin_" + side, 34)
	var column := UI.stack(frame, 18)
	_title = UI.label(column, "", 26, UI.INK, true)
	_row = UI.row(column, 22)
	_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var foot := UI.row(column, 12)
	UI.button(foot, "‹ Voltar", func() -> void: back_requested.emit())


func open(summaries: Array[Dictionary], as_guest := false, carry := false) -> void:
	can_carry = carry
	_carry = false
	folders = summaries
	guest = as_guest
	_choosing = -1
	_erasing = -1
	_refresh()
	show()


func choose_hunter(slot: int) -> void:
	_choosing = slot
	_erasing = -1
	_refresh()


func ask_erase(slot: int) -> void:
	_erasing = slot
	_choosing = -1
	_refresh()


func _refresh() -> void:
	_title.text = "O ANFITRIÃO ESCOLHE A CAMPANHA" if guest else "CAMPANHAS"
	for child in _row.get_children():
		_row.remove_child(child)
		child.queue_free()
	for slot in range(SLOTS):
		_folder(slot)


func _folder(slot: int) -> void:
	var data := folders[slot]
	var sheet := Dossier.sheet(_row, Dossier.KRAFT_TINT if not data.is_empty() else Color(0.6, 0.53, 0.42), 24, 24)
	sheet.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sheet.custom_minimum_size.x = 340
	var body := Dossier.body(sheet, 10)
	UI.label(body, "PASTA %d" % (slot + 1), 16, UI.FADED_INK)
	if data.is_empty():
		_empty(body, slot)
		return
	if data.get("broken", false):
		UI.label(body, "Arquivo danificado", 24, UI.STAMP_RED)
		_spring(body)
		if not guest:
			_erase_row(body, slot)
		return
	UI.label(body, String(data.where), 24, UI.INK, true).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	UI.label(body, "Ao volante: %s" % HUNTERS[int(data.hunter)], 17, UI.INK)
	body.add_child(HSeparator.new())
	_list(body, "Resolvidos", data.solved, UI.STAMP_BLUE, "Nenhum ainda")
	if not (data.lost as Array).is_empty():
		_list(body, "Perdidos", data.lost, UI.STAMP_RED, "")
	_spring(body)
	UI.label(body, "Salvo em %s" % data.saved, 14, UI.FADED_INK)
	if guest:
		return
	if _erasing != slot:
		UI.button(body, "Continuar", func() -> void: opened.emit(slot), &"PrimaryButton")
	_erase_row(body, slot)


func _erase_row(body: VBoxContainer, slot: int) -> void:
	if _erasing == slot:
		UI.label(body, "Apagar esta campanha? Não dá para desfazer.", 16, UI.STAMP_RED).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		var row := UI.row(body, 8)
		_wide(UI.button(row, "Apagar", func() -> void: erased.emit(slot)))
		_wide(UI.button(row, "Manter", func() -> void: ask_erase(-1)))
		return
	UI.button(body, "Apagar", ask_erase.bind(slot))


func _empty(body: VBoxContainer, slot: int) -> void:
	if guest:
		UI.label(body, "Vazia", 24, UI.FADED_INK)
		return
	if _choosing != slot:
		UI.label(body, "Vazia", 24, UI.FADED_INK)
		_spring(body)
		UI.button(body, "Nova campanha", choose_hunter.bind(slot), &"PrimaryButton")
		return
	UI.label(body, "Quem vai ao volante?", 24, UI.INK, true)
	UI.label(body, "Sozinho, é quem você joga. Em dupla, o parceiro fica com o outro.", 17, UI.INK).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if can_carry:
		var box := CheckBox.new()
		box.text = "Contar os casos que já venci como parceiro"
		box.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		box.button_pressed = _carry
		box.toggled.connect(func(on: bool) -> void: _carry = on)
		body.add_child(box)
	_spring(body)
	for hunter in range(HUNTERS.size()):
		UI.button(body, HUNTERS[hunter], func() -> void: created.emit(slot, hunter, _carry), &"PrimaryButton")
	UI.button(body, "Cancelar", choose_hunter.bind(-1))


func _list(body: VBoxContainer, heading: String, names: Array, ink: Color, none: String) -> void:
	UI.label(body, heading, 15, UI.FADED_INK)
	var text := none if names.is_empty() else "\n".join(PackedStringArray(names))
	UI.label(body, text, 18, ink)


func _spring(body: VBoxContainer) -> void:
	var gap := Control.new()
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(gap)


func _wide(button: Button) -> void:
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
