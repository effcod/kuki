class_name LakeWatch
extends RefCounted
## Dívá se botovi v lehčí hře pod nohy a hlídá, co slibuje docs/specs/048-easier-pads.md:
## kdo skočí z leknínu a spadne, je zase na něm, ze sloky se nic neztratí a z vody se vždy vyleze.

## Nedoletěl na druhý břeh a dokud žádný leknín nedrží, vrací se až na ten první.
const LONGEST_SWIM := 8.0
const NEAR := 0.02

## Co je špatně, prázdné znamená nic.
var trouble: String = ""
var falls: int = 0
var falls_from_pads: int = 0
var _bot: BotPlayer
var _number: int
var _song: FrogSong
var _from := Vector2.INF
var _has_fallen: bool = false
var _swims: float = 0.0
var _sung: int = 0


func _init(bot: BotPlayer, number: int) -> void:
	_bot = bot
	_number = number
	_song = bot.game.level.song
	_sung = _count_sung()
	bot.on_event = _hear
	bot.after_tick = _look


func _hear(event: WorldEvent) -> void:
	match event.kind:
		&"jumped", &"took_off":
			_from = _pad_at(event.position)
		&"splashed":
			falls += 1
			falls_from_pads += int(_from.is_finite())
			_has_fallen = true


func _look() -> void:
	var sung := _count_sung()
	if sung < _sung:
		_fail("ztratil se kus sloky")
	_sung = sung
	var is_in_air := _bot.game.chick.leap.is_airborne()
	var is_wet := _bot.game.is_in_water() and not is_in_air
	_swims = _swims + BotPlayer.TICK if is_wet else 0.0
	if _swims > LONGEST_SWIM:
		_fail("nevyleze z vody")
	if _has_fallen and not is_wet and not is_in_air:
		_has_fallen = false
		# Kdo cestou zpátky usnul, mohl dopadnout na jeho kraj.
		var near := MapData.PAD_RADIUS if _bot.game.is_sleeping() else NEAR
		if _from.is_finite() and _bot.at().distance_to(_from) > near:
			_fail("skočilo z leknínu %s a vrátilo se jinam" % _from)


## Nejbližší leknín, který tu kuřátko drží. Hlídač si ho hledá sám, hry se neptá.
func _pad_at(point: Vector2) -> Vector2:
	var best := Vector2.INF
	for i in _bot.game.map.pads.size():
		var pad := Vector2(_bot.game.map.pads[i].x, _bot.game.map.pads[i].y)
		var gap := pad.distance_to(point)
		if _song.is_solid(i) and gap <= MapData.PAD_RADIUS and gap < best.distance_to(point):
			best = pad
	return best


## Kolik leknínů už žába slyšela, i z rozdělané sloky.
func _count_sung() -> int:
	return _song.verses * 100 + _song._steps


func _fail(why: String) -> void:
	if trouble.is_empty():
		trouble = "hráč %d: %s, je na %s v %.1f s" % [_number, why, _bot.at(), _bot.seconds]
