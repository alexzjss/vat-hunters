## O reflexo nas vidraças: se a geometria de espelho leva da câmera até a
## criatura, ela aparece no vidro sem rosto, seja qual for a cara que vista.
extends Node3D

const Body := preload("res://scripts/creatures/metamorfo_body.gd")
const TownMap := preload("res://scripts/cases/town_map.gd")

const RANGE := 18.0
const PANE_HALF := Vector2(0.6, 0.55)
const PANE_Y := 1.6

var body: Body
## Vidraças: x do vidro, z do centro e para que lado ele olha.
var panes: Array[Vector3] = []


func _ready() -> void:
	for data: Dictionary in TownMap.HOUSES:
		var at: Vector3 = data.at
		var half: Vector2 = (data.size as Vector2) / 2.0
		var side: float = data.door
		for z: float in [-half.y + 1.2, half.y - 1.2]:
			panes.append(Vector3(at.x + side * (half.x + 0.16), side, at.z + z))
	body = Body.new()
	add_child(body)
	var glass := StandardMaterial3D.new()
	glass.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glass.albedo_color = Color(0.05, 0.07, 0.1, 0.82)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	for mesh: MeshInstance3D in body.find_children("*", "MeshInstance3D", true, false):
		mesh.material_override = glass
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hide()


## `at` são os pés da criatura. Devolve se há reflexo à vista nesta vidraça.
func advance(delta: float, camera: Camera3D, at: Vector3, yaw: float, present: bool) -> bool:
	hide()
	if not present:
		return false
	var eye := camera.global_position
	var look := -camera.global_basis.z
	var center := at + Vector3.UP * 0.95
	for pane: Vector3 in panes:
		var side := pane.y
		if (eye.x - pane.x) * side <= 0.2 or (center.x - pane.x) * side <= 0.2:
			continue
		var mirrored := Vector3(2.0 * pane.x - center.x, center.y, center.z)
		if eye.distance_to(mirrored) > RANGE:
			continue
		var t := (pane.x - eye.x) / (mirrored.x - eye.x)
		var hit := eye.lerp(mirrored, t)
		if absf(hit.z - pane.z) > PANE_HALF.x or absf(hit.y - PANE_Y) > PANE_HALF.y or look.dot(eye.direction_to(hit)) < 0.4:
			continue
		var size := minf(t * 1.25, PANE_HALF.y * 2.0 / Body.HEIGHT)
		# O holder fica achatado contra o vidro; o corpo gira dentro dele.
		transform = Transform3D(Basis.from_scale(Vector3(0.03, size, size)), Vector3(pane.x, PANE_Y - 0.95 * size, hit.z))
		body.rotation.y = -yaw
		body.pose = Body.Pose.WATCH
		body.animate(delta, 0.0)
		show()
		return true
	return false
