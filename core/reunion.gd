class_name Reunion
extends RefCounted
## Přivítání s mámou: vlk odtáhne kládu, máma z tmy vykoukne, vyběhne a přikryje kuřátka křídly.
## Dokud běží, vede všechny postavy samo, čas stojí a hráč se jen dívá. Začíná ho LogHaul.
## Drží děj, kdo kde stojí a co dělá. Obraz podle něj ukazuje world/reunion_view.gd.

const MOTHER := "res://content/animals/mother/animal.tres"
## Přivítání skončilo, hra se v té chvíli uloží.
const DONE := &"family_met"
const GAINED := &"heart_gained"
## Pírko z trní. Kuřátko ho mámě vrátí, když ho obejme, dál už ho nepotřebuje (H285).
const FEATHER := &"feather"
## Srdíčko pro druhé kuřátko k němu doletělo.
const FRIEND_GAINED := &"friend_loved"
const PRIORITY := 90
## Vlk trhne vždycky jednou za tuhle dobu, stejně jako v póze pull ve WolfBody.
const TUG := 0.668
const TUGS := 5
## Kroky děje po řadě a jejich trvání ve vteřinách. Krok bez trvání skončí, až všichni dojdou.
const STEPS: Array[Array] = [
	[&"gather", 0.0],
	[&"strain", TUG * 2],
	[&"drag", TUG * TUGS],
	[&"drop", 1.3],
	[&"hush", 2.6],
	[&"peek", 2.9],
	[&"spot", 1.5],
	[&"run", 0.0],
	[&"open", 0.0],
	[&"hug", 5.2],
	[&"friend_heart", 1.9],
	[&"heart", 3.4],
	[&"rest", 1.6],
]
## Co se kdy ozve: krok, vteřina v něm a událost.
const MOMENTS: Array[Array] = [
	[&"strain", 0.0, &"log_heaved"],
	[&"drag", 0.0, &"log_dragged"],
	[&"drag", TUG, &"log_slid"],
	[&"drag", TUG * 2, &"log_slid"],
	[&"drag", TUG * 3, &"log_dragged"],
	[&"drag", TUG * 4, &"log_slid"],
	[&"drop", 0.1, &"log_moved"],
	[&"peek", 0.5, &"mother_peeked"],
	[&"spot", 0.1, &"mother_seen"],
	[&"run", 0.0, &"mother_ran"],
	[&"hug", 0.5, &"family_peeped"],
	[&"hug", 2.6, &"mother_cooed"],
	[&"friend_heart", 0.0, &"friend_heart_came"],
	[&"friend_heart", 1.2, FRIEND_GAINED],
	[&"heart", 0.0, &"heart_came"],
	[&"heart", 2.2, GAINED],
]
## Co od daného kroku dělají kuřátka, máma a vlk, když zrovna nikam nejdou.
const ACTS: Dictionary[StringName, Array] = {
	&"gather": [&"gaze", &"hide", &""],
	&"strain": [&"gaze", &"hide", &"pull"],
	&"drop": [&"enjoy", &"hide", &"cheer"],
	&"hush": [&"gaze", &"hide", &"calm"],
	&"peek": [&"gaze", &"peek", &"calm"],
	&"spot": [&"enjoy", &"peek", &"calm"],
	&"open": [&"curl", &"hug", &"calm"],
}
## Kde kdo stojí, posun od původního místa klády: vlk u jejího konce a potom stranou, kuřátka
## vlevo a vpravo a máma, když ke kuřátkům doběhne. V dutině je kousek za vchodem.
const GRIPS := Vector2(-2.72, 1.35)
const SITS := Vector2(-2.5, 3.3)
const WATCHES: Array[Vector2] = [Vector2(-0.9, 2.5), Vector2(1.7, 2.5)]
const HUGS := Vector2(0.5, 2.0)
const INSIDE := Vector2(0, -0.65)
## Kam si kuřátko stoupne pod křídlo, stejně jako MotherBody.CHICK_PLACE.
const UNDER_WING := Vector2(1.1, -0.46)
const FLANKS: Array[float] = [-1.0, 1.0]
## Za jak dlouho se všichni sejdou, jak rychle smí běžet a kdy už se na nikoho nečeká.
const GATHERS_IN := 2.6
const CHICK_SPEED := Vector2(3.4, 7.0)
const MOTHER_SPEED := 3.4
const WOLF_SPEED := 4.5
const LONGEST := 9.0
const OPENS_IN := 0.6
## Po skončení všichni ještě chvilku zůstanou, jak jsou, než se zatmí a začne závěr hry.
const STAYS := 1.3
const HEARD_TO := 60.0
## Jak dlouho se kuřátko raduje ze srdíčka.
const GLAD_FOR := 1.6

var mother: Character
## Jak dlouho trvá současný krok.
var passed: float = 0.0
var _chick: Character
var _trunk: FallenLog
var _map: MapData
var _log: Vector2
var _at: int = -1
var _told: int = 0
## Kuřátka podle toho, na které straně obrazovky stojí: vlevo a vpravo.
var _pair: Array[Character] = []
var _ways: Array[PathWalk] = []
var _wolf: Character
var _chick_speed: float
## Kdo se ještě jak dlouho raduje.
var _glad: Dictionary[Character, float] = {}


func _init(chick: Character, trunk: FallenLog, map: MapData) -> void:
	_chick = chick
	_trunk = trunk
	_map = map
	_log = map.places[&"log"]
	mother = Character.new(load(MOTHER) as CharacterData, map.places[&"tree"] + INSIDE)


func start() -> void:
	if _at < 0:
		_at = 0


func is_on() -> bool:
	return _at >= 0 and not is_over()


func is_over() -> bool:
	return _at >= STEPS.size()


func step() -> StringName:
	return STEPS[_at][0] if is_on() else &""


## Jestli děj už došel k danému kroku nebo za něj.
func has_reached(name: StringName) -> bool:
	return _at >= STEPS.find_custom(func(parts: Array) -> bool: return parts[0] == name)


## Máma má obě kuřátka pod křídly.
func is_tucked() -> bool:
	return has_reached(&"hug")


## Jaký kus letu k ukazateli má srdíčko navíc za sebou. 1.0 je přílet, 0.0 není vidět.
func gift() -> float:
	return passed / _moment_of(GAINED) if step() == &"heart" else 0.0


## Totéž pro srdíčko, které letí od mámy k druhému kuřátku.
func friend_gift() -> float:
	return passed / _moment_of(FRIEND_GAINED) if step() == &"friend_heart" else 0.0


## Komu máma zrovna posílá srdíčko. Na toho se dívá.
func loved() -> Character:
	match step():
		&"friend_heart":
			return _friend()
		&"heart":
			return _chick
	return null


## others je druhé kuřátko a vlk, walls všechno, co na mapě stojí v cestě.
func tick(delta: float, others: Array[Character], walls: Array[ObstacleData]) -> Array[WorldEvent]:
	var events: Array[WorldEvent] = []
	if _pair.is_empty():
		_meet(others[0], others[1], walls)
	passed += delta
	for chick in _glad:
		_glad[chick] -= delta
	if step() == &"drag":
		_trunk.drag(_dragged())
	var is_there := true
	for who: Character in _pair + ([mother, _wolf] as Array[Character]):
		who.brain.tick(delta)
		is_there = _move(who, delta) and is_there
	_tell_moments(events)
	if _is_done(is_there):
		_next(events)
	return events


func _is_done(is_there: bool) -> bool:
	var seconds: float = STEPS[_at][1]
	if seconds > 0.0:
		return passed >= seconds
	var is_ready := is_there and (step() != &"open" or passed >= OPENS_IN)
	return is_ready or passed >= LONGEST


func _next(events: Array[WorldEvent]) -> void:
	var seconds: float = STEPS[_at][1]
	if seconds > 0.0:
		# Zbytek snímku patří dalšímu kroku, jinak by se časy na pomalém telefonu posouvaly.
		passed -= seconds
	else:
		passed = 0.0
		for who: Character in _pair + ([mother, _wolf] as Array[Character]):
			who.position = _place_of(who)
	if step() == &"drag":
		_trunk.remove()
	_at += 1
	if step() == &"heart":
		_chick.hearts.most = Hearts.MOST
	if is_over():
		_end(events)


## Skutek a uložení patří k sobě. Kdo hru vypne potom, má srdíčko i mámu.
func _end(events: Array[WorldEvent]) -> void:
	for chick in _pair:
		chick.brain.stop()
		chick.brain.start(Intent.new(&"curl", PRIORITY, STAYS))
	_wolf.brain.stop()
	_wolf.brain.start(Intent.new(&"calm", PRIORITY, STAYS))
	_chick.remember(BearLevel.MOTHER)
	events.append(WorldEvent.new(DONE, _chick.position))


## Kdo je víc vlevo, bude vlevo i pod křídlem. Nikdo tak nikomu nezkříží cestu.
func _meet(friend: Character, wolf: Character, walls: Array[ObstacleData]) -> void:
	_wolf = wolf
	_pair = [_chick, friend]
	if friend.position.x < _chick.position.x:
		_pair.reverse()
	var longest := 0.0
	for chick in _pair:
		chick.brain.stop()
		chick.leap.land()
		chick.leap.running = 0.0
		chick.pace = 1.0
		chick.carrying = &""
		chick.wish = &""
		var way := PathWalk.new(chick, _map, chick.data.radius)
		way.go(_place_of(chick), walls)
		longest = maxf(longest, way.left())
		_ways.append(way)
	_chick_speed = clampf(longest / GATHERS_IN, CHICK_SPEED.x, CHICK_SPEED.y)
	wolf.brain.stop()
	wolf.wish = &""


## Pohne postavou k jejímu místu. Kdo tam je, dělá, co k tomuhle kroku patří. Vrátí, jestli tam je.
func _move(who: Character, delta: float) -> bool:
	var place := _place_of(who)
	who.walking = false
	if who == _wolf and step() == &"drag":
		# Vlk je zakousnutý do klády, jde tedy přesně s ní.
		who.walking = who.position != place
		who.position = place
	elif who.position.distance_to(place) > 0.02:
		_act(who, &"" if _pair.has(who) else &"run")
		var way := _ways[_pair.find(who)] if _pair.has(who) and step() == &"gather" else null
		if way and way.is_going():
			way.tick(delta, _chick_speed)
		else:
			who.walking = true
			who.look_at(place)
			who.position = who.position.move_toward(place, _speed_of(who) * delta)
		return false
	who.facing = _look_of(who)
	_act(who, _act_of(who))
	return true


func _speed_of(who: Character) -> float:
	if who == mother:
		return MOTHER_SPEED
	return WOLF_SPEED if who == _wolf else _chick_speed


func _friend() -> Character:
	return _pair[1 - _pair.find(_chick)]


func _place_of(who: Character) -> Vector2:
	if who == mother:
		return _log + HUGS if has_reached(&"run") else _map.places[&"tree"] + INSIDE
	if who == _wolf:
		return _log + SITS if has_reached(&"hush") else _log + GRIPS + _trunk.offset()
	var i := _pair.find(who)
	if has_reached(&"open"):
		return _log + HUGS + UNDER_WING * Vector2(FLANKS[i], 1)
	return _log + WATCHES[i]


func _look_of(who: Character) -> Vector2:
	if who == mother:
		return Vector2.DOWN
	if who == _wolf:
		var to := mother.position if has_reached(&"hush") else _log + _trunk.offset()
		return who.position.direction_to(to)
	if has_reached(&"open"):
		# Pod křídlem kouká k hráči a trochu k mámě.
		return Vector2(-0.5 * FLANKS[_pair.find(who)], 1).normalized()
	var at := mother.position if has_reached(&"drop") else _wolf.position
	return who.position.direction_to(at)


func _act_of(who: Character) -> StringName:
	if _glad.get(who, 0.0) > 0.0:
		return &"glad"
	var acts: Array = []
	for i in _at + 1:
		acts = ACTS.get(STEPS[i][0], acts)
	return acts[1 if who == mother else (2 if who == _wolf else 0)]


func _act(who: Character, action: StringName) -> void:
	var current := who.brain.current.kind if who.brain.current else &""
	if current == action:
		return
	who.brain.stop()
	if not action.is_empty():
		who.brain.start(Intent.new(action, PRIORITY, INF))


## Kolik cesty má kláda za sebou. Trhne s ní vždycky ve chvíli, kdy vlk zabere.
func _dragged() -> float:
	var tugs := passed / TUG
	return minf(1.0, (tugs - sin(TAU * tugs) / TAU) / TUGS)


func _tell_moments(events: Array[WorldEvent]) -> void:
	while _told < MOMENTS.size():
		var moment := MOMENTS[_told]
		var after: float = moment[1]
		if moment[0] != step() or passed < after:
			return
		_told += 1
		var kind: StringName = moment[2]
		if kind == FRIEND_GAINED:
			_glad[_friend()] = GLAD_FOR
		elif kind == GAINED:
			_glad[_chick] = GLAD_FOR
			_chick.hearts.refill()
		if kind == &"mother_cooed":
			give_feather(_chick)
		events.append(WorldEvent.new(kind, _log + _trunk.offset(), HEARD_TO))


## Skutek o nalezení zůstává, na trní proto pírko podruhé není.
static func give_feather(chick: Character) -> void:
	chick.things.erase(FEATHER)


static func _moment_of(kind: StringName) -> float:
	return MOMENTS[MOMENTS.find_custom(func(moment: Array) -> bool: return moment[2] == kind)][1]
