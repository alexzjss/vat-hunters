## As quatro marcas do Cabeça-Crua: pele com âncora e costuras, trapos de camisola e a pulseira de
## internação. Feitas por tools/animacoes/miguel.py sobre o mesmo esqueleto.
extends RefCounted

const HeroModel := preload("res://scripts/hero_model.gd")
const Art := preload("res://scripts/world/art.gd")
const FOLDER := "res://assets/models/creatures/"


static func wear(body: Node3D) -> void:
	var skeleton: Skeleton3D = body._rig.skeleton
	if skeleton == null:
		return
	var painted := Art.texture(FOLDER + "rawhead_marcas.jpg")
	for mesh: MeshInstance3D in skeleton.find_children("*", "MeshInstance3D", true, false):
		for surface in range(mesh.mesh.get_surface_count()):
			var skin := (mesh.get_active_material(surface) as BaseMaterial3D).duplicate() as BaseMaterial3D
			if painted != null:
				skin.albedo_texture = painted
			# Sempre molhado.
			skin.roughness = 0.8
			skin.metallic_specular = 0.5
			mesh.set_surface_override_material(surface, skin)
	var model := HeroModel.load_model("creatures/rawhead_camisola")
	if model == null:
		return
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		var from := mesh.get_node_or_null(mesh.skeleton) as Skeleton3D
		if mesh.skin == null or from == null:
			continue
		var bound := Skin.new()
		for i in range(mesh.skin.get_bind_count()):
			var bone := String(mesh.skin.get_bind_name(i))
			if bone.is_empty():
				bone = from.get_bone_name(mesh.skin.get_bind_bone(i))
			bound.add_named_bind(bone, mesh.skin.get_bind_pose(i))
		mesh.owner = null
		mesh.get_parent().remove_child(mesh)
		skeleton.add_child(mesh)
		mesh.transform = Transform3D.IDENTITY
		mesh.skin = bound
		mesh.skeleton = NodePath("..")
		for surface in range(mesh.mesh.get_surface_count()):
			var skin := (mesh.get_active_material(surface) as BaseMaterial3D).duplicate() as BaseMaterial3D
			skin.cull_mode = BaseMaterial3D.CULL_DISABLED
			mesh.set_surface_override_material(surface, skin)
	model.free()
