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
const WORM_ENERGY := 0.33
const JUMP_ENERGY := 0.01
const FLIGHT_ENERGY := 0.03
## Pohlazení přidá energii jen několikrát za den, radost má kuřátko pokaždé.
const PET_ENERGY := 0.05
const PETS_A_DAY := 3
## Jak dlouho platí stisk, který přišel, když kuřátko ještě něco dodělávalo (H271).
const REMEMBERS_PRESS := 1.2
const JUMP := &"jump"
const WHISTLE := &"whistle"

var _chick: Character
var _walk: ChickWalk
var _night: Night
## Co kuřátko z nabídky právě dělá a co hráč zmáčkl mezitím.
var _doing: StringName = &""
var _pressed: StringName = &""
var _pressed_left: float = 0.0
## Kuřátko má hlínu na dosah, viz DIG_STAYS.
var _is_by_soil: bool = false
## Kolikrát dnes ještě pohlazení přidá energii.
var _pets_left: int = PETS_A_DAY


func _init(chick: Character, walk: ChickWalk, night: Night) -> void:
	_chick = chick
	_walk = walk
	_night = night


## Co tady kuřátko může udělat, prázdné znamená nic zvláštního. Za letu a při skoku na určité
## místo nic, kuřátko dopadne jinde.
func offer(level: Level) -> StringName:
	if _chick.leap.flying or (_chick.leap.is_airborne() and _walk.hop.is_finite()):
		return &""
	if _night.is_offered(level):
		return &"sleep"
	var offered := level.offer()
	if not offered.is_empty():
		return offered
	return &"dig" if _soil_at(level, _dig_spot(level)) >= 0 else &""


## Co je na hlavním tlačítku. Kde kuřátko vyskočí na určité místo, na leknín nebo pod úl, tam je
## na něm skok, i kdyby se dalo dělat i něco jiného (H408). Prázdné znamená skok.
func main(level: Level) -> StringName:
	var is_hopping := level.hop_to.is_finite()
	is_hopping = is_hopping or level.song.hop_target(_chick.position, _chick.facing).is_finite()
	return &"" if is_hopping else offer(level)


## Udělá to, co nabízí místo. Když nenabízí nic, kuřátko zkusí hrabat.
func act(level: Level) -> void:
	var what := offer(level)
	if _chick.brain.is_holding() or _chick.leap.is_airborne():
		# Dvojí ťuknutí nesmí udělat totéž dvakrát.
		if not what in [&"", _doing]:
			_remember_press(what)
		return
	_doing = what
	if what == &"sleep":
		_night.fall_asleep(level, true)
		return
	var intent := level.begin(what)
	_chick.brain.start(intent if intent else Intent.new(&"dig", Level.ACT_PRIORITY, DIG_SECONDS))


## Z místa vyskočí, z rozběhu kousek popoletí. Na leknín doskočí přesně.
func jump(level: Level) -> void:
	var is_carried_away := level.map.has_current and _walk.is_in_water()
	if _chick.brain.is_holding() and not _chick.leap.is_airborne() and not is_carried_away:
		_remember_press(JUMP)
	if is_carried_away or _chick.brain.is_holding() or not _chick.leap.start(_walk.will_fly()):
		return
	_walk.aim()
	_chick.energy.spend(FLIGHT_ENERGY if _chick.leap.flying else JUMP_ENERGY)
	var kind := &"took_off" if _chick.leap.flying else &"jumped"
	happened.emit(WorldEvent.new(kind, _chick.position))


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
	return _finish_dig(level) if what == &"dig" else level.finish(what)


## Stisk z doby předtím už neplatí, stalo se něco důležitějšího.
func forget_press() -> void:
	_pressed = &""


## Zapamatuje si, jestli má kuřátko hlínu na dosah. Volá se jednou za krok, ať se nabídka mezi
## nakreslením a stiskem nezmění.
func watch_soil(level: Level) -> void:
	_is_by_soil = _soil_at(level, _dig_spot(level)) >= 0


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


## Hráč zmáčkl, co se mu nabízí, jen kuřátko ještě něco dodělává. Provede se to hned potom.
func _remember_press(what: StringName) -> void:
	_pressed = what
	_pressed_left = REMEMBERS_PRESS


func _finish_dig(level: Level) -> Array[WorldEvent]:
	_chick.energy.spend(_chick.data.energy_per_dig)
	# Mapa může mít k hrabání něco vlastního, třeba listí v dutém kmeni.
	var raked := level.finish(&"dig")
	# Snědená duhová žížalka se s ohlášením hned ukládá, hra o jídle proto musí vědět dřív.
	_night.has_eaten = _night.has_eaten or _chick.energy.is_rainbow
	if not raked.is_empty():
		return raked
	var spot := _dig_spot(level)
	var soil := _soil_at(level, spot)
	if soil < 0 or level.worms[soil] == 0:
		return [WorldEvent.new(&"nothing_found", _chick.position, 0.0, spot)]
	level.worms[soil] -= 1
	_night.has_eaten = true
	_chick.energy.gain(WORM_ENERGY)
	return [WorldEvent.new(&"worm_found", _chick.position, 0.0, spot)]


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
