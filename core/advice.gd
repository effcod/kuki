class_name Advice
extends RefCounted
## Rada hráči, který dlouho neudělal žádný krok příběhu: kuřátko se podívá a ukáže, kam dál, a na
## louce tam veverka hodí oříšek. Co je další krok, ví NextStep. Ovládání nikomu nebere.

## Události: kuřátko ukázalo samo, nebo hodila veverka. V target je místo dalšího kroku.
const SHOWN := &"way_shown"
const THROWN := &"acorn_led"
## Co přitom kuřátko dělá. Šelest, pípnutí myšky ani spadlý žalud mu obrázek z bubliny nevezmou,
## nebezpečí a všechno, co udělá hráč, ano.
const POSE := &"show"
const PRIORITY := 16
const SECONDS := 5.0
## Jak dlouho vedou stopy po zemi.
const LASTS := 6.5
## Kdo má jít za myškou, toho přestane vést k místu, odkud už utekla takhle daleko.
const RAN_AWAY := 1.2
## Veverku je vidět a slyšet přes celou louku.
const KNOWN_TO := 60.0
## Stav příběhu stačí číst občas.
const LOOKS_EVERY := 0.5
## Kuřátko se dívá takhle daleko po cestě, ne rovnou k cíli za domečkem.
const LOOKS_AHEAD := 2.5
## Jakou část cesty, na kterou vyčerpanému kuřátku stačí síly, smí mít cesta k jídlu. Únavou ještě
## zpomalí a dítě nejde přesně po stopách.
const SURE_WAY := 0.5
## Ukázání, která radí sama od sebe: vlk na úl a veverka na konec louky (H47). To platí jen tomu,
## kdo tam má jít.
const WOLF_SHOWS := &"bear_held"
const SQUIRREL_SHOWS := &"place_shown"
const SHOWN_BY_SQUIRREL: Array[StringName] = [&"grass", NextStep.GO]

## Krok, ke kterému padla rada a hráč ho ještě neudělal. Jinak null.
var step: NextStep
## Kudy se k němu jde, od kuřátka až na místo.
var way := PackedVector2Array()
## Poslední rada, jak ji hra ohlásila, a kolik vteřin od ní uplynulo.
var told: WorldEvent
var age: float = INF
## Kuřátko už u kroku stojí a tlačítko má, stačí zmáčknout.
var is_here: bool = false
var _chick: Character
var _idle: float = 0.0
var _until_look: float = 0.0
## Kde je příběh teď a kde všude už byl. Postup je jen to, co tu ještě nebylo: kdo přechází mezi
## mapami sem a tam nebo spadne z leknínu, nepostoupil. Po porážce začíná nový level od začátku.
var _mark: String = ""
var _seen: Dictionary[String, bool] = {}
var _next: NextStep
var _was_walking: bool = false
## Kam rada poslala.
var _goal: Vector2
## Radu přerušilo nebezpečí. Až bude klid, přijde hned ještě jednou, víckrát ne.
var _comes_back: bool = false
var _is_second: bool = false
var _ways := AdviceWay.new()


func _init(chick: Character) -> void:
	_chick = chick


## Kuřátko usnulo. Ráno se čeká znovu a na večerní radu se zapomene.
func forget() -> void:
	step = null
	_start_over()


func perceive(event: WorldEvent) -> void:
	if event.kind == &"pad_sank" and step and step.kind == &"song":
		# Žába po chybě zpívá a svítí, stopa by přitom ukazovala jinam.
		step = null
	var is_told := _next != null and SHOWN_BY_SQUIRREL.has(_next.kind)
	if event.kind == WOLF_SHOWS or (event.kind == SQUIRREL_SHOWS and is_told):
		_start_over()


## is_bedtime říká, že je šero a kuřátko si smí jít lehnout, context, co mu nabízí místo, kde stojí,
## viz Game.context().
func tick(
	delta: float, level: Level, wolf: FreeWolf, is_bedtime: bool, context: Callable
) -> Array[WorldEvent]:
	_mind_player(context)
	_until_look -= delta
	if _until_look <= 0.0:
		_until_look = LOOKS_EVERY
		_look(level, wolf)
	age += delta
	if step and age < LASTS and not level.allows_advice:
		_cut_off()
	_chick.led_to = step.icon if step and age < LASTS else &""
	# Kdo čeká na někoho jiného nebo chytá rybu, tomu se čas zastaví. Vynulovat by ho šlo pořád dokola.
	if _next == null or _chick.is_tapped():
		return []
	_idle += delta
	var is_free := _chick.brain.current == null and not _chick.leap.is_airborne()
	if _idle < _chick.rules.advice_after or not is_free or not level.allows_advice:
		return []
	# Zpívající žába rozsvěcí jiné lekníny, než kam se teď má skočit.
	if _next.kind == &"song" and level.song.is_singing():
		return []
	_start_over()
	# Mezi dvěma pohledy se mohlo ledacos pohnout, třeba myška.
	var came_back := _comes_back
	_look(level, wolf)
	if _next == null or came_back != _comes_back:
		return []
	var offered: StringName = context.call()
	told = _show(level, offered, is_bedtime)
	return [told]


## Tlačítko, které hráč po radě potřebuje: action, jump, whistle, nebo žádné.
func button(offered: StringName) -> StringName:
	if step == null:
		return &""
	if not step.action.is_empty():
		return &"action" if step.is_offered(_chick, offered) else &""
	match step.kind:
		&"song":
			var is_near := _chick.position.distance_to(step.place) <= FrogSong.LONGEST_HOP
			return &"jump" if is_near else &""
		&"call", &"haul":
			return &"whistle"
	return &""


## Kam se kuřátko při ukazování dívá.
func looks_at() -> Vector2:
	var left := LOOKS_AHEAD
	for i in range(1, way.size()):
		var part := way[i - 1].distance_to(way[i])
		if part >= left:
			return way[i - 1].move_toward(way[i], left)
		left -= part
	return step.place


## Kdo má před zobákem záhon, se neotočí, hrabání by mu z tlačítka zmizelo. Ostatním na směru
## nezáleží.
func _turn(offered: StringName) -> void:
	if offered != &"dig":
		_chick.look_at(looks_at())


func _start_over() -> void:
	_idle = 0.0


func _look(level: Level, wolf: FreeWolf) -> void:
	_next = NextStep.find(level, _chick, wolf)
	var mark := ""
	if _next:
		mark = "%d %s %d" % [level.get_instance_id(), _next.counts_as(), _next.done]
	if mark != _mark:
		_mark = mark
		step = null
		if _comes_back:
			# Přerušená rada patřila k jinému kroku, třeba před porážkou.
			_comes_back = false
			_start_over()
		if _next and not _seen.has(mark):
			_seen[mark] = true
			_start_over()
	elif step and step.kind == NextStep.FOOD:
		step = step if _is_starving() else null
	elif step and step.kind != NextStep.BED:
		var ran_away := step.kind == &"mouse" and _next.place.distance_to(_goal) > RAN_AWAY
		# Vlk přiběhl: pořád jde o úl, ale píšťalka už potřeba není.
		step = _next if step.kind == _next.kind and not ran_away else null


## Medvěd se vrtí nebo pavouk běží: teď se má stát nebo utíkat, ne jít po stopách.
func _cut_off() -> void:
	step = null
	if _chick.is_showing():
		_chick.brain.stop()
	if not _is_second:
		_comes_back = true
		_idle = _chick.rules.advice_after


func _show(level: Level, offered: StringName, is_bedtime: bool) -> WorldEvent:
	step = _food(level)
	if step == null and is_bedtime:
		step = NextStep.bed(level, _chick)
	var is_story := step == null
	if is_story:
		step = _next
	_goal = step.place
	age = 0.0
	_is_second = _comes_back
	_comes_back = false
	if step.kind == &"song":
		level.song.rest(LASTS)
	is_here = step.is_offered(_chick, offered)
	way = PackedVector2Array([_chick.position, step.place])
	if not is_here:
		way = _ways.find(_chick, step.place, level)
	_was_walking = _chick.walking
	_turn(offered)
	var pose := Intent.new(POSE, PRIORITY, SECONDS, 0.0)
	pose.icon = step.icon
	_chick.brain.start(pose)
	if level is MeadowLevel and is_story:
		var meadow := level as MeadowLevel
		if meadow.squirrel.brain.current == null and not meadow.errands.trip.is_away():
			return WorldEvent.new(THROWN, meadow.squirrel.position, KNOWN_TO, step.place)
	return WorldEvent.new(SHOWN, _chick.position, 0.0, step.place)


## Jídlo, ke kterému vyčerpané kuřátko opravdu dojde. Jinak by po stopách usnulo cestou.
func _food(level: Level) -> NextStep:
	var food := NextStep.food(level, _chick) if _is_starving() else null
	if food == null:
		return null
	var found := _ways.find(_chick, food.place, level)
	var length := 0.0
	for i in range(1, found.size()):
		length += found[i - 1].distance_to(found[i])
	var cost := _chick.data.energy_per_walking_second * _chick.rules.walking_cost
	var lasts := _chick.energy.value / cost
	return food if length <= _chick.top_speed * lasts * SURE_WAY else null


func _is_starving() -> bool:
	return _chick.hunger.level == Hunger.STARVING


## Kdo vykročil, tomu kuřátko hned přestane ukazovat. Kdo šel a kvůli radě se zastavil, tomu ukáže.
func _mind_player(context: Callable) -> void:
	if not _chick.is_showing() or _chick.walking == _was_walking:
		return
	_was_walking = _chick.walking
	if _was_walking:
		_chick.brain.stop()
	elif step:
		var offered: StringName = context.call()
		_turn(offered)
