class_name ForestLevel
extends Level
## Les s vlkem v pasti. Z keře je dřívko na prut, v tůni ryba pro vlka. Kdo má štěstí, chytí ji
## hlavou, a prut pak nepotřebuje, viz HeadDunk.
## V houští je druhé kuřátko, dokud ho hráč nevysvobodí, viz FriendRescue.

## Houští s dírou. Když je druhé kuřátko venku, dá se v něm spát.
const BED := &"thicket"
## Díra je mezi větvemi, stojí se kousek před ní.
const BEFORE_BED := Vector2(0, 0.5)
const PEEKS_AT := 4.0
## Kuřátko musí nejdřív odejít takhle daleko, aby houští zašustilo znovu.
const LEAVES_AT := 5.0
const HEARD_TO := 8.0
## Takhle blízko u hladového vlka má kuřátko jiné starosti než se protahovat.
const WOLF_WORRIES_AT := 7.0
const BUSH_RADIUS := 0.95
const BRANCH_REACH := 1.3
## Keř na prut se nabídne o kousek dřív než tráva a zblízka občas sám zašustí (H273).
const BUSH_REACH := 0.9
const BUSH_RUSTLES_AT := 5.5
const BUSH_RUSTLES_EVERY := 5.0
const TAKE_SECONDS := 0.5
const POND_REACH := 0.7
const ROD_PRIORITY := 45
const ROD_SECONDS := 2.6
const FISH_SECONDS := 3.0
const JOY_HOLD := 1.2
## Vlk je překážka, blíž než na 1,7 m se k němu ze všech stran dojít nedá.
const KEY_REACH := 2.0
const OPEN_SECONDS := 1.0
const THROW_SECONDS := 0.45
## Na kolik metrů od vlka kousnutí kuřátko odhodí. Zadání chce nejméně 2, takhle je let vidět
## a kuřátko nedopadne vlkovi rovnou před čumák.
const BITE_THROWS := 2.8
## Kam se nahazuje: jak hluboko od břehu, jak daleko od kuřátka a kam nejraději.
const SPOT_DEPTH := 0.45
const FARTHEST_CAST := 3.2
const CAST_STEP := 0.2
const BEST_CAST := Vector2(1.0, 1.7)
## Splávek je vidět, když je před kuřátkem blíž ke kameře, nebo dost stranou od něj.
const IN_FRONT := 0.8
const ASIDE := 1.3

var fishing: Fishing
var rescue: FriendRescue
## Vlk, dokud je v pasti. Po jejím otevření tu není.
var wolf: TrappedWolf
## Kuřátko si lehlo do roští, protože to hráč chtěl. Kdo usne sám, spí venku (H538).
var sleeps_in_shelter: bool = false
var _casts: Array[Vector2] = _ways_to_cast()
var _is_by_thicket: bool = false
var _until_bush: float = 0.0
## Tmavé smrky, které zavírají cestu za medvědem.
var _gate_trees: Array[ObstacleData] = []
## Co se stalo při klepnutí hráče. Ohlásí se v nejbližším kroku.
var _news: Array[WorldEvent] = []


func _init(map_data: MapData, chick: Character) -> void:
	super(map_data, chick)
	fishing = Fishing.new(_random, chick.rules.fish_windows)
	wolf = TrappedWolf.new(chick, map.places[&"wolf"])
	rescue = FriendRescue.new(chick, map)
	hits = {&"bitten": BITE_THROWS * chick.rules.wolf_range}
	milestones.append_array([&"rod_made", &"fish_caught", &"fish_thrown", &"trap_opened"])
	milestones.append(&"friend_came_out")
	for gate in map.gates:
		for tree in gate.trees:
			_gate_trees.append(ObstacleData.create(&"dark_spruce", tree, GateData.CLOSED_RADIUS))


func tick(delta: float, _day_time: float) -> Array[WorldEvent]:
	var events := _news
	_news = []
	_rustle(events)
	_rustle_bush(delta, events)
	if is_fishing():
		_fish(delta, events)
	if not is_trap_open():
		events.append_array(wolf.tick(delta))
	return events + rescue.tick(delta, companions[0])


func perceive(event: WorldEvent) -> void:
	rescue.perceive(event)


func tick_animals(delta: float) -> void:
	wolf.character.brain.tick(delta)


func before_sleep(at_home: bool) -> void:
	sleeps_in_shelter = at_home
	wolf.calm_down()


## Při chytání se tlačítko objeví až se záběrem, aby hráč věděl, kdy klepnout.
func offer() -> StringName:
	if is_fishing():
		return &"bite" if fishing.is_biting() else &""
	if _is_by_bush() and _may_cut_bush():
		return &"cut"
	var is_by_branch := _chick.position.distance_to(map.places[&"branch"]) <= BRANCH_REACH
	if is_branch_lying() and (is_by_branch or _is_by_bush()):
		return &"stick"
	var helps := _offer_help()
	if not helps.is_empty():
		return helps
	return &"rod" if _can_fish() and _cast_spot().is_finite() else super()


## Při chytání platí každé klepnutí jako škubnutí prutem.
func help() -> bool:
	if not is_fishing():
		return false
	var what := fishing.tap()
	if what.is_empty():
		return true
	_news.append(WorldEvent.new(what, fishing.spot))
	if what == &"fish_caught":
		_take_fish()
	return true


func begin(what: StringName) -> Intent:
	match what:
		&"cut":
			_chick.look_at(map.places[&"bush"])
			return Intent.new(&"cut", ACT_PRIORITY, CUT_SECONDS)
		&"stick":
			return rescue.begin() if rescue.can_pull() else _take_branch()
		&"rod":
			return _cast()
		&"fish":
			_chick.look_at(wolf.character.position)
			return Intent.new(&"throw", ACT_PRIORITY, THROW_SECONDS)
		&"key":
			_chick.look_at(wolf.character.position)
			_news.append(WorldEvent.new(&"key_turned", _chick.position))
			return Intent.new(&"open", ACT_PRIORITY, OPEN_SECONDS)
	return super(what)


func finish(what: StringName) -> Array[WorldEvent]:
	var events: Array[WorldEvent] = []
	match what:
		FriendRescue.PULLING when rescue.can_pull():
			return rescue.pull()
		&"cut":
			_chick.remember(&"branch_cut")
			var bush := map.places[&"bush"]
			events.append(WorldEvent.new(&"branch_cut", _chick.position, 0.0, bush))
			events.append(_make_rod())
			events.append_array(_break_sickle())
		&"take":
			events.append(_make_rod())
		HeadDunk.KIND when not is_wolf_fed() and not is_trap_open():
			# Dokud má vlk v pasti hlad, patří ryba jemu.
			_take_fish()
			events.append(WorldEvent.new(&"fish_caught", _chick.position))
		&"throw":
			events.append(_feed_wolf())
		&"open":
			events.append(_open_trap())
		_:
			return super(what)
	return events


func obstacles() -> Array[ObstacleData]:
	var others := super()
	if not is_trap_open():
		others.append_array(wolf.obstacles)
	if not rescue.is_way_open():
		others.append_array(_gate_trees)
	return others


func is_gate_open(gate: GateData) -> bool:
	return super(gate) and (gate.trees.is_empty() or rescue.is_way_open())


## Smrky se rozestoupí najednou.
func grass_left() -> float:
	return 1.0 - float(rescue.is_way_open())


## Keř je zase celý a vlk hladový. Kdo ho už pustil z pasti, má level za sebou.
func forget() -> bool:
	if is_trap_open():
		return false
	for thing: StringName in [&"rod", &"fish"]:
		_chick.things.erase(thing)
	for deed: StringName in [&"branch_cut", &"wolf_fed"]:
		_chick.deeds.erase(deed)
	_return_sickle()
	return true


## Druhé kuřátko už roští nepotřebuje. Co se dá dělat hned vedle, má přednost.
func _nest_place() -> Vector2:
	var is_free := rescue.is_done() and not rescue.is_showing_way()
	return map.places[BED] if is_free and offer().is_empty() else Vector2.INF


func _is_at_bed() -> bool:
	var gap := _chick.position.distance_to(map.places[BED])
	return rescue.is_done() and gap <= WebLevel.NEST_REACH


func is_trap_open() -> bool:
	return _chick.deeds.has(&"trap_open")


## Vlk je venku z pasti a dal kuřátku píšťalku, viz FreeWolf.
func is_wolf_free() -> bool:
	return _chick.deeds.has(FreeWolf.FREE)


func is_wolf_fed() -> bool:
	return _chick.deeds.has(&"wolf_fed")


func _is_by_danger() -> bool:
	return not is_trap_open() and wolf.is_hungry() and wolf.distance() <= WOLF_WORRIES_AT


func is_bush_cut() -> bool:
	return _chick.deeds.has(&"branch_cut")


## Nakrmený vlk už rybu nechce, prut by nebyl k ničemu.
func _may_cut_bush() -> bool:
	return _has_sickle() and not is_bush_cut() and not is_wolf_fed()


## Dřívko leží u keře, když už je uříznuté, prut z něj ale kuřátko nemá a ještě ho potřebuje.
## Pojistka: dnes se po ztrátě srdíček vrací i keř, běžnou hrou to tak nedopadne.
func is_branch_lying() -> bool:
	return is_bush_cut() and not _chick.things.has(&"rod") and not is_wolf_fed()


## Chytá, dokud má kuřátko ten záměr. Přeruší ho chůze, noc i zásah.
func is_fishing() -> bool:
	return _chick.brain.current != null and _chick.brain.current.kind == &"fish"


## Když kuřátko přijde blízko, houští zašustí a kuřátko v něm pípne. Jestli i vykoukne, ví Friend.
func _rustle(events: Array[WorldEvent]) -> void:
	var thicket := map.places[&"thicket"]
	var distance := _chick.position.distance_to(thicket)
	var was_near := _is_by_thicket
	_is_by_thicket = distance <= (LEAVES_AT if was_near else PEEKS_AT)
	if _is_by_thicket and not was_near and not is_trap_open():
		events.append(WorldEvent.new(&"thicket_rustled", thicket, HEARD_TO))
		events.append(rescue.peep())


## Dokud je v keři prut, který kuřátko může uříznout, upozorní na sebe. Bublinu nad ním nemá.
func _rustle_bush(delta: float, events: Array[WorldEvent]) -> void:
	_until_bush = maxf(0.0, _until_bush - delta)
	var bush := map.places[&"bush"]
	var is_near := _chick.position.distance_to(bush) <= BUSH_RUSTLES_AT and not _is_by_bush()
	if is_near and _until_bush <= 0.0 and _may_cut_bush():
		_until_bush = BUSH_RUSTLES_EVERY
		events.append(WorldEvent.new(&"bush_rustled", bush, HEARD_TO))


func _is_by_bush() -> bool:
	var limit := BUSH_RADIUS + _chick.data.radius + BUSH_REACH
	return _chick.position.distance_to(map.places[&"bush"]) <= limit


func _take_branch() -> Intent:
	_chick.look_at(map.places[&"branch"])
	return Intent.new(&"take", ACT_PRIORITY, TAKE_SECONDS)


func _make_rod() -> WorldEvent:
	_chick.things.append(&"rod")
	_rejoice(&"rod", ROD_SECONDS)
	return WorldEvent.new(&"rod_made", _chick.position)


func _take_fish() -> void:
	_chick.things.append(&"fish")
	_rejoice(&"fish", FISH_SECONDS)


func _allows_dunk() -> bool:
	return not _chick.things.has(&"rod")


## Kuřátko má novou věc a ukazuje ji hráči.
func _rejoice(thing: StringName, seconds: float) -> void:
	var joy := Intent.new(&"enjoy", ROD_PRIORITY, seconds, JOY_HOLD)
	joy.icon = thing
	_chick.facing = Vector2.DOWN
	_chick.brain.stop()
	_chick.brain.start(joy)


## Čím teď kuřátko pomůže vlkovi v pasti nebo druhému kuřátku v roští.
func _offer_help() -> StringName:
	if _can_feed():
		return &"fish"
	if _can_open_trap():
		return &"key"
	return FriendRescue.OFFER if rescue.can_pull() else &""


func _can_feed() -> bool:
	var is_waiting := wolf.is_hungry() and not is_trap_open()
	return is_waiting and _chick.things.has(&"fish") and wolf.distance() <= TrappedWolf.FEEDS_AT


## Prut už není na co, zmizí s rybou.
func _feed_wolf() -> WorldEvent:
	_chick.things.erase(&"fish")
	_chick.things.erase(&"rod")
	wolf.feed()
	return WorldEvent.new(&"fish_thrown", _chick.position, 0.0, wolf.character.position)


func _can_open_trap() -> bool:
	var is_ready := wolf.is_calm() and not is_trap_open()
	return is_ready and _chick.things.has(&"key") and wolf.distance() <= KEY_REACH


## Vlk je volný, dál ho řídí FreeWolf. Druhé kuřátko začne z roští volat, viz FriendRescue.
func _open_trap() -> WorldEvent:
	_chick.things.erase(&"key")
	_chick.remember(&"trap_open")
	return WorldEvent.new(&"trap_opened", wolf.character.position, HEARD_TO)


func _can_fish() -> bool:
	var things := _chick.things
	if not things.has(&"rod") or things.has(&"fish") or is_wolf_fed():
		return false
	var radius := _chick.data.radius
	var to_shore := map.water_distance(_chick.position) - radius
	return map.is_dry(_chick.position, radius) and to_shore <= POND_REACH


func _cast() -> Intent:
	fishing.cast(_cast_spot())
	_chick.look_at(fishing.spot)
	_news.append(WorldEvent.new(&"line_cast", _chick.position, 0.0, fishing.spot))
	var intent := Intent.new(&"fish", ACT_PRIORITY, INF, Fishing.CAST_SECONDS)
	intent.target = fishing.spot
	intent.is_tapped = true
	return intent


func _fish(delta: float, events: Array[WorldEvent]) -> void:
	if _chick.walking:
		_chick.brain.stop()
		return
	_chick.look_at(fishing.spot)
	var what := fishing.tick(delta)
	if not what.is_empty():
		events.append(WorldEvent.new(what, fishing.spot))


## Místo pro splávek: ve vodě, kam prut dosáhne a kde ho kuřátko nezakryje. INF, když žádné není.
func _cast_spot() -> Vector2:
	# Kousky tůně, na které se dosáhne: místo od kuřátka a jak velké je, kde je dost hluboko.
	var ponds := PackedVector3Array()
	for thing in map.obstacles:
		var gap := thing.position - _chick.position
		var deep := thing.radius - SPOT_DEPTH
		if thing.kind == MapData.WATER and gap.length() <= FARTHEST_CAST + deep:
			ponds.append(Vector3(gap.x, gap.y, deep))
	if ponds.is_empty():
		return Vector2.INF
	for way in _casts:
		for pond in ponds:
			if way.distance_to(Vector2(pond.x, pond.y)) <= pond.z:
				return _chick.position + way
	return Vector2.INF


## Kam všude jde od kuřátka nahodit, nejlepší místa první.
static func _ways_to_cast() -> Array[Vector2]:
	var ways: Array[Vector2] = []
	var steps := roundi(FARTHEST_CAST / CAST_STEP)
	for x in range(-steps, steps + 1):
		for y in range(-steps, steps + 1):
			var way := Vector2(x, y) * CAST_STEP
			var is_seen := way.y >= IN_FRONT or absf(way.x) >= ASIDE
			if is_seen and way.length() <= FARTHEST_CAST:
				ways.append(way)
	var cost := func(way: Vector2) -> float:
		return Vector2(absf(way.x), way.y).distance_to(BEST_CAST) + (0.01 if way.x < 0.0 else 0.0)
	ways.sort_custom(func(a: Vector2, b: Vector2) -> bool: return cost.call(a) < cost.call(b))
	return ways
