class_name Hiding
extends RefCounted
## Cesta jednoho kuřátka do díry v křoví a zpátky. V core/ přitom stojí pořád vedle křoví,
## posouvá se jen jeho tělo. Zepředu vběhne dírou, odjinud proleze listím.

const SPEED := 6.5
## Kde je vstup do díry a kde se v ní kuřátko krčí, měřeno od obrázku křoví. Níž je pod zemí.
const MOUTH := Vector3(0, 0, 0.6)
## Kdo leze listím, drží se od středu nejvýš takhle daleko a takhle hluboko za obrázkem,
## jinak by z něj čouhala hlava.
const BEHIND := Vector2(1.9, 1.3)
const SINKS_WITHIN := 0.9
## O tolik se kuřátko mezi dvěma snímky samo nepohne, to už se objevilo jinde.
const JUMPED := 1.0

## Kde ve 3D tělo je, co předvádí a kam se dívá.
var place: Vector3
var action: StringName = &"walk"
## Co dělá v díře: kouká ven, nebo spí.
var inside_action: StringName = &"peek"
var facing: Vector2 = Vector2.DOWN
## Jaký díl cesty do díry už má za sebou.
var share: float = 0.0
## Kde nad křovím má být bublina.
var bubble: Vector3
var is_wanted: bool = true

var _bush: Vector3
var _inside: Vector3
var _is_behind: bool
var _passed: float = 0.0
var _last: Vector2


func _init(at: Vector2, bush: Thicket, inside: Vector3) -> void:
	_bush = bush.position
	_inside = bush.position + inside
	bubble = bush.top()
	_is_behind = at.y < bush.position.z
	_last = at
	place = Vector3(at.x, 0, at.y)


func is_inside() -> bool:
	return share >= 1.0


## at je místo, kde kuřátko stojí doopravdy. Vrátí false, když už je zase tam.
func move(at: Vector2, delta: float) -> bool:
	if at.distance_to(_last) > JUMPED:
		return false
	_last = at
	var by := _bush + MOUTH
	if _is_behind:
		by.x = _bush.x + clampf(at.x - _bush.x, -BEHIND.x, BEHIND.x)
		by.z = minf(at.y, _bush.z - BEHIND.y)
	var way := PackedVector3Array(
		[Vector3(at.x, 0, at.y), Vector3(by.x, 0, by.z), Vector3(_inside.x, 0, _inside.z)]
	)
	var length := 0.0
	for i in range(1, way.size()):
		length += way[i].distance_to(way[i - 1])
	_passed = clampf(_passed + SPEED * delta * (1.0 if is_wanted else -1.0), 0.0, length)
	share = _passed / length
	var before := place
	place = _along(way, _passed)
	place.y = _inside.y * smoothstep(SINKS_WITHIN, 0.0, length - _passed)
	var step := Vector2(place.x - before.x, place.z - before.z)
	action = inside_action if is_inside() else &"walk"
	if is_inside():
		facing = Vector2.DOWN
	elif step.length() > 0.001:
		facing = step.normalized()
	return is_wanted or _passed > 0.0


static func _along(way: PackedVector3Array, distance: float) -> Vector3:
	for i in range(1, way.size()):
		var part := way[i].distance_to(way[i - 1])
		if distance < part:
			return way[i - 1].move_toward(way[i], distance)
		distance -= part
	return way[-1]
