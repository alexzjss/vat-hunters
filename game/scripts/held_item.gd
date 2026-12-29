extends Node3D
## O item que o outro caçador está segurando, preso à mão do avatar em 3ª pessoa.
## Reusa os modelos e as pegadas da vista em 1ª pessoa.

const View := preload("res://scripts/equipment_view.gd")
const ItemProps := preload("res://scripts/item_props.gd")
const HeroItems := preload("res://scripts/hero_items.gd")
const TapeRecorder := preload("res://scripts/tape_recorder.gd")
const CharacterAnimator := preload("res://scripts/character_animator.gd")
## Nome do nó do item em 1ª pessoa, na ordem dos slots.
const NODES := ["LeitorEMF", "EspingardaDeSal", "BarraDeFerro", "Sal", "CanGrip", "Lanterna",
	"LanternaUV", "GizDeCirculo", "Sinalizador", "GravadorDeFita", "PistolaSinalizadora",
	"Coquetel", "ArmaDeChoque", "CaboDeForca", "Fusiveis", "LaminaDePrata", "CameraInstantanea", "Foice"]
## Como o braço segura; o que não está aqui vai carregado à frente do quadril.
const POSES := {"LeitorEMF": &"lantern", "EspingardaDeSal": &"long", "Lanterna": &"torch",
	"LanternaUV": &"torch", "GravadorDeFita": &"lantern", "Sinalizador": &"lantern",
	"PistolaSinalizadora": &"pistol", "ArmaDeChoque": &"pistol", "CameraInstantanea": &"pistol"}
const LEFT := ["Lanterna", "LanternaUV"]

var slot := 0
var _model: Node3D
var _off_hand: Node3D


## Troca o item; 0 deixa as mãos vazias.
func equip(next: int, outfit: String) -> void:
	if next == slot:
		return
	slot = next
	for old: Node3D in [_model, _off_hand]:
		if old != null:
			old.queue_free()
	_model = null
	_off_hand = null
	if slot < 1 or slot > NODES.size():
		return
	var item_name: String = NODES[slot - 1]
	_model = _build(slot)
	if _model == null:
		return
	_model.set_meta(&"grip", _grip(outfit, item_name))
	add_child(_model)
	if item_name == "CanGrip":
		_off_hand = Node3D.new()
		_off_hand.add_child(_dressed("lighter"))
		_off_hand.set_meta(&"grip", _grip(outfit, "LighterGrip"))
		add_child(_off_hand)


func pose_name() -> StringName:
	return POSES.get(NODES[slot - 1], &"carry") if _model != null else &""


## Lado, curvatura dos dedos (graus por falange) e mão de cada item segurado.
func hands() -> Dictionary:
	var out := {}
	if _model == null:
		return out
	out["Left" if NODES[slot - 1] in LEFT else "Right"] = _model.get_meta(&"grip")[4]
	if _off_hand != null:
		out["Left"] = _off_hand.get_meta(&"grip")[4]
	return out


## Reposiciona os itens depois que o esqueleto foi posado.
func follow(animator: CharacterAnimator, look_pitch: float) -> void:
	if _model == null or not visible or not animator.is_bound():
		return
	var item_name: String = NODES[slot - 1]
	var side := "Left" if item_name in LEFT else "Right"
	_place(animator, _model, side, look_pitch)
	if _off_hand != null:
		_place(animator, _off_hand, "Left", look_pitch)


func _place(animator: CharacterAnimator, item: Node3D, side: String, look_pitch: float) -> void:
	var skeleton := animator.skeleton
	var to_here := global_transform.affine_inverse() * skeleton.global_transform
	var at := {}
	for part: String in ["", "Index1", "Middle1", "Pinky1"]:
		var bone := skeleton.find_bone("mixamorig_" + side + "Hand" + part)
		if bone < 0:
			return
		at[part] = to_here * skeleton.get_bone_global_pose(bone).origin
	var wrist: Vector3 = at[""]
	var knuckles: Vector3 = (at["Index1"] + at["Middle1"] + at["Pinky1"]) / 3.0
	var palm := wrist.lerp(knuckles, 0.52)
	var forward: Vector3 = (at["Middle1"] - wrist).normalized()
	var across: Vector3 = (at["Index1"] - at["Pinky1"]).slide(forward).normalized()
	var normal := forward.cross(across) * (-1.0 if side == "Right" else 1.0)
	var grip: Array = item.get_meta(&"grip")
	var item_normal: Vector3 = (grip[1] as Vector3).normalized()
	var item_across: Vector3 = (grip[2] as Vector3).slide(item_normal).normalized()
	var held := Basis(normal, across, normal.cross(across)) \
		* Basis(item_normal, item_across, item_normal.cross(item_across)).transposed()
	var kind := pose_name()
	if kind == &"long":
		# Arma longa: o cano aponta da mão do gatilho para a mão de apoio.
		var other := skeleton.find_bone("mixamorig_LeftHandMiddle1")
		var barrel := (to_here * skeleton.get_bone_global_pose(other).origin - palm).normalized()
		held = Basis.looking_at(barrel, Vector3.UP)
	elif kind != &"carry":
		# O que se aponta olha para onde o caçador olha.
		held = Basis(Vector3.RIGHT, look_pitch)
	var contact: Vector3 = grip[0] - item_normal * float(grip[3])
	item.transform = Transform3D(held, palm - held * contact)


static func _grip(outfit: String, item_name: String) -> Array:
	var fitted: Dictionary = View.CHARACTER_GRIPS.get(outfit, {})
	if fitted.has(item_name):
		var values: Array = fitted[item_name]
		return [values[0], values[1], values[2], values[3], values[4]]
	var basic: Array = View.GRIPS[item_name]
	var curls: Array[Vector3] = []
	for weight: float in [0.52, 1.0, 1.0, 1.0, 1.0]:
		curls.append((basic[4] as Vector3) * weight)
	return [basic[0], basic[1], basic[2], basic[3], curls]


static func _dressed(asset: String) -> Node3D:
	return HeroItems.dress(View._load_model(asset), asset)


static func _build(number: int) -> Node3D:
	var holder := Node3D.new()
	var asset: String = View.ITEM_ASSETS[number - 1]
	var model: Node3D
	match asset:
		"winchester_1200":
			model = View.shotgun_model()
			if model == null:
				model = View._load_model(View.SHOTGUN_FALLBACK)
		"emf_reader", "iron_bar", "ritual_salt", "gas_can", "flashlight":
			model = _dressed(asset)
		"flare":
			model = _dressed(asset)
			if model != null:
				model.rotation_degrees = Vector3(72, -12, 8)
				model.position = Vector3(-0.015, -0.045, 0.035)
		"tape_recorder":
			model = TapeRecorder.build()
			TapeRecorder.configure_viewport(model)
			model.rotation.y = -0.35
		_:
			model = ItemProps.build(asset)
			if asset in ["sickle", "silver_blade"] and model != null:
				model.rotation_degrees.x = 60.0
	if model == null:
		holder.free()
		return null
	holder.add_child(model)
	return holder
