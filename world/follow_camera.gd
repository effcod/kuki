class_name FollowCamera
extends Camera3D
## Kamera plynule sleduje kuřátko a nedívá se zbytečně daleko za okraj louky.

const OFFSET := Vector3(0, 8.4, 7.6)
const SPEED := 4.0
const LOOK_HEIGHT := 0.6
## Jak daleko před okrajem mapy se kamera zastaví.
const EDGE := Vector2(5.5, 3.5)
const FIELD := 40.0
## Nejširší obrazovka, se kterou se počítá: telefon 20 : 9.
const WIDEST := 20.0 / 9.0

var limit: Vector2
var _center: Vector3
## Díl běžné vzdálenosti. V úvodu se kamera dívá zblízka.
var _closeness: float = 1.0


func _ready() -> void:
	fov = FIELD
	rotation.x = -atan2(OFFSET.y - LOOK_HEIGHT, OFFSET.z)


func look_over(half_size: Vector2) -> void:
	limit = half_size - EDGE


## Uvidí kamera na mapě téhle velikosti někdy tohle místo na zemi? Jen pro přední půlku mapy,
## na horní okraj obrazovky se neptá.
static func reaches(place: Vector2, half_size: Vector2) -> bool:
	var tilt := atan2(OFFSET.y - LOOK_HEIGHT, OFFSET.z)
	var from_center := place.abs() - (half_size - EDGE)
	# Vzdálenost od kamery k místu, zvlášť podél pohledu a kolmo na něj.
	var along := OFFSET.y * sin(tilt) + (OFFSET.z - from_center.y) * cos(tilt)
	var below := OFFSET.y * cos(tilt) - (OFFSET.z - from_center.y) * sin(tilt)
	var spread := along * tan(deg_to_rad(FIELD) / 2.0)
	return below <= spread and from_center.x <= spread * WIDEST


func jump_to(target: Vector2) -> void:
	_closeness = 1.0
	_center = _limited(target)
	position = _center + OFFSET


func follow(target: Vector2, delta: float) -> void:
	_approach(_limited(target), 1.0, 1.0 - exp(-SPEED * delta))


## Pomalu najede na záběr: místo uprostřed a díl běžné vzdálenosti. Se speed 0.0 je tam hned.
func film(shot: Vector4, speed: float, delta: float) -> void:
	var share := 1.0 - exp(-speed * delta) if speed > 0.0 else 1.0
	_approach(Vector3(shot.x, shot.y - LOOK_HEIGHT * shot.w, shot.z), shot.w, share)


func _approach(center: Vector3, closeness: float, share: float) -> void:
	_center = _center.lerp(center, share)
	_closeness = lerpf(_closeness, closeness, share)
	position = _center + OFFSET * _closeness


func _limited(target: Vector2) -> Vector3:
	var inside := target.clamp(-limit, limit)
	return Vector3(inside.x, 0, inside.y)
