extends Node3D
## Maleta de campo aberta na traseira do Maverick. Cada item tem um berço na espuma:
## apontar e clicar pega o item (ele sai da maleta) ou devolve ao berço vazio.

const HeroModel := preload("res://scripts/hero_model.gd")
const Equipment := preload("res://scripts/equipment_view.gd")
const ItemProps := preload("res://scripts/item_props.gd")

## Base da maleta, apoiada sobre a tampa traseira (medida na malha do Maverick).
const PLACE := Vector3(-3, 1.29, 14.50)
const TILT_DEGREES := -22.0
const SIZE := Vector2(1.10, 0.60)
const FOAM_TOP := 0.035
const PICK_HEIGHT := 0.07
const REACH := 2.8
const LID_DEPTH := 0.46
## Berços [centro x, centro z, largura, profundidade], na ordem dos slots 1–6.
## Quem olha a maleta olha para +Z, então +X fica à esquerda na tela.
const CRADLES := [
	Rect2(0.405, -0.140, 0.235, 0.245), # leitor EMF
	Rect2(0.265, 0.138, 0.500, 0.245), # espingarda
	Rect2(-0.265, 0.138, 0.500, 0.245), # barra de ferro
	Rect2(0.135, -0.140, 0.235, 0.245), # sal ritual
	Rect2(-0.135, -0.140, 0.235, 0.245), # gasolina e isqueiro
	Rect2(-0.405, -0.140, 0.235, 0.245), # lanterna
]
## Berços para casos com sete itens: três em cima, quatro embaixo.
const CRADLES_SEVEN := [
	Rect2(0.390, -0.140, 0.250, 0.245), Rect2(0.130, -0.140, 0.250, 0.245), Rect2(-0.130, -0.140, 0.250, 0.245),
	Rect2(-0.390, -0.140, 0.250, 0.245), Rect2(0.345, 0.138, 0.340, 0.245), Rect2(0.0, 0.138, 0.340, 0.245),
	Rect2(-0.345, 0.138, 0.340, 0.245),
]

## Itens nos berços, na ordem de CRADLES_ALL; cada caso escolhe os seus.
var slots: Array = [1, 2, 3, 4, 5, 6]
var _items: Array[Node3D] = []
var _foams: Array[MeshInstance3D] = []
var _hovered := 0
var _glow := StandardMaterial3D.new()


func build(shell: Material) -> void:
	name = "TrunkCase"
	position = PLACE
	rotation_degrees.x = TILT_DEGREES
	_glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_glow.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_glow.albedo_color = Color("#e0a552", 0.16)

	var foam := _foam_material(Color("#1b1c1e"))
	var cradle := _foam_material(Color("#2b2a28"))
	var trim := StandardMaterial3D.new()
	trim.albedo_color = Color("#8d8676")
	trim.metallic = 0.85
	trim.roughness = 0.42

	var half := SIZE / 2.0
	_box(self, Vector3(0, -0.022, 0), Vector3(SIZE.x, 0.044, SIZE.y), shell)
	_box(self, Vector3(0, 0.010, 0), Vector3(SIZE.x - 0.05, 0.022, SIZE.y - 0.05), foam)
	for side: float in [-1.0, 1.0]:
		_box(self, Vector3(side * (half.x - 0.012), 0.026, 0), Vector3(0.024, 0.052, SIZE.y), shell)
		_box(self, Vector3(0, 0.026, side * (half.y - 0.012)), Vector3(SIZE.x, 0.052, 0.024), shell)
		_box(self, Vector3(side * 0.30, 0.020, -half.y - 0.006), Vector3(0.075, 0.038, 0.014), trim)
		for depth: float in [-1.0, 1.0]:
			_box(self, Vector3(side * (half.x - 0.022), 0.024, depth * (half.y - 0.022)), Vector3(0.052, 0.062, 0.052), trim)
	# Calços que sustentam a maleta inclinada sobre a lataria.
	for side: float in [-1.0, 1.0]:
		_box(self, Vector3(side * 0.42, -0.095, 0.17), Vector3(0.07, 0.11, 0.09), shell)

	var lid := Node3D.new()
	lid.position = Vector3(0, 0.052, half.y)
	lid.rotation_degrees.x = 24.0
	add_child(lid)
	_box(lid, Vector3(0, LID_DEPTH / 2.0, 0.016), Vector3(SIZE.x, LID_DEPTH, 0.032), shell)
	_box(lid, Vector3(0, LID_DEPTH / 2.0, -0.008), Vector3(SIZE.x - 0.08, LID_DEPTH - 0.08, 0.018), foam)

	var lamp := OmniLight3D.new()
	lamp.name = "CaseLamp"
	lamp.position = Vector3(0, 0.36, -0.05)
	lamp.light_color = Color("#ffc27a")
	lamp.light_energy = 0.95
	lamp.light_volumetric_fog_energy = 0.1
	lamp.omni_range = 1.1
	add_child(lamp)

	for i in range(slots.size()):
		var area: Rect2 = _cradle(i)
		var bed := _box(self, Vector3(area.position.x, 0.0225, area.position.y), Vector3(area.size.x - 0.018, 0.006, area.size.y - 0.018), cradle)
		_foams.append(bed)
		_items.append(_build_item(slots[i] - 1, area))


func _cradle(index: int) -> Rect2:
	return (CRADLES_SEVEN if slots.size() > 6 else CRADLES)[index]


## Slot (1–6) do berço sob a mira, ou 0. Vale também para berços vazios, onde se devolve o item.
func slot_at(origin: Vector3, aim: Vector3) -> int:
	var to_local := global_transform.affine_inverse()
	var from := to_local * origin
	var direction := to_local.basis * aim
	if direction.y > -0.01:
		return 0
	var distance := (PICK_HEIGHT - from.y) / direction.y
	if distance < 0.0 or distance > REACH:
		return 0
	var hit := from + direction * distance
	for i in range(slots.size()):
		var area: Rect2 = _cradle(i)
		if absf(hit.x - area.position.x) <= area.size.x / 2.0 and absf(hit.z - area.position.y) <= area.size.y / 2.0:
			return slots[i]
	return 0


## Ponto do mundo no centro do berço de um slot.
func cradle_point(slot: int) -> Vector3:
	var area: Rect2 = _cradle(slots.find(slot))
	return global_transform * Vector3(area.position.x, PICK_HEIGHT, area.position.y)


func show_taken(taken: Array) -> void:
	for i in range(_items.size()):
		_items[i].visible = not slots[i] in taken


func is_stocked(slot: int) -> bool:
	return _items[slots.find(slot)].visible


func highlight(slot: int) -> void:
	if slot == _hovered:
		return
	_set_overlay(_hovered, null)
	_hovered = slot
	_set_overlay(_hovered, _glow)


func _set_overlay(slot: int, overlay: Material) -> void:
	if slot == 0:
		return
	var index := slots.find(slot)
	_foams[index].material_overlay = overlay
	for mesh: MeshInstance3D in _items[index].find_children("*", "MeshInstance3D", true, false):
		mesh.material_overlay = overlay


func _build_item(index: int, area: Rect2) -> Node3D:
	var holder := Node3D.new()
	holder.name = Equipment.ITEM_ASSETS[index]
	add_child(holder)
	var model := load_item(index)
	if model == null:
		return holder
	var content := Node3D.new()
	content.add_child(model)
	if index == 4:
		var lighter := HeroModel.load_model("equipment/" + Equipment.LIGHTER_ASSET)
		if lighter != null:
			var can := HeroModel.mesh_bounds(model)
			content.add_child(lighter)
			var flame := HeroModel.mesh_bounds(lighter)
			lighter.position += Vector3(can.end.x + 0.02, can.position.y, can.get_center().z) \
				- Vector3(flame.position.x, flame.position.y, flame.get_center().z)
	holder.add_child(content)
	lay_flat(content, area)
	return holder


## Modelo do item na posição `index` de Equipment.ITEM_ASSETS.
static func load_item(index: int) -> Node3D:
	var model := HeroModel.load_model("equipment/" + Equipment.ITEM_ASSETS[index])
	if model == null and index == 1:
		model = HeroModel.load_model("equipment/" + Equipment.SHOTGUN_FALLBACK)
	return model if model != null else ItemProps.build(Equipment.ITEM_ASSETS[index])


## Deita o modelo no berço: maior eixo na largura, menor eixo para cima.
static func lay_flat(content: Node3D, area: Rect2) -> void:
	var bounds := HeroModel.mesh_bounds(content)
	if not bounds.has_volume():
		return
	var axes := [0, 1, 2]
	axes.sort_custom(func(a: int, b: int) -> bool: return bounds.size[a] > bounds.size[b])
	var columns := [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
	columns[axes[0]] = Vector3.RIGHT
	columns[axes[1]] = Vector3.BACK
	columns[axes[2]] = Vector3.UP
	var turn := Basis(columns[0], columns[1], columns[2])
	if turn.determinant() < 0.0:
		columns[axes[1]] = Vector3.FORWARD
		turn = Basis(columns[0], columns[1], columns[2])
	var size := Vector3(bounds.size[axes[0]], bounds.size[axes[2]], bounds.size[axes[1]])
	var ratio := minf(minf((area.size.x - 0.035) / size.x, (area.size.y - 0.035) / size.z), 0.13 / size.y)
	ratio = minf(ratio, 1.0)
	var fitted := turn.scaled(Vector3.ONE * ratio)
	var rest := Vector3(area.position.x, FOAM_TOP + size.y * ratio / 2.0, area.position.y)
	content.transform = Transform3D(fitted, rest - fitted * bounds.get_center())


func _foam_material(tint: Color) -> StandardMaterial3D:
	var noise := FastNoiseLite.new()
	noise.frequency = 0.22
	var grain := NoiseTexture2D.new()
	grain.width = 256
	grain.height = 256
	grain.seamless = true
	grain.as_normal_map = true
	grain.bump_strength = 5.0
	grain.noise = noise
	var material := StandardMaterial3D.new()
	material.albedo_color = tint
	material.roughness = 0.94
	material.normal_enabled = true
	material.normal_texture = grain
	material.uv1_triplanar = true
	material.uv1_scale = Vector3.ONE * 5.0
	return material


func _box(parent: Node3D, at: Vector3, size: Vector3, material: Material) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = material
	instance.position = at
	parent.add_child(instance)
	return instance
