class_name BodyShape
extends RefCounted
## Tvar postavy v póze, ve které zrovna je: všechny vrcholy modelu ve světě a kost, na které visí.
## Testy podle něj poznají, co do čeho zajíždí.

## Jak jemně se dělí obrys pro hledání průniků: výška v metrech a úhel v radiánech.
const SLICE := 0.08
const WEDGE := 0.2

static var _meshes: Dictionary[Mesh, Array] = {}

var places := PackedVector3Array()
var bones: Array[StringName] = []

## Převod ze světa do os postavy, svislá osa jde jejím středem.
var _to_body: Transform3D
var _outline: Dictionary[Vector2i, float] = {}


func _init(body: ModelBody) -> void:
	var node: MeshInstance3D = body._model.find_children("*", "MeshInstance3D", true, false)[0]
	if not _meshes.has(node.mesh):
		_meshes[node.mesh] = node.mesh.surface_get_arrays(0)
	var points: PackedVector3Array = _meshes[node.mesh][Mesh.ARRAY_VERTEX]
	var holders: PackedInt32Array = _meshes[node.mesh][Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = _meshes[node.mesh][Mesh.ARRAY_WEIGHTS]
	var names: Array[StringName] = []
	var moves: Array[Transform3D] = []
	for i in node.skin.get_bind_count():
		names.append(node.skin.get_bind_name(i))
		var bone := body._skeleton.find_bone(names[i])
		moves.append(body._skeleton.get_bone_global_pose(bone) * node.skin.get_bind_pose(i))
	var standing := body.transform * body._tilted.transform
	_to_body = standing.affine_inverse()
	var to_world := standing * body._model.transform
	for i in points.size():
		var place := Vector3.ZERO
		var heaviest := i * 4
		for k in range(i * 4, i * 4 + 4):
			place += moves[holders[k]] * points[i] * weights[k]
			if weights[k] > weights[heaviest]:
				heaviest = k
		places.append(to_world * place)
		bones.append(names[holders[heaviest]])


## Nejnižší místo části těla. Bez jmen kostí celého.
func lowest(parts: Array[StringName] = []) -> float:
	var low := INF
	for i in places.size():
		if parts.is_empty() or parts.has(bones[i]):
			low = minf(low, places[i].y)
	return low


## Jak hluboko zajíždí jiná postava do téhle, v metrech pro každou její kost.
## Počítá od svislé osy k obrysu, prohlubně tedy bere, jako by byly plné.
func depth_of(other: BodyShape) -> Dictionary[StringName, float]:
	if _outline.is_empty():
		for place in places:
			var inside := _to_body * place
			var key := _key(inside)
			var edge: float = _outline.get(key, 0.0)
			_outline[key] = maxf(edge, Vector2(inside.x, inside.z).length())
	var deepest: Dictionary[StringName, float] = {}
	for i in other.places.size():
		var inside := _to_body * other.places[i]
		var edge: float = _outline.get(_key(inside), 0.0)
		var depth := edge - Vector2(inside.x, inside.z).length()
		var most: float = deepest.get(other.bones[i], 0.0)
		if depth > most:
			deepest[other.bones[i]] = depth
	return deepest


func _key(inside: Vector3) -> Vector2i:
	return Vector2i(floori(inside.y / SLICE), floori(atan2(inside.x, inside.z) / WEDGE))


## Jaký díl části těla zakrývá jiná postava kameře hry. Bere jen vrcholy, které jsou před zakrytými.
func share_hidden_by(other: BodyShape, parts: Array[StringName], by: Array[StringName]) -> float:
	var to_camera := FollowCamera.OFFSET.normalized()
	var up := to_camera.cross(Vector3.RIGHT)
	var nearest: Dictionary[Vector2i, float] = {}
	for i in other.places.size():
		if by.has(other.bones[i]):
			var place := other.places[i]
			var key := Vector2i((Vector2(place.x, place.dot(up)) / SLICE).round())
			var before: float = nearest.get(key, -INF)
			nearest[key] = maxf(before, place.dot(to_camera))
	var all := 0
	var hidden := 0
	for i in places.size():
		if parts.has(bones[i]):
			all += 1
			var key := Vector2i((Vector2(places[i].x, places[i].dot(up)) / SLICE).round())
			var near: float = nearest.get(key, -INF)
			hidden += 1 if near > places[i].dot(to_camera) else 0
	return float(hidden) / all
