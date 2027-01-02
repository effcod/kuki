class_name FriendRescue
extends RefCounted
## Druhé kuřátko v roští a cesta k medvědovi, kterou potom ukáže. Otevřená past ho ještě
## nevysvobodí: pípá, dokud hráč neodtáhne všechny větve. Kolik jich odtáhl, se neukládá, skutek
## Friend.FREE ano. Jak vyskočí a přivítá se, je ve Friend.

## Co se u roští nabízí a co u toho kuřátko dělá.
const OFFER := &"stick"
const PULLING := &"take"
const PULL_SECONDS := 0.6
## Odkud kuřátko na větev dosáhne.
const REACH := 2.2
## Kdy pípne po otevření pasti. Dřív by ho přehlušila radost.
const FIRST_PEEP_AFTER := 2.0
const PUZZLED := &"question"
const PUZZLED_PRIORITY := 20
## Kdy po přivítání a po píšťalce se ukáže cesta. Kdyby se kuřátka nepotkala, dýl se nečeká.
const AFTER_GREETING := 2.6
const AFTER_GIFT := 2.6
const WAITS_FOR_GREETING := 10.0
## O kolik dýl se počká na toho, kdo zrovna něco dělá.
const WAITS_FOR_CHICK := 3.0
const SHOWING_PRIORITY := 48
## Za jak dlouho po tom, co se kamera pohne, se smrky začnou rozestupovat.
const OPENS_AT := 0.7

## Kolik větví už je pryč.
var pulled: int = 0
var _chick: Character
var _map: MapData
var _until_peep: float = FIRST_PEEP_AFTER
var _was_puzzled: bool = false
var _has_met: bool = false
## Cesta je volná, ale smrky se rozestoupí, až když se na ně bude kamera dívat. Kdo odejde na jinou
## mapu nebo hru načte, má ji otevřenou hned, čekání proto nikoho nezastaví.
var _is_way_due: bool = false
var _until_way: float = 0.0
var _shows_for: float = 0.0


func _init(chick: Character, map: MapData) -> void:
	_chick = chick
	_map = map
	_has_met = is_done()


func is_done() -> bool:
	return _chick.deeds.has(Friend.FREE)


## Past je otevřená a druhé kuřátko pořád v roští.
func is_needed() -> bool:
	return _chick.deeds.has(&"trap_open") and not is_done()


## Díl větví, které ještě drží, od 0.0 do 1.0.
func closed() -> float:
	return 0.0 if is_done() else maxf(0.0, 1.0 - float(pulled) / Tuning.FRIEND_BRANCHES)


func can_pull() -> bool:
	return is_needed() and _distance() <= REACH


## Obě podmínky příběhu platí a smrky už se rozestoupily. Na pořadí podmínek nezáleží.
func is_way_open() -> bool:
	var is_hidden := _shows_for > Tuning.BEAR_WAY_SHOWN_FOR - OPENS_AT
	return _is_way_earned() and not _is_way_due and not is_hidden


## Dívá se kamera na smrky?
func is_showing_way() -> bool:
	return _shows_for > 0.0


func begin() -> Intent:
	_chick.look_at(_map.places[Friend.HIDEOUT])
	return Intent.new(PULLING, Level.ACT_PRIORITY, PULL_SECONDS)


func pull() -> Array[WorldEvent]:
	pulled += 1
	_until_peep = Tuning.FRIEND_PEEPS_EVERY
	if pulled >= Tuning.FRIEND_BRANCHES:
		_chick.remember(Friend.FREE)
		_plan_way(WAITS_FOR_GREETING)
	var thicket := _map.places[&"thicket"]
	return [WorldEvent.new(&"branch_pulled", _chick.position, 0.0, thicket), peep()]


## Pípnutí z roští. Zblízka je hlasitější.
func peep() -> WorldEvent:
	var is_near := _distance() <= Tuning.FRIEND_PEEPS_LOUDER_FROM
	var event := &"friend_peeped_near" if is_near else &"friend_peeped"
	return WorldEvent.new(event, _map.places[Friend.HIDEOUT], Tuning.FRIEND_PEEPS_HEARD_TO)


func perceive(event: WorldEvent) -> void:
	match event.kind:
		&"friend_met":
			_has_met = true
			_plan_way(AFTER_GREETING)
		FreeWolf.GIFT:
			_plan_way(AFTER_GIFT if _has_met else WAITS_FOR_GREETING)
		Level.LEFT:
			_has_met = is_done()
			_is_way_due = false
			_shows_for = 0.0


func tick(delta: float, friend: Character) -> Array[WorldEvent]:
	var events: Array[WorldEvent] = []
	if is_needed():
		_call_for_help(delta, events)
	if _is_way_due:
		_until_way -= delta
		var is_busy := _chick.brain.is_holding() or _chick.leap.is_airborne()
		if _until_way <= (-WAITS_FOR_CHICK if is_busy else 0.0):
			_show_way(friend)
	elif is_showing_way():
		var was_open := is_way_open()
		_shows_for -= delta
		if is_way_open() and not was_open:
			events.append(WorldEvent.new(&"bear_way_opened", way()))
	return events


func _call_for_help(delta: float, events: Array[WorldEvent]) -> void:
	_until_peep -= delta
	if _until_peep > 0.0 or _distance() > Tuning.FRIEND_PEEPS_HEARD_TO:
		return
	_until_peep = Tuning.FRIEND_PEEPS_EVERY
	events.append(peep())
	if _was_puzzled or _chick.brain.is_holding():
		return
	var puzzled := Intent.new(&"look_around", PUZZLED_PRIORITY, Tuning.FRIEND_PUZZLES_FOR, 0.0)
	puzzled.icon = PUZZLED
	_was_puzzled = _chick.brain.start(puzzled)


func _is_way_earned() -> bool:
	return is_done() and _chick.deeds.has(FreeWolf.FREE)


func _plan_way(seconds: float) -> void:
	if _is_way_earned() and not is_showing_way():
		_is_way_due = true
		_until_way = seconds


## Druhé kuřátko ukáže křídlem a hráčovo se tam podívá s ním.
func _show_way(friend: Character) -> void:
	_is_way_due = false
	_shows_for = Tuning.BEAR_WAY_SHOWN_FOR
	for who: Character in [_chick, friend]:
		var does := &"gaze" if who == _chick else &"point"
		who.look_at(way())
		who.brain.start(Intent.new(does, SHOWING_PRIORITY, _shows_for))


## Průchod za tmavými smrky.
func way() -> Vector2:
	for gate in _map.gates:
		if not gate.trees.is_empty():
			return gate.place
	return Vector2.INF


func _distance() -> float:
	return _chick.position.distance_to(_map.places[&"thicket"])
