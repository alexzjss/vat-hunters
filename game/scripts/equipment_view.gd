extends Node3D

const ITEM_AT := Vector3(0.21, -0.17, -0.46)
const LED_ON := Color("#8ffa80")
const LED_OFF := Color("#263b28")
const COLD_ON := Color("#7fc8ff")
const COLD_OFF := Color("#233241")
const LOWERED := Vector3(0.015, -0.27, 0.065)

var items: Array[Node3D] = []
var leds: Array[StandardMaterial3D] = []
var cold_leds: Array[StandardMaterial3D] = []
var flashlight_lens: StandardMaterial3D
var sleeve: StandardMaterial3D
var glove: StandardMaterial3D
var selected := 1
var em_level := 0
var cold_level := 0
var motion: Tween
var transition: Tween
var muzzle_flash: Node3D
var fuel_flame: Node3D
var flashlight: Node3D
var shown := 0
var pace := 0.0
var phase := 0.0
var breath := 0.0
var lag := Vector3.ZERO
var look_delta := Vector2.ZERO
var textures: Dictionary = {}


func _ready() -> void:
	var metal := _mat("#687279", 0.82, "metal")
	var rubber := _mat("#242626")
	var wood := _mat("#a77657", 0.0, "wood")
	sleeve = _mat("#333931")
	glove = _mat("#34312d")
	_flashlight(metal, rubber)
	_emf(rubber)
	_shotgun(metal, wood)
	_iron()
	_salt()
	_fuel(metal)
	var grips := [
		Vector3(0.05, -0.047, 0.024), Vector3(0.026, -0.065, 0.067),
		Vector3(0.026, -0.085, 0.061), Vector3(0.051, -0.065, 0.028),
		Vector3(0.019, 0.107, -0.033),
	]
	for i in range(items.size()):
		_hand(items[i], grips[i], 1.0)
	_hand(items[1], Vector3(-0.024, -0.052, -0.23), -1.0)
	var fill := OmniLight3D.new()
	fill.position = Vector3(-0.07, 0.14, -0.20)
	fill.light_color = Color("#ffd8aa")
	fill.light_energy = 0.85
	fill.omni_range = 0.95
	fill.light_cull_mask = 2
	add_child(fill)
	_show_slot(1)
	set_emf(1)
	set_cold(1)
	set_flashlight(true)


func select_slot(slot: int) -> void:
	if slot < 1 or slot > items.size() or slot == selected:
		return
	selected = slot
	_cancel_motion()
	transition = create_tween().set_trans(Tween.TRANS_QUAD)
	var old := items[shown - 1]
	transition.tween_property(old, "position", ITEM_AT + LOWERED, 0.085)
	transition.parallel().tween_property(old, "rotation:x", -0.30, 0.085)
	transition.tween_callback(_raise_slot.bind(slot))
	transition.tween_property(items[slot - 1], "position", ITEM_AT, 0.145).set_ease(Tween.EASE_OUT)
	transition.parallel().tween_property(items[slot - 1], "rotation:x", 0.0, 0.145)


func _cancel_motion() -> void:
	if motion != null and motion.is_running():
		motion.kill()
	if transition != null and transition.is_running():
		transition.kill()
	muzzle_flash.hide()


func _raise_slot(slot: int) -> void:
	_show_slot(slot)
	items[slot - 1].position += LOWERED
	items[slot - 1].rotation.x = -0.30


func _show_slot(slot: int) -> void:
	for i in range(items.size()):
		var item := items[i]
		item.position = ITEM_AT
		item.rotation = Vector3(0, 0.26 if i == 1 else 0.0, 0)
		item.visible = i == slot - 1
	shown = slot
	flashlight.visible = not slot in [2, 5]


func feed_motion(speed_ratio: float, mouse_motion := Vector2.ZERO) -> void:
	pace = clampf(speed_ratio, 0.0, 1.6)
	look_delta += mouse_motion


func _process(delta: float) -> void:
	breath += delta
	phase += delta * (4.0 + 5.0 * pace)
	var bob := pace * 0.009
	position = position.lerp(Vector3(cos(phase) * bob, sin(phase * 2.0) * bob * 0.55 + sin(breath * 2.0) * 0.004, 0), 1.0 - exp(-13.0 * delta))
	# Angular impulse and damping adapted from GDQuest's MIT arms_view.gd.
	lag += Vector3(look_delta.y, look_delta.x, look_delta.x * -0.38) * 0.001
	look_delta = Vector2.ZERO
	rotation = lag.clamp(Vector3(-0.14, -0.22, -0.10), Vector3(0.14, 0.22, 0.10))
	lag = lag.lerp(Vector3.ZERO, 1.0 - exp(-10.0 * delta))
	var pulse := 0.75 + sin(breath * (4.0 + em_level * 1.6)) * 0.24
	for i in mini(em_level, leds.size()):
		leds[i].emission_energy_multiplier = pulse * (0.8 + em_level * 0.15)
	if fuel_flame.visible:
		fuel_flame.scale = Vector3(1.0, 0.88 + sin(breath * 25.0) * 0.12, 1.0)


func set_emf(level: int) -> void:
	level = clampi(level, 0, 5)
	if level == em_level:
		return
	em_level = level
	for i in range(leds.size()):
		leds[i].albedo_color = LED_ON if i < level else LED_OFF
		leds[i].emission_enabled = i < level


func set_cold(level: int) -> void:
	level = clampi(level, 0, 5)
	if level == cold_level:
		return
	cold_level = level
	for i in range(cold_leds.size()):
		cold_leds[i].albedo_color = COLD_ON if i < level else COLD_OFF
		cold_leds[i].emission_enabled = i < level


func set_flashlight(on: bool) -> void:
	flashlight_lens.emission_enabled = on


func attack(slot: int) -> void:
	if not visible or slot != selected or not slot in [2, 3]:
		return
	_cancel_motion()
	_show_slot(slot)
	var item := items[slot - 1]
	motion = create_tween()
	if slot == 2:
		muzzle_flash.show()
		motion.tween_property(item, "position", ITEM_AT + Vector3(0.018, 0.012, 0.075), 0.055)
		motion.parallel().tween_property(item, "rotation:x", 0.18, 0.055)
		motion.tween_callback(muzzle_flash.hide)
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
	flashlight = light
	_rod(light, Vector3(0, 0, 0.14), Vector3(0, 0, -0.13), 0.035, metal)
	for i in range(8):
		var z := 0.12 - i * 0.021
		_rod(light, Vector3(0, 0, z), Vector3(0, 0, z - 0.011), 0.037, rubber)
	_rod(light, Vector3(0, 0, -0.11), Vector3(0, 0, -0.18), 0.048, metal, 0.058)
	_rod(light, Vector3(0, 0, -0.173), Vector3(0, 0, -0.192), 0.061, rubber)
	_rod(light, Vector3(0, 0, 0.124), Vector3(0, 0, 0.152), 0.043, metal)
	flashlight_lens = _mat("#d8b98d", 0.2)
	flashlight_lens.emission = Color("#ffd194")
	_rod(light, Vector3(0, 0, -0.189), Vector3(0, 0, -0.194), 0.051, flashlight_lens)
	_box(light, Vector3(0, 0.037, -0.052), Vector3(0.028, 0.01, 0.034), _mat("#7c372a"))
	_hand(light, Vector3(-0.007, -0.027, 0.055), -1.0)


func _emf(rubber: StandardMaterial3D) -> void:
	var item := _item("LeitorEMF")
	var body := _mat("#67736c", 0.28, "metal")
	_box(item, Vector3(0, -0.008, -0.01), Vector3(0.124, 0.163, 0.050), rubber)
	_box(item, Vector3.ZERO, Vector3(0.115, 0.168, 0.061), body)
	_box(item, Vector3(0, 0.043, 0.033), Vector3(0.099, 0.055, 0.007), rubber)
	_box(item, Vector3(0, -0.002, 0.034), Vector3(0.089, 0.025, 0.01), _mat("#738963"))
	_label(item, "EMF / mG", Vector3(0, -0.001, 0.040), 0.00019, Color("#1b291f"))
	_rod(item, Vector3(0, -0.045, 0.031), Vector3(0, -0.045, 0.049), 0.016, rubber)
	_box(item, Vector3(0, -0.042, 0.050), Vector3(0.004, 0.013, 0.002), _mat("#b4a582"))
	for x in [-0.047, 0.047]:
		_rod(item, Vector3(x, -0.072, 0.03), Vector3(x, -0.072, 0.035), 0.0035, rubber)
	_rod(item, Vector3(0.04, 0.066, 0), Vector3(0.048, 0.098, 0), 0.011, body)
	_rod(item, Vector3(0.041, 0.076, 0), Vector3(0.07, 0.162, 0), 0.007, rubber, 0.004)
	for i in range(5):
		var led := _mat("#263b28")
		led.emission = LED_ON
		leds.append(led)
		_box(item, Vector3(-0.037 + 0.0185 * i, 0.05, 0.041), Vector3(0.013, 0.018, 0.007), led)
	_label(item, "FRIO", Vector3(-0.031, 0.026, 0.0375), 0.00019, Color("#d5e8f5"))
	for i in range(5):
		var led := _mat("#233241")
		led.emission = COLD_ON
		cold_leds.append(led)
		_box(item, Vector3(-0.009 + 0.0125 * i, 0.026, 0.041), Vector3(0.009, 0.011, 0.007), led)


func _shotgun(metal: StandardMaterial3D, wood: StandardMaterial3D) -> void:
	var item := _item("EspingardaDeSal")
	var body := _mat("#747f82", 0.68, "metal")
	_box(item, Vector3(0, 0, -0.026), Vector3(0.074, 0.086, 0.17), body)
	_rod(item, Vector3(0, -0.071, 0.191), Vector3(0, -0.016, 0.039), 0.055, wood, 0.027).scale.x = 0.62
	_rod(item, Vector3(0, -0.073, 0.207), Vector3(0, -0.070, 0.188), 0.056, _mat("#292b29")).scale.x = 0.65
	_box(item, Vector3(0.038, 0.008, -0.034), Vector3(0.0035, 0.039, 0.078), _mat("#252726", 0.45))
	_box(item, Vector3(0.041, 0.008, -0.044), Vector3(0.004, 0.018, 0.044), body)
	_rod(item, Vector3(0.030, 0.026, 0.038), Vector3(0.039, 0.026, 0.038), 0.004, metal)
	_rod(item, Vector3(0, 0.027, -0.09), Vector3(0, 0.027, -0.46), 0.022, metal)
	_rod(item, Vector3(0, -0.022, -0.096), Vector3(0, -0.022, -0.36), 0.017, metal)
	_rod(item, Vector3(0, -0.02, -0.15), Vector3(0, -0.02, -0.305), 0.036, wood, 0.031)
	for i in range(8):
		var z := -0.165 - i * 0.017
		_rod(item, Vector3(0, -0.02, z), Vector3(0, -0.02, z - 0.004), 0.036 - i * 0.00055, _mat("#493426", 0.0, "wood"))
	_box(item, Vector3(0, 0.047, -0.065), Vector3(0.043, 0.008, 0.038), body)
	for x in [-0.014, 0.014]:
		_box(item, Vector3(x, 0.057, -0.064), Vector3(0.012, 0.019, 0.016), body)
	_box(item, Vector3(0, 0.053, -0.406), Vector3(0.01, 0.016, 0.026), metal)
	_rod(item, Vector3(0, 0.060, -0.412), Vector3(0, 0.066, -0.412), 0.004, _mat("#c6a266", 0.6))
	_rod(item, Vector3(0, 0.027, -0.46), Vector3(0, 0.027, -0.465), 0.015, _mat("#161819"))
	muzzle_flash = _flame(item, Vector3(0, 0.027, -0.485), 0.090)
	muzzle_flash.rotation.x = -PI / 2.0
	muzzle_flash.hide()


func _iron() -> void:
	var item := _item("BarraDeFerro")
	var painted := _mat("#925342", 0.82, "metal")
	var bare := _mat("#979692", 0.82, "metal")
	var grip := _mat("#262727")
	_rod(item, Vector3(0, -0.16, 0.091), Vector3(-0.07, 0.243, -0.104), 0.02, painted)
	_rod(item, Vector3(0, -0.16, 0.091), Vector3(-0.023, -0.026, 0.026), 0.024, grip)
	_rod(item, Vector3(-0.07, 0.243, -0.104), Vector3(-0.102, 0.267, -0.14), 0.021, painted)
	_rod(item, Vector3(-0.102, 0.267, -0.14), Vector3(-0.145, 0.25, -0.163), 0.021, bare)
	_rod(item, Vector3(-0.145, 0.25, -0.163), Vector3(-0.158, 0.206, -0.169), 0.021, bare, 0.012)
	for x in [-0.010, 0.010]:
		_box(item, Vector3(-0.157 + x, 0.203, -0.169), Vector3(0.010, 0.025, 0.013), bare).rotation.z = -0.24
	for i in range(5):
		var at := Vector3(-0.002 - i * 0.004, -0.144 + i * 0.023, 0.083 - i * 0.011)
		_rod(item, at, at - Vector3(0.001, 0.006, -0.003), 0.025, grip)


func _salt() -> void:
	var item := _item("Sal")
	var card := _mat("#e0d3b0", 0.16, "metal")
	_rod(item, Vector3(0, -0.09, 0), Vector3(0, 0.073, 0), 0.062, card)
	_rod(item, Vector3(0, -0.05, 0), Vector3(0, 0.044, 0), 0.063, _mat("#324b63"))
	var lid := _mat("#9e9b8a", 0.4, "metal")
	_rod(item, Vector3(0, 0.073, 0), Vector3(0, 0.089, 0), 0.064, lid)
	for i in range(18):
		var angle := i * TAU / 18.0
		var at := Vector3(cos(angle) * 0.063, 0.081, sin(angle) * 0.063)
		_box(item, at, Vector3(0.004, 0.013, 0.004), lid)
	_label(item, "SAL", Vector3(0, 0.008, 0.064), 0.00046, Color("#efe8d4"))
	_label(item, "GROSSO", Vector3(0, -0.018, 0.064), 0.00018, Color("#d9cbb5"))


func _fuel(metal: StandardMaterial3D) -> void:
	var item := _item("GasolinaIsqueiro")
	var paint := _mat("#a84937", 0.53, "metal")
	_box(item, Vector3(0.015, -0.027, -0.047), Vector3(0.150, 0.180, 0.102), paint)
	for y in [-0.105, 0.052]:
		_box(item, Vector3(0.015, y, -0.047), Vector3(0.157, 0.016, 0.110), metal)
	for sign_value: float in [-1.0, 1.0]:
		var rib := _box(item, Vector3(0.015, -0.019, 0.009), Vector3(0.015, 0.13, 0.009), paint)
		rib.rotation.z = sign_value * 0.7
		_box(item, Vector3(0.015 + 0.032 * sign_value, 0.084, -0.05), Vector3(0.016, 0.037, 0.029), paint)
	_box(item, Vector3(0.015, 0.103, -0.05), Vector3(0.082, 0.017, 0.027), paint)
	_rod(item, Vector3(0.064, 0.06, -0.052), Vector3(0.075, 0.084, -0.055), 0.026, metal)
	var lighter := _mat("#bfa477", 0.76, "metal")
	var vent := _mat("#242624")
	_box(item, Vector3(-0.064, -0.069, 0.068), Vector3(0.042, 0.064, 0.022), lighter)
	_box(item, Vector3(-0.063, -0.029, 0.068), Vector3(0.028, 0.024, 0.020), metal)
	_box(item, Vector3(-0.088, -0.028, 0.068), Vector3(0.011, 0.031, 0.023), lighter).rotation.z = 0.45
	for i in range(3):
		_rod(item, Vector3(-0.071 + i * 0.007, -0.025, 0.076), Vector3(-0.071 + i * 0.007, -0.025, 0.079), 0.0025, vent)
	fuel_flame = _flame(item, Vector3(-0.061, -0.015, 0.068), 0.044)
	_hand(item, Vector3(-0.077, -0.085, 0.085), -1.0)


func _flame(parent: Node3D, at: Vector3, size: float) -> Node3D:
	var effect := Node3D.new()
	effect.position = at
	parent.add_child(effect)
	for i in range(2):
		var mat := _mat("#ed802d" if i == 0 else "#fff1ba")
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.emission_enabled = true
		mat.emission = mat.albedo_color
		mat.emission_energy_multiplier = 1.3
		var flame := SphereMesh.new()
		flame.radius = size * (0.22 if i == 0 else 0.13)
		flame.height = size * (1.0 if i == 0 else 0.63)
		_mesh(effect, Vector3.UP * flame.height * 0.46, flame, mat)
	var light := OmniLight3D.new()
	light.light_color = Color("#ffb16b")
	light.light_energy = 0.42
	light.omni_range = 0.53
	light.light_cull_mask = 2
	effect.add_child(light)
	return effect


func _label(parent: Node3D, value: String, at: Vector3, size: float, color: Color) -> void:
	var label := Label3D.new()
	label.text = value
	label.font_size = 52
	label.pixel_size = size
	label.outline_size = 0
	label.modulate = color
	label.position = at
	parent.add_child(label)


func _item(item_name: String) -> Node3D:
	var item := Node3D.new()
	item.name = item_name
	add_child(item)
	items.append(item)
	return item


func _hand(parent: Node3D, grip: Vector3, side: float) -> void:
	var cuff := Vector3(0.051 * side, -0.041, 0.063)
	var elbow := cuff + Vector3(0.101 * side, -0.17, 0.15)
	var rig := Skeleton3D.new()
	rig.name = "LeftArm" if side < 0.0 else "RightArm"
	rig.position = grip
	parent.add_child(rig)
	var forearm := _bone(rig, "forearm", -1, cuff)
	var hand := _bone(rig, "hand", 0, -cuff)
	_rod(forearm, elbow - cuff, Vector3.ZERO, 0.052, sleeve, 0.034)
	_rod(forearm, Vector3.ZERO, Vector3(0.006 * side, 0.006, -0.011), 0.035, sleeve, 0.031)
	_rod(hand, cuff * 0.95, Vector3.ZERO, 0.026, glove, 0.030)
	var palm := _mesh(hand, Vector3.ZERO, SphereMesh.new(), glove)
	palm.scale = Vector3(0.058, 0.039, 0.066)
	for i in range(4):
		var start := Vector3((-0.017 + i * 0.012) * side, 0.005, -0.022)
		var knuckle := start + Vector3(-0.009 * side, 0.012, -0.018 + absf(i - 1.5) * 0.003)
		var tip := knuckle + Vector3(-0.011 * side, 0.011, 0.007)
		_rod(hand, start, knuckle, 0.008, glove, 0.007)
		_rod(hand, knuckle, tip, 0.007, glove, 0.005)
	_rod(hand, Vector3(0.019 * side, -0.004, 0.015), Vector3(0.024 * side, 0.02, -0.008), 0.011, glove, 0.007)


func _bone(rig: Skeleton3D, bone_name: String, parent: int, offset: Vector3) -> BoneAttachment3D:
	var index := rig.get_bone_count()
	rig.add_bone(bone_name)
	rig.set_bone_parent(index, parent)
	rig.set_bone_rest(index, Transform3D(Basis.IDENTITY, offset))
	rig.set_bone_pose_position(index, offset)
	var anchor := BoneAttachment3D.new()
	anchor.bone_idx = index
	rig.add_child(anchor)
	return anchor


func _mat(hex: String, metalness := 0.0, surface := "") -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(hex)
	material.metallic = metalness
	material.roughness = 0.53
	if not surface.is_empty():
		material.albedo_texture = _texture(surface + "_albedo")
		material.normal_texture = _texture(surface + "_normal")
		var range_values := Vector2(0.82, 0.92) if surface == "wood" else Vector2(0.36, 0.48)
		preload("res://scripts/farm_surface.gd").set_roughness(material, _texture(surface + "_roughness"), range_values.x, range_values.y)
		material.normal_enabled = material.normal_texture != null
		material.normal_scale = 0.46
		material.uv1_triplanar = true
		material.uv1_scale = Vector3.ONE * 3.9
	return material


func _texture(key: String) -> Texture2D:
	if not textures.has(key):
		var path := "res://assets/textures/" + key + ".jpg"
		var from_source := FileAccess.file_exists(path)
		var texture: Texture2D
		if ResourceLoader.exists(path) and (not from_source or DirAccess.dir_exists_absolute("res://.godot/imported")):
			texture = ResourceLoader.load(path) as Texture2D
		if texture == null and from_source:
			var image := Image.load_from_file(path)
			if image != null and not image.is_empty():
				image.generate_mipmaps(key.ends_with("_normal"))
				texture = ImageTexture.create_from_image(image)
		textures[key] = texture
	return textures[key]


func _rod(parent: Node3D, from: Vector3, to: Vector3, radius: float, material: Material, top := -1.0) -> MeshInstance3D:
	var cylinder := CylinderMesh.new()
	cylinder.bottom_radius = radius
	cylinder.top_radius = radius if top < 0.0 else top
	cylinder.height = (to - from).length()
	cylinder.radial_segments = 16
	cylinder.rings = 1
	var rod := _mesh(parent, (from + to) / 2.0, cylinder, material)
	rod.quaternion = Quaternion(Vector3.UP, from.direction_to(to))
	return rod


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
