class_name Pastime
extends RefCounted
## Čím se kuřátko baví, když ho hráč nechá stát: rozhlédne se, protáhne nebo načechrá peří.
## Kdo vylezl z vody, nejdřív se oklepe. Je to jen obraz, v core/ kuřátko dál jen stojí.

## Co umí a kolik vteřin to trvá. Jsou to pohyby, které už má ChickBody.
const MOVES: Dictionary[StringName, float] = {
	&"look_around": 2.4, &"stretch": 1.7, &"shake_off": 0.8
}
const SHAKE := &"shake_off"
## Za kolik vteřin stání začne poprvé a jak dlouho je potom mezi pohyby klid.
const FIRST_AFTER := Vector2(4.0, 5.5)
const RESTS := Vector2(4.0, 8.0)
## Mokré se oklepe hned, jak se zastaví. Kdo se nezastaví, mezitím uschne.
const SHAKES_AFTER := 0.4
const DRIES_IN := 12.0

## Co právě dělá, prázdné znamená nic.
var doing: StringName = &""
## Jak dlouho už kuřátko stojí.
var standing: float = 0.0
var _left: float = 0.0
var _until: float = FIRST_AFTER.x
var _wet: float = 0.0
var _last: StringName = &""


## stands říká, že kuřátko nic nedělá, may_play, že se smí bavit. Obojí musí platit pořád,
## jinak pohyb hned skončí.
func tick(delta: float, stands: bool, may_play: bool, is_in_water: bool) -> void:
	_wet = DRIES_IN if is_in_water else maxf(0.0, _wet - delta)
	standing = standing + delta if stands else 0.0
	if not stands or not may_play:
		stop()
		return
	if not doing.is_empty():
		_left -= delta
		if _left <= 0.0:
			doing = &""
			_until = randf_range(RESTS.x, RESTS.y)
		return
	_until -= delta
	if _wet > 0.0 and standing >= SHAKES_AFTER:
		_wet = 0.0
		_start(SHAKE)
	elif _until <= 0.0:
		var others := MOVES.keys().filter(func(move: StringName) -> bool: return move != _last)
		var next: StringName = others.pick_random()
		_start(next)


## Hned přestane a začne znovu až za pár vteřin klidu.
func stop() -> void:
	doing = &""
	_until = randf_range(FIRST_AFTER.x, FIRST_AFTER.y)


func _start(move: StringName) -> void:
	doing = move
	_last = move
	_left = MOVES[move]
