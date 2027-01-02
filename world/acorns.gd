class_name Acorns
extends Node3D
## Žaludy spadlé pod veverčiným stromem a vlašské ořechy, které veverka hodila za vodu. Kdo do
## nějakého vejde, odkopne ho kousek dál.
## Je to jen obraz: nic se tím nesbírá, úkoly o něm nevědí a neukládá se.

const MOST := 6
const ACORN := "scenery/acorn"
const WALNUT := "scenery/walnut"
## Jak je který široký.
const WIDTHS: Dictionary[String, float] = {ACORN: 0.34, WALNUT: 0.41}
## Střed oříšku leží nad zemí, v podílu jeho šířky. Otáčí se kolem něj.
const UP := 0.47
## Odkud ho kuřátko nohou trefí, jak daleko se odkutálí a za jak dlouho.
const TOUCH := 0.5
const ROLL := 1.4
const ROLL_SECONDS := 0.7
## Kolem oříšku musí zůstat volno, jinak by zajel do kamene nebo do vody.
const ROOM := 0.2
const STEP := 0.1
## Kratší cestou se kutálí, jen když volnější není. O kolik se zkouší uhnout, po řadě.
const SHORT := 0.7
const TURNS: Array[float] = [0.0, 0.4, -0.4, 0.8, -0.8, 1.3, -1.3, 1.9, -1.9]

var _level: Level
var _walkable: Walkable
var _random := RandomNumberGenerator.new()
var _lying: Array[Sprite3D] = []
## Které zrovna letí nebo se kutálí. Do těch kopnout nejde.
var _moving: Array[Sprite3D] = []


func _init(level: Level) -> void:
	_level = level
	_walkable = Walkable.new(level.map, false)
	_random.randomize()


## Oříšek přiletí obloukem z místa from a zůstane ležet.
func throw(from: Vector3, to: Vector3, height: float, picture: String = ACORN) -> void:
	var acorn := Picture.stand(self, picture, Vector2.ZERO, WIDTHS[picture])
	acorn.centered = true
	acorn.offset = Vector2.ZERO
	acorn.rotation.z = _random.randf_range(-0.8, 0.8)
	var up := Vector3(0, WIDTHS[picture] * UP, 0)
	var seconds := 0.55 if height < 1.0 else 1.1
	Picture.fly(acorn, from + up, to + up, height, seconds)
	_let_move(acorn, seconds)
	_lying.append(acorn)
	if _lying.size() > MOST:
		var oldest: Sprite3D = _lying.pop_front()
		_moving.erase(oldest)
		oldest.queue_free()


## Kuřátko do oříšku vejde jen po zemi a za chůze.
func refresh(chick: Character) -> void:
	if chick == null or not chick.walking or chick.leap.is_airborne():
		return
	for acorn in _lying:
		var at := _place(acorn)
		if at.distance_to(chick.position) < TOUCH and not _moving.has(acorn):
			_roll(acorn, at, _find_place(at, chick.position.direction_to(at) + chick.facing))


func _place(acorn: Sprite3D) -> Vector2:
	return Vector2(acorn.position.x, acorn.position.z)


## Kam se ve směru way odkutálí. Když je cesta zavřená, uhne, a když není kam, zůstane ležet.
func _find_place(from: Vector2, way: Vector2) -> Vector2:
	var walls := _level.obstacles()
	var best := from
	for turn in TURNS:
		var step := way.normalized().rotated(turn) * STEP
		var place := from
		for _i in roundi(ROLL / STEP):
			if not _walkable.is_free(place + step, ROOM, walls):
				break
			place += step
		if place.distance_to(from) > best.distance_to(from):
			best = place
		if best.distance_to(from) >= SHORT:
			break
	return best


func _roll(acorn: Sprite3D, from: Vector2, to: Vector2) -> void:
	var far := from.distance_to(to)
	if far < STEP:
		return
	var turned := acorn.rotation.z
	var up := acorn.pixel_size * acorn.texture.get_width() * UP
	var spin := far / up * (-1.0 if to.x >= from.x else 1.0)
	var seconds := ROLL_SECONDS * maxf(0.4, far / ROLL)
	var move := func(t: float) -> void:
		var at := from.lerp(to, t)
		acorn.position = Vector3(at.x, up + 0.1 * absf(sin(t * TAU)) * (1.0 - t), at.y)
		acorn.rotation.z = turned + spin * t
	var tween := acorn.create_tween()
	tween.tween_method(move, 0.0, 1.0, seconds).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	_let_move(acorn, seconds)


func _let_move(acorn: Sprite3D, seconds: float) -> void:
	_moving.append(acorn)
	acorn.create_tween().tween_callback(_moving.erase.bind(acorn)).set_delay(seconds)
