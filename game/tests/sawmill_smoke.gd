extends SceneTree

const SawmillScene := preload("res://scenes/vale_da_serraria.tscn")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var sawmill := SawmillScene.instantiate()
	root.add_child(sawmill)
	await process_frame
	await physics_frame
	for node_name in ["SculptedGround", "Forest", "MountainLandscape", "SawmillCC0Props", "TerrainDetail"]:
		if sawmill.get_node_or_null(node_name) == null:
			push_error("Vale da Serraria sem " + node_name)
			quit(1)
			return
	if sawmill.get_node("SawmillCC0Props").get_child_count() < 7:
		push_error("Props CC0 da serraria não carregaram.")
		quit(1)
		return
	print("SAWMILL PASS: terrain, forest, shed props and modular scene loaded")
	quit(0)
