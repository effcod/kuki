class_name ChickActions
extends RefCounted
## Co kuřátko udělá, když hráč zmáčkne tlačítko: činnost podle místa, hrabání, skok
## a pohlazení. Stisk, který přišel moc brzy, si chvíli pamatuje. Kdy hráč kuřátko řídit smí,
## hlídá Game.

signal happened(event: WorldEvent)

const DIG_SECONDS := 0.9
const DIG_REACH := 0.55
## O kolik dál od hlíny hrabání zmizí, než kde se objevilo. Na okraji by jinak problikávalo.
const DIG_STAYS := 0.25
## Pohlazení přidá energii jen několikrát za den, radost má kuřátko pokaždé.
const PET_ENERGY := 0.05
const PETS_A_DAY := 3
## Jak dlouho platí stisk, který přišel, když kuřátko ještě něco dodělávalo (H271).
const REMEMBERS_PRESS := 1.2
const JUMP := &"jump"
const WHISTLE := &"whistle"
## Hrabání v zelené trávě. Mapa ho nenabízí a velké tlačítko kvůli němu skákat nepřestane.
const GRASS := &"dig_grass"
## O kolik dál od kraje trávy musí kuřátko být, aby se hrabání objevilo, než aby zůstalo.
const GRASS_EDGE := 0.15
## O kolik smí kuřátko, které došlo k hnědé půdě na kraji trávy, minout své místo.
const MISSES := 0.1
## Kdo stojí od středu hnědé půdy dál, otočí se k ní.
const TURNS_FROM := 0.25

## Brouček, kterého hráč zrovna chytá tlačítkem. Sní ho Beetle, Game to potom smaže.
var grabbed: Character
var _chick: Character
var _walk: ChickWalk
var _night: Night
## Co kuřátko z nabídky právě dělá a co hráč zmáčkl mezitím.
var _doing: StringName = &""
var _pressed: StringName = &""
var _pressed_left: float = 0.0
## Kuřátko má hlínu na dosah, viz DIG_STAYS.
var _is_by_soil: bool = false
## Hrabání v trávě se právě nabízí, viz GRASS_EDGE.
var _is_in_grass: bool = false
var _dunk: HeadDunk
## Kolikrát dnes ještě pohlazení přidá energii.
var _pets_left: int = PETS_A_DAY


func _init(chick: Character, walk: ChickWalk, night: Night) -> void:
	_chick = chick
	_walk = walk
	_night = night
	_dunk = HeadDunk.new(chick)


## Co tady kuřátko může udělat, prázdné znamená nic zvláštního. Za letu a při skoku na určité
## místo nic, kuřátko dopadne jinde.
func offer(level: Level) -> StringName:
	if _chick.leap.flying or (_chick.leap.is_airborne() and _walk.hop.is_finite()):
		return &""
	if _night.is_offered(level):
		return &"sleep"
	var offered := level.offer()
	# Kmen počká, brouček by utekl.
	var is_by_log := offered == &"dig" and level.food.here() != null
	if not offered.is_empty() and not (is_by_log and _beetle_here(level)):
		return offered
	if _beetle_here(level):
		return Beetle.OFFER
	return &"dig" if _soil_at(level, _dig_spot(level)) >= 0 else &""


## Co je na hlavním tlačítku. Kde kuřátko vyskočí na určité místo, na leknín nebo pod úl, tam je
## na něm skok, i kdyby se dalo dělat i něco jiného (H408). Prázdné znamená skok.
func main(level: Level) -> StringName:
	return &"" if _is_hopping(level) else offer(level)


## Co by mapa kuřátku nabídla, kdyby stálo v at a dívalo se na faces. Kde by skočilo na leknín, má
## přednost skok (H408).
static func offer_at(level: Level, chick: Character, at: Vector2, faces: Vector2) -> StringName:
	var position := chick.position
	var facing := chick.facing
	chick.position = at
	chick.look_at(faces)
	var offered := level.offer()
	if level.song.hop_target(at, chick.facing).is_finite():
		offered = JUMP
	chick.position = position
	chick.facing = facing
	return offered


## Smí se tu hrabat v trávě? Jen když kuřátko stojí na zemi a místo nenabízí nic jiného.
func may_dig_grass(level: Level) -> bool:
	if not _is_idle_place(level):
		return false
	# Na břehu, kde se dá chytat hlavou, kraj trávy patří rybě.
	var holds_on := _is_in_grass and not _dunk.is_by_water(level)
	var needs := 0.0 if holds_on else GRASS_EDGE
	var spot := level.dug.near(_chick.position)
	if spot and not spot.is_empty:
		needs = -MISSES
	return level.dug.room(level, _chick.position) >= needs


## Smí tu kuřátko potopit hlavu a chytat ryby? Kde se dá hrabat, má přednost hrabání.
func may_dunk(level: Level) -> bool:
	return _dunk.is_by_water(level) and _is_idle_place(level) and not may_dig_grass(level)


## Stojí kuřátko na zemi, hráč ho řídí a místo nenabízí nic, co patří na velké tlačítko?
func _is_idle_place(level: Level) -> bool:
	if _chick.leap.is_airborne() or _chick.is_tapped() or _night.is_sleeping():
		return false
	if level.is_leading or level.is_hunted or _is_hopping(level):
		return false
	return offer(level).is_empty()


## Hrábne do trávy, nebo do hnědé půdy, která už tu je. Kdo běžel, kvůli tomu se zastaví.
func dig_grass(level: Level) -> void:
	if not may_dig_grass(level):
		return
	if _chick.brain.is_holding():
		if _doing != GRASS:
			_remember_press(GRASS)
		return
	_doing = GRASS
	var spot := level.dug.near(_chick.position)
	if spot and spot.position.distance_to(_chick.position) > TURNS_FROM:
		_chick.look_at(spot.position)
	_chick.brain.start(Intent.new(&"dig", Level.ACT_PRIORITY, DIG_SECONDS))


## Potopí hlavu do vody, u které stojí.
func dunk(level: Level) -> void:
	if not may_dunk(level):
		return
	if _chick.brain.is_holding():
		if _doing != HeadDunk.KIND:
			_remember_press(HeadDunk.KIND)
		return
	_doing = HeadDunk.KIND
	happened.emit(_dunk.start(level))


## Udělá to, co nabízí místo. Když nenabízí nic, kuřátko hrabe v trávě nebo na břehu potopí hlavu.
func act(level: Level) -> void:
	var what := offer(level)
	if what.is_empty():
		_night.notice_press(level)
		if may_dunk(level):
			dunk(level)
		else:
			dig_grass(level)
		return
	if _chick.brain.is_holding() or _chick.leap.is_airborne():
		# Dvojí ťuknutí nesmí udělat totéž dvakrát.
		if what != _doing:
			_remember_press(what)
		return
	_doing = what
	if what == &"sleep":
		_night.fall_asleep(level, true)
		return
	if what == Beetle.OFFER:
		grabbed = _beetle_here(level)
		return
	var intent := level.begin(what)
	_chick.brain.start(intent if intent else Intent.new(&"dig", Level.ACT_PRIORITY, DIG_SECONDS))


## Z místa vyskočí, z rozběhu kousek popoletí. Na leknín doskočí přesně. Za letu mávne křídly.
func jump(level: Level) -> void:
	if _chick.leap.flying:
		_flap()
		return
	var is_carried_away := level.map.has_current and _walk.is_in_water()
	if _chick.brain.is_holding() and not _chick.leap.is_airborne() and not is_carried_away:
		_remember_press(JUMP)
	if is_carried_away or _chick.brain.is_holding() or not _takes_off():
		return
	_walk.aim()
	_chick.energy.spend(Tuning.FLIGHT_ENERGY if _chick.leap.flying else Tuning.JUMP_ENERGY)
	var kind := &"took_off" if _chick.leap.flying else &"jumped"
	happened.emit(WorldEvent.new(kind, _chick.position))


func _takes_off() -> bool:
	return _chick.leap.start(_walk.will_fly(), _night.is_night())


## Kdo nemá bílé pírko nebo už v tomhle letu mávl tolikrát, kolik jich má, letí dál beze změny.
func _flap() -> void:
	if _chick.leap.flap(_chick.data.walk_speed * Leap.FLIGHT_SPEED, _night.is_night()):
		_chick.energy.spend(Tuning.FLAP_ENERGY)
		_chick.remember(WhiteFeather.FLAPPED)
		happened.emit(WorldEvent.new(&"flapped", _chick.position))


func pet() -> void:
	if _chick.brain.is_holding() or _chick.leap.is_airborne():
		return
	# Sytému kuřátku není co přidat, takové pohlazení se nepočítá.
	if _pets_left > 0 and _chick.energy.value < Energy.FULL:
		_pets_left -= 1
		_chick.energy.gain(PET_ENERGY)
	happened.emit(WorldEvent.new(&"petted", _chick.position))


func start_day() -> void:
	_pets_left = PETS_A_DAY


## Kuřátko činnost dokončilo. Vrátí, co se tím stalo.
func finish(what: StringName, level: Level) -> Array[WorldEvent]:
	if what == &"gaze":
		# Dlouhý pohled na pírko není dvojí ťuknutí, stejný stisk po něm je nový.
		_doing = &""
	if what == HeadDunk.KIND:
		return _finish_dunk(level)
	return _finish_dig(level) if what == &"dig" else level.finish(what)


## Stisk z doby předtím už neplatí, stalo se něco důležitějšího.
func forget_press() -> void:
	_pressed = &""


## Zapamatuje si, jestli má kuřátko na dosah hlínu a trávu. Volá se jednou za krok, ať se nabídka
## mezi nakreslením a stiskem nezmění.
func watch_soil(level: Level) -> void:
	_is_by_soil = _soil_at(level, _dig_spot(level)) >= 0
	_is_in_grass = may_dig_grass(level)


## Kuřátko je ve skoku a hned po dopadu udělá, co hráč mezitím zmáčkl.
func is_landing_to_act() -> bool:
	var is_waiting := not _pressed in [&"", JUMP] and _pressed_left > 0.0
	return is_waiting and _chick.leap.is_airborne() and not _chick.leap.flying


## Vrátí zapamatovaný stisk, jakmile kuřátko dodělá, co dělalo. Jinak nic.
func take_press(delta: float, level: Level) -> StringName:
	_pressed_left -= delta
	if _chick.brain.is_holding():
		return &""
	_doing = &""
	# Skok trvá kratší dobu, než jak dlouho stisk platí.
	if _chick.leap.is_airborne():
		return &""
	var what := _pressed
	_pressed = &""
	return &"" if _pressed_left <= 0.0 or level.is_alarmed else what


## Brouček, kterého kuřátko chytí tlačítkem, jinak null.
## Vyskočí odtud kuřátko na určité místo, na leknín nebo pod úl?
func _is_hopping(level: Level) -> bool:
	var is_by_hive := level.hop_to.is_finite()
	return is_by_hive or level.song.hop_target(_chick.position, _chick.facing).is_finite()


func _beetle_here(level: Level) -> Character:
	for beetle in level.beetles:
		if beetle.position.distance_to(_chick.position) <= Beetle.CATCH_WITHIN:
			return beetle
	return null


## Hráč zmáčkl, co se mu nabízí, jen kuřátko ještě něco dodělává. Provede se to hned potom.
func _remember_press(what: StringName) -> void:
	_pressed = what
	_pressed_left = REMEMBERS_PRESS


func _finish_dig(level: Level) -> Array[WorldEvent]:
	_chick.energy.spend(Tuning.DIG_ENERGY)
	# Mapa může mít k hrabání něco vlastního, kmen nebo hromadu listí.
	var raked := _dig_in_grass(level) if _doing == GRASS else level.finish(&"dig")
	# Snědená duhová žížalka se s ohlášením hned ukládá, hra o jídle proto musí vědět dřív.
	_night.has_eaten = _night.has_eaten or _chick.energy.is_rainbow
	if not raked.is_empty():
		if raked[0].kind == &"worm_found":
			_eat_worm()
		return raked
	var spot := _dig_spot(level)
	var soil := _soil_at(level, spot)
	if soil < 0 or level.worms[soil] == 0:
		return [WorldEvent.new(&"nothing_found", _chick.position, 0.0, spot)]
	level.worms[soil] -= 1
	_eat_worm()
	return [WorldEvent.new(&"worm_found", _chick.position, 0.0, spot)]


## Ryba, kterou kuřátko nesnědlo, se jako jídlo nepočítá.
func _finish_dunk(level: Level) -> Array[WorldEvent]:
	var events := _dunk.finish(level)
	_night.has_eaten = _night.has_eaten or events[0].kind == HeadDunk.EATEN
	return events


func _dig_in_grass(level: Level) -> Array[WorldEvent]:
	var event := level.dug.dig(_chick.position)
	if event.kind == &"rainbow_worm_found":
		_chick.energy.eat_rainbow()
	return [event]


func _eat_worm() -> void:
	_night.has_eaten = true
	_chick.energy.gain(Tuning.WORM_ENERGY)


## Hrabe před sebe. Když stojí na kypré půdě zády k ní, hrabe pod sebou, a kdo od ní kousek
## poodešel, na jejím okraji.
func _dig_spot(level: Level) -> Vector2:
	var ahead := _chick.position + _chick.facing * DIG_REACH
	if _soil_at(level, ahead) >= 0:
		return ahead
	if _soil_at(level, _chick.position) >= 0:
		return _chick.position
	if _is_by_soil:
		var edge := level.map.nearest_soil(ahead)
		if edge.distance_to(ahead) <= DIG_STAYS and _soil_at(level, edge) >= 0:
			return edge
	return ahead


## Pořadí kypré půdy, ve které se na daném místě dá hrabat, jinak -1.
func _soil_at(level: Level, spot: Vector2) -> int:
	if level.is_soil_covered or level.map.ground_at(spot) != MapData.SOIL:
		return -1
	return level.map.soil_at(spot)
