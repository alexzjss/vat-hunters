extends Node3D

const ITEM_AT := Vector3(0.21, -0.17, -0.46)
const LED_ON := Color("#8ffa80")
const LED_OFF := Color("#263b28")

var items: Array[Node3D] = []
var leds: Array[StandardMaterial3D] = []
var flashlight_lens: StandardMaterial3D
var sleeve: StandardMaterial3D
var glove: StandardMaterial3D
var selected := 1
var em_level := 0
var motion: Tween


func _ready() -> void:
	var metal := _mat("#2a3036", 0.74)
	var rubber := _mat("#242626")
	var wood := _mat("#573b2b")
	sleeve = _mat("#333931")
	glove = _mat("#34312d")
	_flashlight(metal, rubber)
	_emf(rubber)
	_shotgun(metal, wood)
	_iron()
	_salt()
	_fuel(metal)
	var grips := [
		Vector3(0.033, -0.073, 0.028), Vector3(0.009, -0.047, 0.039),
		Vector3(-0.007, -0.096, 0.060), Vector3(0.036, -0.072, 0.028),
		Vector3(0.066, -0.048, 0.016),
	]
	for i in range(items.size()):
		_hand(items[i], grips[i], 1.0)
	var fill := OmniLight3D.new()
	fill.position = Vector3(0, 0.13, -0.22)
	fill.light_color = Color("#ffd8aa")
	fill.light_energy = 0.6
	fill.omni_range = 0.95
	fill.light_cull_mask = 2
	add_child(fill)
	select_slot(1)
	set_emf(1)
	set_flashlight(true)


func select_slot(slot: int) -> void:
	if motion != null and motion.is_running():
		motion.kill()
	for i in range(items.size()):
		var item := items[i]
		item.position = ITEM_AT
		item.rotation = Vector3.ZERO
		item.visible = i == slot - 1
	selected = slot


func set_emf(level: int) -> void:
	if level == em_level:
		return
	em_level = level
	for i in range(leds.size()):
		leds[i].albedo_color = LED_ON if i < level else LED_OFF
		leds[i].emission_enabled = i < level


func set_flashlight(on: bool) -> void:
	flashlight_lens.emission_enabled = on


func attack(slot: int) -> void:
	if not visible or slot != selected or not slot in [2, 3]:
		return
	select_slot(slot)
	var item := items[slot - 1]
	motion = create_tween()
	if slot == 2:
		motion.tween_property(item, "position", ITEM_AT + Vector3(0.018, 0.012, 0.075), 0.055)
		motion.parallel().tween_property(item, "rotation:x", 0.18, 0.055)
		motion.tween_property(item, "position", ITEM_AT, 0.22).set_trans(Tween.TRANS_QUAD)
		motion.parallel().tween_property(item, "rotation:x", 0.0, 0.22)
	else:
		motion.tween_property(item, "rotation", Vector3(0.3, 0.15, -0.48), 0.08)
		motion.tween_property(item, "rotation", Vector3(-0.42, -0.6, 0.44), 0.13)
		motion.tween_property(item, "rotation", Vector3.ZERO, 0.22).set_trans(Tween.TRANS_QUAD)


func _flashlight(metal: StandardMaterial3D, rubber: StandardMaterial3D) -> void:
	var light := Node3D.new()
	light.name = "Lanterna"
	light.position = Vector3(-0.22, -0.17, -0.49)
	light.rotation.y = -0.18
	add_child(light)
	_rod(light, Vector3(0, 0, 0.14), Vector3(0, 0, -0.13), 0.035, metal)
	for i in range(8):
		var z := 0.12 - i * 0.021
		_rod(light, Vector3(0, 0, z), Vector3(0, 0, z - 0.011), 0.037, rubber)
	_rod(light, Vector3(0, 0, -0.11), Vector3(0, 0, -0.18), 0.048, metal, 0.058)
	flashlight_lens = _mat("#d8b98d", 0.2)
	flashlight_lens.emission = Color("#ffd194")
	_rod(light, Vector3(0, 0, -0.178), Vector3(0, 0, -0.186), 0.051, flashlight_lens)
	_box(light, Vector3(0, 0.037, -0.052), Vector3(0.028, 0.01, 0.034), _mat("#7c372a"))
	_hand(light, Vector3(-0.007, -0.027, 0.055), -1.0)


func _emf(rubber: StandardMaterial3D) -> void:
	var item := _item("LeitorEMF")
	var body := _mat("#333a33")
	_box(item, Vector3.ZERO, Vector3(0.115, 0.168, 0.061), body)
	_box(item, Vector3(0, 0.043, 0.033), Vector3(0.099, 0.055, 0.007), rubber)
	_box(item, Vector3(0, -0.002, 0.034), Vector3(0.089, 0.018, 0.01), _mat("#7d9476"))
	_box(item, Vector3(0, -0.04, 0.035), Vector3(0.032, 0.026, 0.012), rubber)
	_rod(item, Vector3(0.041, 0.076, 0), Vector3(0.07, 0.162, 0), 0.007, rubber, 0.004)
	for i in range(5):
		var led := _mat("#263b28")
		led.emission = LED_ON
		leds.append(led)
		_box(item, Vector3(-0.037 + 0.0185 * i, 0.05, 0.041), Vector3(0.013, 0.018, 0.007), led)


func _shotgun(metal: StandardMaterial3D, wood: StandardMaterial3D) -> void:
	var item := _item("EspingardaDeSal")
	var body := _mat("#3f4548", 0.68)
	_box(item, Vector3(0, 0, -0.026), Vector3(0.074, 0.086, 0.17), body)
	_box(item, Vector3(0, -0.043, 0.129), Vector3(0.068, 0.116, 0.15), wood)
	_box(item, Vector3(0, -0.057, 0.198), Vector3(0.075, 0.118, 0.016), _mat("#252628"))
	_rod(item, Vector3(0, 0.027, -0.09), Vector3(0, 0.027, -0.46), 0.022, metal)
	_rod(item, Vector3(0, -0.022, -0.096), Vector3(0, -0.022, -0.36), 0.017, metal)
	_box(item, Vector3(0, -0.02, -0.236), Vector3(0.07, 0.062, 0.142), wood)
	for i in range(6):
		_box(item, Vector3(0, -0.021, -0.294 + 0.021 * i), Vector3(0.074, 0.065, 0.008), wood)
	_box(item, Vector3(0, 0.053, -0.406), Vector3(0.01, 0.016, 0.026), metal)


func _iron() -> void:
	var item := _item("BarraDeFerro")
	var painted := _mat("#5e3025", 0.46)
	var bare := _mat("#5c5b58", 0.83)
	var grip := _mat("#262727")
	_rod(item, Vector3(0, -0.16, 0.091), Vector3(-0.07, 0.243, -0.104), 0.02, painted)
	_rod(item, Vector3(0, -0.16, 0.091), Vector3(-0.023, -0.026, 0.026), 0.024, grip)
	_rod(item, Vector3(-0.07, 0.243, -0.104), Vector3(-0.102, 0.267, -0.14), 0.021, painted)
	_rod(item, Vector3(-0.102, 0.267, -0.14), Vector3(-0.145, 0.25, -0.163), 0.021, bare)
	_rod(item, Vector3(-0.145, 0.25, -0.163), Vector3(-0.158, 0.206, -0.169), 0.021, bare, 0.012)


func _salt() -> void:
	var item := _item("Sal")
	var card := _mat("#c3baa0")
	_rod(item, Vector3(0, -0.09, 0), Vector3(0, 0.073, 0), 0.062, card)
	_rod(item, Vector3(0, -0.05, 0), Vector3(0, 0.044, 0), 0.063, _mat("#324b63"))
	_rod(item, Vector3(0, 0.073, 0), Vector3(0, 0.089, 0), 0.064, _mat("#787b75", 0.35))
	var label := Label3D.new()
	label.text = "SAL"
	label.font_size = 52
	label.pixel_size = 0.00042
	label.outline_size = 0
	label.modulate = Color("#efe8d4")
	label.position = Vector3(0, 0, 0.064)
	item.add_child(label)


func _fuel(metal: StandardMaterial3D) -> void:
	var item := _item("GasolinaIsqueiro")
	var paint := _mat("#813c30", 0.58)
	_box(item, Vector3(0.015, -0.027, -0.047), Vector3(0.153, 0.191, 0.106), paint)
	for sign_value: float in [-1.0, 1.0]:
		var rib := _box(item, Vector3(0.015, -0.019, 0.009), Vector3(0.015, 0.13, 0.009), paint)
		rib.rotation.z = sign_value * 0.7
		_box(item, Vector3(0.015 + 0.032 * sign_value, 0.084, -0.05), Vector3(0.016, 0.037, 0.029), paint)
	_box(item, Vector3(0.015, 0.103, -0.05), Vector3(0.082, 0.017, 0.027), paint)
	_rod(item, Vector3(0.064, 0.06, -0.052), Vector3(0.075, 0.084, -0.055), 0.026, metal)
	var lighter := _mat("#99784e", 0.76)
	_box(item, Vector3(-0.064, -0.069, 0.068), Vector3(0.042, 0.064, 0.022), lighter)
	_box(item, Vector3(-0.064, -0.029, 0.068), Vector3(0.043, 0.017, 0.023), lighter)


func _item(item_name: String) -> Node3D:
	var item := Node3D.new()
	item.name = item_name
	add_child(item)
	items.append(item)
	return item


func _hand(parent: Node3D, grip: Vector3, side: float) -> void:
	var cuff := grip + Vector3(0.049 * side, -0.058, 0.041)
	var elbow := cuff + Vector3(0.105 * side, -0.16, 0.10)
	_rod(parent, elbow, cuff, 0.057, sleeve, 0.04)
	_rod(parent, cuff, grip, 0.036, glove, 0.029)
	var palm := _box(parent, grip, Vector3(0.064, 0.057, 0.063), glove)
	palm.rotation.z = side * 0.20


func _mat(hex: String, metalness := 0.0) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(hex)
	material.metallic = metalness
	material.roughness = 0.53
	return material


func _rod(parent: Node3D, from: Vector3, to: Vector3, radius: float, material: Material, top := -1.0) -> void:
	var cylinder := CylinderMesh.new()
	cylinder.bottom_radius = radius
	cylinder.top_radius = radius if top < 0.0 else top
	cylinder.height = (to - from).length()
	cylinder.radial_segments = 16
	cylinder.rings = 1
	var rod := _mesh(parent, (from + to) / 2.0, cylinder, material)
	rod.quaternion = Quaternion(Vector3.UP, from.direction_to(to))


func _box(parent: Node3D, at: Vector3, size: Vector3, material: Material) -> MeshInstance3D:
	var box := BoxMesh.new()
	box.size = size
	return _mesh(parent, at, box, material)


func _mesh(parent: Node3D, at: Vector3, shape: Mesh, material: Material) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.position = at
	instance.mesh = shape
	instance.material_override = material
	instance.layers = 2
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(instance)
	return instance
