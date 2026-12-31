## Assenta os pés da criatura no chão de verdade (degrau, rampa, soleira) depois da
## animação. Baixa o quadril até o pé mais fundo alcançar e dobra o joelho do outro.
extends SkeletonModifier3D

const PREFIX := "mixamorig_"
const UP := 0.55
const DOWN := 0.45
## Quanto o pé acompanha a cada segundo; sem isto ele treme na borda do degrau.
const FOLLOW := 12.0

var _legs: Array[Dictionary] = []
var _hips := -1
var _drop := 0.0
## Desligado quando flutua.
var weight := 1.0


func _ready() -> void:
	var skeleton := get_skeleton()
	if skeleton == null:
		return
	_hips = skeleton.find_bone(PREFIX + "Hips")
	for side: String in ["Left", "Right"]:
		var leg := {"root": skeleton.find_bone(PREFIX + side + "UpLeg"), "mid": skeleton.find_bone(PREFIX + side + "Leg"),
			"tip": skeleton.find_bone(PREFIX + side + "Foot"), "lift": 0.0}
		if leg.root < 0 or leg.mid < 0 or leg.tip < 0:
			return
		_legs.append(leg)


func _process_modification() -> void:
	var skeleton := get_skeleton()
	if _legs.size() < 2 or _hips < 0 or not skeleton.is_visible_in_tree():
		return
	# Ao fechar o caso, o corpo sai da cena um quadro antes de sumir.
	var world := skeleton.get_world_3d()
	if world == null:
		return
	var space := world.direct_space_state
	var root := skeleton.get_parent_node_3d()
	while root.get_parent_node_3d() != null and not root.has_meta(&"feet_root"):
		root = root.get_parent_node_3d()
	var floor_y := root.global_position.y
	var delta := get_process_delta_time()
	var lowest := 0.0
	for leg in _legs:
		var foot: Vector3 = (skeleton.global_transform * skeleton.get_bone_global_pose(leg.tip)).origin
		var query := PhysicsRayQueryParameters3D.create(Vector3(foot.x, floor_y + UP, foot.z), Vector3(foot.x, floor_y - DOWN, foot.z), 1)
		var hit := space.intersect_ray(query)
		var wanted: float = 0.0 if hit.is_empty() else (hit.position.y - floor_y) * weight
		leg.lift = lerpf(leg.lift, wanted, minf(1.0, FOLLOW * delta))
		leg.goal = foot + Vector3.UP * leg.lift
		lowest = minf(lowest, leg.lift)
	_drop = lowest
	if absf(_drop) < 0.002 and _legs.all(func(leg: Dictionary) -> bool: return absf(leg.lift) < 0.002):
		return
	var into := skeleton.global_transform.affine_inverse()
	var hips := skeleton.get_bone_global_pose(_hips)
	hips.origin += into.basis * (Vector3.UP * _drop)
	skeleton.set_bone_global_pose(_hips, hips)
	for leg in _legs:
		_reach(skeleton, leg, into * (leg.goal as Vector3))


func _reach(skeleton: Skeleton3D, leg: Dictionary, goal: Vector3) -> void:
	var a := skeleton.get_bone_global_pose(leg.root)
	var b := skeleton.get_bone_global_pose(leg.mid)
	var c := skeleton.get_bone_global_pose(leg.tip)
	var foot := c.basis
	var upper := a.origin.distance_to(b.origin)
	var lower := b.origin.distance_to(c.origin)
	var way := goal - a.origin
	var length := clampf(way.length(), absf(upper - lower) + 0.001, (upper + lower) * 0.999)
	way = way.normalized()
	var side := (b.origin - a.origin) - way * (b.origin - a.origin).dot(way)
	if side.length() < 0.0001:
		return
	var along := (upper * upper - lower * lower + length * length) / (2.0 * length)
	var knee := a.origin + way * along + side.normalized() * sqrt(maxf(upper * upper - along * along, 0.0))
	a.basis = Basis(Quaternion((b.origin - a.origin).normalized(), (knee - a.origin).normalized())) * a.basis
	skeleton.set_bone_global_pose(leg.root, a)
	b = skeleton.get_bone_global_pose(leg.mid)
	c = skeleton.get_bone_global_pose(leg.tip)
	b.basis = Basis(Quaternion((c.origin - b.origin).normalized(), (a.origin + way * length - b.origin).normalized())) * b.basis
	skeleton.set_bone_global_pose(leg.mid, b)
	c = skeleton.get_bone_global_pose(leg.tip)
	c.basis = foot
	skeleton.set_bone_global_pose(leg.tip, c)
