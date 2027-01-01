class_name Defeat
extends RefCounted
## Zranění a porážka: kuřátko přijde o srdíčko, a když o poslední, chvíli pláče a pak se vrátí.
## Kde se vrátí a co na mapě začne znovu, rozhoduje Game.

signal happened(event: WorldEvent)

## Od ztráty posledního srdíčka do návratu. Nejdřív kuřátko dopadne, pak se zatmí.
const SECONDS := 2.6
const DARKENS := 0.45

var _chick: Character
var _walk: ChickWalk
## Za jak dlouho se kuřátko bez srdíček vrátí. Do té doby ho hráč neřídí a svět čeká.
var _left: float = 0.0


func _init(chick: Character, walk: ChickWalk) -> void:
	_chick = chick
	_walk = walk


func is_on() -> bool:
	return _left > 0.0


## Zatmění po ztrátě všech srdíček, 1.0 je tma. V ní se kuřátko vrátí.
func shade() -> float:
	return smoothstep(DARKENS, 0.95, 1.0 - _left / SECONDS) if is_on() else 0.0


## Srdíčko je pryč a kuřátko odletí na volné místo. S posledním srdíčkem se začne stmívat.
func hurt(danger: Vector2, distance: float) -> void:
	_chick.hearts.lose()
	_walk.throw(danger, distance)
	# Hráč mu má vidět do obličeje, ať letí kamkoli.
	_chick.facing = Vector2.DOWN
	happened.emit(WorldEvent.new(&"heart_lost", _chick.position))
	if _chick.hearts.is_empty():
		_left = SECONDS
		_chick.brain.start(Intent.new(&"cry", Intent.TOP_PRIORITY, SECONDS, SECONDS))


## Vrátí true ve chvíli, kdy se kuřátko má vrátit.
func tick(delta: float) -> bool:
	_left -= delta
	return not is_on()


## Kuřátko se sebere a má zase všechna srdíčka.
func recover() -> void:
	_chick.brain.stop()
	_walk.stop()
	_chick.hearts.refill()
