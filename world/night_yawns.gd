class_name NightYawns
extends RefCounted
## Dvojí upozornění, že přijde noc: kuřátko zívne na začátku stmívání a krátce před tmou. Je to jen
## obraz a zvuk, ve hře se tím nic nemění. Když zrovna zívat nesmí, chvíli počká, a co do tmy
## nestihne, to odpadne. Začaté zívnutí neutne skok ani jiná činnost, hrající dítě by ho nevidělo.

## Jak dlouho je nad hlavou měsíc. Samotné zívnutí je o kousek kratší.
const SECONDS := 3.5
## Kdy se hlava zvedne (x až y) a kdy se zase vrátí (z až w), ve vteřinách od začátku.
const MOVES := Vector4(0.2, 0.9, 2.2, 3.0)
## Kdo první zívnutí zmeškal, zívne dodatečně, jen když do druhého zbývá aspoň tolik vteřin.
const APART := 10.0
## Co se utne dřív než za tolik vteřin, toho si nikdo nevšiml. Zívne se znovu.
const NOTICED_AFTER := 2.0

var _left: float = 0.0
## Kolikáté zívnutí tenhle večer už proběhlo, 0 až 2.
var _given: int = 0


## Vrátí, jestli kuřátko právě teď začalo zívat. may_last je, jestli smí začaté zívnutí doběhnout.
func tick(delta: float, clock: DayClock, may_start: bool, may_last: bool) -> bool:
	if not may_last:
		_cut()
	_left = maxf(0.0, _left - delta)
	if not clock.is_dusk():
		_given = 0
	var due := _due(clock)
	if due <= _given or is_on() or not (may_start and may_last):
		return false
	_given = due
	_left = SECONDS
	return true


func is_on() -> bool:
	return _left > 0.0


## Jak moc kuřátko právě zívá, od 0.0 do 1.0.
func share() -> float:
	var passed := SECONDS - _left
	return smoothstep(MOVES.x, MOVES.y, passed) * (1.0 - smoothstep(MOVES.z, MOVES.w, passed))


func _cut() -> void:
	if is_on() and SECONDS - _left < NOTICED_AFTER:
		_given -= 1
	_left = 0.0


## Kolikáté zívnutí je teď na řadě. Nula znamená žádné.
static func _due(clock: DayClock) -> int:
	var left := clock.seconds_to_night()
	if not clock.is_dusk() or left <= 0.0:
		return 0
	if left <= Tuning.LAST_YAWN_BEFORE_NIGHT:
		return 2
	return 1 if left >= Tuning.LAST_YAWN_BEFORE_NIGHT + APART else 0
