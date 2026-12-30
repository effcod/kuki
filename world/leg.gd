class_name Leg
extends RefCounted
## Jedna noha čtyřnohého zvířete: kde stojí tlapka a jak se podle ní ohne kyčel, koleno a kotník.

const STEP_SECONDS := 0.24
const UPPER := 0
const LOWER := 1
const PAW := 2

## front_l, front_r, back_l, back_r a jméno zvednuté paty v póze.
var name: StringName
var tip_name: StringName
var is_front: bool
## Kde v kroku tahle noha je proti ostatním, při chůzi a v běhu.
var walk_offset: float
var run_offset: float
## Místo pod kotníkem, když model stojí bez pózy, a délka od kyčle k zemi.
var home: Vector3
var length: float

## Tlapka v metrech na mapě: x a z, y je výška nad zemí. Dokud stojí, nemění se.
var at: Vector3
var yaw: float = 0.0
## O kolik radiánů je zvednutá pata.
var tip: float = 0.0
var is_lifted: bool = false
var air: float = 0.4
## Nestojí, jde rovnou za pózou. slack je, o kolik je od ní ještě daleko.
var is_free: bool = false
var slack: Vector3

var _skeleton: Skeleton3D
var _bones: PackedInt32Array = []
var _rest: Array[Transform3D] = []
## Kost, na které noha visí, a jak se proti stavu bez pózy posunula.
var _parent: int
var _to_parent: Transform3D
var _moved: Transform3D
var _most_turn: float
var _upper: float
var _lower: float
var _knee_side: float
var _toe: Vector3
## Kam zvednutá tlapka míří.
var _goal: Vector3
var _from_height: float
var _arc: float
var _from_tip: float
var _step: float = 0.0


## to_toe je vzdálenost špičky od kotníku, kolem ní se zvedá pata.
func _init(skeleton: Skeleton3D, leg: StringName, offsets: Vector2, to_toe: float) -> void:
	_skeleton = skeleton
	name = leg
	tip_name = "tip_" + leg
	is_front = leg.begins_with("front")
	walk_offset = offsets.x
	run_offset = offsets.y
	_knee_side = -1.0 if is_front else 1.0
	_toe = Vector3(0, 0, to_toe)
	var parts := leg.split("_")
	for part: String in ["upper", "lower", "paw"]:
		var bone := skeleton.find_bone("%s_%s_%s" % [parts[0], part, parts[1]])
		_bones.append(bone)
		_rest.append(skeleton.get_bone_global_rest(bone))
	_parent = skeleton.get_bone_parent(_bones[UPPER])
	_to_parent = skeleton.get_bone_global_rest(_parent).affine_inverse()
	_upper = _rest[UPPER].origin.distance_to(_rest[LOWER].origin)
	_lower = _rest[LOWER].origin.distance_to(_rest[PAW].origin)
	home = _rest[PAW].origin * Vector3(1, 0, 1)
	length = _rest[UPPER].origin.y


## Zvedne tlapku k dalšímu kroku. span je díl celého cyklu chůze, po který bude ve vzduchu.
func lift(span: float = 0.4) -> void:
	is_lifted = true
	air = span
	_step = 0.0
	_from_height = at.y
	_arc = 0.0
	_from_tip = tip


## Posune zvednutou tlapku o díl kroku k cíli. Cíl se může hýbat, tlapka na něm přesto skončí.
func swing(share: float, to: Vector3, to_yaw: float, height: float, heel: float) -> void:
	var before := smoothstep(0.0, 1.0, _step)
	_step = minf(1.0, _step + share)
	var way := smoothstep(0.0, 1.0, _step)
	var part := (way - before) / maxf(1.0 - before, 0.0001)
	_goal = to
	at = at.lerp(to, part)
	_arc = lerpf(_arc, height, minf(1.0, share * 3.0))
	at.y = _from_height * (1.0 - way) + _arc * sin(_step * PI)
	yaw = lerp_angle(yaw, to_yaw, part)
	tip = lerpf(_from_tip, 0.0, way) + heel * sin(_step * PI) * (1.0 - _step)
	is_lifted = _step < 1.0


## Podívá se, kam ohnuté tělo kyčel posunulo. Volá se jednou za snímek, je to drahé.
func find_hip() -> void:
	_moved = _skeleton.get_bone_global_pose(_parent) * _to_parent


## Tělo se o kus snížilo i s kyčlí.
func lower_hip(by: float) -> void:
	_moved.origin.y -= by


## O kolik se musí tělo snížit, aby noha dosáhla na zem. Před došlapem už se snižuje předem,
## jinak by sebou trhlo. to_model převádí místa na mapě na místa v modelu.
func missing(to_model: Transform3D, ankle_there: Vector3) -> float:
	if is_free or not is_lifted:
		return _missing_to(ankle_there) * (1.0 - smoothstep(0.05, 0.4, at.y))
	var goal := to_model * _goal + Vector3(0, _rest[PAW].origin.y, 0)
	return maxf(
		_missing_to(ankle_there) * (1.0 - smoothstep(0.0, 0.4, _step)),
		_missing_to(goal) * smoothstep(0.2, 0.95, _step)
	)


func _missing_to(ankle_there: Vector3) -> float:
	var hip := _moved * _rest[UPPER].origin
	var longest := (_upper + _lower) * 0.97
	var aside := Vector2(ankle_there.x - hip.x, ankle_there.z - hip.z).length()
	return maxf(0.0, hip.y - ankle_there.y - sqrt(maxf(0.0, longest * longest - aside * aside)))


## Kotník v osách modelu pro tlapku stojící v place, když je pata zvednutá o tip.
func ankle(place: Vector3, turn: Basis) -> Vector3:
	var up := Vector3(0, _rest[PAW].origin.y, 0)
	return place + Basis(Vector3.UP, turn.get_euler().y) * _toe + turn * (up - _toe)


## Postaví kotník na místo a tlapku natočí podle turn. Volá se až po ohnutí těla.
## Žádný kloub se neotočí víc než o most_turn, jinak by složená noha při vstávání cukla.
func reach(place: Vector3, turn: Basis, most_turn: float) -> void:
	_most_turn = most_turn
	var hip := _moved * _rest[UPPER].origin
	var way := place - hip
	var far := maxf(_soft(way.length()), absf(_upper - _lower) * 1.02 + 0.05)
	var aim := way.normalized()
	# Koleno se ohýbá na stejnou stranu jako vestoje, ať noha míří kamkoli.
	var rest_aim := (_rest[PAW].origin - _rest[UPPER].origin).normalized()
	var bent := Vector3(0, 0, _knee_side).slide(rest_aim).normalized()
	bent = Quaternion(_moved.basis * rest_aim, aim) * (_moved.basis * bent)
	var along := (_upper * _upper + far * far - _lower * _lower) / (2.0 * _upper * far)
	var knee := hip + _upper * (aim * along + bent * sqrt(maxf(0.0, 1.0 - along * along)))
	var hinge := aim.cross(bent) * -_knee_side
	var parent := _moved.basis * _to_parent.basis.inverse()
	parent = _point(UPPER, parent, knee - hip, hinge)
	parent = _point(LOWER, parent, hip + aim * far - knee, hinge)
	_set_rotation(PAW, parent, turn * _rest[PAW].basis)


## Skoro natažená noha se dotahuje pomaleji. Úplně rovná by při dopadu cukla kolenem.
func _soft(far: float) -> float:
	var from := (_upper + _lower) * 0.95
	var rest := (_upper + _lower) * 0.997 - from
	return far if far < from else from + rest * (1.0 - exp((from - far) / rest))


## Kde je špička tlapky v osách modelu.
func toe() -> Vector3:
	return _paw_point(home + _toe)


## Kde se tlapka dotýká země, v osách modelu.
func sole() -> Vector3:
	return _paw_point(home)


func _paw_point(place: Vector3) -> Vector3:
	return _skeleton.get_bone_global_pose(_bones[PAW]) * (_rest[PAW].affine_inverse() * place)


## Natočí kost tak, aby mířila po way. hinge je osa kloubu. Vrátí natočení kosti v osách modelu.
func _point(part: int, parent: Basis, way: Vector3, hinge: Vector3) -> Basis:
	var rest_way := (_rest[part + 1].origin - _rest[part].origin).normalized()
	var rest_hinge := Vector3.RIGHT.slide(rest_way).normalized()
	var before := Basis(rest_way, rest_hinge, rest_way.cross(rest_hinge))
	var aim := way.normalized()
	var after := Basis(aim, hinge, aim.cross(hinge))
	return _set_rotation(part, parent, after * before.inverse() * _rest[part].basis)


func _set_rotation(part: int, parent: Basis, wanted: Basis) -> Basis:
	var own := (parent.inverse() * wanted).orthonormalized().get_rotation_quaternion()
	var before := _skeleton.get_bone_pose_rotation(_bones[part])
	var angle := before.angle_to(own)
	if angle > _most_turn:
		own = before.slerp(own, _most_turn / angle)
	_skeleton.set_bone_pose_rotation(_bones[part], own)
	return parent * Basis(own)
