class_name SpiderRepair
extends RefCounted
## Pavouk není zlý. Chvíli po vysvobození myšky se spustí shora, opraví pavučinu a jde spát.

const SOONEST := 20.0
const LATEST := 60.0
const COMING_SECONDS := 4.0
const MENDING_SECONDS := 8.0
const SPEED := 1.6
const HEARD_TO := 12.0
## Kolik vteřin práce si nechá, když mu někdo stojí v pavučině, a jak daleko od pelíšku počká.
const UNFINISHED := 0.5
const WAITS_AT := 2.5

## &"" ještě tu není, &"coming" spouští se, &"mending" opravuje, &"leaving" odchází, &"asleep" spí.
var phase: StringName = &""
var _spider: Character
var _web: Vector2
var _den: Vector2
var _left: float


func _init(spider: Character, web: Vector2, den: Vector2) -> void:
	_spider = spider
	_web = web
	_den = den
	_spider.position = web
	_left = randf_range(SOONEST, LATEST)


## Kolik z pavučiny už je opraveno, 0.0 až 1.0.
func mended() -> float:
	match phase:
		&"":
			return 0.0
		&"coming":
			return 0.0
		&"mending":
			return clampf(1.0 - _left / MENDING_SECONDS, 0.0, 1.0)
		_:
			return 1.0


## Jak vysoko na vlákně ještě visí, 1.0 až 0.0.
func hanging() -> float:
	return clampf(_left / COMING_SECONDS, 0.0, 1.0) if phase == &"coming" else 0.0


func settle() -> void:
	phase = &"asleep"
	_spider.position = _den


## Posune pavouka v čase a vrátí, co se stalo. Kde mu někdo stojí v místě, tam počká.
func tick(
	delta: float, is_web_taken: bool = false, is_den_taken: bool = false
) -> Array[WorldEvent]:
	var events: Array[WorldEvent] = []
	_left -= delta
	var is_waiting := is_den_taken and _spider.position.distance_to(_den) <= WAITS_AT
	_spider.walking = phase == &"leaving" and not is_waiting
	match phase:
		&"":
			if _left <= 0.0:
				phase = &"coming"
				_left = COMING_SECONDS
				events.append(WorldEvent.new(&"spider_came", _web, HEARD_TO))
		&"coming":
			if _left <= 0.0:
				phase = &"mending"
				_left = MENDING_SECONDS
		&"mending":
			if is_web_taken:
				_left = maxf(_left, UNFINISHED)
			if _left <= 0.0:
				phase = &"leaving"
				events.append(WorldEvent.new(&"web_mended", _web, HEARD_TO))
		&"leaving":
			_spider.look_at(_den)
			if not is_waiting:
				_spider.position = _spider.position.move_toward(_den, SPEED * delta)
			if _spider.position.distance_to(_den) < 0.05:
				settle()
	return events
