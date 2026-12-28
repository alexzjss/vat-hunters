extends RefCounted

const HERO := preload("res://scripts/hero_model.gd")
const SCALE := 1.82
const PREFIX := "mixamorig_"
const DIGITS := ["Thumb", "Index", "Middle", "Ring", "Pinky"]

class Grip extends RefCounted:
	var arm: Skeleton3D
	var side: String
	var shoulder_bone: int
	var upper: int
	var elbow: int
	var wrist: int
	var palm_rest: Transform3D
	var palm_to_wrist: Basis
	var arm_rest: Transform3D
	var elbow_rest: Transform3D
	var wrist_rest: Transform3D
	var anchor: Vector3
	var inward: Vector3
	var across: Vector3
	var depth: float
	var digit_curls: Array[Vector3] = []
	var thumb_spread := Vector2.ZERO
	var shoulder_at: Vector3
	var elbow_pole: Vector3
	var fingers: Array[PackedInt32Array] = []
	var curl_axes: Array[PackedVector3Array] = []

	func _init(rig: Skeleton3D, limb: String, contact: Vector3, normal: Vector3, rail: Vector3,
			clearance: float, curl: Vector3) -> void:
		arm = rig
		side = limb
		anchor = contact
		inward = normal.normalized()
		across = rail.slide(inward).normalized()
		depth = clearance
		for weight: float in [0.52, 1.0, 1.0, 1.0, 1.0]:
			digit_curls.append(curl * weight)
		var sign_side := 1.0 if side == "Right" else -1.0
		shoulder_at = Vector3(sign_side * 0.235, -0.41, 0.04)
		elbow_pole = Vector3(sign_side * 0.5, -0.44, -0.16)
		shoulder_bone = arm.find_bone(PREFIX + side + "Shoulder")
		upper = arm.find_bone(PREFIX + side + "Arm")
		elbow = arm.find_bone(PREFIX + side + "ForeArm")
		wrist = arm.find_bone(PREFIX + side + "Hand")
		arm_rest = arm.get_bone_global_rest(upper)
		elbow_rest = arm.get_bone_global_rest(elbow)
		wrist_rest = arm.get_bone_global_rest(wrist)
		var index := _knuckle("Index")
		var middle := _knuckle("Middle")
		var pinky := _knuckle("Pinky")
		var palm_forward := (middle - wrist_rest.origin).normalized()
		var palm_across := (index - pinky).slide(palm_forward).normalized()
		var rest_basis := Basis(palm_forward, palm_across, palm_forward.cross(palm_across))
		palm_rest = Transform3D(rest_basis, wrist_rest.origin.lerp((index + middle + pinky) / 3.0, 0.52))
		palm_to_wrist = rest_basis.inverse() * wrist_rest.basis
		var palm_inward := rest_basis.z * (-1.0 if side == "Right" else 1.0)
		for digit: String in DIGITS:
			var flex_toward := (palm_inward - palm_across * 0.65).normalized() if digit == "Thumb" else palm_inward
			var joints := PackedInt32Array()
			var axes := PackedVector3Array()
			for segment in range(1, 4):
				var joint := arm.find_bone(PREFIX + side + "Hand" + digit + str(segment))
				var tip := arm.find_bone(PREFIX + side + "Hand" + digit + str(segment + 1))
				var rest := arm.get_bone_global_rest(joint)
				var direction := arm.get_bone_global_rest(tip).origin - rest.origin
				joints.append(joint)
				axes.append((rest.basis.inverse() * direction.cross(flex_toward)).normalized())
			fingers.append(joints)
			curl_axes.append(axes)

	func _knuckle(digit: String) -> Vector3:
		return arm.get_bone_global_rest(arm.find_bone(PREFIX + side + "Hand" + digit + "1")).origin

	func palm_position() -> Vector3:
		var rest_offset := wrist_rest.affine_inverse() * palm_rest.origin
		return arm.to_global(arm.get_bone_global_pose(wrist) * rest_offset)

	func fit(curl: Array[Vector3], spread: Vector2, shoulder: Vector3, pole: Vector3) -> void:
		digit_curls = curl
		thumb_spread = spread
		shoulder_at = shoulder
		elbow_pole = pole

	func pose(view: Node3D, release := 0.0) -> void:
		var sign_side := 1.0 if side == "Right" else -1.0
		var forward := across.cross(inward) * -sign_side
		var palm_basis := Basis(forward, across, forward.cross(across))
		var hand_basis := palm_basis * palm_to_wrist
		var palm_center := (anchor - inward * depth) / SCALE
		var hand_at := palm_center + palm_basis * (palm_rest.basis.inverse() * (wrist_rest.origin - palm_rest.origin))
		var shoulder := arm.to_local(view.to_global(shoulder_at))
		var pole := arm.to_local(view.to_global(elbow_pole))
		var upper_length := arm_rest.origin.distance_to(elbow_rest.origin)
		var fore_length := elbow_rest.origin.distance_to(wrist_rest.origin)
		var direction := shoulder.direction_to(hand_at)
		var reach := clampf(shoulder.distance_to(hand_at), absf(upper_length - fore_length) + 0.002, upper_length + fore_length - 0.002)
		shoulder = hand_at - direction * reach
		var projection := (upper_length * upper_length - fore_length * fore_length + reach * reach) / (2.0 * reach)
		var bend := (pole - shoulder).slide(direction).normalized()
		var elbow_at := shoulder + direction * projection + bend * sqrt(maxf(0.0, upper_length * upper_length - projection * projection))
		var upper_rest_direction := arm_rest.origin.direction_to(elbow_rest.origin)
		var upper_basis := Basis(Quaternion(upper_rest_direction, shoulder.direction_to(elbow_at))) * arm_rest.basis
		var fore_rest_direction := elbow_rest.origin.direction_to(wrist_rest.origin)
		var hand_delta := hand_basis * wrist_rest.basis.inverse()
		var fore_basis := Basis(Quaternion(hand_delta * fore_rest_direction, elbow_at.direction_to(hand_at))) * hand_delta * elbow_rest.basis
		var shoulder_rest := arm.get_bone_global_rest(shoulder_bone)
		arm.set_bone_global_pose(shoulder_bone, Transform3D(upper_basis * arm_rest.basis.inverse() * shoulder_rest.basis,
			shoulder + upper_basis * (arm_rest.affine_inverse() * shoulder_rest.origin)))
		arm.set_bone_global_pose(upper, Transform3D(upper_basis, shoulder))
		arm.set_bone_global_pose(elbow, Transform3D(fore_basis, elbow_at))
		arm.set_bone_global_pose(wrist, Transform3D(hand_basis, hand_at))
		for digit in fingers.size():
			for segment in range(3):
				var joint := fingers[digit][segment]
				var rest := arm.get_bone_rest(joint).basis.get_rotation_quaternion()
				var axis := curl_axes[digit][segment]
				if not axis.is_zero_approx():
					var angle := deg_to_rad(digit_curls[digit][segment] * (1.0 - release))
					var spread := Quaternion.IDENTITY
					if digit == 0 and segment == 0:
						var to_local := arm.get_bone_global_rest(joint).basis.inverse()
						var turn := thumb_spread * sign_side
						spread = Quaternion((to_local * palm_rest.basis.z).normalized(), deg_to_rad(turn.x)) \
							* Quaternion((to_local * palm_rest.basis.x).normalized(), deg_to_rad(turn.y))
					arm.set_bone_pose_rotation(joint, rest * spread * Quaternion(axis, angle))


## Empunhadura resolvida pela forma do objeto. A mão é orientada pelo eixo do cabo e pelo lado
## da palma; cada dedo fecha até encostar na superfície, e o antebraço nunca dobra o punho além
## do limite anatômico. Unidades da especificação: metros no espaço do item.
class Held extends Grip:
	static var _cache: Dictionary = {}
	var _parts: Array = []
	## Folga entre a pele e o objeto, em metros.
	const SKIN_GAP := 0.0022
	## A palma é larga e quase plana: precisa de um pouco mais de folga que as pontas.
	const PALM_GAP := 0.0062
	## Flexão máxima (MCP, PIP, DIP) e ritmo relativo de cada articulação ao fechar a mão.
	const LIMITS := Vector3(88, 105, 72)
	const RHYTHM := Vector3(1.0, 1.15, 0.72)
	const WRIST_LIMIT := 28.0
	## Amplitude extra do punho durante golpes e despejos, com o cotovelo parado junto ao corpo.
	const MOTION_WRIST_LIMIT := 62.0

	var shape: Dictionary
	var hand_local: Transform3D
	var finger_forward: Vector3
	var forearm_aim: Vector3
	var solved: Array = []
	var penetration := 0.0
	## Cotovelo de repouso no espaço da visão; fica ancorado enquanto o objeto se move.
	var elbow_home := Vector3.INF
	## Vértices da pele de cada osso da mão, no espaço local do osso.
	var skin_points: Dictionary[int, PackedVector3Array] = {}

	func solve(spec: Dictionary, cache_key := "") -> void:
		shape = spec
		forearm_aim = (spec.arm as Vector3).normalized()
		# Resolver custa centenas de milissegundos; o resultado é o mesmo a cada missão.
		if _cache.has(cache_key):
			var saved: Array = _cache[cache_key]
			hand_local = saved[0]
			finger_forward = saved[1]
			inward = saved[2]
			depth = saved[3]
			anchor = saved[4]
			solved = saved[5]
			_apply_fingers(0.0)
			return
		var right := side == "Right"
		var along := (spec.along as Vector3).normalized()
		var palm := (spec.palm as Vector3).slide(along).normalized()
		# O cabo atravessa a palma na diagonal, como numa empunhadura real.
		var tilt := deg_to_rad(spec.get("tilt", 20.0))
		var level := palm.cross(along) if right else along.cross(palm)
		var forward := along * sin(tilt) + level * cos(tilt)
		var rail := (along - forward * sin(tilt)) / cos(tilt)
		var basis_palm := Basis(forward, rail, forward.cross(rail))
		_collect_skin()
		# Eixos normalizados e bases invertidas uma vez só: a distância é chamada milhões de vezes.
		for part: Array in shape.shape:
			var ready := part.duplicate()
			if ready[0] == "cyl":
				ready[2] = (ready[2] as Vector3).normalized()
			elif ready.size() > 3:
				ready[3] = (ready[3] as Basis).inverse()
			_parts.append(ready)
		var at: Vector3 = spec.at
		# "reach" leva alças finas para a base dos dedos (pegada de gancho ou pinça).
		at -= forward * float(spec.get("reach", 0.0))
		var wrist_offset := basis_palm * (palm_rest.basis.inverse() * (wrist_rest.origin - palm_rest.origin)) * SCALE
		var hand_basis := basis_palm * palm_to_wrist
		# Aproxima a palma vindo de fora até a primeira pele encostar.
		var reach_points := PackedVector3Array()
		for point: Vector3 in skin_points[wrist]:
			reach_points.append(at + wrist_offset + hand_basis * point * SCALE)
		var distance := 0.2
		while distance > 0.0 and _clearance(reach_points, -palm * (distance - 0.001)) > PALM_GAP:
			distance -= 0.001
		finger_forward = forward
		# A base do polegar pertence à palma: se ela afundar, a mão inteira recua e fecha de novo.
		for attempt in 3:
			var center := at - palm * distance
			# Contato e normal da palma no espaço do item (usados também pelas verificações).
			inward = palm
			depth = distance
			anchor = at
			hand_local = Transform3D(hand_basis, (center + wrist_offset) / SCALE)
			penetration = 0.0
			solved.clear()
			for digit in fingers.size():
				solved.append(_solve_thumb() if digit == 0 else _close_finger(digit))
			if penetration <= 0.001:
				break
			distance += penetration + 0.001
		_apply_fingers(0.0)
		if not cache_key.is_empty():
			_cache[cache_key] = [hand_local, finger_forward, inward, depth, anchor, solved.duplicate(true)]

	func _collect_skin() -> void:
		var mesh := arm.get_child(0) as MeshInstance3D
		for surface in mesh.mesh.get_surface_count():
			var arrays := mesh.mesh.surface_get_arrays(surface)
			var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
			var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
			var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
			var used := PackedByteArray()
			used.resize(vertices.size())
			for index in indices:
				used[index] = 1
			var influences := bones.size() / vertices.size()
			for vertex in vertices.size():
				if used[vertex] == 0:
					continue
				var best := vertex * influences
				for i in range(vertex * influences + 1, (vertex + 1) * influences):
					if weights[i] > weights[best]:
						best = i
				var bone_name := mesh.skin.get_bind_name(bones[best])
				var bone := arm.find_bone(bone_name) if not bone_name.is_empty() else mesh.skin.get_bind_bone(bones[best])
				var points: PackedVector3Array = skin_points.get(bone, PackedVector3Array())
				points.append(mesh.skin.get_bind_pose(bones[best]) * vertices[vertex])
				skin_points[bone] = points

	## Menor distância entre os pontos (deslocados por `shift`) e o objeto.
	func _clearance(points: PackedVector3Array, shift := Vector3.ZERO) -> float:
		var best := INF
		for point in points:
			best = minf(best, _surface(point + shift))
		return best

	## Distância com sinal até o cabo (negativa dentro dele). "cyl": centro, eixo, raio, meio
	## comprimento. "box": centro, meias medidas, base opcional.
	func _surface(point: Vector3) -> float:
		var best := INF
		for part: Array in _parts:
			var d := 0.0
			if part[0] == "cyl":
				var axis: Vector3 = part[2]
				var offset := point - (part[1] as Vector3)
				var t := offset.dot(axis)
				var q := Vector2((offset - axis * t).length() - float(part[3]), absf(t) - float(part[4]))
				d = q.max(Vector2.ZERO).length() + minf(maxf(q.x, q.y), 0.0)
			else:
				var local := point - (part[1] as Vector3)
				if part.size() > 3:
					local = (part[3] as Basis) * local
				var q := local.abs() - (part[2] as Vector3)
				d = q.max(Vector3.ZERO).length() + minf(maxf(q.x, maxf(q.y, q.z)), 0.0)
			best = minf(best, d)
		return best

	## Transforms (rig) das três falanges de um dedo para as flexões dadas.
	func _chain(digit: int, angles: Vector3, spread: Vector3) -> Array[Transform3D]:
		var chain: Array[Transform3D] = []
		var root := arm.get_bone_parent(fingers[digit][0])
		var current := hand_local
		if root != wrist:
			current *= wrist_rest.affine_inverse() * arm.get_bone_global_rest(root)
		for segment in range(3):
			var joint := fingers[digit][segment]
			current *= Transform3D(Basis(_joint_rotation(digit, segment, angles[segment], spread)),
				arm.get_bone_rest(joint).origin)
			chain.append(current)
		return chain

	func _tip(digit: int, chain: Array[Transform3D]) -> Vector3:
		var tip := arm.find_bone(PREFIX + side + "Hand" + DIGITS[digit] + "4")
		return chain[2] * arm.get_bone_rest(tip).origin * SCALE

	## Quanto a pele da falange entra no objeto (0 se não encosta).
	func _sink(digit: int, segment: int, chain: Array[Transform3D], stride := 1) -> float:
		var points: PackedVector3Array = skin_points.get(fingers[digit][segment], PackedVector3Array())
		var bone := chain[segment]
		var worst := 0.0
		var to_item := Transform3D(bone.basis * SCALE, bone.origin * SCALE)
		for i in range(0, points.size(), stride):
			worst = maxf(worst, SKIN_GAP - _surface(to_item * points[i]))
		return worst

	func _joint_rotation(digit: int, segment: int, angle: float, spread: Vector3) -> Quaternion:
		var joint := fingers[digit][segment]
		var rest := arm.get_bone_rest(joint).basis.get_rotation_quaternion()
		var axis := curl_axes[digit][segment]
		var turn := Quaternion.IDENTITY
		if digit == 0 and segment == 0:
			var to_local := arm.get_bone_global_rest(joint).basis.inverse()
			turn = Quaternion((to_local * palm_rest.basis.z).normalized(), deg_to_rad(spread.x)) \
				* Quaternion((to_local * palm_rest.basis.x).normalized(), deg_to_rad(spread.y)) \
				* Quaternion(arm.get_bone_rest(fingers[digit][1]).origin.normalized(), deg_to_rad(spread.z))
		return rest * turn * Quaternion(axis, deg_to_rad(angle))

	func _close_finger(digit: int) -> Array:
		# Parte levemente aberta caso a articulação reta já toque o objeto.
		var angles := Vector3.ZERO
		while angles.x > -30.0:
			var open := _chain(digit, angles, Vector3.ZERO)
			if _sink(digit, 0, open) + _sink(digit, 1, open) + _sink(digit, 2, open) <= 0.0:
				break
			angles.x -= 3.0
		var frozen := 0
		var relaxed: float = shape.get("close", 1.0)
		for step in range(40):
			var next := angles
			for segment in range(frozen, 3):
				next[segment] = minf(angles[segment] + 3.0 * RHYTHM[segment], LIMITS[segment] * relaxed)
			if next.is_equal_approx(angles):
				break
			var chain := _chain(digit, next, Vector3.ZERO)
			var hit := -1
			for segment in range(2, -1, -1):
				if _sink(digit, segment, chain) > 0.0:
					hit = segment
					break
			if hit < 0:
				angles = next
				continue
			# A falange que encostou trava; as mais distantes continuam fechando ao redor.
			frozen = maxi(frozen, hit + 1)
			if frozen >= 3:
				break
		var closed := _chain(digit, angles, Vector3.ZERO)
		for segment in range(3):
			penetration = maxf(penetration, _sink(digit, segment, closed) - SKIN_GAP)
		return [angles, Vector3.ZERO]

	## Opõe o polegar aos outros dedos, encostando a ponta no ponto pedido sem entrar no objeto.
	func _solve_thumb() -> Array:
		var target: Vector3 = shape.thumb
		# Abertura e rotação da base (carpometacarpal) e flexão das três articulações.
		var low: Array[float] = [-60.0, -65.0, -15.0, -5.0, 0.0, -60.0]
		var high: Array[float] = [80.0, 70.0, 50.0, 65.0, 80.0, 60.0]
		var best: Array[float] = []
		var best_cost := INF
		# Varre a base em grade antes de refinar, para não parar num mínimo local.
		var seeds: Array = []
		for opening: float in [-40.0, 5.0, 50.0]:
			for lift: float in [-40.0, -5.0, 25.0, 50.0]:
				for roll: float in [-35.0, 0.0, 35.0]:
					var seed_values: Array[float] = [opening, lift, 15.0, 22.0, 22.0, roll]
					seeds.append([_thumb_cost(seed_values, target), seeds.size(), seed_values])
		seeds.sort()
		for candidate: Array in seeds.slice(0, 3):
			var values: Array[float] = candidate[2]
			var cost: float = candidate[0]
			var step := 16.0
			while step >= 2.0:
				var moved := false
				for i in values.size():
					for direction: float in [1.0, -1.0]:
						var trial := values.duplicate()
						trial[i] = clampf(trial[i] + direction * step, low[i], high[i])
						var trial_cost := _thumb_cost(trial, target)
						if trial_cost < cost - 0.00001:
							cost = trial_cost
							values = trial
							moved = true
				if not moved:
					step *= 0.5
			if cost < best_cost:
				best_cost = cost
				best = values
		var angles := Vector3(best[2], best[3], best[4])
		var spread := Vector3(best[0], best[1], best[5])
		var chosen := _chain(0, angles, spread)
		for segment in range(3):
			penetration = maxf(penetration, _sink(0, segment, chosen) - SKIN_GAP)
		return [angles, spread]

	func _thumb_cost(values: Array[float], target: Vector3) -> float:
		var chain := _chain(0, Vector3(values[2], values[3], values[4]), Vector3(values[0], values[1], values[5]))
		var tip := _tip(0, chain)
		var sunk := 0.0
		for segment in range(3):
			sunk = maxf(sunk, _sink(0, segment, chain, 5))
		var effort := (absf(values[0]) + absf(values[1]) + absf(values[5]) * 0.5 + values[3] * 0.4 + values[4] * 0.6) * 0.00004
		# "ceiling" mantém o polegar longe de partes acima da pegada (ex.: a chama do isqueiro).
		var above := 0.0
		for point: Vector3 in [chain[1].origin * SCALE, chain[2].origin * SCALE, tip]:
			above = maxf(above, point.y - float(shape.get("ceiling", INF)))
		return above * 9.0 + tip.distance_to(target) + sunk * 40.0 + effort

	func _apply_fingers(release: float) -> void:
		for digit in fingers.size():
			var angles: Vector3 = solved[digit][0]
			var spread: Vector3 = solved[digit][1]
			for segment in range(3):
				arm.set_bone_pose_rotation(fingers[digit][segment],
					_joint_rotation(digit, segment, angles[segment] * (1.0 - release), spread))

	func pose(view: Node3D, release := 0.0) -> void:
		var item := arm.get_parent_node_3d()
		var into_view := view.global_basis.inverse() * item.global_basis
		var aim := (into_view.inverse() * forearm_aim).normalized()
		var forward := finger_forward.normalized()
		# O antebraço segue a mão, desviando em direção ao corpo só até o limite do punho.
		var hand_at := hand_local.origin
		var hand_basis := hand_local.basis
		var upper_length := arm_rest.origin.distance_to(elbow_rest.origin)
		var fore_length := elbow_rest.origin.distance_to(wrist_rest.origin)
		if not elbow_home.is_finite():
			# Primeira pose, com o objeto em repouso.
			var rest_fore := _bend_toward(forward, aim, float(shape.get("wrist", WRIST_LIMIT)))
			elbow_home = view.to_local(arm.to_global(hand_at - rest_fore * fore_length))
		var from_elbow := arm.to_local(view.to_global(elbow_home)).direction_to(hand_at)
		# O antebraço vai do cotovelo ao punho; a dobra nunca passa do limite da articulação.
		var fore := _bend_toward(forward, from_elbow, MOTION_WRIST_LIMIT)
		var elbow_at := hand_at - fore * fore_length
		var side_sign := 1.0 if side == "Right" else -1.0
		var body := arm.to_local(view.to_global(Vector3(side_sign * 0.34, -0.62, 0.12)))
		var shoulder := elbow_at + elbow_at.direction_to(body) * upper_length
		var fore_rest_direction := elbow_rest.origin.direction_to(wrist_rest.origin)
		var hand_delta := hand_basis * wrist_rest.basis.inverse()
		var fore_delta := Basis(Quaternion(hand_delta * fore_rest_direction, fore)) * hand_delta
		var upper_rest_direction := arm_rest.origin.direction_to(elbow_rest.origin)
		var upper_delta := Basis(Quaternion(fore_delta * upper_rest_direction, shoulder.direction_to(elbow_at))) * fore_delta
		var upper_basis := upper_delta * arm_rest.basis
		var shoulder_rest := arm.get_bone_global_rest(shoulder_bone)
		arm.set_bone_global_pose(shoulder_bone, Transform3D(upper_delta * shoulder_rest.basis,
			shoulder + upper_basis * (arm_rest.affine_inverse() * shoulder_rest.origin)))
		arm.set_bone_global_pose(upper, Transform3D(upper_basis, shoulder))
		arm.set_bone_global_pose(elbow, Transform3D(fore_delta * elbow_rest.basis, elbow_at))
		arm.set_bone_global_pose(wrist, Transform3D(hand_basis, hand_at))
		_apply_fingers(release)

	func _bend_toward(from: Vector3, to: Vector3, limit: float) -> Vector3:
		var angle := from.angle_to(to)
		return from.slerp(to, minf(1.0, deg_to_rad(limit) / maxf(angle, 0.001))).normalized()


var _model: Node3D
var _source: Skeleton3D
var _arm_meshes: Dictionary[String, ArrayMesh] = {}
var _skin: Skin


func load_character(asset: String) -> bool:
	if asset.is_empty():
		return false
	_model = HERO.load_model(asset)
	if _model == null:
		return false
	_source = _model.find_child("Skeleton3D", true, false) as Skeleton3D
	if _source == null or _source.find_bone(PREFIX + "RightHandMiddle4") < 0 or _source.find_bone(PREFIX + "LeftHandMiddle4") < 0:
		return false
	var mesh := _source.find_children("*", "MeshInstance3D", false, false)
	if mesh.is_empty():
		return false
	var skinned := mesh[0] as MeshInstance3D
	_skin = skinned.skin
	if _skin == null:
		return false
	for side: String in ["Left", "Right"]:
		var arm_mesh := _isolate_arm(skinned, side)
		if arm_mesh.get_surface_count() == 0:
			return false
		_arm_meshes[side] = arm_mesh
	return true


func mount(parent: Node3D, side: String, contact: Vector3, normal: Vector3, rail: Vector3,
		clearance: float, curl: Vector3) -> Grip:
	return Grip.new(_add_arm(parent, side), side, contact, normal, rail, clearance, curl)


func mount_held(parent: Node3D, side: String, spec: Dictionary, cache_key := "") -> Held:
	var grip := Held.new(_add_arm(parent, side), side, Vector3.ZERO, Vector3.DOWN, Vector3.RIGHT, 0.0, Vector3.ZERO)
	grip.solve(spec, cache_key)
	return grip


func _add_arm(parent: Node3D, side: String) -> Skeleton3D:
	var rig := Skeleton3D.new()
	rig.name = side + "Arm"
	rig.scale = Vector3.ONE * SCALE
	for bone in range(_source.get_bone_count()):
		rig.add_bone(_source.get_bone_name(bone))
		rig.set_bone_parent(bone, _source.get_bone_parent(bone))
		rig.set_bone_rest(bone, _source.get_bone_rest(bone))
	rig.reset_bone_poses()
	var skin_mesh := MeshInstance3D.new()
	skin_mesh.mesh = _arm_meshes[side]
	skin_mesh.skin = _skin
	skin_mesh.skeleton = NodePath("..")
	skin_mesh.layers = 2
	skin_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rig.add_child(skin_mesh)
	parent.add_child(rig)
	return rig


func release_source() -> void:
	if is_instance_valid(_model):
		_model.free()
	_model = null
	_source = null


func _isolate_arm(source: MeshInstance3D, side: String) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	var allowed := PackedByteArray()
	allowed.resize(_skin.get_bind_count())
	for bind in allowed.size():
		var name := String(_skin.get_bind_name(bind))
		if name.is_empty() and _skin.get_bind_bone(bind) >= 0:
			name = _source.get_bone_name(_skin.get_bind_bone(bind))
		allowed[bind] = int(name == PREFIX + side + "Arm" or name == PREFIX + side + "ForeArm" or name.begins_with(PREFIX + side + "Hand"))
	for surface in range(source.mesh.get_surface_count()):
		var arrays := source.mesh.surface_get_arrays(surface)
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
		var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
		var triangles: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		var accepted := PackedByteArray()
		accepted.resize(vertices.size())
		var influences := bones.size() / vertices.size()
		for vertex in vertices.size():
			var weight := 0.0
			for influence in influences:
				var i := vertex * influences + influence
				weight += weights[i] * allowed[bones[i]]
			accepted[vertex] = int(weight > 0.58)
			if accepted[vertex] != 0:
				for influence in influences:
					var i := vertex * influences + influence
					weights[i] = weights[i] / weight if allowed[bones[i]] != 0 else 0.0
		var arm_indices := PackedInt32Array()
		for t in range(0, triangles.size(), 3):
			var a := triangles[t]
			var b := triangles[t + 1]
			var c := triangles[t + 2]
			if accepted[a] and accepted[b] and accepted[c]:
				arm_indices.append(a)
				arm_indices.append(b)
				arm_indices.append(c)
		if arm_indices.is_empty():
			continue
		arrays[Mesh.ARRAY_INDEX] = arm_indices
		arrays[Mesh.ARRAY_WEIGHTS] = weights
		var flags := Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if influences == 8 else 0
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, flags)
		mesh.surface_set_material(mesh.get_surface_count() - 1, source.get_active_material(surface))
	return mesh
