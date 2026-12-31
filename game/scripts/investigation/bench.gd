## Bancada: a vista de perto de quem arruma a mochila, usa o porta-malas, mexe
## no quadro, examina um corpo ou gira um objeto. Só local; cada gesto vira um
## pedido ao anfitrião. O jogo não pausa.
extends Node3D

const Backpack := preload("res://scripts/investigation/backpack.gd")
const BagModel := preload("res://scripts/investigation/bag_model.gd")
const TrunkBay := preload("res://scripts/investigation/trunk_bay.gd")
const BoardView := preload("res://scripts/investigation/board_view.gd")
const Townsfolk := preload("res://scripts/creatures/townsfolk.gd")
const ItemAudio := preload("res://scripts/item_audio.gd")

const HANDS_LAYER := 1 << 1
const GLIDE := 0.35
const DETAIL_FACING := 0.86

signal changed()
## Prova com mais de um cartão solta sobre uma pergunta.
signal answer_asked(key: String, piece: String)
signal read_asked(piece: String)

var inv: Node
var hunter: Node3D
var peer := 1
var bay: TrunkBay
## "" · bag · trunk · board · exam · object
var mode := ""
var camera: Camera3D
## Item na mão: "" ou o nome; `from_bag` diz de onde saiu.
var held := ""
var turns := 0
var body := ""
var part := 0
var point := ""
## Ponteiro na tela, tirado do último evento do mouse.
var pointer := Vector2.ZERO
var _from := Transform3D.IDENTITY
var _target := Transform3D.IDENTITY
var _glide := 1.0
var _ground: BagModel
var _other: BagModel
var _held_model: Node3D
var _held_turns := -1
var _piece := ""
var _string_from := ""
var _dragged := false
## Onde a prova foi clicada; o arraste conta daqui.
var _pressed_at := Vector2.ZERO
var _object: Node3D
var _spinning := false
var _send_wait := 0.0


func _ready() -> void:
	camera = Camera3D.new()
	camera.fov = 58.0
	camera.near = 0.03
	camera.cull_mask &= ~HANDS_LAYER
	camera.cull_mask &= ~Townsfolk.PHOTO_LAYER
	add_child(camera)
	var glow := OmniLight3D.new()
	glow.name = "Glow"
	glow.light_color = Color("#ffe2bc")
	glow.light_energy = 0.55
	glow.omni_range = 2.2
	glow.position = Vector3(0.2, 0.25, 0.1)
	glow.hide()
	camera.add_child(glow)


func _enter(next: String, target: Transform3D) -> void:
	if mode.is_empty():
		_from = hunter.get(&"camera").global_transform
		pointer = get_viewport().get_visible_rect().size * 0.5
	else:
		_from = camera.global_transform
	mode = next
	_target = target
	_glide = 0.0
	camera.global_transform = _from
	camera.make_current()
	camera.get_node("Glow").visible = mode in ["bag", "exam", "object"]
	changed.emit()


func close() -> void:
	if mode.is_empty():
		return
	if mode in ["bag", "trunk"]:
		inv.request(&"pack", {"open": false})
		ItemAudio.play(self, "bag_close", -7.0)
	if mode == "board":
		inv.request(&"board", {"do": "release"})
		bay.board.drop_marks()
	mode = ""
	held = ""
	_piece = ""
	_string_from = ""
	for node: Node3D in [_ground, _other, _held_model, _object]:
		if is_instance_valid(node):
			node.queue_free()
	_ground = null
	_other = null
	_held_model = null
	_object = null
	hunter.get(&"camera").make_current()
	camera.get_node("Glow").hide()
	changed.emit()


# --- abrir ---

func open_bag() -> void:
	inv.request(&"pack", {"open": true})
	var forward := (-hunter.global_basis.z * Vector3(1, 0, 1)).normalized()
	_ground = BagModel.new()
	add_child(_ground)
	_ground.build(0.13)
	var facing := Basis(Vector3.UP, hunter.global_rotation.y)
	var middle: Vector3 = hunter.global_position + forward * 0.75 + Vector3.UP * 0.07
	_ground.global_transform = Transform3D(facing, middle - facing * Vector3(0.26, 0, 0.195))
	var fallen: int = inv.partner_near(peer)
	if fallen != 0 and inv.hunters[fallen].get(&"downed"):
		_other = BagModel.new()
		add_child(_other)
		_other.build(0.10)
		_other.global_transform = Transform3D(facing, middle + facing * Vector3(0.36, 0, -0.15))
	_enter("bag", Transform3D(Basis.IDENTITY, middle + Vector3.UP * 0.92 - forward * 0.34).looking_at(middle, Vector3.UP))
	ItemAudio.play(self, "bag_open", -5.0)


func open_trunk() -> void:
	ItemAudio.play(self, "bag_open", -7.0, 0.9)
	inv.request(&"pack", {"open": true})
	var eye := bay.global_transform * Vector3(0, 1.02, 0.52)
	_enter("trunk", Transform3D(Basis.IDENTITY, eye).looking_at(bay.global_transform * Vector3(0, 0, -0.03), Vector3.UP))


func open_board() -> void:
	var board := bay.board.global_transform
	_enter("board", Transform3D(Basis.IDENTITY, board * Vector3(0, -0.02, 0.86)).looking_at(board * Vector3(0, -0.02, 0), Vector3.UP))


func open_exam(id: String) -> void:
	body = id
	part = 0
	if inv.body_parts(peer, body).is_empty():
		return
	_look_at_part()


func _look_at_part() -> void:
	var id: String = inv.body_parts(peer, body)[part]
	var at: Vector3 = inv.spot(id)
	var eye: Vector3 = at + inv.points[id].get("look", Vector3(0, 0.45, 0.25))
	_enter("exam", Transform3D(Basis.IDENTITY, eye).looking_at(at, Vector3.UP if absf((at - eye).normalized().y) < 0.98 else Vector3.FORWARD))
	inv.request(&"exam", {"part": id})


func step_part(way: int) -> void:
	var total: int = inv.body_parts(peer, body).size()
	part = posmod(part + way, total)
	_look_at_part()


func part_id() -> String:
	return inv.body_parts(peer, body)[part] if mode == "exam" else ""


func open_object(id: String) -> void:
	point = id
	var eye: Transform3D = hunter.get(&"camera").global_transform
	_object = Node3D.new()
	add_child(_object)
	var source: Callable = inv.points[id].get("model", Callable())
	_object.add_child(source.call() if source.is_valid() else BagModel.flat(inv.points[id].get("item", ""), Vector2(0.12, 0.12)))
	_object.global_transform = Transform3D(eye.basis, eye * Vector3(0, -0.01, -0.34))
	_enter("object", eye)
	_glide = 1.0


# --- gestos ---

func _input(event: InputEvent) -> void:
	if event is InputEventMouse:
		pointer = event.position



func handle(event: InputEvent) -> bool:
	if mode.is_empty():
		return false
	if event.is_action_pressed("ui_cancel"):
		close()
		return true
	match mode:
		"bag", "trunk": return _handle_bag(event)
		"board": return _handle_board(event)
		"exam": return _handle_exam(event)
		"object": return _handle_object(event)
	return false


func _handle_bag(event: InputEvent) -> bool:
	if event.is_action_pressed("backpack") or (held.is_empty() and event.is_action_pressed("interact")):
		close()
	elif event.is_action_pressed("reload"):
		turn()
	elif event.is_action_pressed("drop_item"):
		var item := held if not held.is_empty() else _hovered_item()
		if inv.bags[peer].has(item):
			let_go()
			inv.request(&"drop", {"item": item})
	elif event.is_action_pressed("aim"):
		let_go()
	elif event.is_action_pressed("defend"):
		if held.is_empty():
			var hovered := _hovered_item()
			if not hovered.is_empty():
				grab(hovered)
			elif _other != null:
				var bag: Dictionary = inv.bags.get(inv.partner_near(peer), {})
				var theirs := Backpack.owner(bag, _other.cell_at(_on_plane(_other)))
				if not theirs.is_empty():
					inv.request(&"loot", {"item": theirs})
		else:
			_put_down()
	elif mode == "bag" and (event.is_action_pressed("move_forward") or event.is_action_pressed("move_back")
			or event.is_action_pressed("move_left") or event.is_action_pressed("move_right")):
		# Sai na hora: qualquer passo fecha a mochila.
		close()
	else:
		return false
	return true


func grab(item: String) -> void:
	held = item
	turns = int(inv.bags[peer][item].r) if inv.bags[peer].has(item) else 0
	ItemAudio.play(self, "draw_soft", -8.0)
	_held_turns = -1


func turn() -> void:
	if not held.is_empty():
		turns = (turns + 1) % 4
		ItemAudio.play(self, "draw_soft", -12.0, 1.3)


func let_go() -> void:
	held = ""
	if is_instance_valid(_held_model):
		_held_model.queue_free()
	_held_model = null


func _bag_model() -> BagModel:
	return _ground if mode == "bag" else bay.bag


func _hovered_item() -> String:
	var model := _bag_model()
	var item := Backpack.owner(inv.bags[peer], model.cell_at(_on_plane(model)))
	if item.is_empty() and mode == "trunk":
		item = bay.berth_at(_on_plane(bay))
		return item if inv.trunk.has(item) else ""
	return item


## Casa do canto da peça para o ponteiro ficar no meio dela.
func place_under(local: Vector3) -> Dictionary:
	var size := Vector2i.ZERO
	for at in Backpack.shape(held, turns):
		size = Vector2i(maxi(size.x, at.x + 1), maxi(size.y, at.y + 1))
	var unit := _bag_model().cell
	return {"x": roundi(local.x / unit - size.x * 0.5), "y": roundi(local.z / unit - size.y * 0.5), "r": turns}


func _put_down() -> void:
	var model := _bag_model()
	var local := _on_plane(model)
	if mode == "trunk" and not bay.berth_at(_on_plane(bay)).is_empty():
		put_back()
		return
	put_at(place_under(local))


func put_back() -> void:
	inv.request(&"stow", {"item": held})
	ItemAudio.play(self, "stow", -8.0)
	let_go()


func put_at(place: Dictionary) -> void:
	if not Backpack.fits(inv.bags[peer], held, place):
		ItemAudio.play(self, "shotgun_dry", -10.0)
		return
	var data := place.duplicate()
	data.item = held
	inv.request(&"put", data)
	ItemAudio.play(self, "stow", -6.0, 1.1)
	let_go()


func _handle_board(event: InputEvent) -> bool:
	var at := board_point()
	if event.is_action_pressed("interact"):
		var piece: String = bay.board.piece_at(at)
		if piece.is_empty():
			close()
		else:
			read_asked.emit(piece)
	elif event.is_action_pressed("drop_item"):
		var piece: String = bay.board.piece_at(at)
		if not piece.is_empty():
			inv.request(&"board", {"do": "remove", "piece": piece})
	elif event.is_action_pressed("defend"):
		_piece = bay.board.piece_at(at)
		_dragged = false
		_pressed_at = at
		if not _piece.is_empty():
			inv.request(&"board", {"do": "hold", "piece": _piece})
			ItemAudio.play(self, "board_card", -8.0)
		else:
			var key: String = bay.board.question_at(at)
			if not key.is_empty():
				answer_asked.emit(key, "")
	elif event.is_action_released("defend"):
		drop_piece(at)
	elif event.is_action_pressed("aim"):
		_string_from = bay.board.piece_at(at)
	elif event.is_action_released("aim"):
		tie(_string_from, bay.board.question_at(at))
		_string_from = ""
		bay.board.drop_marks()
	else:
		return false
	return true


## Soltar em cima de uma pergunta oferece os cartões daquela prova.
func drop_piece(at: Vector2) -> void:
	if _piece.is_empty():
		return
	var key: String = bay.board.question_at(at)
	# Um arraste rápido cabe entre dois quadros desenhados.
	if key.is_empty() and (_dragged or at.distance_to(_pressed_at) > 0.02):
		inv.request(&"board", {"do": "move", "piece": _piece, "x": at.x, "y": at.y})
		ItemAudio.play(self, "board_pin", -5.0)
	else:
		inv.request(&"board", {"do": "release"})
		if not key.is_empty():
			answer_asked.emit(key, _piece)
	_piece = ""
	bay.board.refresh()


func tie(piece: String, key: String) -> void:
	if not piece.is_empty() and not key.is_empty():
		inv.request(&"board", {"do": "string", "piece": piece, "key": key})
		ItemAudio.play(self, "board_twine", -7.0)


func _handle_exam(event: InputEvent) -> bool:
	if event.is_action_pressed("interact"):
		close()
	elif event.is_action_pressed("move_right") or event.is_action_pressed("defend"):
		step_part(1)
	elif event.is_action_pressed("move_left") or event.is_action_pressed("aim"):
		step_part(-1)
	else:
		return false
	return true


func _handle_object(event: InputEvent) -> bool:
	if event.is_action_pressed("interact"):
		close()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_spinning = event.pressed
	elif event is InputEventMouseMotion and _spinning:
		spin(event.relative * 0.01)
	else:
		return false
	return true


func spin(by: Vector2) -> void:
	var view := camera.global_basis
	_object.global_basis = Basis(view.y, by.x) * Basis(view.x, by.y) * _object.global_basis
	var side: Vector3 = inv.points[point].get("detail", Vector3.ZERO)
	if side != Vector3.ZERO and (_object.global_basis * side).normalized().dot(view.z) > DETAIL_FACING:
		inv.request(&"detail", {"point": point})


# --- desenho ---

func _on_plane(node: Node3D) -> Vector3:
	var inverse := node.global_transform.affine_inverse()
	var from := inverse * camera.project_ray_origin(pointer)
	var ray := inverse.basis * camera.project_ray_normal(pointer)
	return from - ray * (from.y / ray.y) if absf(ray.y) > 0.001 else Vector3(-9, 0, -9)


func board_point() -> Vector2:
	var inverse := bay.board.global_transform.affine_inverse()
	var from := inverse * camera.project_ray_origin(pointer)
	var ray := inverse.basis * camera.project_ray_normal(pointer)
	return BoardView.to_board(from - ray * (from.z / ray.z)) if absf(ray.z) > 0.001 else Vector2(-1, -1)


func _process(delta: float) -> void:
	if mode.is_empty():
		return
	_glide = minf(1.0, _glide + delta / GLIDE)
	camera.global_transform = _from.interpolate_with(_target, smoothstep(0.0, 1.0, _glide))
	if mode in ["bag", "trunk"]:
		_draw_bag()
	elif mode == "board":
		_draw_board(delta)


func _draw_bag() -> void:
	var model := _bag_model()
	model.show_bag(inv.bags[peer], held)
	if _other != null:
		_other.show_bag(inv.bags.get(inv.partner_near(peer), {}))
	if mode == "trunk":
		bay.show_trunk(inv.trunk, held)
	if held.is_empty():
		return
	var local := _on_plane(model)
	model.preview(inv.bags[peer], held, place_under(local))
	if _held_turns != turns or not is_instance_valid(_held_model):
		if is_instance_valid(_held_model):
			_held_model.queue_free()
		_held_model = Node3D.new()
		var lying := BagModel.lay(held, {"x": 0, "y": 0, "r": turns}, model.cell)
		lying.position = Vector3.ZERO
		_held_model.add_child(lying)
		model.add_child(_held_model)
		_held_turns = turns
	_held_model.position = Vector3(local.x, 0.06, local.z)


func _draw_board(delta: float) -> void:
	var at := board_point()
	_send_wait -= delta
	if not _piece.is_empty():
		if at.distance_to(_pressed_at) > 0.02:
			_dragged = true
		if _dragged:
			bay.board.float_card(_piece, at)
			if _send_wait <= 0.0:
				_send_wait = 0.08
				inv.show_hand(_piece, at)
	elif not _string_from.is_empty() and inv.board.pieces.has(_string_from):
		bay.board.pull(inv.board.pieces[_string_from], at)
