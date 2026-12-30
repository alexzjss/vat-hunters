## "O violão do galpão": mini caso de teste da investigação, solo ou em dupla.
## Um caseiro sumiu, a casa foi limpa às pressas e algo toca de madrugada.
## Usa cada ferramenta, conversa, cena, rastro, exame e quadro. À noite, um vulto
## de teste anda pelas armadilhas; a caçada de verdade é da B4 e dos casos.
##   godot --path game res://scenes/training_case.tscn
##   … -- --host    e, no outro processo,    … -- --join=127.0.0.1
extends "res://scripts/investigation/investigation_case.gd"

const TrainingMap := preload("res://scripts/investigation/training_map.gd")

const WALK_SPEED := 1.3

## Respostas da história; o jogo não as confere, só os testes.
const ANSWERS := {"creature": "ghost", "weakness": "salt", "lair": "shed", "who": "tadeu", "how": "string", "why": "noise"}

var map: TrainingMap
var _walk := 0.0


func case_title() -> String:
	return "O violão do galpão"


func case_location() -> String:
	return "Campo de teste"


func spawn_point(index: int) -> Vector3:
	return Vector3(-3.6 + index * 1.4, 0.05, 11.6)


func starting_supplies() -> Array:
	return [0, 0, 0, 0]


func trunk_items() -> Array:
	return ["emf", "camera", "recorder", "thermometer", "uv", "samples", "vigil", "shotgun", "iron", "salt", "fuel", "lighter"]


func trunk_transform() -> Transform3D:
	return Transform3D(Basis(Vector3.UP, PI), Vector3(-3, 1.02, 14.05))


func _daylight(at: Vector3) -> float:
	if map.in_shed(at):
		return 0.1
	if map.in_house(at):
		return 0.15 if at.x > 1.5 else 0.4
	return 1.0


func _build_map() -> void:
	map = TrainingMap.new()
	map.name = "Map"
	add_child(map)
	map.trail.hunters = hunters


func _declare() -> void:
	inv.cards = {
		"ghost": "um fantasma", "wolf": "um lobisomem", "man": "gente viva",
		"salt": "sal", "silver": "prata", "fire": "fogo",
		"shed": "o galpão", "woods": "a mata", "bedroom": "o quarto",
		"tadeu": "Tadeu, o filho", "alzira": "Dona Alzira", "nivaldo": "Nivaldo, o caseiro",
		"string": "a corda do violão", "fall": "uma queda", "poison": "veneno",
		"noise": "o barulho à noite", "debt": "uma dívida", "love": "ciúme",
	}
	inv.catalog = {
		"new_string": {"side": "case", "tool": "", "place": "house", "title": "Bilhete dobrado", "hand": "note",
			"text": "Seu Nivaldo, a corda nova chegou. Deixei no estojo. Não toque depois das dez. Já pedi com educação. Tadeu.", "cards": ["tadeu", "noise"]},
		"ticket": {"side": "case", "tool": "", "place": "house", "title": "Passagem de ônibus", "hand": "print",
			"text": "Terça-feira, 21h40. Um passageiro. Nivaldo Reis. O canhoto está inteiro e sem carimbo.", "cards": ["nivaldo"]},
		"ledger": {"side": "case", "tool": "", "place": "house", "title": "Caderneta de contas", "hand": "ledger",
			"text": "Nivaldo, três meses de ordenado atrasado. Pagar quando vender o milho. Ele disse que não tem pressa.", "cards": ["debt", "alzira"]},
		"portrait": {"side": "case", "tool": "", "place": "house", "title": "Retrato na moldura",
			"text": "Atrás, a lápis: Nivaldo e o violão, 1979. Ele dorme com ele do lado.", "cards": ["nivaldo"]},
		"guitar": {"side": "creature", "tool": "emf", "place": "house", "title": "Violão com cinco cordas",
			"text": "Falta a sexta corda. As outras vibram sozinhas quando a casa fica quieta.", "cards": ["string", "ghost"]},
		"cold_wall": {"side": "creature", "tool": "thermometer", "place": "house", "title": "Parede do quarto, -6 °C",
			"text": "Só um trecho da parede, do tamanho de um homem de pé. O resto do quarto está a 9 °C.", "cards": ["ghost", "bedroom"]},
		"stain": {"side": "case", "tool": "", "place": "house", "title": "Encosto da cadeira",
			"text": "Com a cadeira no lugar, a mancha da parede continua no encosto. Quem estava sentado não se levantou.", "cards": ["string"]},
		"washed": {"side": "case", "tool": "uv", "place": "house", "title": "Chão da sala, lavado",
			"text": "Um arrasto largo, da cadeira até a porta dos fundos.", "cards": ["shed", "woods"]},
		"hand": {"side": "creature", "tool": "uv", "place": "shed", "title": "Mão na tábua do galpão",
			"text": "Uma palma aberta, com a tinta escorrida para baixo. Está do lado de dentro.", "cards": ["shed"]},
		"hand_photo": {"side": "creature", "tool": "camera", "place": "shed", "title": "Foto da mão", "text": "", "cards": ["shed"]},
		"figure": {"side": "creature", "tool": "camera", "place": "shed", "title": "Foto do canto do galpão",
			"text": "Não havia ninguém ali quando a foto foi tirada.", "cards": ["ghost", "shed"]},
		"tape": {"side": "creature", "tool": "recorder", "place": "shed", "title": "Fita do galpão", "text": "", "cards": ["shed", "nivaldo"]},
		"residue": {"side": "creature", "tool": "samples", "place": "shed", "title": "Resíduo da viga",
			"text": "Com sal, ferveu e recuou para o outro lado do frasco.", "cards": ["salt"]},
		"neck": {"side": "case", "tool": "", "place": "shed", "title": "Pescoço",
			"text": "Quatro sulcos finos e paralelos, da grossura de um arame.", "cards": ["string"]},
		"fingers": {"side": "case", "tool": "", "place": "shed", "title": "Mão esquerda",
			"text": "Calos na ponta dos dedos. Debaixo das unhas, linha azul de camisa.", "cards": ["nivaldo"]},
		"pocket": {"side": "case", "tool": "", "place": "shed", "title": "Bolso do casaco",
			"text": "Uma chave pequena, de estojo, e nenhum dinheiro.", "cards": []},
		"case_box": {"side": "case", "tool": "", "place": "woods", "title": "Estojo meio enterrado",
			"text": "Dentro, o envelope da corda nova, aberto e vazio, e um botão azul.", "cards": ["string", "tadeu"]},
		"fox": {"side": "case", "tool": "", "place": "woods", "title": "Toca de raposa", "text": "Penas de galinha e um osso pequeno.", "cards": ["woods"]},
		"alzira_bus": {"side": "case", "tool": "talk", "place": "house", "title": "Dona Alzira: o caseiro",
			"text": "“O Nivaldo foi embora na terça, de ônibus. Nem se despediu.”", "cards": ["nivaldo"]},
		"alzira_night": {"side": "case", "tool": "talk", "place": "house", "title": "Dona Alzira: terça à noite",
			"text": "“Não teve ônibus na terça. Meu Tadeu voltou do galpão com a camisa rasgada. Eu lavei o chão.”", "cards": ["tadeu", "shed"]},
		"alzira_salt": {"side": "creature", "tool": "talk", "place": "house", "title": "Dona Alzira: o violão",
			"text": "“Meu Tadeu não dormia com aquilo. Agora toca mais. Só para quando eu jogo sal na soleira.”", "cards": ["salt", "noise"]},
		"flour_print": {"side": "creature", "tool": "vigil", "place": "shed", "title": "Pegada na farinha",
			"text": "Pé descalço, virado para o violão. A farinha não está pisada: está úmida.", "cards": ["ghost"]},
		"cut_thread": {"side": "creature", "tool": "vigil", "place": "shed", "title": "Fio partido", "text": "Partiu na altura do peito de um homem.", "cards": ["ghost", "man"]},
	}
	inv.points = {
		"new_string": {"kind": "paper", "at": Vector3(-4.9, 0.9, -1.5), "evidence": "new_string"},
		"ledger": {"kind": "paper", "at": Vector3(-4.2, 0.9, -1.7), "evidence": "ledger"},
		"calendar": {"kind": "paper", "at": Vector3(2.4, 1.6, -7.8), "title": "Calendário", "hand": "print", "text": "Cooperativa Vale do Milho. Dezembro. Nenhuma data marcada."},
		"ticket": {"kind": "paper", "at": Vector3(2.6, 0.86, -7.2), "evidence": "ticket"},
		"portrait": {"kind": "object", "at": Vector3(2.1, 0.9, -7.3), "model": _portrait, "detail": Vector3(0, 0, -1), "detail_evidence": "portrait",
			"text": "Um homem com um violão no colo."},
		"guitar": {"kind": "mark", "at": map.guitar.position, "radius": 0.45, "evidence": "guitar", "text": "Falta uma corda."},
		"guitar_emf": {"kind": "emf", "at": map.guitar.position},
		"radio": {"kind": "noise", "at": Vector3(-6.4, 1.3, -6.6), "strength": 0.9},
		"generator": {"kind": "noise", "at": Vector3(20.8, 0.8, -6.0)},
		"cold_wall": {"kind": "heat", "at": Vector3(5.85, 1.3, -4.4), "radius": 0.7, "celsius": -6.0, "evidence": "cold_wall"},
		"stain": {"kind": "mark", "at": Vector3(-2.1, 1.0, -7.6), "radius": 0.5, "evidence": "stain", "needs": {"scene": "living"}, "text": "A mancha continua no encosto."},
		"washed": {"kind": "uv", "at": map.uv_marks.blood.position + Vector3(0.4, 0.02, 0.1), "radius": 0.7, "node": map.uv_marks.blood, "offset": Vector3(0.3, 0.03, 0), "evidence": "washed", "text": "Um arrasto, do lado da cadeira até os fundos."},
		"hand": {"kind": "uv", "at": Vector3.ZERO, "node": map.uv_marks.hand, "evidence": "hand", "photo": "hand_photo", "photo_uv": true, "text": "Uma mão aberta."},
		"figure": {"kind": "photo", "at": Vector3(17.2, 1.3, -11.2), "radius": 0.6, "photo": "figure", "needs": {"night": false}},
		"tape": {"kind": "voice", "at": Vector3(17.0, 0.5, -9.0), "radius": 4.5, "evidence": "tape",
			"line": "não fui embora não estou debaixo da lona a corda ainda aperta diz pra ela parar de lavar o chão"},
		"residue": {"kind": "sample", "at": Vector3(16.0, 2.45, -8.0), "radius": 0.5, "material": "resíduo da viga",
			"reactions": {"salt": {"text": "Ferve e foge do sal.", "evidence": "residue"}}},
		"neck": {"kind": "body_part", "at": map.body.position + Vector3(0, 0.15, 0.62), "look": Vector3(0.1, 0.5, 0.30), "evidence": "neck", "text": "Quatro sulcos finos."},
		"face": {"kind": "body_part", "at": map.body.position + Vector3(0, 0.16, 0.80), "look": Vector3(-0.2, 0.5, 0.35), "celsius": 11.0, "text": "Olhos abertos."},
		"fingers": {"kind": "body_part", "at": map.body.position + Vector3(-0.42, 0.1, 0.05), "look": Vector3(-0.1, 0.5, 0.25), "evidence": "fingers", "text": "Calos nos dedos. Fiapos azuis nas unhas."},
		"pocket": {"kind": "body_part", "at": map.body.position + Vector3(0.15, 0.2, 0.2), "look": Vector3(0.2, 0.5, 0.2), "evidence": "pocket", "text": "Uma chave de estojo."},
		"case_box": {"kind": "mark", "at": map.case_box.position + Vector3.UP * 0.15, "radius": 0.6, "evidence": "case_box", "text": "O estojo está vazio."},
		"fox": {"kind": "mark", "at": Vector3(-6.6, 0.3, -18.6), "radius": 0.6, "evidence": "fox", "text": "Penas de galinha."},
		"light_bedroom": {"kind": "light", "at": Vector3(1.75, 1.3, -3.4), "radius": 0.25, "reach": 6.0, "lamp": map.lamps.bedroom},
		"light_living": {"kind": "light", "at": Vector3(0.6, 1.3, 0.8), "radius": 0.25, "reach": 5.5, "lamp": map.lamps.living},
		"light_shed": {"kind": "light", "at": Vector3(12.2, 1.3, -5.2), "radius": 0.25, "reach": 9.0, "lamp": map.lamps.shed},
	}
	inv.bodies = {"nivaldo": {"at": map.body.position + Vector3.UP * 0.3, "radius": 0.8, "parts": ["face", "neck", "fingers", "pocket"]}}
	inv.puzzle.pieces = {"chair": {"node": map.chair, "scene": "living", "home": Vector3(-2.2, 0.06, -7.35), "yaw": 0.0, "reach": 0.55, "turn": 40.0}}
	inv.places = {
		"house": {"at": Vector3(-1, 0, -3), "radius": 4.5, "hint": "Rádio: “Pessoal da estrada, a dona da casa ainda está de porta aberta.”"},
		"shed": {"at": Vector3(16, 0, -8), "radius": 4.0, "hint": "Dona Alzira: “O galpão? Ninguém entra lá. Está cheio de tralha.”"},
		"woods": {"at": Vector3(9, 0, -24), "radius": 6.0, "hint": "Dona Alzira: “De noite os cachorros latem para a mata, lá atrás.”"},
	}
	inv.talk.residents = {"alzira": {
		"name": "Dona Alzira", "node": map.alzira, "voice": 1.08,
		"greeting": "“Boa tarde. Se é sobre o Nivaldo, não sei de nada.”",
		"closed": "“Já falei demais. Saiam da minha varanda.”",
		"refusal": "“E o que é que eu tenho com isso?”",
		"topics": {
			"caretaker": {"name": "O caseiro", "line": "“O Nivaldo foi embora na terça, de ônibus. Nem se despediu.”", "wary": "“Já disse que foi embora.”", "evidence": "alzira_bus"},
			"cleaning": {"name": "A casa limpa", "line": "“Eu limpo toda semana. Isso agora é crime?”"},
			"guitar": {"name": "O violão", "line": "“Meu Tadeu não dormia com aquilo. Agora toca mais. Só para quando eu jogo sal na soleira.”",
				"wary": "“Todo mundo escuta. A gente fecha a janela e pronto.”", "needs": "guitar", "evidence": "alzira_salt"},
			"tuesday": {"name": "Terça à noite", "line": "“Não teve ônibus na terça. Meu Tadeu voltou do galpão com a camisa rasgada. Eu lavei o chão.”", "locked": true, "evidence": "alzira_night"},
		},
		"proofs": {
			"ticket": {"line": "“Onde vocês acharam isso?” Ela olha para o galpão.", "unlock": "tuesday"},
			"washed": {"line": "“Eu esfreguei três vezes.” Ela esconde as mãos.", "unlock": "tuesday"},
		},
	}}
	inv.vigil.evidence = {"flour": "flour_print", "thread": "cut_thread"}
	_put_papers()


## Papéis e a moldura nos lugares dos pontos.
func _put_papers() -> void:
	for id: String in ["new_string", "ledger", "ticket", "calendar"]:
		var sheet := MeshInstance3D.new()
		var page := BoxMesh.new()
		page.size = Vector3(0.16, 0.003, 0.22)
		sheet.mesh = page
		var paper := StandardMaterial3D.new()
		paper.albedo_color = Color("#d9cdb0")
		sheet.material_override = paper
		sheet.position = inv.points[id].at
		sheet.rotation.y = hash(id) % 5 * 0.2
		if id == "calendar":
			sheet.rotation = Vector3(PI * 0.5, 0, 0)
			sheet.scale = Vector3.ONE * 1.6
		map.add_child(sheet)
	var frame := _portrait()
	frame.position = inv.points.portrait.at + Vector3(0, 0.03, 0)
	frame.rotation = Vector3(-0.25, 0.3, 0)
	map.add_child(frame)


## Moldura: retrato na frente, escrito a lápis atrás.
func _portrait() -> Node3D:
	var root := Node3D.new()
	var parts := [[Vector3(0.13, 0.17, 0.012), Color("#3a2a1c"), 0.0], [Vector3(0.105, 0.145, 0.002), Color("#b8ab92"), 0.007], [Vector3(0.12, 0.16, 0.002), Color("#9c8a68"), -0.007]]
	for part: Array in parts:
		var mesh := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = part[0]
		mesh.mesh = box
		var paint := StandardMaterial3D.new()
		paint.albedo_color = part[1]
		paint.roughness = 0.7
		mesh.material_override = paint
		mesh.position.z = part[2]
		root.add_child(mesh)
	var writing := Label3D.new()
	writing.text = "Nivaldo\ne o violão\n1979"
	writing.font = preload("res://scripts/fonts.gd").face("caveat")
	writing.font_size = 64
	writing.pixel_size = 0.00034
	writing.outline_size = 0
	writing.modulate = Color("#241c13")
	writing.position.z = -0.0095
	writing.rotation.y = PI
	root.add_child(writing)
	return root


# --- noite de teste ---

## Quem decide é a campanha (B2); aqui, um comando de teste do anfitrião (F9).
func set_night(on: bool) -> void:
	inv.set_night(on)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_F9 and multiplayer.is_server():
		set_night(not inv.night)
		return
	super(event)


func _on_state() -> void:
	super()
	map.set_night(inv.night)
	map.show_ghost(inv.night)


func _update_case(delta: float) -> void:
	if not inv.night:
		inv.creature_at = Vector3.INF
		map.ghost.position = Vector3(17.2, 0.05, -11.2)
		return
	# Vai e volta entre o galpão e o quarto; os dois computadores andam juntos.
	_walk += delta
	var from := Vector3(16, 0.05, -8)
	var to := Vector3(9.0, 0.05, -5.5)
	var span := from.distance_to(to) / WALK_SPEED
	map.ghost.position = from.lerp(to, pingpong(_walk / span, 1.0))
	inv.creature_at = map.ghost.position


func _case_action(id: int, kind: int, slot: int, _aim: Vector3) -> void:
	if kind == ACT_ATTACK and slot in [2, 3]:
		cooldown[id] = 0.8
		_play_attack.rpc(id, slot)
