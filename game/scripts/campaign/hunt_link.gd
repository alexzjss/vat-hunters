extends Node

## Liga a caçada da B4 (ai/hunt_director.gd) à campanha: a noite começa com o que o quadro
## diz, banir vence, perder amanhece, e o que a criatura aprendeu passa entre noites.
## O caso cria o diretor, preenche `hunters` e chama `tick`; aqui só o anfitrião age.

const Campaign := preload("res://scripts/campaign/campaign.gd")

var director: RefCounted
var campaign: Campaign
var run: Node
## `func() -> Dictionary`: como o caso terminou, para o mundo lembrar.
var ending := func() -> Dictionary: return {}


func attach(hunt: RefCounted, to_run: Node) -> void:
	director = hunt
	run = to_run
	campaign = run.campaign
	name = "HuntLink"
	if not campaign.has_authority():
		return
	director.import_memory(campaign.state.memories.get(campaign.active_case, {}))
	director.banished.connect(func() -> void: campaign.win_night(ending.call()))
	director.night_lost.connect(campaign.lose_night)
	campaign.phase_changed.connect(_on_phase)
	_on_phase(campaign.phase)


## Chamado antes de gravar, inclusive quando a dupla recua.
func store() -> void:
	if director != null and campaign.has_authority() and not campaign.active_case.is_empty():
		campaign.state.memories[campaign.active_case] = director.export_memory()


## O caso já atualizou `hunters`.
func party_changed() -> void:
	if campaign.phase == Campaign.Phase.NIGHT:
		director.party_changed()


func _on_phase(phase: int) -> void:
	if phase != Campaign.Phase.NIGHT:
		# Recuo ou fim: nada mais acontece nesta noite.
		director.over = true
		return
	var link: Node = run.link
	director.begin(campaign.night, link.conclusions() if link != null else {}, link.evidence() if link != null else [])
	_hold_fire()


func _physics_process(_delta: float) -> void:
	if director != null and campaign.has_authority():
		_hold_fire()


## Ela ronda sem ferir durante as cenas e enquanto a dupla tranca o carro.
func _hold_fire() -> void:
	director.truce = campaign.in_transition or campaign.holding("retreat")
