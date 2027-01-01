class_name Night
extends RefCounted
## Spánek a ráno: kdy se kuřátku nabídne postel, kdy usne samo a s kolika silami se probudí.
## Co se ráno obnoví na mapách a jestli se hra uloží, rozhoduje Game.

const SLEEP_SECONDS := 3.5
## Kdo je k místu na spaní blíž, už do něj neskáče.
const IN_BED := 0.1
## Odkud se spánek nabídne. V celém domečku ne, hráč by místo skoku prospal den (H408).
const BED_REACH := 1.3
## Jak dlouho tam musí kuřátko klidně stát, než se spánek nabídne, a jak dlouho po skoku, hrábnutí
## nebo stisku naprázdno. Kdo u hnízda poskakuje nebo tluče do klávesy E, by jinak dalším stiskem
## prospal den (H442, H716, H708).
const STANDS := 0.5
const AFTER_JUMP := 1.5
## Ťuknutím se spí, jen když aspoň tak dlouho předtím kuřátko u postele stálo a hráč neťukal.
## Kdo ťuká netrpělivě za sebou, by jinak prospal den (H523).
const LONE_TAP := 1.5
## Jak dlouho musí unavené kuřátko v noci stát, než samo usne. Kdo se jen otáčí nebo strká do
## kamene, by jinak usnul uprostřed hry.
const DOZES_AFTER := 1.5

var has_eaten: bool = false
var nights_outside: int = 0
## Kuřátko se probudilo v domečku, v hnízdě nebo v úkrytu a ještě nevyšlo ven. Do té doby se mu
## spánek nenabízí (H136, H262, H537).
var is_still_home: bool = false
var _chick: Character
var _clock: DayClock
var _walk: ChickWalk
var _is_at_home: bool = false
var _speed: float = 1.0
## Kolik klidu u hnízda ještě chybí, než se spánek nabídne.
var _until_offer: float = STANDS
var _since_tap: float = LONE_TAP
var _since_arrival: float = 0.0
var _stands_for: float = 0.0


func _init(chick: Character, clock: DayClock, walk: ChickWalk) -> void:
	_chick = chick
	_clock = clock
	_walk = walk


func is_night() -> bool:
	return _clock.is_night()


func is_sleeping() -> bool:
	return _chick.brain.current != null and _chick.brain.current.kind == &"sleep"


## Hrozí kuřátku, že v noci samo usne? Platí už od šera, aby se do postele stihlo dojít.
func is_sleepy() -> bool:
	return _clock.is_dusk() and _chick.energy.value < Tuning.FALLS_ASLEEP_BELOW


func is_offered(level: Level) -> bool:
	var is_calm := _until_offer <= 0.0 and _is_by_bed(level)
	return is_calm and not (is_sleeping() or is_still_home or _is_too_soon(level))


## Hráč ťukl na kuřátko, na věc nebo na zem.
func notice_tap() -> void:
	_since_tap = 0.0


## Hráč zmáčkl činnost a nic se nenabízelo. U postele se ani nehrabe, další stisk by proto hned
## prospal den, viz AFTER_JUMP.
func notice_press(level: Level) -> void:
	if _is_by_bed(level):
		_until_offer = maxf(_until_offer, AFTER_JUMP)


## Smí si kuřátko lehnout, když teď hráč ťukne na postel?
func may_tap_to_sleep() -> bool:
	return minf(_since_tap, _since_arrival) >= LONE_TAP


## Posune čas, ve spánku rychleji. Unavené kuřátko v noci usne, kde stojí, ve dne samo nikdy.
## Vrátí, jestli právě začal nový den a kuřátko přitom nespalo.
func tick(delta: float, level: Level) -> bool:
	if is_sleeping():
		_clock.time = minf(_clock.time + delta * _speed, 0.9999)
		return false
	_watch_calm(delta, level)
	_stands_for = _stands_for + delta if _is_idle() else 0.0
	var day := _clock.day
	_clock.advance(delta)
	if _clock.is_night() and is_sleepy() and _stands_for >= DOZES_AFTER:
		fall_asleep(level, level.can_sleep())
	return _clock.day != day


## Rampa ještě není venku, na prahu proto nabídka nebliká. Kdo hru načetl v hnízdě a na klíč v něm
## teprve čeká, nemusí potom ven, aby se mohl vyspat.
func watch_leaving(level: Level) -> void:
	var is_inside := level.map.is_on_home(_chick.position) or level.is_at_bed
	is_still_home = is_still_home and is_inside and not _is_too_soon(level)


func fall_asleep(level: Level, at_home: bool) -> void:
	_stands_for = 0.0
	_walk.stop()
	_walk.leave_water()
	level.song.hush()
	level.before_sleep(at_home)
	if not level.beds.is_empty() and _chick.position.distance_to(level.beds[0]) > IN_BED:
		_walk.hop_to(level.beds[0])
	_is_at_home = at_home
	_speed = (1.0 - _clock.time) / SLEEP_SECONDS
	var intent := Intent.new(&"sleep", Intent.TOP_PRIORITY, SLEEP_SECONDS)
	intent.icon = &"sleep"
	_chick.brain.start(intent)


## Vrátí, jestli kuřátko spalo doma.
func wake_up(level: Level) -> bool:
	_clock.start_next_morning()
	nights_outside = 0 if _is_at_home else nights_outside + 1
	_chick.energy.rest(has_eaten, nights_outside)
	has_eaten = false
	is_still_home = level.is_at_bed
	if not level.beds.is_empty():
		# Ven se z hnízda jde dopředu, kuřátko tam ráno rovnou kouká.
		_chick.facing = Vector2.DOWN
	return _is_at_home


## Další ráno bez spánku, třeba po závěru. Kuřátko je odpočaté, ať byl den předtím jakýkoli.
func skip_to_morning() -> void:
	_clock.start_next_morning()
	nights_outside = 0
	has_eaten = false
	_chick.energy.rest(true, 0)


## Stojí a nemá nic rozdělané. Při chytání ryb se čeká, ruce ale volné nejsou.
func _is_idle() -> bool:
	var is_busy := _chick.brain.is_holding() or _chick.is_tapped()
	return not (_chick.walking or _chick.leap.is_airborne() or is_busy)


## U postele se odehrává příběh a ještě se nestmívá.
func _is_too_soon(level: Level) -> bool:
	return level.is_story_by_bed and not _clock.is_dusk()


func _is_by_bed(level: Level) -> bool:
	return _chick.position.distance_to(level.nest) <= BED_REACH


## Reakce, třeba na pohlazení, klid nepřeruší, ale nepočítá se do něj.
func _watch_calm(delta: float, level: Level) -> void:
	var doing := _chick.brain.current
	if _chick.leap.is_airborne() or (doing != null and doing.kind == &"dig"):
		_until_offer = AFTER_JUMP
	elif not _chick.brain.is_holding():
		_until_offer -= delta
	_since_tap += delta
	_since_arrival += delta
	# Klid před koncem příběhu se nepočítá, jinak by měsíc přišel zároveň s klíčem (H442).
	if _chick.walking or not _is_by_bed(level) or _is_too_soon(level):
		_until_offer = maxf(_until_offer, STANDS)
		_since_arrival = 0.0
