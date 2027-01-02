class_name MouseGuide
extends RefCounted
## Myška vede kuřátko: běží napřed, a když se jí kuřátko ztratí, počká a zapíská.
## Kdo běží po správné cestě před ní, na toho nečeká, jen ho dohání. Kdo s ní nejde moc dlouho,
## od toho odběhne a doběhne sama.

const SPEED := 3.4
## Dál než takhle kuřátku po cestě neuteče a dokud nedojde blíž, nerozběhne se znovu.
const WAITS_FROM := 3.6
const RUNS_AGAIN := 2.6
## Kdo je u ní takhle blízko, na toho nečeká, i kdyby cesta mezi nimi byla delší.
const BESIDE := 1.9
## Dál od cesty už kuřátko odbočilo.
const OFF_WAY := 2.5

var _mouse: Character
var _trail: PackedVector2Array
var _sidestep: Sidestep
var _next: int = 0
var _is_waiting: bool = false
## Kuřátko je za ní moc daleko, ať na ně čeká, nebo už ne.
var _is_late: bool = false
## Kolik vteřin už čekala.
var _waited: float = 0.0


func _init(mouse: Character, trail: PackedVector2Array, sidestep: Sidestep) -> void:
	_mouse = mouse
	_trail = trail
	_sidestep = sidestep


func is_there() -> bool:
	return _next >= _trail.size()


func is_waiting() -> bool:
	return _is_waiting


func is_chick_late() -> bool:
	return _is_late


func tick(delta: float, chick: Vector2) -> void:
	_mouse.walking = false
	if is_there():
		return
	var limit := RUNS_AGAIN if _is_waiting else WAITS_FROM
	var is_beside := _mouse.position.distance_to(chick) <= BESIDE
	_is_late = not is_beside and _behind(chick) > limit
	_is_waiting = _is_late and _waited < Tuning.MOUSE_WAITS
	if _is_waiting:
		_waited += delta
		_mouse.look_at(chick)
		return
	if not _is_late:
		_waited = 0.0
	if _sidestep.walk(_mouse, _trail[_next], SPEED * _mouse.tempo * delta):
		_next += 1


## O kolik je kuřátko za myškou, měřeno po cestě. Kdo je před ní, má nulu, a komu zbývá
## k cestě moc daleko, ten se ztratil a měří se k němu rovnou.
func _behind(chick: Vector2) -> float:
	var nearest := INF
	var chick_at := 0.0
	var mouse_at := 0.0
	var passed := 0.0
	for i in range(1, _trail.size()):
		var on_way := Geometry2D.get_closest_point_to_segment(chick, _trail[i - 1], _trail[i])
		var aside := on_way.distance_to(chick)
		if aside < nearest:
			nearest = aside
			chick_at = passed + _trail[i - 1].distance_to(on_way)
		passed += _trail[i - 1].distance_to(_trail[i])
		if i == _next:
			mouse_at = passed - _mouse.position.distance_to(_trail[i])
	if nearest > OFF_WAY:
		return _mouse.position.distance_to(chick)
	return maxf(0.0, mouse_at - chick_at)
