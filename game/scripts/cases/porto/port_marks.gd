## O retratista gasto: a pele queimada e de papel, pintada por tools/porto_marcas.py, e as folhas que
## se soltam dela, presas a cada osso. Só aparência; o corpo e as poses são de metamorfo_body.gd.
extends RefCounted

const Art := preload("res://scripts/world/art.gd")
const Flakes := preload("res://scripts/cases/porto/port_flakes.gd")
const PREFIX := "mixamorig_"
const STEPS := 5


static func wear(body: Node3D) -> void:
	var skeleton: Skeleton3D = body._skeleton
	if skeleton == null:
		return
	var painted := Art.texture("res://assets/models/creatures/metamorfo_marcas.jpg")
	for mesh: MeshInstance3D in skeleton.find_children("*", "MeshInstance3D", true, false):
		for surface in range(mesh.mesh.get_surface_count()):
			var skin := (mesh.get_active_material(surface) as BaseMaterial3D).duplicate() as BaseMaterial3D
			if painted != null:
				skin.albedo_texture = painted
			# Papel que nunca secou.
			skin.roughness = 0.72
			skin.metallic = 0.0
			skin.metallic_specular = 0.55
			mesh.set_surface_override_material(surface, skin)
	var tools: Dictionary = {}
	for i in range(Flakes.AT.size()):
		var entry: Array = Flakes.AT[i]
		if not tools.has(entry[0]):
			var tool := SurfaceTool.new()
			tool.begin(Mesh.PRIMITIVE_TRIANGLES)
			tools[entry[0]] = tool
		_flake(tools[entry[0]], entry[1], entry[2], entry[3], i)
	for bone: String in tools:
		var id := skeleton.find_bone(PREFIX + bone)
		if id < 0:
			continue
		var mount := BoneAttachment3D.new()
		mount.bone_name = PREFIX + bone
		skeleton.add_child(mount)
		var node := MeshInstance3D.new()
		node.mesh = (tools[bone] as SurfaceTool).commit()
		node.material_override = _paper()
		node.transform = skeleton.get_bone_global_rest(id).affine_inverse()
		mount.add_child(node)


## Uma tira presa por uma ponta: sai rente à pele e enrola para fora.
static func _flake(tool: SurfaceTool, at: Vector3, out: Vector3, size: float, seed_value: int) -> void:
	var side := out.cross(Vector3.UP if absf(out.y) < 0.9 else Vector3.RIGHT).normalized().rotated(out, 0.9 * sin(seed_value * 2.7))
	var along := side.cross(out).normalized()
	if along.y > 0.0:
		along = -along
	var curl := 1.25 + 0.7 * sin(seed_value * 1.9)
	var point := at - out * 0.002
	var turn := 0.12
	var rows := []
	for k in range(STEPS + 1):
		var u := float(k) / STEPS
		var wide := size * 0.5 * (1.0 - 0.55 * u * u) * (1.0 + 0.16 * sin(u * 9.0 + seed_value))
		rows.append([point - side * wide, point + side * wide * (0.8 + 0.2 * cos(u * 7.0 + seed_value)), (out * cos(turn) - along * sin(turn)).normalized(), u])
		point += (along * cos(turn) + out * sin(turn)) * size * 1.5 / STEPS
		turn += curl / STEPS
	for k in range(STEPS):
		var a: Array = rows[k]
		var c: Array = rows[k + 1]
		for p: Array in [[a[0], a], [c[0], c], [a[1], a], [a[1], a], [c[0], c], [c[1], c]]:
			tool.set_normal(p[1][2])
			# A base ainda é pele; a ponta já é papel.
			tool.set_color(Color("#5c4a40").lerp(Color("#b3aa96"), float(p[1][3])))
			tool.add_vertex(p[0])


static var _sheet: StandardMaterial3D


static func _paper() -> StandardMaterial3D:
	if _sheet == null:
		_sheet = StandardMaterial3D.new()
		_sheet.vertex_color_use_as_albedo = true
		_sheet.vertex_color_is_srgb = true
		_sheet.cull_mode = BaseMaterial3D.CULL_DISABLED
		_sheet.roughness = 0.6
		_sheet.backlight_enabled = true
		_sheet.backlight = Color(0.25, 0.2, 0.15)
	return _sheet
