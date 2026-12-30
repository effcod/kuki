class_name HomeWalk
extends RefCounted
## Do domečku i ven dojde kuřátko samo. Hráč jen ukáže směr, po rampě se trefovat nemusí.

const NEAR := 1.1
const CLOSE := 0.12
## Jak přesně musí hráč mířit dovnitř, ven a kdy se kuřátko cestou otočí.
const AIM_IN := 0.6
const AIM_OUT := 0.3
const AIM_BACK := 0.5

var _map: MapData
var _inward: Vector2
## 1 = jde dovnitř, -1 = jde ven, 0 = řídí ho hráč.
var _way: int = 0
var _next: int = 0
## Došlo domů a hráč pořád drží směr dovnitř. Dál jde, až když ho pustí a zmáčkne znovu.
var _is_resting: bool = false


func _init(map: MapData) -> void:
	_map = map
	if map.has_home():
		_inward = map.home_route[1].direction_to(map.home_route[-1])


func stop() -> void:
	_way = 0


func is_walking() -> bool:
	return _way != 0


## Vrátí směr, kterým má kuřátko jít. Mimo domeček je to přesně to, co chce hráč.
func steer(at: Vector2, wanted: Vector2) -> Vector2:
	if not _map.has_home():
		return wanted
	var aim := wanted.normalized().dot(_inward) if wanted.length() >= 0.1 else 0.0
	_is_resting = _is_resting and aim > AIM_IN
	if _is_resting:
		return Vector2.ZERO
	if is_walking() and aim * _way < -AIM_BACK:
		stop()
	elif is_walking() and wanted.length() >= 0.1 and aim <= AIM_OUT and not _map.is_on_home(at):
		stop()
	if not is_walking():
		_start(at, aim)
	while is_walking() and at.distance_to(_map.home_route[_next]) <= CLOSE:
		_next += _way
		if _next >= _map.home_route.size():
			stop()
			_is_resting = aim > AIM_IN
			return Vector2.ZERO
		if _next < 0:
			stop()
	if not is_walking():
		return wanted
	return ((_map.home_route[_next] - at) * 5.0).limit_length(1.0)


func _start(at: Vector2, aim: float) -> void:
	var route := _map.home_route
	if not _map.is_on_home(at):
		if aim > AIM_IN and at.distance_to(route[1]) <= NEAR:
			_way = 1
			_next = 1
		return
	_next = 0
	for i in route.size():
		if at.distance_to(route[i]) < at.distance_to(route[_next]):
			_next = i
	if aim < -AIM_OUT:
		_way = -1
	elif aim > AIM_IN and _next < route.size() - 1:
		_way = 1
