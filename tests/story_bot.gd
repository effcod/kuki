class_name StoryBot
extends BotPlayer
## Projde celý příběh, levely 1 až 4 i závěr, z kteréhokoli místa. Co dělat dál, pozná jen ze
## stavu hry, takže umí pokračovat i v načtené hře.

const MAPS: Array[StringName] = [&"meadow", &"web_meadow", &"wolf_forest", &"bear_forest"]
## Jí dřív, než se nad hlavou ukáže žížalka. Do té doby by příběh dohrál skoro vždycky bez jídla.
const HUNGRY := 0.45
const TIRED := 0.15
## Hladí, jakmile to kuřátku znatelně přidá.
const WANTS_PETTING := 0.9
const PETS := 3
## Břehy jezera, odkud se jde na lekníny a kam se z nich vyjde.
const SHORES: Array[Vector2] = [Vector2(9.2, 0.1), Vector2(20.0, 0.1)]
const MIDDLE_OF_THE_LAKE := 14.5
## Kam z leknínu bezpečně doskočí.
const HOP := 2.4
## Jak dlouho hráči trvá, než na potopený splávek klepne.
const REACTS := 0.3

## Ťuká na vajíčko? Jinak se vylíhne samo a kuřátko začíná hladové.
var helps_to_hatch: bool = true
## Na které mapě se schválně připraví o všechna srdíčka.
var loses_on: StringName = &""
## Na které mapě počká do večera a vyspí se, než půjde dál.
var sleeps_on: StringName = &""
## Celou hru probdí: nejde si lehnout a včas se nají, takže ani neusne únavou.
var never_sleeps: bool = false
## Po které události hru zavře a spustí znovu.
var restarts_after: StringName = &""
## Má kuřátko po načtení všechno, co mělo, když hráč hru zavřel?
var kept_after_restart: bool = false
## Medvědím lesem projde potichu a bez vlka. Jinak si ho zavolá k úlu i ke kládě.
var goes_quietly: bool = false
## Vezme si bílé pírko za lekníny? Příběh ho nepotřebuje.
var takes_white_feather: bool = true
## Kolikrát kde spalo a kolikrát kde přišlo o všechna srdíčka.
var nights: Dictionary[StringName, int] = {}
var defeats: Dictionary[StringName, int] = {}
var _goal: String = ""
var _tries_left: int = 0
var _petted: int = 0
var _day: int = 0
var _was_asleep: bool = false
var _was_defeated: bool = false


## Hraje, dokud neplatí is_done, nebo dokud něco není špatně.
func play(is_done: Callable) -> void:
	while is_ok() and not is_done.call():
		_think()


func step(way: Vector2 = Vector2.ZERO) -> void:
	super(way)
	var is_told := game.hatching != null or game.finale != null
	if game.is_sleeping() and not _was_asleep and not is_told:
		nights[where()] = nights.get(where(), 0) + 1
		if where() == sleeps_on:
			sleeps_on = &""
	if game.is_defeated() and not _was_defeated:
		defeats[where()] = defeats.get(where(), 0) + 1
	_was_asleep = game.is_sleeping()
	_was_defeated = game.is_defeated()


func _aim(goal: String) -> void:
	_attempt(goal != _goal, goal)
	_goal = goal


## Hlídá, že se bot netočí pořád dokola na jedné věci.
func _attempt(is_new_goal: bool, name: String) -> void:
	_tries_left = 40 if is_new_goal else _tries_left - 1
	if _tries_left <= 0:
		give_up("Nedaří se: " + name)


func _think() -> void:
	if game.hatching:
		_hatch()
		return
	if not is_free():
		step()
		return
	if has_seen(restarts_after):
		_restart_once()
		return
	var chick := game.chick
	if _is_chased():
		flee()
	elif game.map.is_on_home(at()) and not _is_bedtime():
		_leave_home()
	elif _needs_calm():
		_go_on()
	elif chick.energy.value < HUNGRY and _food() and not game.level.song.holds(at()):
		_eat()
	elif chick.energy.value < WANTS_PETTING and _may_pet():
		_petted += 1
		press(&"pet")
		wait(1.5)
	elif _is_bedtime() and where() == &"meadow":
		_sleep_at_home()
	elif _is_bedtime() and _has_nest() and at().x < MIDDLE_OF_THE_LAKE:
		_sleep_in_the_nest()
	else:
		_go_on()


## Rovně po bodech bez hledání cesty, třeba po leknínech.
func follow(points: Array[Vector2], near: float = 0.25, patience: float = 6.0) -> bool:
	for point in points:
		var end := seconds + patience
		while at().distance_to(point) > near:
			if seconds > end or not is_free():
				return false
			step(at().direction_to(point))
	return true


func jump_and_land() -> void:
	press(&"jump")
	step()
	wait_for(func() -> bool: return not game.chick.leap.is_airborne(), 3.0)


## Dojde na mapu, i přes několik jiných. Hotovým příběhem, úkoly cestou neplní.
func travel_to(map: StringName) -> void:
	while is_ok() and where() != map:
		var here := MAPS.find(where())
		if not is_free():
			step()
		elif game.map.is_on_home(at()):
			_leave_home()
		else:
			go_to(MAPS[here + signi(MAPS.find(map) - here)])


## Náhodně chodí, skáče a z rozběhu létá.
func wander(how_long: float, random: RandomNumberGenerator) -> void:
	var end := seconds + how_long
	while is_ok() and seconds < end:
		var way := Vector2.from_angle(random.randf() * TAU) * random.randf_range(0.0, 1.4)
		for _i in random.randi_range(5, 60):
			if random.randf() < 0.02:
				press(&"jump")
			step(way)


## Odvalí nejbližší kámen a sní, co je pod ním. Kam se k němu dojít nedá, tam to nechá být.
func roll_a_rock() -> void:
	var rocks := game.level.rocks
	var nearest := -1
	for i in rocks.rocks.size():
		var gap := at().distance_to(rocks.rocks[i].position)
		var best := INF if nearest < 0 else at().distance_to(rocks.rocks[nearest].position)
		if not rocks.is_rolled(i) and gap < best:
			nearest = i
	if nearest < 0:
		return
	var rock := rocks.rocks[nearest]
	if not walk_to(spot_by(rock.position, rock.radius + 0.6), 0.15, 30.0):
		return
	while is_ok() and not rocks.is_rolled(nearest) and act(&"push"):
		pass
	if rocks.is_worm_out(nearest) and walk_to(spot_by(rock.worm, 1.1), 0.15, 10.0):
		act(&"dig")


func _go_on() -> void:
	match where():
		&"meadow":
			_on_the_meadow()
		&"web_meadow":
			_behind_the_grass()
		&"wolf_forest":
			_in_the_wolf_forest()
		&"bear_forest":
			_in_the_bear_forest()


func _hatch() -> void:
	if helps_to_hatch and game.hatching.wants_taps():
		press(&"act")
		wait(0.8)
	elif game.hatching.can_pet():
		wait(3.0)
		press(&"pet")
	step()


func _restart_once() -> void:
	restarts_after = &""
	var before := game.chick.things + game.chick.deeds
	restart()
	var after := game.chick.things + game.chick.deeds
	kept_after_restart = before.all(func(name: StringName) -> bool: return after.has(name))


# --- co platí všude


func _is_bedtime() -> bool:
	return game.clock.is_dusk() and not never_sleeps


func _has_nest() -> bool:
	return game.level is WebLevel and (game.level as WebLevel).nest_shown


func _may_pet() -> bool:
	if _day != game.clock.day:
		_day = game.clock.day
		_petted = 0
	return _petted < PETS and not is_busy()


func _food() -> NextStep:
	return NextStep.food(game.level, game.chick)


func _eat() -> void:
	_aim("jídlo")
	# Malé tlačítko se ukáže až chvíli po tom, co kuřátko do trávy vejde.
	if game.nearby == ChickActions.GRASS:
		wait_for(_can_dig, 1.0)
	if _can_dig():
		_dig()
		return
	var food := _food()
	# U kmene se hrabání nabízí, kde kuřátko stojí, do něj se jít nedá.
	var is_grass := food.action == ChickActions.GRASS
	if not is_grass and offered() == &"dig":
		act(&"dig")
	elif _cross_to(food.place) and walk_to(food.place, 0.15 if is_grass else 0.45):
		if not is_grass:
			act(&"dig")


## Jednou hrábne v trávě, kde stojí.
func _dig() -> void:
	if wait_for(func() -> bool: return not is_busy(), 2.0):
		press(&"dig")
		wait_for(func() -> bool: return not is_free() or not is_busy(), 8.0)


func _leave_home() -> void:
	_aim("ven z domečku")
	var route := game.map.home_route
	for _i in 360:
		if not game.map.is_on_home(at()) or not is_free():
			return
		step(route[-1].direction_to(route[1]))


func _sleep_at_home() -> void:
	_aim("spánek v domečku")
	var route := game.map.home_route
	if not game.map.is_on_home(at()) and not walk_to(game.map.door, 0.35):
		return
	for _i in 450:
		if game._night.is_offered(game.level) or not is_free():
			break
		step(route[1].direction_to(route[-1]))
	act(&"sleep")


func _sleep_in_the_nest() -> void:
	_aim("spánek v hnízdě")
	if walk_to(spot_by(place(&"bed"), 1.0), 0.2):
		act(&"sleep")


## Kde není domeček ani hnízdo, usne, kde stojí, ale jen unavené. Chodit se kvůli tomu unavovat
## by trvalo celé minuty, únavu proto dostane rovnou.
func _sleep_outside() -> void:
	if game.clock.is_night():
		game.chick.energy.value = minf(game.chick.energy.value, TIRED)
	wait(Night.DOZES_AFTER + 0.5)


func go_to(map: StringName) -> void:
	if sleeps_on == where():
		_sleep_outside()
		return
	_aim("na mapu " + map)
	for gate in game.map.gates:
		if gate.leads_to == map and _cross_to(gate.place):
			walk_to(gate.place, 0.1)


## Schválně přijde o všechna srdíčka.
func lose_all(danger: Vector2, near: float) -> void:
	_aim("přijít o srdíčka")
	is_reckless = true
	for _i in roundi(240.0 / TICK):
		if not is_ok() or game.is_defeated():
			break
		var bear := _bear()
		var target := bear.character.position if bear else danger
		if not is_free():
			step()
		elif at().distance_to(target) > near:
			step(at().direction_to(_way_to(target)))
		elif bear and bear.is_lying():
			jump_and_land()
		else:
			step()
	is_reckless = false
	loses_on = &""
	if not game.is_defeated():
		give_up("O srdíčka nešlo přijít")


# --- level 1


func _on_the_meadow() -> void:
	var level := game.meadow
	var map := game.map
	var carries := game.chick.carrying
	if game.chick.deeds.has(Finale.SEEN) and not game.chick.deeds.has(Letter.ENDED):
		_open_the_mailbox(level.letter)
	elif not level.water.solved:
		bring_water()
	elif not level.stone_quest.solved:
		_aim("kámen")
		if walk_to(level.stone.position + Vector2(0, 1.15), 0.2):
			act(&"push")
	elif not level.stick.is_given and carries == &"stick":
		_aim("dát dřívko")
		if walk_to(map.gift + Vector2(0, 0.6), 0.3):
			act(&"give", 14.0)
	elif not level.stick.is_given:
		_aim("vzít dřívko")
		if walk_to(level.stick.position, 0.7):
			act(&"stick")
	elif not level.stump.sickle_taken:
		_aim("srp z pařezu")
		if walk_to(map.stump + Vector2(0, 1.3), 0.25) and not act(&"sickle", 1.0):
			wait(1.0)
	elif not level.is_open():
		_aim("posekat trávu")
		if walk_to(map.gates[0].place + Vector2(-1.4, 0), 0.2):
			act(&"cut")
	else:
		go_to(&"web_meadow")


## Jeden krok k napití veverky: nabere vodu, nebo ji nalije. Funguje i po příběhu, když má zase
## žízeň.
func bring_water() -> void:
	var map := game.map
	var cups := game.meadow.water.cups
	if game.chick.carrying == &"water":
		_aim("nalít vodu %d" % cups)
		if walk_to(spot_by(map.bowl, 1.0), 0.2):
			act(&"pour")
	else:
		_aim("nabrat vodu %d" % cups)
		var by_water := func(there: Vector2) -> bool: return map.water_distance(there) <= 0.7
		if walk_to(spot(map.bowl, by_water, 14.0), 0.15):
			act(&"drink")


func _open_the_mailbox(letter: Letter) -> void:
	_aim("schránka")
	if letter.is_waiting():
		var reach := func(there: Vector2) -> bool: return there.distance_to(letter.at) <= 1.3
		if walk_to(spot(letter.at, reach), 0.1):
			act(Letter.MAILBOX)
	else:
		wait(1.0)


# --- level 2


func _behind_the_grass() -> void:
	var level := game.level as WebLevel
	if not level.is_mouse_free():
		_aim("pavučina")
		if walk_to(place(&"web") + Vector2(0, 1.5), 0.3):
			act(&"cut")
	elif not level.key_given:
		_follow_the_mouse(level.mouse.position)
	elif not level.leaves.is_gone:
		_aim("listí")
		var by_leaves := func(there: Vector2) -> bool: return level.leaves.is_by(there, 0.38)
		if walk_to(spot(level.leaves.position, by_leaves), 0.2):
			act(&"dig")
	elif loses_on == where():
		if level.repair.phase == &"asleep":
			lose_all(place(&"den"), 1.4)
		else:
			_aim("počkat, až půjde pavouk spát")
			wait(4.0)
	elif takes_white_feather and level.offers_white_feather:
		_take_the_white_feather()
	else:
		go_to(&"wolf_forest")


func _take_the_white_feather() -> void:
	_aim("bílé pírko")
	if _cross_to(game.map.white_feather):
		walk_to(game.map.white_feather, 0.3)


func _follow_the_mouse(mouse: Vector2) -> void:
	if _goal != "za myškou":
		_aim("za myškou")
	if at().distance_to(mouse) <= 1.9:
		wait(0.3)
		return
	var beside := func(there: Vector2) -> bool: return there.distance_to(mouse) > 0.9
	walk_to(spot(mouse, beside, 4.0), 0.5, 1.2)


## Kdo ještě skáče podle žáby, je na druhé straně, až když písničku dokončí.
func _is_across() -> bool:
	return at().x > MIDDLE_OF_THE_LAKE and game.level.song.is_over()


func _has_crossed_to(to: Vector2) -> bool:
	return (to.x > MIDDLE_OF_THE_LAKE) == _is_across()


## Kudy na druhou stranu jezera. Vrátí true, když už tam kuřátko je.
func _cross_to(to: Vector2) -> bool:
	if where() != &"web_meadow":
		return true
	var is_across := _is_across()
	if _has_crossed_to(to):
		return true
	if not game.level.song.is_over():
		_sing()
		return false
	var row: Array[Vector2] = []
	for pad in game.level.song.crossing:
		row.append(_pad(pad))
	if is_across:
		row.reverse()
	if not walk_to(SHORES[1 if is_across else 0], 0.35):
		return false
	# Z rozběhu by vycvičené kuřátko odletělo jinam.
	wait(0.3)
	for leaf in row:
		wait_for(func() -> bool: return not is_busy(), 5.0)
		_hop(leaf)
		if at().distance_to(leaf) > 0.5:
			wait(4.0)
			return false
	return follow([SHORES[0 if is_across else 1]], 0.4)


func _pad(index: int) -> Vector2:
	return Vector2(game.map.pads[index].x, game.map.pads[index].y)


## Poslechne si, co žába zpívá, a skočí na další leknín.
func _sing() -> void:
	var song := game.level.song
	_aim("písnička %d.%d" % [song.verses, song.next_pad()])
	var target := _pad(song.next_pad())
	if not song.holds(at()):
		var on_shore := func(there: Vector2) -> bool: return there.x < 12.5
		var shore := spot(target, on_shore, 2.3)
		if not walk_to(shore if shore.is_finite() else SHORES[0], 0.3):
			return
	wait_for(func() -> bool: return song.lit == song.next_pad(), 9.0)
	wait_for(func() -> bool: return song.lit < 0, 5.0)
	if not is_free() or song.is_over():
		return
	target = _pad(song.next_pad())
	if at().distance_to(target) <= HOP:
		_hop(target)
		return
	# Další sloka začíná jinde, dojde se k ní po hotových leknínech.
	var next := _next_leaf(target)
	if next.is_finite():
		_hop(next)
	else:
		follow([SHORES[0]], 0.6, 4.0)


## Kam po hotových leknínech teď skočit, aby to k cíli bylo nejmíň skoků. INF, když to nejde.
func _next_leaf(target: Vector2) -> Vector2:
	var reached: Array[Vector2] = [target]
	var i := 0
	while i < reached.size():
		for pad in game.map.pads.size():
			var leaf := _pad(pad)
			if not game.level.song.is_solid(pad) or reached.has(leaf):
				continue
			if leaf.distance_to(reached[i]) <= HOP:
				reached.append(leaf)
		# Hledá se od cíle, první dosažitelný je proto nejlepší.
		if i > 0 and reached[i].distance_to(at()) <= HOP and reached[i].distance_to(at()) > 0.5:
			return reached[i]
		i += 1
	return Vector2.INF


## Otočí se k leknínu a skočí. Na první ze sloky se v lehčí hře dojde i pěšky.
func _hop(target: Vector2) -> void:
	var song := game.level.song
	var before := [song.verses, song.next_pad()]
	for _i in 2:
		step(at().direction_to(target))
	if [song.verses, song.next_pad()] == before:
		jump_and_land()
		wait(0.15)


# --- level 3


func _in_the_wolf_forest() -> void:
	var level := game.level as ForestLevel
	var things := game.chick.things
	var wolf := place(&"wolf")
	if level.is_trap_open():
		_with_the_trap_open(level)
	elif loses_on == where() and things.has(&"rod"):
		lose_all(wolf, 1.65)
	elif level.is_wolf_fed():
		_aim("odemknout past")
		if not level.wolf.is_calm():
			wait(0.5)
		elif walk_to(spot_by(wolf, 1.95), 0.12):
			act(&"key")
	elif things.has(&"fish"):
		_aim("nakrmit vlka")
		if walk_to(wolf + Vector2(-2.6, 2.9), 0.25):
			act(&"fish")
	elif things.has(&"rod"):
		_aim("ryba")
		var by_pond := func(there: Vector2) -> bool: return game.map.water_distance(there) <= 0.9
		if walk_to(spot(place(&"pond") + Vector2(0, -2.2), by_pond, 5.0), 0.2):
			_fish(level.fishing)
	else:
		_aim("prut")
		if level.is_branch_lying():
			if walk_to(place(&"branch") + Vector2(0, 0.8), 0.3):
				act(&"stick")
		elif walk_to(place(&"bush") + Vector2(0, 1.6), 0.25):
			act(&"cut")


## Nejdřív vysvobodí druhé kuřátko, potom počká na píšťalku a na rozestoupené smrky.
func _with_the_trap_open(level: ForestLevel) -> void:
	if level.rescue.is_needed():
		_aim("vysvobodit kuřátko")
		if walk_to(place(&"thicket") + Vector2(0, 1.4), 0.3):
			act(&"stick")
	elif level.rescue.is_way_open():
		go_to(&"bear_forest")
	else:
		_aim("počkat na píšťalku")
		wait(1.0)


func _fish(fishing: Fishing) -> void:
	if not wait_for(func() -> bool: return offered() == &"rod" and not is_busy(), 3.0):
		return
	press(&"act")
	while is_free() and game.chick.is_tapped():
		if fishing.is_biting():
			wait(REACTS)
			press(&"act")
		step()


# --- level 4


func _bear() -> Bear:
	return (game.level as BearLevel).bear if game.level is BearLevel else null


## Kolem medvěda, který není na svém místě, se nejí ani nehladí.
func _needs_calm() -> bool:
	return _bear() != null and not _bear().is_lying() and not _bear().is_gone()


func _is_chased() -> bool:
	return _bear() != null and _bear().is_hunting() and not game.wolf.is_shown()


func _should_drop_everything() -> bool:
	return _is_chased() and not is_reckless


## Kdo vidí medvěda vrtět se nebo koukat, zastaví.
func _should_freeze() -> bool:
	var bear := _bear()
	if bear == null or is_reckless or not bear.phase in [&"stirring", &"watching"]:
		return false
	return bear.distance() <= bear.data.sneak_within + 0.3


## Zvířatům, která kousnou, se hráč vyhne obloukem.
func _avoided() -> ObstacleData:
	var bear := _bear()
	if bear != null:
		if bear.is_lying():
			return ObstacleData.create(&"foe", bear.character.position, 3.0)
	elif game.level is ForestLevel:
		var level := game.level as ForestLevel
		var is_angry := level.wolf.is_hungry() and not game.chick.things.has(&"fish")
		if is_angry and not level.is_trap_open():
			return ObstacleData.create(&"foe", place(&"wolf"), 3.2)
	elif game.level is WebLevel and (game.level as WebLevel).repair.phase == &"asleep":
		return ObstacleData.create(&"foe", place(&"den"), 2.4)
	return null


## Skokem vedle něj a pohybem, když otevře oko.
func wake_the_bear() -> void:
	for _i in 10:
		if not is_ok() or _bear().is_hunting():
			return
		jump_and_land()


## Do křoví nebo na kraj lesa, tam medvěd nejde. Radši ne přes něj.
func flee() -> void:
	_aim("útěk před medvědem")
	var bear := _bear()
	var towards := at().direction_to(bear.character.position)
	var best := game.map.door
	var shortest := INF
	var places: Array[Vector2] = [game.map.door]
	for i in range(1, 7):
		places.append(place(StringName("burrow_%d" % i)))
	for there in places:
		var far := at().distance_to(there)
		if at().direction_to(there).dot(towards) > 0.3:
			far += 12.0
		if far < shortest:
			shortest = far
			best = there
	walk_to(spot(best, func(_there: Vector2) -> bool: return true, 3.0), 0.3, 15.0, true)
	wait_for(func() -> bool: return not is_free() or not bear.is_hunting(), 20.0)
	wait_for(func() -> bool: return not is_free() or bear.is_lying(), 25.0)


func _in_the_bear_forest() -> void:
	var level := game.level as BearLevel
	var bear := level.bear
	var hive := place(&"hive")
	if bear.is_gone():
		_aim("kláda podruhé")
		if not goes_quietly and not game.wolf.is_shown():
			press(&"whistle")
			wait(1.0)
		elif walk_to(_by_log(), 0.15):
			if goes_quietly or level.has_wolf_to_help:
				act(&"push")
			else:
				wait(0.5)
	elif not game.chick.deeds.has(FallenLog.TRIED):
		_aim("kláda")
		if walk_to(_by_log(), 0.15):
			act(&"push")
	elif sleeps_on == where():
		_sleep_outside()
	elif loses_on == where():
		lose_all(Vector2.ZERO, 1.9)
	elif bear.is_fleeing():
		wait(0.5)
	elif game.wolf.is_shown() or (goes_quietly and bear.is_lying()):
		if _goal != "úl":
			_aim("úl")
		if at().distance_to(hive) > 1.2:
			_go_under_the_hive()
		else:
			jump_and_land()
			wait(0.3)
	elif not bear.is_lying():
		wait(0.5)
	else:
		_aim("zavolat vlka")
		if walk_to(spot_by(place(&"burrow_6"), 3.0), 0.4):
			press(&"whistle")
			wait(0.5)


func _go_under_the_hive() -> void:
	walk_to(place(&"hive") + Vector2(-0.3, 0.6), 0.5, 12.0)


func _by_log() -> Vector2:
	return (game.level as BearLevel).trunk.center() + Vector2(-0.2, 1.05)
