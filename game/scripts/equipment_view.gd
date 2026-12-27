extends Node3D

const MODEL_DIR := "res://assets/models/equipment/"
const HeroModel := preload("res://scripts/hero_model.gd")
const FLASHLIGHT_SLOT := 6
const ITEM_ASSETS := ["emf_reader", "winchester_1200", "iron_bar", "ritual_salt", "gas_can", "flashlight"]
const SHOTGUN_FALLBACK := "salt_shotgun"
const LIGHTER_ASSET := "lighter"
const LIGHTER_AT := Vector3(-0.064, -0.069, 0.068)
const ITEM_AT := Vector3(0.21, -0.17, -0.46)
const FLASHLIGHT_AT := Vector3(-0.22, -0.17, -0.49)
const LED_ON := Color("#8ffa80")
const LED_OFF := Color("#263b28")
const COLD_ON := Color("#7fc8ff")
const COLD_OFF := Color("#233241")
const AMBIENT_CELSIUS := 13
const LOWERED := Vector3(0.015, -0.27, 0.065)
const SHOTGUN_MUZZLE := Vector3(0, 0.027, -0.465)
const FINGER_BONES := [
	&"thumb_1", &"thumb_2", &"index_1", &"index_2", &"middle_1", &"middle_2",
	&"ring_1", &"ring_2", &"pinky_1", &"pinky_2",
]
## Each pose stores translation, wrist rotation vector (radians), and thumb-to-pinky
## triples of proximal curl, distal curl and proximal spread (degrees).
const EMF_GRIP := [
	Vector3(0.07189, -0.04668, -0.0063), Vector3(-0.8831, 0.1533, -0.8234),
	[Vector3(20.1, 5.7, 1), Vector3(-19.6, 5.7, -2.6), Vector3(-18.6, 5.7, -15.5), Vector3(0.8, 5.7, -20.1), Vector3(20.1, 5.7, -20.1)],
]
const SHOTGUN_GRIP := [
	Vector3(0.00574, -0.08356, 0.10529), Vector3(-2.0664, 1.3984, -0.7619),
	[Vector3(20.1, 5.7, 12.4), Vector3(-33.2, 5.7, -11.5), Vector3(-20.6, 5.7, -13), Vector3(7.4, 5.7, -13.4), Vector3(20.1, 5.7, -20.1)],
]
const IRON_GRIP := [
	Vector3(-0.06895, -0.08414, 0.08323), Vector3(-1.3264, 0.2276, -1.2784),
	[Vector3(-31.7, -11.7, 18.8), Vector3(-56.4, -56.2, -4.2), Vector3(-65, -65.1, -14.9), Vector3(-68.6, -51.3, -13.3), Vector3(-41.4, -37.5, -0.6)],
]
const SALT_GRIP := [
	Vector3(0.06566, -0.0382, -0.02069), Vector3(-0.847, 0.3857, -0.3248),
	[Vector3(20.1, 5.7, -9.5), Vector3(-41.1, 5.7, 14.6), Vector3(-26.6, 5.7, 4.2), Vector3(7.3, -4.6, -7.8), Vector3(20.1, 5.7, -20.1)],
]
const GAS_GRIP := [
	Vector3(0.02359, 0.10626, -0.02682), Vector3(0.3111, -0.6412, 0.3746),
	[Vector3(14.3, 5.7, 20.1), Vector3(4.6, -27.2, -0.7), Vector3(18.8, -80.2, -20.1), Vector3(20.0, -36.6, -20.1), Vector3(20.1, 5.7, -19.3)],
]
const FLASHLIGHT_GRIP := [
	Vector3(-0.02465, -0.03968, 0.00916), Vector3(-0.2736, 1.4687, 0.1509),
	[Vector3(-13.5, 5.5, 2.3), Vector3(10.4, -15.3, -9.8), Vector3(4.1, -37.3, 6.3), Vector3(-13.7, -17, 14.4), Vector3(-35.5, -60.3, -15.6)],
]
const SHOTGUN_SUPPORT_GRIP := [
	Vector3(0.03173, -0.05268, -0.20885), Vector3(-1.5176, -2.6872, 1.353),
	[Vector3(20.1, 5.7, -5.3), Vector3(-34.8, 5.7, -7), Vector3(-27.2, 5.7, 4.6), Vector3(6, 5, 9.5), Vector3(20.1, 5.7, 20.1)],
]
const LIGHTER_GRIP := [
	Vector3(-0.01854, -0.08325, 0.09309), Vector3(-1.0266, -0.7043, 1.164),
	[Vector3(-31.7, 5.7, -20.1), Vector3(-34.3, 4, -19.9), Vector3(-80.2, -25.1, 20), Vector3(-49.9, -69.1, 9.2), Vector3(-46.7, -2.7, 20)],
]
const RIGHT_GRIPS := [EMF_GRIP, SHOTGUN_GRIP, IRON_GRIP, SALT_GRIP, GAS_GRIP]

var items: Array[Node3D] = []
var leds: Array[StandardMaterial3D] = []
var cold_leds: Array[StandardMaterial3D] = []
var temperature_display: Label3D
var flashlight_lens: StandardMaterial3D
var selected := 1
var em_level := 0
var cold_level := 0
var motion: Tween
var transition: Tween
var muzzle_flash: Node3D
var fuel_flame: Node3D
var shown := 0
var pace := 0.0
var phase := 0.0
var breath := 0.0
var lag := Vector3.ZERO
var look_delta := Vector2.ZERO


func _ready() -> void:
	var right_arm := _load_model("fp_arm_right")
	var left_arm := _load_model("fp_arm_left")
	_build_emf(_item("LeitorEMF"))
	var shotgun := _item("EspingardaDeSal")
	_mount_shotgun(shotgun)
	_mount_arm(shotgun, left_arm, &"LeftArm", SHOTGUN_SUPPORT_GRIP)
	muzzle_flash = _flame(shotgun, SHOTGUN_MUZZLE, 0.090)
	muzzle_flash.rotation.x = -PI / 2.0
	muzzle_flash.hide()
	_mount_model(_item("BarraDeFerro"), ITEM_ASSETS[2])
	_mount_model(_item("Sal"), ITEM_ASSETS[3])
	var fuel := _item("GasolinaIsqueiro")
	_mount_model(fuel, ITEM_ASSETS[4])
	_mount_model(fuel, LIGHTER_ASSET, LIGHTER_AT)
	_mount_arm(fuel, left_arm, &"LeftArm", LIGHTER_GRIP)
	fuel_flame = _flame(fuel, LIGHTER_AT + Vector3(0.003, 0.054, 0), 0.044)
	for i in range(RIGHT_GRIPS.size()):
		_mount_arm(items[i], right_arm, &"RightArm", RIGHT_GRIPS[i])
	_build_flashlight(_item("Lanterna"), left_arm)
	right_arm.free()
	left_arm.free()
	var fill := OmniLight3D.new()
	fill.position = Vector3(-0.07, 0.14, -0.20)
	fill.light_color = Color("#ffd8aa")
	fill.light_energy = 0.85
	fill.omni_range = 0.95
	fill.light_cull_mask = 2
	add_child(fill)
	_show_slot(1)
	set_emf(1)
	set_cold(1, AMBIENT_CELSIUS)
	set_flashlight(false)


func select_slot(slot: int) -> void:
	if slot < 1 or slot > items.size() or slot == selected:
		return
	selected = slot
	_cancel_motion()
	transition = create_tween().set_trans(Tween.TRANS_QUAD)
	var old := items[shown - 1]
	transition.tween_property(old, "position", _slot_position(shown) + LOWERED, 0.085)
	transition.parallel().tween_property(old, "rotation:x", -0.30, 0.085)
	transition.tween_callback(_raise_slot.bind(slot))
	transition.tween_property(items[slot - 1], "position", _slot_position(slot), 0.145).set_ease(Tween.EASE_OUT)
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
		item.position = _slot_position(i + 1)
		item.rotation = Vector3(0, 0.26 if i == 1 else 0.0, 0)
		item.visible = i == slot - 1
	shown = slot


func _slot_position(slot: int) -> Vector3:
	return FLASHLIGHT_AT if slot == FLASHLIGHT_SLOT else ITEM_AT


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


func set_cold(level: int, celsius: int) -> void:
	temperature_display.text = "%d °C" % celsius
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


func _build_flashlight(flashlight: Node3D, left_arm: Node3D) -> void:
	var model := _mount_model(flashlight, ITEM_ASSETS[FLASHLIGHT_SLOT - 1])
	flashlight_lens = _emissive_material(model, &"Lens", Color("#ffd194"))
	_mount_arm(flashlight, left_arm, &"LeftArm", FLASHLIGHT_GRIP)


func _build_emf(item: Node3D) -> void:
	var model := _mount_model(item, ITEM_ASSETS[0])
	for i in range(5):
		var led := _emissive_material(model, "Led%d" % i, LED_ON)
		led.albedo_color = LED_OFF
		leds.append(led)
	var legend := model.find_child("LCD legend", true, false) as MeshInstance3D
	if legend != null:
		legend.hide()
	var label := Label3D.new()
	label.text = "EMF / mG"
	label.font_size = 52
	label.pixel_size = 0.00019
	label.outline_size = 0
	label.modulate = Color("#d5e8f5")
	label.position = Vector3(0, 0.066, 0.039)
	label.layers = 2
	item.add_child(label)
	temperature_display = Label3D.new()
	temperature_display.font_size = 64
	temperature_display.pixel_size = 0.00034
	temperature_display.outline_size = 0
	temperature_display.modulate = Color("#1b291f")
	temperature_display.position = Vector3(0, 0.006, 0.039)
	temperature_display.layers = 2
	item.add_child(temperature_display)
	_build_cold_row(item)


func _build_cold_row(item: Node3D) -> void:
	var title := Label3D.new()
	title.text = "FRIO"
	title.font_size = 52
	title.pixel_size = 0.00019
	title.outline_size = 0
	title.modulate = Color("#d5e8f5")
	title.position = Vector3(-0.031, 0.033, 0.037)
	title.layers = 2
	item.add_child(title)
	var box := BoxMesh.new()
	box.size = Vector3(0.009, 0.009, 0.004)
	for i in range(5):
		var material := StandardMaterial3D.new()
		material.emission = COLD_ON
		cold_leds.append(material)
		var led := MeshInstance3D.new()
		led.name = "ColdLed%d" % i
		led.mesh = box
		led.material_override = material
		led.position = Vector3(-0.009 + 0.0125 * i, 0.033, 0.037)
		item.add_child(led)
		_configure_meshes(led)


func _emissive_material(model: Node3D, mesh_name: String, color: Color) -> StandardMaterial3D:
	var mesh := model.find_child(mesh_name, true, false) as MeshInstance3D
	if mesh != null:
		var original := mesh.get_active_material(0) as StandardMaterial3D
		if original != null:
			var material := original.duplicate() as StandardMaterial3D
			material.emission = color
			mesh.set_surface_override_material(0, material)
			return material
	push_error("Equipment model %s lacks material on %s" % [model.name, mesh_name])
	return StandardMaterial3D.new()


func _item(item_name: String) -> Node3D:
	var item := Node3D.new()
	item.name = item_name
	add_child(item)
	items.append(item)
	return item


func _load_model(asset: String) -> Node3D:
	var path := MODEL_DIR + asset + ".glb"
	var has_source := FileAccess.file_exists(path)
	if ResourceLoader.exists(path) and (not has_source or DirAccess.dir_exists_absolute("res://.godot/imported")):
		var scene := load(path) as PackedScene
		if scene != null:
			return scene.instantiate() as Node3D
	if has_source:
		var document := GLTFDocument.new()
		var state := GLTFState.new()
		if document.append_from_file(path, state) == OK:
			return document.generate_scene(state) as Node3D
	push_error("Could not load equipment model " + path)
	return Node3D.new()


func _mount_model(parent: Node3D, asset: String, at := Vector3.ZERO) -> Node3D:
	var model := _load_model(asset)
	model.name = asset
	model.position += at
	parent.add_child(model)
	_configure_meshes(model)
	return model


func _mount_shotgun(parent: Node3D) -> void:
	var model := HeroModel.load_model("equipment/" + ITEM_ASSETS[1])
	if model == null:
		_mount_model(parent, SHOTGUN_FALLBACK)
		return
	var fit_basis := Basis(Vector3.UP, PI).scaled(Vector3.ONE * 0.70)
	var source_muzzle := Vector3(0, 0.244, 0.50)
	model.transform = Transform3D(fit_basis, SHOTGUN_MUZZLE - fit_basis * source_muzzle) * model.transform
	model.name = ITEM_ASSETS[1]
	parent.add_child(model)
	_configure_meshes(model)


func _mount_arm(parent: Node3D, prototype: Node3D, arm_name: StringName, grip: Array) -> void:
	var source := prototype.find_child("Skeleton3D", true, false) as Skeleton3D
	if source == null:
		push_error("Equipment model lacks skeleton: " + String(arm_name))
		return
	var arm := source.duplicate(0) as Skeleton3D
	arm.name = arm_name
	arm.transform = prototype.transform * source.transform
	var pose_axis: Vector3 = grip[1]
	var pose_basis := Basis(pose_axis.normalized(), pose_axis.length())
	arm.transform = Transform3D(pose_basis, grip[0]) * arm.transform
	var digits: Array = grip[2]
	for i in range(digits.size()):
		var angles: Vector3 = digits[i]
		_pose_finger_bone(arm, FINGER_BONES[i * 2], Vector3(angles.x, 0.0, angles.z))
		_pose_finger_bone(arm, FINGER_BONES[i * 2 + 1], Vector3(angles.y, 0.0, 0.0))
	parent.add_child(arm)
	_configure_meshes(arm)
	if DisplayServer.get_name() != "headless" and RenderingServer.get_current_rendering_method() == "forward_plus":
		_enable_skin_scattering(arm)


func _enable_skin_scattering(arm: Skeleton3D) -> void:
	for child in arm.find_children("*", "MeshInstance3D", true, false):
		var mesh := child as MeshInstance3D
		if mesh.mesh == null:
			continue
		for surface in range(mesh.mesh.get_surface_count()):
			var material := mesh.get_active_material(surface) as StandardMaterial3D
			if material == null or not material.resource_name.containsn("skin"):
				continue
			var skin := material.duplicate() as StandardMaterial3D
			skin.subsurf_scatter_enabled = true
			skin.subsurf_scatter_skin_mode = true
			skin.subsurf_scatter_strength = 0.45
			mesh.set_surface_override_material(surface, skin)


func _pose_finger_bone(arm: Skeleton3D, bone_name: StringName, degrees: Vector3) -> void:
	var bone := arm.find_bone(bone_name)
	if bone >= 0 and not degrees.is_zero_approx():
		var offset := Quaternion(degrees.normalized(), deg_to_rad(degrees.length()))
		arm.set_bone_pose_rotation(bone, arm.get_bone_pose_rotation(bone) * offset)


func _configure_meshes(node: Node) -> void:
	if node is MeshInstance3D:
		node.layers = 2
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for child in node.get_children():
		_configure_meshes(child)


func _flame(parent: Node3D, at: Vector3, size: float) -> Node3D:
	var effect := Node3D.new()
	effect.position = at
	parent.add_child(effect)
	for i in range(2):
		var material := StandardMaterial3D.new()
		material.albedo_color = Color("#ed802d" if i == 0 else "#fff1ba")
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.emission_enabled = true
		material.emission = material.albedo_color
		material.emission_energy_multiplier = 1.3
		var flame := SphereMesh.new()
		flame.radius = size * (0.22 if i == 0 else 0.13)
		flame.height = size * (1.0 if i == 0 else 0.63)
		var mesh := MeshInstance3D.new()
		mesh.mesh = flame
		mesh.material_override = material
		mesh.position.y = flame.height * 0.46
		effect.add_child(mesh)
	_configure_meshes(effect)
	var light := OmniLight3D.new()
	light.light_color = Color("#ffb16b")
	light.light_energy = 0.42
	light.omni_range = 0.53
	light.light_cull_mask = 2
	effect.add_child(light)
	return effect
