class_name TrappedWolf
extends RefCounted
## Vlk v pasti. Hladový kňučí a na každého, kdo jde bez ryby, vrčí a kouše.
## Když dostane rybu, je klidný a říká si o klíč.

const WOLF := "res://content/animals/wolf/animal.tres"
## Kam v pasti leží, a tedy kudy se mu vyhnout: díly těla vpředu, uprostřed a vzadu,
## posun po směru těla a poloměr.
const FACING := Vector2(-0.8, 0.6)
const PARTS: Array[Vector2] = [Vector2(0.75, 0.5), Vector2(0.0, 0.7), Vector2(-0.7, 0.5)]
const PRIORITY := 10
const FEEDS_AT := 4.5
## Odkud vrčí a kouše. Na některá kuřátka dál, viz ChickData.wolf_range.
const GROWLS_AT := 3.4
const BITES_AT := 1.8
## Než zuby klapnou, kuřátko kousek popojde. Kdo mezitím uletí ještě dál, unikl.
const REACHES := 2.5
const BITE_SECONDS := 0.7
## Kdy při kousnutí klapnou zuby. Stejně to předvádí WolfBody.
const SNAPS_AFTER := 0.24
const BITE_PAUSE := 2.0
## Kdo u něj spal, má ráno chvíli na odchod.
const LETS_GO_FOR := 3.0
const WHINES_EVERY := 6.0
const WHINE_HEARD_TO := 12.0
const GROWLS_EVERY := 3.0
const HEARD_TO := 6.0
## Jak dlouho ještě stojí, když kuřátko odejde.
const LIES_DOWN_AFTER := 1.0
## Ryba letí, vlk ji drží v tlamě, polkne a dožvýká. Všechno od hození.
const FISH_FLIES := 0.6
const SWALLOWS_AFTER := 2.0
const EATEN_AFTER := 3.2
const ASKS_FOR_EACH := 2.0

var character: Character
var obstacles: Array[ObstacleData] = []
var _chick: Character
var _rules: ChickData
var _until_whine: float = 0.0
var _until_growl: float = 0.0
var _until_bite: float = 0.0
var _has_snapped: bool = false
## Jak dlouho už jí. Kdo nejí, má INF.
var _meal: float = INF
var _asking: float = 0.0


func _init(chick: Character, at: Vector2) -> void:
	_chick = chick
	_rules = chick.data as ChickData
	character = Character.new(load(WOLF) as CharacterData, at)
	character.facing = FACING
	obstacles = parts(at, FACING)
	settle()


## Kruhy, které vlk zabírá.
static func parts(at: Vector2, facing: Vector2) -> Array[ObstacleData]:
	var circles: Array[ObstacleData] = []
	for part in PARTS:
		circles.append(ObstacleData.create(&"wolf", at + facing * part.x, part.y))
	return circles


func is_hungry() -> bool:
	return not _chick.deeds.has(&"wolf_fed")


## Dojedl a nechá si pomoct.
func is_calm() -> bool:
	return not is_hungry() and _meal >= EATEN_AFTER


func distance() -> float:
	return character.position.distance_to(_chick.position)


## Lehne si podle toho, jestli už jedl. Co dělal, na to zapomene.
func settle() -> void:
	character.brain.stop()
	character.carrying = &""
	_meal = INF
	_until_bite = 0.0
	if is_hungry():
		character.wish = &"fish"
		_lie()
	else:
		character.wish = &"key"
		_start(&"calm", INF)


## Kuřátko usnulo. Čas do rána se nepočítá, vlk ho ve spánku nekousne.
func calm_down() -> void:
	_until_bite = LETS_GO_FOR


## Kuřátko mu hodilo rybu. Od téhle chvíle už nikoho nekousne.
func feed() -> void:
	_chick.remember(&"wolf_fed")
	_meal = 0.0


func tick(delta: float) -> Array[WorldEvent]:
	var events: Array[WorldEvent] = []
	character.look_at(_chick.position)
	if is_hungry():
		_guard(delta, events)
	elif _meal < EATEN_AFTER:
		_eat(delta, events)
	else:
		_ask(delta)
	return events


func _guard(delta: float, events: Array[WorldEvent]) -> void:
	_until_growl -= delta
	_until_bite -= delta
	var is_angry := not _chick.things.has(&"fish")
	if _does(&"bite"):
		_snap(events)
	elif is_angry and _is_within(BITES_AT) and _until_bite <= 0.0:
		_start(&"bite", BITE_SECONDS)
		_has_snapped = false
	elif is_angry and _is_within(GROWLS_AT):
		_growl(events)
	elif not _does(&"growl"):
		_whine(delta, events)


func _snap(events: Array[WorldEvent]) -> void:
	if _has_snapped or character.brain.current.seconds_left > BITE_SECONDS - SNAPS_AFTER:
		return
	_has_snapped = true
	_until_bite = BITE_PAUSE
	_until_growl = BITE_PAUSE
	if _is_within(REACHES):
		events.append(WorldEvent.new(&"bitten", character.position, HEARD_TO))


func _growl(events: Array[WorldEvent]) -> void:
	_start(&"growl", LIES_DOWN_AFTER)
	if _until_growl <= 0.0:
		_until_growl = GROWLS_EVERY
		events.append(WorldEvent.new(&"wolf_growled", character.position, HEARD_TO))


func _whine(delta: float, events: Array[WorldEvent]) -> void:
	if not _does(&"trapped"):
		_lie()
	_until_whine -= delta
	if _until_whine <= 0.0:
		_until_whine = WHINES_EVERY
		events.append(WorldEvent.new(&"wolf_whimpered", character.position, WHINE_HEARD_TO))


func _lie() -> void:
	_until_whine = 0.0
	_start(&"trapped", INF)


func _eat(delta: float, events: Array[WorldEvent]) -> void:
	_meal += delta
	if _meal >= EATEN_AFTER:
		settle()
		events.append(WorldEvent.new(&"wolf_calmed", character.position, WHINE_HEARD_TO))
	elif _meal >= SWALLOWS_AFTER:
		character.carrying = &""
	elif _meal >= FISH_FLIES and not _does(&"eat"):
		character.wish = &""
		character.carrying = &"fish"
		_start(&"eat", INF)
		events.append(WorldEvent.new(&"wolf_eats", character.position, HEARD_TO))


## Kdo klíč ještě nemá, tomu může ukázat i myšku, od které ho dostane.
func _ask(delta: float) -> void:
	_asking = fmod(_asking + delta, 2.0 * ASKS_FOR_EACH)
	var shows_mouse := _rules.wolf_shows_mouse and not _chick.things.has(&"key")
	character.wish = &"mouse" if shows_mouse and _asking >= ASKS_FOR_EACH else &"key"


func _is_within(reach: float) -> bool:
	return distance() <= reach * _rules.wolf_range


func _does(what: StringName) -> bool:
	return character.brain.current != null and character.brain.current.kind == what


func _start(what: StringName, seconds: float) -> void:
	character.brain.start(Intent.new(what, PRIORITY, seconds))
