## Vila Restolho a pé: a partir da chegada, um corpo do tamanho do caçador
## alcança cada prova, morador, oferta, raiz, poste e o porta-malas.
extends SceneTree

const Scene := preload("res://scenes/vila_case.tscn")
const VilaMap := preload("res://scripts/cases/vila_map.gd")
const Story := preload("res://scripts/cases/vila_story.gd")

const STEP := 0.35

var case
var failures := 0
var open: Dictionary = {}


func _initialize() -> void:
	create_timer(300.0).timeout.connect(func() -> void:
		printerr("VILAMAP FAIL: tempo limite")
		quit(1))
	_run.call_deferred()


func _free(cell: Vector2i) -> bool:
	var at := Vector3(cell.x * STEP, 0.95, cell.y * STEP)
	if not VilaMap.LIMITS.has_point(Vector2(at.x, at.z)):
		return false
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.3
	capsule.height = 1.6
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = capsule
	query.transform = Transform3D(Basis.IDENTITY, at + Vector3.UP * 0.05)
	query.collision_mask = 1
	return case.get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()


func _flood(from: Vector3) -> void:
	var start := Vector2i(roundi(from.x / STEP), roundi(from.z / STEP))
	open = {start: true}
	var queue: Array[Vector2i] = [start]
	var head := 0
	while head < queue.size():
		var cell := queue[head]
		head += 1
		for side: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var next := cell + side
			if not open.has(next) and _free(next):
				open[next] = true
				queue.append(next)


## Há um lugar alcançável de onde a mira pega o ponto.
func _reaches(at: Vector3, reach: float) -> bool:
	var span := int(reach / STEP)
	var middle := Vector2i(roundi(at.x / STEP), roundi(at.z / STEP))
	for x in range(-span, span + 1):
		for z in range(-span, span + 1):
			var cell := middle + Vector2i(x, z)
			if not open.has(cell):
				continue
			var eye := Vector3(cell.x * STEP, 1.65, cell.y * STEP)
			var offset := at - eye
			if offset.length() <= reach and case._aims_at(eye, offset.normalized(), at, reach, 0.5):
				return true
	return false


func _expect(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		printerr("VILAMAP FAIL: " + what)


func _run() -> void:
	case = Scene.instantiate()
	case.peer_ids = PackedInt32Array([1])
	root.add_child(case)
	for i in range(10):
		await physics_frame
	_flood(case.spawn_point(0))
	for i in range(VilaMap.PROOF_SPOTS.size()):
		_expect(_reaches(VilaMap.PROOF_SPOTS[i], 2.7), "não se chega ao documento %d (%s)" % [i, Story.DOCUMENTS[i].name])
	for id: String in VilaMap.NPC_SPOTS:
		_expect(_reaches(VilaMap.NPC_SPOTS[id][0] + Vector3.UP * 1.45, 3.1), "não se chega a " + id)
		_expect(_reaches(VilaMap.OFFER_SPOTS[id], 2.7), "não se chega à oferta de " + id)
	for root_at: Vector3 in VilaMap.ROOTS:
		_expect(_reaches(root_at + Vector3.UP * 0.2, 2.5), "não se chega à raiz %s" % root_at)
	for post: Vector3 in VilaMap.BIND_POSTS:
		_expect(_reaches(post + Vector3(0, 0.8, 0.45), 2.5), "não se chega ao poste %s" % post)
	_expect(_reaches(case.trunk_point(), 2.9), "não se chega ao porta-malas")
	if failures == 0:
		print("VILAMAP OK: %d passos livres" % open.size())
	quit(0 if failures == 0 else 1)
