class_name TapThings
extends RefCounted
## Na které věci na mapě jde ťuknout a kam k nim kuřátko dojde. Nová věc se přidává jen sem.
## Co se s věcí zrovna dělat dá, tady není: zkouší se, co by z místa u ní nabídl Level.offer().

## Mezera mezi kuřátkem a věcí, po jakých krocích se od ní hledá dál a kolika směry.
const GAP := 0.05
const STEP := 0.2
const WAYS := 24
## Kuřátko se smí zastavit o tolik dřív, než je cíl. I tam se činnost musí nabízet.
const STOPS_SHORT := 0.1
## Hnědá půda v trávě. Ťuknutí na ni jednou hrábne, na trávu kolem jen dojde.
const DUG := &"dug"
## Jak daleko od jejího středu se zastaví, ať je vidět. Kdo stojí o něco dál, nikam nejde.
const BY_DUG := 0.4
const STILL_BY_DUG := 0.6
## Jak daleko v kypré půdě kuřátko zastaví.
const INTO_SOIL := 0.3
## Kolik místa zůstane mezi kuřátkem a zvířetem. A blíž než takhle už kuřátko u postele je.
const BESIDE := 0.4
## Na leknín se ze břehu neskáče zblízka, rozběh by nebyl vidět.
const NEAREST_HOP := 1.0
## Jak vysoko je veverka v dutině, myška v pavučině a úl na větvi. Jen kvůli tomu, kam se ťuká.
const SQUIRREL_UP := 1.9
const MOUSE_UP := 0.8
const HIVE_UP := 0.8
## O kolik obrázek vpředu přečnívá místo, kde věc je: kámen o díl poloměru, ostatní v metrech.
const ROCK_DOWN := -0.5
const GRASS_DOWN := -0.35
const NEST_DOWN := -0.8
const BUSH_DOWN := -0.5
const WOLF_DOWN := -0.6
## Za věc ani za zvíře, které sahá aspoň takhle vysoko, kuřátko nejde, nebylo by za ním vidět.
## Místo před ním se hledá do dálky.
const HIDES := 1.6
const IN_FRONT := 3.0
## Kam za takovou věcí ještě není kuřátko aspoň z půlky vidět: díl šířky obrázku a kolik metrů
## země schová metr jeho výšky, bez kuřátka samotného. Podle sklonu kamery.
const COVERS_WIDE := 0.9
const COVERS_BACK := 1.6
const CHICK_SEEN := 1.0
const CLOSE_BEHIND := 0.3
## Kam na zem kolem hnízda v domečku míří prst, který je na jeho obrázku, ne na stěně nebo střeše.
## Jako u každé věci stačí i kousek vedle.
const NEST_AT_HOME := Rect2(-1.9, -2.1, 2.0, 2.9)
const NEST_EDGE := 0.2
## Polovina šířky a výška stromů, o které jde na mapě narazit.
const TREES: Dictionary[StringName, Vector2] = {
	&"oak": Vector2(1.7, 4.2),
	&"willow": Vector2(1.6, 4.0),
	&"birch": Vector2(1.5, 4.0),
	&"spruce": Vector2(1.0, 4.2),
}

var _level: Level
var _chick: Character
var _night: Night
var _things: Array[TapGoal] = []
## Co kuřátko schová: místo, polovina šířky a výška.
var _screens: Array[Vector4] = []


func _init(level: Level, chick: Character, night: Night) -> void:
	_level = level
	_chick = chick
	_night = night


## Co teď na mapě ťuknutí chytá. Čte jen stav hry, vlk a druhé kuřátko jsou v Level.companions.
static func find(level: Level, chick: Character, night: Night) -> Array[TapGoal]:
	var all := TapThings.new(level, chick, night)
	if level is MeadowLevel:
		all._on_the_meadow(level as MeadowLevel)
	elif level is WebLevel:
		all._behind_the_grass(level as WebLevel)
	elif level is ForestLevel:
		all._in_the_wolf_forest(level as ForestLevel)
	elif level is BearLevel:
		all._in_the_bear_forest(level as BearLevel)
	all._everywhere()
	all._white_feather()
	# Věci drží TapThings kvůli finds. Kdyby držel i on je, nikdy by se z paměti neuvolnily.
	var things := all._things
	for goal in things:
		if goal.top() >= HIDES:
			var at := goal.seen_at()
			all._screens.append(Vector4(at.x, at.y, goal.wide, goal.top()))
	all._things = []
	return things


# --- co kde je


func _everywhere() -> void:
	var map := _level.map
	var rocks := _level.rocks
	for i in rocks.rocks.size():
		var rock := rocks.rocks[i]
		if not rocks.is_rolled(i):
			var size := Vector2(1.25, 1.65) * rock.radius
			var reach := WormRocks.REACH
			var stone := _use(&"rock", rock.position, size, [&"push"], rock.radius, reach)
			stone.lifted = ROCK_DOWN * rock.radius
		elif rocks.is_worm_out(i):
			_use(&"worm", rock.worm, Vector2(0.5, 0.7), [&"dig"], 0.1, 0.7)
	for spot in _level.food.spots:
		if not spot.is_eaten:
			var size := Vector2(1.0, 1.1)
			_use(&"food_log", spot.position, size, [&"dig"], FoodSpot.RADIUS, FoodSpot.REACH)
	for spot in _level.dug.spots:
		if not spot.is_empty:
			var dig := func(goal: TapGoal) -> void: _dig_grass_at(goal)
			_flat(DUG, spot.position, Tuning.DUG_RADIUS, dig)
	if not _level.is_soil_covered:
		for soil in map.soils:
			var dig := func(goal: TapGoal) -> void: _dig_in(goal, soil.z)
			_flat(&"soil", Vector2(soil.x, soil.y), soil.z, dig)
	# U jezera s proudem se nic nenabízí, ťuknutí na něj je jako na zem.
	if not map.has_current:
		for water in map.obstacles:
			if water.kind == MapData.WATER:
				var drink := func(goal: TapGoal) -> void: _go_ashore(goal, water)
				_flat(&"water", water.position, water.radius, drink)
	for obstacle in map.obstacles:
		if TREES.has(obstacle.kind):
			_use(obstacle.kind, obstacle.position, TREES[obstacle.kind], [], obstacle.radius)
	for i in map.pads.size():
		var pad := Vector2(map.pads[i].x, map.pads[i].y)
		if not _level.song.is_gone(i) and _level.song.pad_under(_chick.position) != pad:
			_flat(&"pad", pad, MapData.PAD_RADIUS, func(goal: TapGoal) -> void: _hop(goal))
	for gate in map.gates:
		if _level.is_gate_open(gate):
			# Ťuká se i na cestu za okrajem mapy, v celé její šířce.
			var middle := Vector2(0.0, (Tuning.GATE_DOWN - Tuning.GATE_UP) / 2.0)
			_flat(&"gate", gate.place + gate.out() + middle, gate.reach + 1.0).goes_to(gate.place)
		elif gate.is_overgrown:
			var size := Vector2(1.6, 1.7)
			var grass := _use(&"grass", gate.place, size, [&"cut"], gate.reach, Level.CUT_REACH)
			grass.lifted = GRASS_DOWN
	for beetle in _level.beetles:
		# Honí ho, dokud se ho nedotkne.
		var prey := _animal(&"beetle", beetle, Vector2(0.5, 0.6))
		prey.near = 0.0
		prey.is_useful = true
	if _level.friend_at.is_finite():
		_animal(&"friend", _level.companions[0], Vector2(0.5, 1.2))
	if _level.is_wolf_here:
		_animal(&"wolf", _level.companions[1], Vector2(1.0, 1.6))


func _white_feather() -> void:
	if not _level.offers_white_feather:
		return
	var place := _level.map.white_feather
	var feather := _flat(&"white_feather", place, 0.5).goes_to(place)
	feather.tall = 0.8
	feather.lifted = WhiteFeather.STANDS


func _on_the_meadow(level: MeadowLevel) -> void:
	var map := level.map
	# Callable na metodu by TapThings nedržel, lambda ano.
	_flat(&"home", map.home, 3.9, func(goal: TapGoal) -> void: _go_home(goal)).tall = 6.0
	_use(&"bowl", map.bowl, Vector2(0.65, 0.8), [&"pour"], 0.42, 0.3)
	_use(&"tree", map.gift, Vector2(1.7, 4.5), [&"give"], 0.3, 0.6)
	var squirrel := _animal(&"squirrel", level.squirrel, Vector2(0.6, 1.1), [&"pour", &"give"], 1.7)
	squirrel.lifted = 0.0 if level.errands.trip.is_away() else SQUIRREL_UP
	var stone := level.stone
	if not level.stone_quest.solved:
		var size := Vector2(0.85, 1.0)
		var it := _use(&"stone", stone.position, size, [&"push"], stone.radius, StoneQuest.REACH)
		it.lifted = ROCK_DOWN * stone.radius
	if not level.stump.sickle_taken:
		var offers: Array[StringName] = [&"sickle", &"knock"]
		_use(&"stump", map.stump, Vector2(0.9, 1.4), offers, map.stump_radius, Stump.REACH)
	var is_carried := &"stick" in [_chick.carrying, level.squirrel.carrying]
	if level.stick.is_free and not (is_carried or level.stick.is_given):
		var at := level.stick.position
		var stick := _use(&"stick", at, Vector2(0.7, 0.7), [&"stick"], 0.0, Stick.REACH)
		# Zpod kamene vykukuje trochu stranou.
		stick.stands.x += 0.4
	if level.letter.is_waiting():
		var size := Vector2(0.45, 1.6)
		_use(&"mailbox", level.letter.at, size, [Letter.MAILBOX], 0.3, Letter.REACH)
	if level.mother.is_home():
		_animal(&"mother", level.mother.character, Vector2(0.8, 1.9))


func _behind_the_grass(level: WebLevel) -> void:
	var places := level.map.places
	if level.is_mouse_free():
		_animal(&"mouse", level.mouse, Vector2(0.6, 1.3))
	else:
		_use(&"web", places[WebLevel.WEB], Vector2(1.5, 3.2), [&"cut"], WebLevel.WEB_RADIUS, 1.3)
		_animal(&"mouse", level.mouse, Vector2(0.6, 1.3), [&"cut"], 1.0).lifted = MOUSE_UP
	_animal(&"frog", level.song.frog, Vector2(0.7, 1.4))
	if level.is_mouse_free() and not level.repair.phase.is_empty():
		_animal(&"spider", level.spider, Vector2(0.9, 1.2))
	if not level.leaves.is_gone:
		var at := level.leaves.position
		_use(&"leaves", at, Vector2(1.0, 1.1), [&"dig"], LeafPile.RADIUS, LeafPile.REACH)
	if level.nest_shown:
		var bed := places[WebLevel.BED]
		_bed(&"nest", bed, Vector2(2.2, 2.8)).lifted = NEST_DOWN


func _in_the_wolf_forest(level: ForestLevel) -> void:
	var places := level.map.places
	var radius := ForestLevel.BUSH_RADIUS
	var offers: Array[StringName] = [&"cut", &"stick"]
	var size := Vector2(1.5, 2.8)
	var bush := _use(&"bush", places[&"bush"], size, offers, radius, ForestLevel.BUSH_REACH)
	bush.lifted = BUSH_DOWN
	if level.is_branch_lying():
		_use(&"branch", places[&"branch"], Vector2(0.7, 0.7), offers, 0.0, 0.9)
	var thicket := places[ForestLevel.BED]
	if level.rescue.is_done():
		var front := level.nearest_shore(thicket + ForestLevel.BEFORE_BED)
		_bed(ForestLevel.BED, front, Vector2(2.8, 2.8))
	else:
		var branches: Array[StringName] = [FriendRescue.OFFER]
		var near := FriendRescue.REACH - _chick.data.radius
		_use(ForestLevel.BED, thicket, Vector2(2.8, 2.8), branches, 0.0, near)
	if not level.is_trap_open():
		var who := level.wolf.character
		# Rybu mu jde hodit zdálky, klíčem se odemyká zblízka.
		var reach := TrappedWolf.FEEDS_AT - who.data.radius - _chick.data.radius
		var gifts: Array[StringName] = [&"fish", &"key"]
		var wolf := _animal(&"trapped_wolf", who, Vector2(1.5, 1.9), gifts, reach)
		wolf.lifted = WOLF_DOWN
		# Kdo pro něj nic nemá, zastaví kousek předtím, než by ho kousl.
		wolf.near = TrappedWolf.BITES_AT * _chick.rules.wolf_range + BESIDE


func _in_the_bear_forest(level: BearLevel) -> void:
	var places := level.map.places
	_use(&"mother_tree", places[&"tree"], Vector2(2.6, 6.4), [])
	if level.trunk.is_there():
		var radius := FallenLog.RADIUS
		_use(&"log", level.trunk.center(), Vector2(1.7, 1.6), [&"push"], radius, FallenLog.REACH)
	if level.hive.is_there():
		# Pod úl se jen dojde, vyskočit musí hráč sám.
		var at := Vector2(level.hive.place.x, places[&"hive_tree"].y)
		var hive := _flat(&"hive", at, 0.8).goes_to(level.hive.place)
		hive.tall = 1.5
		hive.lifted = HIVE_UP
	for place in places:
		if place.begins_with(Bear.BURROW):
			_bed(&"burrow", places[place], Vector2(2.6, 3.2))
	if not level.is_bear_gone():
		_animal(&"bear", level.bear.character, Vector2(1.5, 2.2))


# --- čím se do seznamu přidává


## Věc, se kterou se něco dělá. size je polovina šířky a výška obrázku, offers nabídky, které k ní
## patří, radius poloměr překážky a reach, jak daleko od ní se nabízejí.
func _use(
	what: StringName,
	at: Vector2,
	size: Vector2,
	offers: Array[StringName],
	radius: float = 0.0,
	reach: float = 0.0
) -> TapGoal:
	var finds := func(found: TapGoal) -> void: _find_spot(found, offers, radius, reach)
	var goal := _flat(what, at, size.x, finds)
	goal.tall = size.y
	return goal


## Kruh na zemi, třeba voda. finds v něm najde, odkud ho použít.
func _flat(what: StringName, at: Vector2, wide: float, finds := Callable()) -> TapGoal:
	var goal := TapGoal.new(at)
	goal.what = what
	goal.stands = at
	goal.wide = wide
	goal.finds = finds
	_things.append(goal)
	return goal


## Zvíře. Když se u něj nic z offers nenabízí, kuřátko k němu jen dojde, i když mezitím popojde.
func _animal(
	what: StringName,
	who: Character,
	size: Vector2,
	offers: Array[StringName] = [],
	reach: float = 0.0
) -> TapGoal:
	var goal := TapGoal.follow(who)
	goal.what = what
	goal.wide = size.x
	goal.tall = size.y
	goal.near = who.data.radius + _chick.data.radius + BESIDE
	if offers.is_empty():
		goal.finds = func(found: TapGoal) -> void: _stop_before(found)
	else:
		goal.finds = func(found: TapGoal) -> void: _find_spot(found, offers, who.data.radius, reach)
	_things.append(goal)
	return goal


## Hnízdo a úkryt. Kuřátko na posteli stojí, patří k ní proto celý obrázek.
func _bed(what: StringName, bed: Vector2, size: Vector2) -> TapGoal:
	var lies := func(found: TapGoal) -> void:
		found.goes_to(bed)
		_sleep_in(found, bed)
		found.is_under_chick = found.place == _chick.position and _night.is_offered(_level)
	var goal := _flat(what, bed, size.x, lies)
	goal.tall = size.y
	return goal


## Ťuknutí k posteli jen dojde. Lehnout si jde až dalším, samostatným a na postel, aby dítě omylem
## nepřeskočilo den (H136, H262).
func _sleep_in(goal: TapGoal, bed: Vector2, is_aimed: bool = true) -> void:
	if _chick.position.distance_to(bed) > BESIDE or goal.place.distance_to(bed) > BESIDE:
		return
	goal.place = _chick.position
	if is_aimed and _night.may_tap_to_sleep():
		goal.then = TapGoal.Then.ACT


# --- odkud se věc použije


## U velkého zvířete se zastaví před ním, i když mezitím popojde. U malého kdekoli.
func _stop_before(goal: TapGoal) -> void:
	var at := goal.who.position
	if goal.top() < HIDES:
		return
	var spot := _chick.position
	if spot.distance_to(at) > goal.near or spot.y < at.y:
		spot = _front_of(at, goal.near - GAP)
	if spot != at:
		goal.aside = spot - at
		goal.near = GAP


## Místo u věci, odkud se s ní dá něco dělat, nejblíž kuřátku. Když žádné není, jen k ní dojde.
func _find_spot(goal: TapGoal, offers: Array[StringName], radius: float, reach: float) -> void:
	var at := goal.at()
	var contact := radius + _chick.data.radius
	# Veverka v dutině a myška v pavučině nikam neodejdou, dojde se před to, na čem jsou.
	if goal.lifted > 0.0:
		goal.stands = at
		goal.who = null
	var is_hiding := goal.top() >= HIDES or goal.lifted > 0.0
	if goal.who == null and is_hiding:
		goal.place = _front_of(at, contact)
	if offers.is_empty():
		return
	var spots := PackedVector2Array()
	if _chick.position.distance_to(at) <= contact + reach:
		spots.append(_chick.position)
	var away := contact + GAP
	while away <= contact + maxf(GAP, reach - STOPS_SHORT):
		_add_around(spots, at, away)
		away += STEP
	if is_hiding:
		spots = _in_front(spots, at)
	_use_from(goal, _nearest(spots, at, offers), at)


## Nejbližší volné místo před věcí, na kterém kuřátko nezakryje ani jiná věc. Když takové není,
## aspoň volné, a když ani to ne, věc sama.
func _front_of(at: Vector2, contact: float) -> Vector2:
	var spare := at
	var away := contact + GAP
	while away <= contact + IN_FRONT:
		var ring := PackedVector2Array()
		_add_around(ring, at, away)
		for spot in _by_distance(_in_front(ring, at)):
			var is_wanted := spare == at or not _is_covered(spot)
			if is_wanted and _is_free(spot):
				if not _is_covered(spot):
					return spot
				spare = spot
		away += STEP
	return spare


## Schovala by kuřátko na tomhle místě nějaká velká věc před ním?
func _is_covered(spot: Vector2) -> bool:
	for it in _screens:
		var behind := it.y - spot.y
		var is_beside := absf(spot.x - it.x) >= it.z * COVERS_WIDE
		if not is_beside and behind > CLOSE_BEHIND and behind < it.w * COVERS_BACK - CHICK_SEEN:
			return true
	return false


func _in_front(spots: PackedVector2Array, at: Vector2) -> PackedVector2Array:
	var those := PackedVector2Array()
	for spot in spots:
		if spot.y >= at.y:
			those.append(spot)
	return those


## Na břeh té tůně, na kterou hráč ťukl, nejblíž kuřátku. Dojde tam, i když se nic nenabízí.
func _go_ashore(goal: TapGoal, water: ObstacleData) -> void:
	var spots := PackedVector2Array()
	for part in _pond(water):
		var away := part.radius + _chick.data.radius
		if _chick.position.distance_to(part.position) <= away + WaterQuest.SHORE_REACH:
			spots.append(_chick.position)
		_add_around(spots, part.position, away + GAP)
	var shore := _nearest(spots, water.position, [&"drink", &"rod"])
	for spot in _by_distance(spots):
		if shore.is_finite():
			break
		if _is_free(spot):
			goal.place = spot
			return
	_use_from(goal, shore, water.position)


## Hrabe se před sebe, stačí proto stát na kraji. Hrabání samo Level nenabízí, prázdno znamená,
## že mu nic nebrání.
func _dig_in(goal: TapGoal, radius: float) -> void:
	var middle := goal.stands
	var from := _chick.position - middle
	var spots := PackedVector2Array([middle + from.limit_length(radius - INTO_SOIL), middle])
	_use_from(goal, _nearest(spots, middle, [&"", &"dig"]), middle)


## Z kraje hnědé půdy, aby ji kuřátko nezakrylo. Kde to nejde, třeba u překážky, tam zprostředka.
func _dig_grass_at(goal: TapGoal) -> void:
	var middle := goal.stands
	var spots := PackedVector2Array([middle])
	_add_around(spots, middle, BY_DUG)
	if _chick.position.distance_to(middle) <= STILL_BY_DUG:
		spots.append(_chick.position)
	for spot in _by_distance(spots):
		var near := _level.dug.near(spot)
		if near == null or near.position != middle or _level.dug.room(_level, spot) < 0.0:
			continue
		var is_blocked := not _offered(spot, middle).is_empty()
		if is_blocked or not (spot == _chick.position or _is_free(spot)):
			continue
		_use_from(goal, spot, middle)
		goal.is_under_chick = spot == _chick.position
		return


## Skočí na leknín, na který by odtud doskočilo i tlačítkem. Ze břehu si k němu nejdřív dojde.
func _hop(goal: TapGoal) -> void:
	var pad := goal.stands
	var song := _level.song
	var from := _chick.position
	# Tím směrem může být jiný leknín, blíž než ten, na který hráč ťukl.
	var hops_on := song.hop_target(from, from.direction_to(pad)).is_finite()
	if not hops_on or not song.reaches(from, pad):
		from = Vector2.INF if song.holds(from) else _shore_by(pad)
	_use_from(goal, from, pad)
	if goal.is_useful:
		goal.then = TapGoal.Then.JUMP


## Zvenku kuřátko dojde až k posteli, ať hráč ukázal kamkoli na domeček. Uvnitř jde k tomu místu
## podlahy nebo rampy, které je prstu nejblíž. Ráno u postele nic není, místo k ní proto vyjde ven.
func _go_home(goal: TapGoal) -> void:
	var route := _level.map.home_route
	var bed := route[-1]
	goal.goes_to(bed)
	if not _level.map.is_on_home(_chick.position):
		return
	if goal.touched.is_finite():
		for i in route.size() - 1:
			var near := Geometry2D.get_closest_point_to_segment(
				goal.touched, route[i], route[i + 1]
			)
			if i == 0 or near.distance_to(goal.touched) < goal.place.distance_to(goal.touched):
				goal.place = near
	if _night.is_still_home and goal.place.distance_to(bed) <= BESIDE:
		goal.place = _level.map.door
		return
	var picture := NEST_AT_HOME.grow(NEST_EDGE)
	_sleep_in(goal, bed, picture.has_point(goal.touched - _level.map.nest()))


func _shore_by(pad: Vector2) -> Vector2:
	var spots := PackedVector2Array()
	var away := NEAREST_HOP
	while away < FrogSong.LONGEST_HOP - STOPS_SHORT:
		_add_around(spots, pad, away)
		away += STEP
	for spot in _by_distance(spots):
		if _level.song.hop_target(spot, spot.direction_to(pad)) == pad and _is_free(spot):
			return spot
	return Vector2.INF


## Věc se použije z místa spot. S INF se s ní nic dělat nedá.
func _use_from(goal: TapGoal, spot: Vector2, faces: Vector2) -> void:
	if not spot.is_finite():
		return
	goal.stands = goal.seen_at()
	goal.who = null
	goal.near = 0.0
	goal.goes_to(spot)
	goal.faces = faces
	goal.then = TapGoal.Then.ACT


## Nejbližší z míst, na kterém se kuřátku otočenému k věci at nabízí něco z offers.
func _nearest(spots: PackedVector2Array, at: Vector2, offers: Array[StringName]) -> Vector2:
	for spot in _by_distance(spots):
		if not offers.has(_offered(spot, at)):
			continue
		var before := spot.move_toward(_chick.position, STOPS_SHORT)
		if spot == _chick.position or (offers.has(_offered(before, at)) and _is_free(spot)):
			return spot
	return Vector2.INF


func _offered(spot: Vector2, at: Vector2) -> StringName:
	return ChickActions.offer_at(_level, _chick, spot, at)


func _is_free(spot: Vector2) -> bool:
	var radius := _chick.data.radius
	var is_dry := _level.map.is_dry(spot, radius)
	return is_dry and Walkable.new(_level.map).is_free(spot, radius, _level.obstacles())


func _add_around(spots: PackedVector2Array, at: Vector2, away: float) -> void:
	for i in WAYS:
		spots.append(at + Vector2.from_angle(TAU * i / WAYS) * away)


func _by_distance(spots: PackedVector2Array) -> Array[Vector2]:
	var from := _chick.position
	var sorted: Array[Vector2] = []
	for spot in spots:
		sorted.append(spot)
	sorted.sort_custom(
		func(a: Vector2, b: Vector2) -> bool:
			return a.distance_squared_to(from) < b.distance_squared_to(from)
	)
	return sorted


## Všechny kruhy, ze kterých se skládá stejná tůň.
func _pond(water: ObstacleData) -> Array[ObstacleData]:
	var pond: Array[ObstacleData] = [water]
	for part in pond:
		for other in _level.map.obstacles:
			var is_joined := part.position.distance_to(other.position) < part.radius + other.radius
			if other.kind == MapData.WATER and is_joined and not pond.has(other):
				pond.append(other)
	return pond
