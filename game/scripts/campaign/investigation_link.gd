extends Node

## Liga a investigação da B3 (investigation.gd) à campanha: as provas movem a luz do dia,
## a virada repõe filme e frascos, e o quadro e as mochilas entram no salvamento.
## O caso cria e chama `attach` nos dois computadores; só o anfitrião muda alguma coisa.

const Campaign := preload("res://scripts/campaign/campaign.gd")
const BLOB := "investigation"
## Uma prova surgida no meio do caso (a perda de uma noite) vale isto da luz do dia.
const LATE_CLUE := 0.2

var inv: Node
var campaign: Campaign


func attach(investigation: Node, to: Campaign) -> void:
	inv = investigation
	campaign = to
	name = "InvestigationLink"
	# Quem emperra ouve o rádio do carro (campaign.stuck), não a dica solta da B3.
	inv.auto_hint = false
	if not campaign.has_authority():
		return
	var saved: Variant = campaign.state.blobs.get(BLOB)
	if saved is Dictionary and not (saved as Dictionary).is_empty():
		inv.load_state(settle(saved, inv.hunters.keys(), inv))
	inv.evidence_found.connect(func(_id: String, _peer: int) -> void: _count())
	campaign.phase_changed.connect(_on_phase)
	if inv.night != (campaign.phase == Campaign.Phase.NIGHT):
		inv.set_night(campaign.phase == Campaign.Phase.NIGHT)


## Fora de cena, a investigação de um caso fechado não ouve mais a campanha.
func _exit_tree() -> void:
	if campaign != null and campaign.phase_changed.is_connected(_on_phase):
		campaign.phase_changed.disconnect(_on_phase)


## O número de rede do parceiro muda a cada sessão. O que estava na mochila de quem não
## veio volta ao porta-malas, e quem chegou começa com a mochila vazia e o filme do dia.
static func settle(saved: Dictionary, here: Array, defaults: Node) -> Dictionary:
	var state := saved.duplicate(true)
	var bags: Dictionary = state.get("bags", {})
	var trunk: Dictionary = state.get("trunk", {})
	for peer: int in bags.keys():
		if not peer in here:
			for item: String in bags[peer]:
				trunk[item] = true
			bags.erase(peer)
	for peer: int in here:
		if not bags.has(peer):
			bags[peer] = {}
	for entry: Array in [["film", defaults.FILM_PER_DAY], ["vials", defaults.VIALS_PER_DAY]]:
		var counts: Dictionary = state.get(entry[0], {})
		for peer: int in counts.keys():
			if not peer in here:
				counts.erase(peer)
		for peer: int in here:
			if not counts.has(peer):
				counts[peer] = entry[1]
		state[entry[0]] = counts
	state["bags"] = bags
	state["trunk"] = trunk
	state["packing"] = {}
	return state


## Chamado antes de gravar.
func store() -> void:
	if inv != null and campaign.has_authority() and not campaign.active_case.is_empty():
		campaign.state.blobs[BLOB] = inv.save_state()


func visited() -> Array:
	return inv.visited.keys()


## As respostas do quadro, para a caçada e o final: {pergunta: resposta}.
func conclusions() -> Dictionary:
	var out := {}
	for key: String in inv.questions():
		out[key] = inv.conclusion(key)
	return out


## As provas achadas, no formato da caçada: {id, side, tool, place}, com a posição real.
func evidence() -> Array:
	var where := {}
	for point: String in inv.points:
		var id: String = inv.points[point].get("evidence", "")
		if not id.is_empty():
			where[id] = inv.spot(point)
	var out := []
	for id: String in inv.found:
		var entry: Dictionary = inv.catalog.get(id, {})
		out.append({"id": id, "side": entry.get("side", ""), "tool": entry.get("tool", ""), "place": where.get(id, entry.get("place", ""))})
	return out


func _count() -> void:
	var late := 0
	for id: String in inv.planted:
		if inv.found.has(id) and not inv.is_fake(id):
			late += 1
	campaign.set_found(inv.progress() + LATE_CLUE * late)


func _on_phase(phase: int) -> void:
	match phase:
		Campaign.Phase.NIGHT: inv.set_night(true)
		Campaign.Phase.DAY: inv.set_night(false)



## O parceiro entrou ou saiu no meio (anfitrião; a B3 repassa o estado).
func join(peer: int, body: Node3D) -> void:
	if body != null and not inv.hunters.has(peer):
		inv.add_hunter(peer, body)


## Antes de o corpo sair de cena: a mochila dele volta ao porta-malas.
func leave(peer: int) -> void:
	inv.remove_hunter(peer)
