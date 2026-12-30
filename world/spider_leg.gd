class_name SpiderLeg
extends RefCounted
## Jedna noha pavouka: kde stojí a jak se podle toho ohnou její tři články.

const PARTS: Array[String] = ["upper", "lower", "foot"]

## 1.0 levá, -1.0 pravá, a pořadí zepředu, 0 až 3.
var side: float
var row: int
## Kde v kroku je proti ostatním. Sousední nohy se střídají.
var offset: float
## Kde špička stojí, když pavouk stojí v klidu, v osách modelu.
var home: Vector3

## Špička v metrech na podkladu, y je výška nad ním. Dokud noha stojí, nemění se.
var at: Vector3
var is_lifted: bool = false

var _skeleton: Skeleton3D
var _bones: PackedInt32Array = []
var _rest: Array[Transform3D] = []
var _to_body: Transform3D
var _body: int
var _tip: Vector3
var _upper: float
var _lower: float
## Kam z kyčle noha v klidu míří, rovina nohy a co zbývá od kotníku ke špičce.
var _heading: float
var _step: float = 0.0
var _from: Vector3


func _init(skeleton: Skeleton3D, number: int, is_left: bool) -> void:
	_skeleton = skeleton
	side = 1.0 if is_left else -1.0
	row = number
	offset = (0.5 if (number % 2 == 0) == is_left else 0.0) + 0.05 * number
	for part in PARTS:
		var bone := skeleton.find_bone("leg%d_%s_%s" % [number + 1, part, "l" if is_left else "r"])
		_bones.append(bone)
		_rest.append(skeleton.get_bone_global_rest(bone))
	_body = skeleton.get_bone_parent(_bones[0])
	_to_body = skeleton.get_bone_global_rest(_body).affine_inverse()
	_upper = _rest[0].origin.distance_to(_rest[1].origin)
	_lower = _rest[1].origin.distance_to(_rest[2].origin)
	# Osa y kosti míří k jejímu konci. Poslední článek končí kousek nad zemí.
	var foot := _rest[2]
	_tip = foot.origin + foot.basis.y.normalized() * (foot.origin.y / -foot.basis.y.normalized().y)
	home = Vector3(_tip.x, 0, _tip.z)
	var way := _tip - _rest[0].origin
	_heading = atan2(way.x, way.z)


## Postaví nohu rovnou na místo, bez kroku.
func put(place: Vector3) -> void:
	at = place
	is_lifted = false


func lift() -> void:
	is_lifted = true
	_step = 0.0
	_from = at


## Posune zvednutou nohu o díl kroku k cíli. Cíl se smí hýbat, noha na něm přesto skončí.
func swing(share: float, to: Vector3, height: float) -> void:
	_step = minf(1.0, _step + share)
	at = _from.lerp(to, smoothstep(0.0, 1.0, _step))
	at.y += height * sin(_step * PI)
	is_lifted = _step < 1.0


## Ohne články tak, aby špička byla v place (osy modelu). Koleno zůstává nahoře.
func reach(place: Vector3) -> void:
	var moved := _skeleton.get_bone_global_pose(_body) * _to_body
	var hip := moved * _rest[0].origin
	var way := place - hip
	var turn := Basis(Vector3.UP, atan2(way.x, way.z) - _heading)
	# Poslední článek drží sklon jako v klidu, jen se natočí s nohou.
	var ankle := place + turn * (_rest[2].origin - _tip)
	var aim := (ankle - hip).normalized()
	var far := clampf(ankle.distance_to(hip), absf(_upper - _lower) + 0.02, _reaches())
	var up := moved.basis.y.slide(aim).normalized()
	var along := (_upper * _upper + far * far - _lower * _lower) / (2.0 * _upper * far)
	var knee := hip + _upper * (aim * along + up * sqrt(maxf(0.0, 1.0 - along * along)))
	ankle = hip + aim * far
	var hinge := up.cross(aim).normalized()
	var parent := moved.basis * _to_body.basis.inverse()
	parent = _point(0, parent, knee - hip, hinge)
	parent = _point(1, parent, ankle - knee, hinge)
	_point(2, parent, place - ankle, hinge)


## Kde špička po ohnutí opravdu je, v osách modelu.
func tip() -> Vector3:
	return _skeleton.get_bone_global_pose(_bones[2]) * (_rest[2].affine_inverse() * _tip)


func _reaches() -> float:
	return (_upper + _lower) * 0.995


## Natočí článek, aby mířil po way. hinge je osa všech tří kloubů. Vrátí natočení v osách modelu.
func _point(part: int, parent: Basis, way: Vector3, hinge: Vector3) -> Basis:
	var end := _tip if part == 2 else _rest[part + 1].origin
	var side_on := Vector3.UP.cross(_tip - _rest[0].origin).normalized()
	var before := _frame(end - _rest[part].origin, side_on)
	var wanted := _frame(way, hinge) * before.inverse() * _rest[part].basis
	var own := (parent.inverse() * wanted).orthonormalized().get_rotation_quaternion()
	_skeleton.set_bone_pose_rotation(_bones[part], own)
	return parent * Basis(own)


static func _frame(way: Vector3, hinge: Vector3) -> Basis:
	var aim := way.normalized()
	var axis := hinge.slide(aim).normalized()
	return Basis(aim, axis, aim.cross(axis))
