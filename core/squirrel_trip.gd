class_name SquirrelTrip
extends RefCounted
## Veverčina cesta ze stromu a zpátky: seskočí, případně doběhne k cíli, chvíli tam něco dělá
## a vrátí se stejnou cestou.

const JUMP_SECONDS := 0.8
const RUN_SPEED := 3.0
## Jak daleko od stromu dopadne, když pak ještě běží.
const LANDING := 1.3
const BESIDE := 0.95

## Proč šla dolů, prázdné znamená, že je na stromě.
var kind: StringName = &""
var _squirrel: Character
var _home: Vector2
var _landing: Vector2
var _spot: Vector2
var _target: Vector2
var _stay: float = 0.0
var _since: float = 0.0


func _init(squirrel: Character) -> void:
	_squirrel = squirrel
	_home = squirrel.position


func is_away() -> bool:
	return not kind.is_empty()


## 0.0 = sedí na stromě, 1.0 = je na zemi.
func down() -> float:
	return clampf(_from_home() / JUMP_SECONDS, 0.0, 1.0) if is_away() else 0.0


## Stojí u cíle, takže se jí kuřátko musí vyhnout.
func is_there() -> bool:
	return is_away() and _from_home() >= _travel()


## Ze stran cíle vybere tu, kde je od kuřátka nejvíc místa.
func start(
	what: StringName,
	target: Vector2,
	stay: float,
	sides: Array[Vector2],
	chick: Vector2,
	runs: bool
) -> void:
	kind = what
	_target = target
	_stay = stay
	_since = 0.0
	_spot = target + sides[0] * BESIDE
	for side in sides:
		if (target + side * BESIDE).distance_to(chick) > _spot.distance_to(chick):
			_spot = target + side * BESIDE
	_landing = _home + (_spot - _home).limit_length(LANDING) if runs else _spot
	_squirrel.look_at(_spot)


## Vrátí &"arrived" u cíle, &"finished" po dokončení činnosti a &"home" zpátky na stromě.
func tick(delta: float) -> StringName:
	var before := _since
	_since += delta
	var leaves_at := _travel() + _stay
	if _since >= leaves_at + _travel():
		go_home()
		return &"home"
	var on_ground := maxf(0.0, _from_home() - JUMP_SECONDS)
	if on_ground > 0.0:
		var share := minf(1.0, on_ground / maxf(0.001, _travel() - JUMP_SECONDS))
		_squirrel.position = _landing.lerp(_spot, share)
	else:
		_squirrel.position = _home.lerp(_landing, down())
	_squirrel.walking = on_ground > 0.0 and not is_there()
	if before < _travel() and _since >= _travel():
		_squirrel.look_at(_target)
		return &"arrived"
	if before < leaves_at and _since >= leaves_at:
		_squirrel.look_at(_home)
		return &"finished"
	return &""


func go_home() -> void:
	kind = &""
	_squirrel.position = _home
	_squirrel.facing = Vector2.DOWN
	_squirrel.walking = false


func _travel() -> float:
	return JUMP_SECONDS + _landing.distance_to(_spot) / RUN_SPEED


## Kolik sekund cesty ji dělí od stromu, tam i zpátky stejně.
func _from_home() -> float:
	return clampf(minf(_since, 2.0 * _travel() + _stay - _since), 0.0, _travel())
