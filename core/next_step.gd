class_name NextStep
extends RefCounted
## Další krok příběhu: co má kuřátko udělat a kde. Pořadí celého příběhu pro radu je jen tady.
## Čte se ze stavu hry, nic si nepamatuje. Kdo přidá do příběhu krok, přidá ho i sem a do KINDS.

## Všechny kroky v pořadí příběhu. advice_story_test.gd u každého ověří, že na něj přijde rada.
const KINDS: Array[StringName] = [
	&"water",
	&"pour",
	&"stone",
	&"stick",
	&"give",
	&"board",
	&"sickle",
	&"grass",
	&"web",
	&"mouse",
	&"song",
	&"bush",
	&"rod",
	&"feed",
	&"trap",
	&"feather",
	&"log",
	&"call",
	&"hive",
	&"haul",
	&"mailbox",
	GO,
]
## Přejít na sousední mapu.
const GO := &"go"
## Není krok příběhu, ale kdo by v noci usnul únavou, jde si dřív lehnout, kde je do čeho.
const BED := &"bed"
## Není krok příběhu, ale hladové kuřátko si říká jen o jídlo a stopy nesmí vést jinam.
const FOOD := &"food"
## Mapy, jak jdou v příběhu za sebou.
const MAPS: Array[StringName] = [&"meadow", &"web_meadow", &"wolf_forest", &"bear_forest"]
## Jak daleko od břehu se stojí, když se z vody bere, a kolik směrů se kolem ní zkouší.
const FROM_SHORE := 0.05
const SHORE_WAYS := 32
## Jak daleko před pavučinou se stojí, když se stříhá.
const BEFORE_WEB := 1.5
## Kdo je od středu leknínu takhle blízko, už na něm stojí.
const ON_PAD := 0.5
## Kruh, kterému se cesta vyhne, a jak velký je kolem ležícího medvěda.
const FOE := &"foe"
const BEAR_ROOM := 3.0
## Jak se hledá nejbližší tráva k hrabání: po jakých krocích, kolik jich je, kolika směry a jak
## daleko od jejího kraje.
const GRASS_STEP := 0.25
const GRASS_RINGS := 32
const GRASS_WAYS := 16
## Když se k nejbližší trávě musí oklikou, o kolik kruhů dál se ještě hledá rovná cesta.
const GRASS_EXTRA := 4
const INTO_GRASS := 0.35
## O kolik smí kuřátko, které tam jde, zůstat stát dřív.
const STOPS_SHORT := 0.15

var kind: StringName
var place: Vector2
## Co má hráč uvidět v bublině.
var icon: StringName
## Co přitom místo nabídne, viz Level.offer(). Prázdné, když tam stačí dojít nebo vyskočit.
var action: StringName
## Kolik z kroku už je hotové, třeba kolikátá voda. Když se změní, hráč postoupil.
var done: int
## Do jaké dálky od místa se action počítá. Hrabat jde i v záhonu, kde už žížalka není.
var reach: float = INF


func _init(
	what: StringName, at: Vector2, picture: StringName, offered: StringName = &"", so_far: int = 0
) -> void:
	kind = what
	place = at
	icon = picture
	action = offered
	done = so_far


## Vlk k úlu přijde a zase odejde sám. Hráč tím nikam nepostoupil, krok je to pořád stejný.
func counts_as() -> StringName:
	return &"hive" if kind == &"call" else kind


## Stojí tu kuřátko a nabízí se mu právě tenhle krok?
func is_offered(chick: Character, offered: StringName) -> bool:
	var is_near := chick.position.distance_to(place) <= reach
	return is_near and not action.is_empty() and offered == action


## Vrátí null, když není co radit: příběh skončil, nebo se na chvíli čeká na někoho jiného.
static func find(level: Level, chick: Character, wolf: FreeWolf) -> NextStep:
	if chick.deeds.has(Finale.SEEN):
		return _after_finale(level, chick)
	if level is MeadowLevel:
		return _on_the_meadow(level as MeadowLevel, chick)
	if level is WebLevel:
		return _behind_the_grass(level as WebLevel, chick)
	if level is ForestLevel:
		return _in_the_wolf_forest(level as ForestLevel, chick)
	if level is BearLevel:
		return _in_the_bear_forest(level as BearLevel, chick, wolf)
	return null


## Kam si na noc lehnout. Null, když na mapě není do čeho, nebo se tam nedá dojít po suchu.
static func bed(level: Level, chick: Character) -> NextStep:
	var there := Vector2.INF
	if level.map.has_home():
		there = level.map.nest()
	elif level is WebLevel and (level as WebLevel).nest_shown:
		there = level.map.places[WebLevel.BED]
	if not there.is_finite() or _is_lake_between(level, chick.position, there):
		return null
	return NextStep.new(BED, there, &"sleep", &"sleep")


## Kde se najíst: nejbližší tráva, ve které se dá hrabat. U kmene nebo záhonu se žížalkou, když už
## u něj kuřátko stojí, nebo když v okolí tráva není. Null na leknínu, nejdřív je potřeba na břeh.
static func food(level: Level, chick: Character) -> NextStep:
	var sure := _sure_food(level, chick)
	if sure and chick.position.distance_to(sure.place) <= sure.reach:
		return sure
	var grass := _nearest_grass(level, chick)
	return NextStep.new(FOOD, grass, &"worm", ChickActions.GRASS) if grass.is_finite() else sure


## Nejbližší místo v trávě, kde se hrabání nabídne, INF, když v okolí není. Přednost má to, ke
## kterému se jde rovně.
static func _nearest_grass(level: Level, chick: Character) -> Vector2:
	var from := level.map.door if level.map.is_on_home(chick.position) else chick.position
	if level.song.holds(from):
		return Vector2.INF
	var is_enough := level.dug.room(level, from) >= ChickActions.GRASS_EDGE
	if is_enough and _is_just_grass(level, chick, from, from):
		return from
	var walkable := Walkable.new(level.map)
	var walls := level.obstacles() + foes(level, chick)
	var around := Vector2.INF
	var last := GRASS_RINGS
	# Kdo stojí v něčím kruhu, třeba u medvěda, od toho nevede rovná cesta nikam.
	var is_shut_in := not walkable.is_line_clear(from, from, walls)
	# Jak daleko kterým směrem tráva určitě není. Místa se tam nezkoušejí, rada by hru zdržela.
	var none_until := PackedFloat32Array()
	none_until.resize(GRASS_WAYS)
	for ring in range(1, GRASS_RINGS + 1):
		if ring > last:
			break
		for i in GRASS_WAYS:
			var away := ring * GRASS_STEP
			if away < none_until[i]:
				continue
			var there := from + Vector2.from_angle(TAU * i / GRASS_WAYS) * away
			if not walkable.is_on_map(there, chick.data.radius):
				none_until[i] = INF
				continue
			var room := level.dug.room(level, there)
			if room < INTO_GRASS:
				none_until[i] = away + INTO_GRASS - room
				continue
			var is_clear := walkable.is_line_clear(from, there, walls)
			if not is_clear and around.is_finite():
				continue
			if not walkable.is_free(there, chick.data.radius, walls):
				continue
			if _is_lake_between(level, from, there):
				continue
			if not _is_just_grass(level, chick, from, there):
				continue
			if is_clear or is_shut_in:
				return there
			around = there
			last = ring + GRASS_EXTRA
	return around


## Nabídne se v at hrabání, když kuřátko přijde z from? Kámen, voda, keř a všechno, co se tam dá
## dělat, mají na tlačítku přednost.
static func _is_just_grass(level: Level, chick: Character, from: Vector2, at: Vector2) -> bool:
	for stop: Vector2 in [at, at.move_toward(from, STOPS_SHORT)]:
		if not ChickActions.offer_at(level, chick, stop, at).is_empty():
			return false
		if level is BearLevel and (level as BearLevel).hive.is_hit_from(stop):
			return false
	return true


## Nejbližší kmen nebo záhon, kde je žížalka. Null, když na mapě žádný není nebo je za jezerem.
static func _sure_food(level: Level, chick: Character) -> NextStep:
	var best: NextStep = null
	for spot in level.food.spots:
		if not spot.is_eaten:
			var how_near := FoodSpot.RADIUS + FoodSpot.REACH + chick.data.radius
			best = _nearer_food(level, chick, best, spot.position, how_near)
	if level.is_soil_covered:
		return best
	for i in level.map.soils.size():
		if level.worms[i] > 0:
			var how_near := level.map.soils[i].z + ChickActions.DIG_REACH
			best = _nearer_food(level, chick, best, level.map.soil_center(i), how_near)
	return best


static func _nearer_food(
	level: Level, chick: Character, best: NextStep, at: Vector2, how_near: float
) -> NextStep:
	var is_nearer := (
		best == null or at.distance_to(chick.position) < best.place.distance_to(chick.position)
	)
	if not is_nearer or _is_lake_between(level, chick.position, at):
		return best
	var step := NextStep.new(FOOD, at, &"worm", &"dig")
	step.reach = how_near
	return step


## Komu se má cesta k cíli obloukem vyhnout, protože by kuřátku ublížil. Prázdné, když nikomu.
static func foes(level: Level, chick: Character) -> Array[ObstacleData]:
	var those: Array[ObstacleData] = []
	if level is BearLevel and (level as BearLevel).bear.is_lying():
		var bear := (level as BearLevel).bear
		those.append(ObstacleData.create(FOE, bear.character.position, BEAR_ROOM))
	elif level is ForestLevel and not (level as ForestLevel).is_trap_open():
		var trapped := (level as ForestLevel).wolf
		if trapped.is_hungry() and not chick.things.has(&"fish"):
			var growls := TrappedWolf.GROWLS_AT * chick.rules.wolf_range
			those.append(ObstacleData.create(FOE, trapped.character.position, growls))
	elif level is WebLevel and (level as WebLevel).repair.phase == &"asleep":
		var den := level.map.places[&"den"]
		those.append(ObstacleData.create(FOE, den, SpiderDen.WAKES_AT))
	return those


static func _after_finale(level: Level, chick: Character) -> NextStep:
	if chick.deeds.has(Letter.TAKEN):
		return null
	if level is MeadowLevel:
		var at := (level as MeadowLevel).letter.at
		return NextStep.new(&"mailbox", at, Letter.MAILBOX, Letter.MAILBOX)
	return _go(level, chick, MAPS[0], Letter.MAILBOX)


static func _on_the_meadow(level: MeadowLevel, chick: Character) -> NextStep:
	var map := level.map
	var stump := level.stump
	if not level.water.solved:
		return _water(level, chick)
	if not level.stone_quest.solved:
		var tries := level.stone_quest.tries
		return NextStep.new(&"stone", level.stone.position, &"push", &"push", tries)
	if not level.quest.solved:
		return _stick(level, chick)
	if not stump.sickle_taken:
		var what := &"sickle" if stump.is_open else &"knock"
		return NextStep.new(&"sickle", map.stump, what, what)
	if not level.is_open():
		return NextStep.new(&"grass", map.exit, &"cut", &"cut", level.cuts)
	return _go(level, chick, MAPS[1], &"photo")


static func _water(level: MeadowLevel, chick: Character) -> NextStep:
	var bowl := level.map.bowl
	if chick.carrying == &"water":
		return NextStep.new(&"pour", bowl, &"pour", &"pour", level.water.cups)
	var shore := _shore(level, bowl, chick.data.radius)
	return NextStep.new(&"water", shore, &"drink", &"drink", level.water.cups)


static func _stick(level: MeadowLevel, chick: Character) -> NextStep:
	var gift := level.map.gift
	if level.stick.is_given:
		# Pro dřívko si veverka slézá, jen když ji kuřátko vidí. Kdo utekl, má se vrátit.
		return null if level.errands.trip.is_away() else NextStep.new(&"board", gift, &"stick")
	if chick.carrying == &"stick":
		return NextStep.new(&"give", gift, &"give", &"give")
	return NextStep.new(&"stick", level.stick.position, &"stick", &"stick")


static func _behind_the_grass(level: WebLevel, chick: Character) -> NextStep:
	if not level.is_mouse_free():
		# Pavučina je překážka a nejbližší volné místo může být za ní, kde by kuřátko nebylo vidět.
		var before := level.map.places[WebLevel.WEB] + Vector2(0, BEFORE_WEB)
		var there := _across_the_lake(level, chick, before)
		return NextStep.new(&"web", there, &"cut", &"cut", level.web_cuts)
	if not level.key_given:
		var mouse := _across_the_lake(level, chick, level.mouse.position)
		return NextStep.new(&"mouse", mouse, &"mouse")
	var song := level.song
	if not song.is_over():
		var pad := level.map.pads[song.next_pad()]
		var so_far := song.verses * level.map.pads.size() + song.next_pad()
		return NextStep.new(&"song", Vector2(pad.x, pad.y), &"note", &"", so_far)
	return _go(level, chick, MAPS[2], &"photo")


static func _in_the_wolf_forest(level: ForestLevel, chick: Character) -> NextStep:
	if level.is_wolf_free():
		return _go(level, chick, MAPS[3], &"photo")
	if level.is_trap_open():
		# Vlk píšťalku přinese sám.
		return null
	if not level.is_wolf_fed():
		return _fish(level, chick)
	if not chick.things.has(&"key"):
		return _go(level, chick, MAPS[1], &"mouse")
	return NextStep.new(&"trap", level.map.places[&"wolf"], &"key", &"key")


static func _fish(level: ForestLevel, chick: Character) -> NextStep:
	var places := level.map.places
	if chick.things.has(&"fish"):
		return NextStep.new(&"feed", places[&"wolf"], &"fish", &"fish")
	if chick.things.has(&"rod"):
		var shore := _shore(level, places[&"pond"] + Vector2.UP * 2.0, chick.data.radius)
		return NextStep.new(&"rod", shore, &"rod", &"rod")
	if level.is_branch_lying():
		return NextStep.new(&"bush", places[&"branch"], &"stick", &"stick")
	return NextStep.new(&"bush", places[&"bush"], &"cut", &"cut")


static func _in_the_bear_forest(level: BearLevel, chick: Character, wolf: FreeWolf) -> NextStep:
	var places := level.map.places
	if level.bear.is_gone() or level.bear.is_fleeing():
		# Přivolaný vlk běží ke kládě a zbytek už se stane sám.
		var is_waiting := level.bear.is_gone() and level.trunk.is_there() and not wolf.is_shown()
		return NextStep.new(&"haul", places[&"log"], &"whistle") if is_waiting else null
	# Koho pírko u vchodu minulo, toho už od klády zpátky přes medvěda nic neposílá.
	if not chick.deeds.has(FallenLog.TRIED) and not level.has_feather():
		return NextStep.new(&"feather", places[&"feather"], &"feather")
	if not level.needs_wolf():
		return NextStep.new(&"log", places[&"log"], &"push", &"push")
	if level.bear.is_lying() or not wolf.is_shown():
		# Píská se u klády, tam píšťalku nabízí i velké tlačítko. Na úl potom ukáže vlk.
		return NextStep.new(&"call", places[&"log"], &"whistle", &"", level.hive.hits)
	return NextStep.new(&"hive", places[&"hive"], &"hive", &"", level.hive.hits)


## K průchodu na sousední mapu, která je blíž k té, kde příběh pokračuje.
static func _go(level: Level, chick: Character, to: StringName, picture: StringName) -> NextStep:
	var here := MAPS.find(level.map.id())
	var next := MAPS[here + signi(MAPS.find(to) - here)]
	for gate in level.map.gates:
		if gate.leads_to == next:
			return NextStep.new(GO, _across_the_lake(level, chick, gate.place), picture)
	return null


## Suché volné místo u vody, nejblíž k towards.
static func _shore(level: Level, towards: Vector2, radius: float) -> Vector2:
	var walkable := Walkable.new(level.map)
	var best := towards
	var nearest := INF
	for water in level.map.obstacles:
		if water.kind != MapData.WATER:
			continue
		for i in SHORE_WAYS:
			var side := Vector2.from_angle(TAU * i / SHORE_WAYS)
			var there := water.position + side * (water.radius + radius + FROM_SHORE)
			var gap := there.distance_to(towards)
			if gap < nearest and walkable.is_free(there, radius, level.obstacles()):
				nearest = gap
				best = there
	return best


## Když je mezi kuřátkem a cílem jezero, vede se po leknínech, vždy na ten další.
static func _across_the_lake(level: Level, chick: Character, to: Vector2) -> Vector2:
	var row := level.song.crossing.duplicate()
	if row.is_empty() or not level.song.is_over():
		return to
	var ahead := 1.0 if to.x > _middle_of_the_lake(level) else -1.0
	if ahead < 0.0:
		row.reverse()
	for pad in row:
		var x := level.map.pads[pad].x
		if (x - chick.position.x) * ahead > ON_PAD:
			return Vector2(x, level.map.pads[pad].y)
	return to


## I ten, kdo stojí na leknínu, se musí nejdřív dostat na břeh.
static func _is_lake_between(level: Level, from: Vector2, to: Vector2) -> bool:
	if level.song.crossing.is_empty():
		return false
	var middle := _middle_of_the_lake(level)
	return level.song.holds(from) or (from.x > middle) != (to.x > middle)


static func _middle_of_the_lake(level: Level) -> float:
	var row := level.song.crossing
	return (level.map.pads[row[0]].x + level.map.pads[row[-1]].x) / 2.0
