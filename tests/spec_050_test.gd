extends TapThingsSuite
## Zadání 050: ťuknutím na věc k ní kuřátko dojde a udělá, co by tam udělalo hlavní tlačítko.

## Každý řádek: mapa, co se připraví, na co se ťukne a co kuřátko začne dělat.
const USED: Array[Array] = [
	[&"meadow", &"", &"water", &"drink"],
	[&"meadow", &"water", &"bowl", &"pour"],
	[&"meadow", &"water", &"squirrel", &"pour"],
	[&"meadow", &"", &"stone", &"push"],
	[&"meadow", &"free_stick", &"stick", &"take"],
	[&"meadow", &"has_stick", &"tree", &"give"],
	[&"meadow", &"has_stick", &"squirrel", &"give"],
	[&"meadow", &"", &"stump", &"knock"],
	[&"meadow", &"open_stump", &"stump", &"take"],
	[&"meadow", &"", &"rock", &"push"],
	[&"meadow", &"worm", &"worm", &"dig"],
	[&"meadow", &"dug", &"dug", &"dig"],
	[&"meadow", &"", &"food_log", &"dig"],
	[&"meadow", &"sickle", &"grass", &"cut"],
	[&"meadow", &"letter", &"mailbox", &"take"],
	[&"web_meadow", &"sickle", &"web", &"cut"],
	[&"web_meadow", &"sickle", &"mouse", &"cut"],
	[&"web_meadow", &"free_mouse", &"leaves", &"dig"],
	[&"web_meadow", &"", &"rock", &"push"],
	[&"wolf_forest", &"sickle", &"bush", &"cut"],
	[&"wolf_forest", &"branch", &"branch", &"take"],
	[&"wolf_forest", &"rod", &"water", &"fish"],
	[&"wolf_forest", &"fish", &"trapped_wolf", &"throw"],
	[&"wolf_forest", &"key", &"trapped_wolf", &"open"],
	[&"wolf_forest", &"open_trap", &"thicket", &"take"],
	[&"wolf_forest", &"dug", &"dug", &"dig"],
	[&"bear_forest", &"dug", &"dug", &"dig"],
	[&"bear_forest", &"", &"log", &"push"],
]

## Kde se spí jako doma.
const BEDS: Array[Array] = [
	[&"meadow", &"home"],
	[&"web_meadow", &"nest"],
	[&"wolf_forest", &"thicket"],
	[&"bear_forest", &"burrow"]
]

## Za čím by kuřátko nebylo vidět.
const BIG: Array[Array] = [
	[&"meadow", &"mother"],
	[&"bear_forest", &"bear"],
	[&"bear_forest", &"log"],
	[&"wolf_forest", &"thicket"],
	[&"wolf_forest", &"spruce"],
]


func test_tapped_thing_is_used(
	map: StringName, ready: StringName, what: StringName, does: StringName, _test_parameters := USED
) -> void:
	_open(map)
	_prepare(ready)
	var starts := _starts(_thing(what).seen_at(), 4.5)
	assert_array(starts).is_not_empty()
	for start in starts:
		_open(map)
		_prepare(ready)
		_chick().position = start
		_done.clear()
		_tap(what, start)
		_arrive()
		if what == &"water" and does == &"fish":
			assert_bool(_chick().is_tapped()).is_true()
		var note := "%s z %s: %s, stojí na %s" % [what, start, _done, _chick().position]
		assert_array(_done).override_failure_message(note).contains([does])


func test_every_tap_is_one_push() -> void:
	_open(&"meadow")
	_chick().position = _game.meadow.stone.position + Vector2(0, 3.0)
	for pushes in range(1, StoneQuest.NEEDED + 1):
		_tap(&"stone")
		_arrive()
		_run(1.0)
		assert_int(_game.meadow.stone_quest.tries).is_equal(pushes)


func test_tap_during_a_push_is_the_next_push() -> void:
	_open(&"meadow")
	_tap(&"stone")
	while _game.is_going:
		_run(TICK)
	assert_array(_done).contains_exactly([&"push"])
	_tap(&"stone")
	_run(Level.PUSH_SECONDS * 2.5)
	assert_int(_game.meadow.stone_quest.tries).is_equal(mini(2, StoneQuest.NEEDED))


## Na co nemá čím, k tomu jen přijde.
func test_nothing_happens_where_nothing_is_offered() -> void:
	for row: Array in [
		[&"meadow", &"grass"],
		[&"meadow", &"bowl"],
		[&"meadow", &"tree"],
		[&"meadow", &"squirrel"],
		[&"web_meadow", &"web"],
		[&"web_meadow", &"frog"],
		[&"wolf_forest", &"bush"],
		[&"wolf_forest", &"thicket"],
	]:
		var map: StringName = row[0]
		var what: StringName = row[1]
		_open(map)
		_chick().things.clear()
		var at := _thing(what).seen_at()
		_chick().position = _starts(at, 4.5)[0]
		_done.clear()
		_tap(what)
		_arrive()
		var note := "%s: %s, stojí na %s" % [what, _done, _chick().position]
		assert_array(_done).override_failure_message(note).not_contains(
			[&"dig", &"push", &"cut", &"drink", &"pour", &"give"]
		)
		assert_float(_chick().position.distance_to(at)).override_failure_message(note).is_less(3.0)


## Kdo se u vody nemůže napít ani chytat, dojde na břeh, který je nejblíž jemu, ne prstu.
func test_water_without_an_offer_leads_to_the_nearest_shore() -> void:
	_open(&"wolf_forest")
	var water := _thing(&"water")
	assert_bool(water.is_useful).is_false()
	_chick().position = water.stands + Vector2(0, -4.5)
	_tap(&"water")
	_arrive()
	assert_float(_chick().position.y).is_less(water.stands.y - 1.0)
	assert_float(_game.map.water_distance(_chick().position)).is_less(0.7)


func test_hungry_wolf_does_not_bite_who_only_came_to_see_him() -> void:
	_open(&"wolf_forest")
	_chick().position = _game.map.places[&"wolf"] + Vector2(-6.0, 3.0)
	_tap(&"trapped_wolf")
	_arrive()
	_run(3.0)
	assert_array(_seen).contains([&"wolf_growled"]).not_contains([&"bitten"])
	assert_float(_chick().position.distance_to(_game.map.places[&"wolf"])).is_less(3.2)


func test_chick_follows_an_animal_that_walks_away() -> void:
	_open(&"web_meadow")
	_prepare(&"free_mouse")
	var mouse := (_game.level as WebLevel).mouse
	mouse.position = Vector2(-10.0, 0.0)
	_chick().position = Vector2(-16.0, 0.0)
	_tap(&"mouse")
	for _i in 60:
		mouse.position.x += 0.05
		_run(TICK)
	assert_bool(_game.is_going).is_true()
	_arrive()
	assert_float(_chick().position.distance_to(mouse.position)).is_less(1.4)
	assert_array(_done).not_contains([&"dig", &"push"])


func test_gate_is_crossed() -> void:
	_open(&"web_meadow")
	_chick().position = Vector2(-18.0, 0.5)
	_tap(&"gate", Vector2(-24.0, 0.0))
	_arrive()
	assert_str(_game.map.id()).is_equal("meadow")


func test_first_tap_on_a_bed_only_goes_there_and_the_next_one_sleeps(
	map: StringName, what: StringName, _test_parameters := BEDS
) -> void:
	_open_by_bed(map, what)
	_tap_bed(what)
	_arrive()
	_run(5.0)
	assert_bool(_game.is_sleeping()).is_false()
	_tap_bed(what)
	_run(0.2)
	assert_bool(_game.is_sleeping()).is_true()


## Dítě ťuká pořád dokola, jednou rychleji a jednou pomaleji. Usne, až když si dá pauzu.
func test_impatient_tapping_never_skips_the_day(
	map: StringName, what: StringName, _test_parameters := BEDS
) -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = 1
	for every: float in [0.25, 0.4, 0.6, 0.8]:
		_open_by_bed(map, what)
		var left := 20.0
		while left > 0.0:
			_tap_bed(what)
			var pause := every * dice.randf_range(0.5, 1.5)
			_run(pause)
			left -= pause
			var note := "%s po %s s: usnulo %s s před koncem" % [what, every, left]
			assert_bool(_game.is_sleeping()).override_failure_message(note).is_false()
		_run(Night.LONE_TAP + 0.5)
		_tap_bed(what)
		_run(0.2)
		assert_bool(_game.is_sleeping()).is_true()


## I pohlazení je ťuknutí. Kdo se do postele netrefil a hladil, hned dalším ťuknutím nespí.
func test_petting_counts_as_a_tap() -> void:
	_open_by_bed(&"meadow", &"home")
	_tap_bed(&"home")
	_arrive()
	_run(5.0)
	_game.pet()
	_run(0.6)
	_tap_bed(&"home")
	_run(0.2)
	assert_bool(_game.is_sleeping()).is_false()


func test_tap_on_a_wall_or_roof_of_home_does_not_sleep() -> void:
	_open_by_bed(&"meadow", &"home")
	_tap_bed(&"home")
	_arrive()
	var stands := _chick().position
	for beside: Vector2 in [Vector2(-3.5, -1), Vector2(3.5, -4), Vector2(0, -6)]:
		_run(5.0)
		_tap_bed(&"home", beside)
		_run(1.0)
		var note := "Prst o %s vedle" % beside
		assert_bool(_game.is_sleeping()).override_failure_message(note).is_false()
		assert_float(_chick().position.distance_to(stands)).is_less(TapThings.BESIDE)


## Ráno spát nejde a kuřátko u postele už stojí. Ťuknutí na domeček ho proto vyvede ven.
func test_tap_on_home_in_the_morning_leads_out() -> void:
	_open_by_bed(&"meadow", &"home")
	_chick().position = _game.map.home_route[-1]
	_game._night.is_still_home = true
	_run(2.0)
	for _i in 12:
		if _game._night.is_still_home:
			_tap_bed(&"home", Vector2(0, -3))
			_run(0.4)
	_arrive()
	assert_bool(_game.map.is_on_home(_chick().position)).is_false()
	assert_float(_chick().position.distance_to(_game.map.door)).is_less(0.3)
	_tap_bed(&"home")
	_arrive()
	assert_float(_chick().position.distance_to(_game.map.home_route[-1])).is_less(0.3)
	assert_bool(_game.is_sleeping()).is_false()


## Věci drží toho, kdo je našel. Kdyby on držel je, zůstal by v paměti seznam z každého ťuknutí.
func test_tapping_leaves_nothing_in_memory() -> void:
	for map: StringName in [&"meadow", &"web_meadow", &"wolf_forest", &"bear_forest"]:
		_open(map)
		_tap_everything()
		var before := Performance.get_monitor(Performance.OBJECT_COUNT)
		for _i in 20:
			_tap_everything()
		var after := Performance.get_monitor(Performance.OBJECT_COUNT)
		(
			assert_float(after - before)
			. override_failure_message("%s: přibylo %d objektů" % [map, after - before])
			. is_less_equal(0.0)
		)


func _tap_everything() -> void:
	var things := _game.tap_things
	# Půlku seznamu nikdo nezkouší, jako když na něj prst nemířil.
	for i in range(0, things.size(), 2):
		things[i].settle()
		_game.go(things[i])
	_game.stand_still()


## Den, kdy jde spát, a kuřátko kousek od postele.
func _open_by_bed(map: StringName, what: StringName) -> void:
	_open(map)
	if map == &"web_meadow":
		(_game.level as WebLevel).nest_shown = true
		(_game.level as WebLevel).key_given = true
		(_game.level as WebLevel).web_cuts = WebLevel.WEB_CUTS
	if map == &"wolf_forest":
		_chick().deeds.append_array([&"trap_open", Friend.FREE] as Array[StringName])
	if map == &"bear_forest":
		(_game.level as BearLevel).bear.leave()
	var bed := _thing(what).seen_at()
	_chick().position = _game.map.door if map == &"meadow" else _starts(bed, 4.5)[0]
	_run(TICK)


## Ťuknutí na postel, nebo o kus vedle ní.
func _tap_bed(what: StringName, beside: Vector2 = Vector2.ZERO) -> void:
	var bed := Vector2.ZERO
	match what:
		&"home":
			bed = _game.map.nest() + TapThings.NEST_AT_HOME.get_center()
		&"nest":
			bed = _game.level.nest
		&"burrow", &"thicket":
			bed = _thing(what, _chick().position).seen_at()
	var best: TapGoal = null
	for goal in _game.tap_things:
		var is_nearer := best == null or _gap(goal) < _gap(best)
		if goal.what == what and is_nearer:
			best = goal
	best.settle(bed + beside)
	_game.go(best)


func _gap(goal: TapGoal) -> float:
	return goal.seen_at().distance_to(_chick().position)


## Za mámou, medvědem, houštím ani kládou by kuřátko nebylo vidět. Dojde před ně, ať vychází
## odkudkoli. Smrk vpravo od houští stojí tak, že i místo těsně před ním je za houštím.
func test_big_thing_or_animal_is_never_between_the_chick_and_the_camera(
	map: StringName, what: StringName, _test_parameters := BIG
) -> void:
	_open(map)
	if what == &"mother":
		_chick().remember(Finale.SEEN)
		_run(1.0)
	if map == &"bear_forest":
		# Kláda má zůstat ležet a medvěd spát, i když do ní kuřátko strčí tolikrát.
		var trunk := (_game.level as BearLevel).trunk
		trunk.needs = 1000
		trunk.cracks_from = 1000
	var at := _thing(what, Vector2(12.8, -9.2)).seen_at()
	var covers: Array[TapGoal] = [_thing(what, at)]
	for goal in _game.tap_things:
		if goal.top() >= TapThings.HIDES:
			covers.append(goal)
	var starts := _starts(at, 3.0, 12) + _starts(at, 5.0, 12)
	assert_int(starts.size()).is_greater(5)
	for start in starts:
		_chick().position = start
		_tap(what, at)
		_arrive()
		assert_float(_chick().position.distance_to(at)).is_less(TapThings.IN_FRONT + 1.0)
		for cover in covers:
			var away := _chick().position - cover.seen_at()
			var is_hidden := (
				absf(away.x) < cover.wide * 0.8 and away.y < -0.3 and away.y > -cover.top()
			)
			var note := "%s z %s: stojí %s od %s" % [what, start, away, cover.what]
			assert_bool(is_hidden).override_failure_message(note).is_false()


## Místo za kládou je z rohu u mámina stromu blíž, ale nedá se k němu dojít.
func test_log_is_pushed_even_from_the_corner_by_the_tree() -> void:
	for start: Vector2 in [Vector2(9.4, -6.3), Vector2(8.8, -5.9), Vector2(10.5, -7.0)]:
		_open(&"bear_forest")
		_chick().position = start
		_tap(&"log", start)
		_arrive()
		assert_array(_done).override_failure_message("z %s: %s" % [start, _done]).contains(
			[&"push"]
		)


## Celá písnička jen ťukáním, od první sloky po druhý břeh.
func test_lake_is_crossed_by_tapping_the_pads() -> void:
	_open(&"web_meadow")
	_chick().position = Vector2(6.0, 0.3)
	var song := _game.level.song
	var pads := _game.map.pads
	for _i in 60:
		if song.is_over():
			break
		_wait_for_the_end_of_the_song(song)
		var next := song.next_pad()
		_tap(&"pad", Vector2(pads[next].x, pads[next].y))
		_land()
	assert_bool(song.is_over()).is_true()
	assert_array(_seen).not_contains([&"pad_sank"])
	_game.go(TapGoal.new(Vector2(20.5, 0.2)))
	_arrive()
	assert_float(_chick().position.x).is_greater(19.0)


func test_tapped_wrong_pad_sinks_like_after_a_wrong_jump() -> void:
	_open(&"web_meadow")
	_chick().position = Vector2(9.6, -1.2)
	var song := _game.level.song
	_wait_for_the_end_of_the_song(song)
	assert_int(song.next_pad()).is_equal(6)
	_tap(&"pad", Vector2(11.0, -1.44))
	_land()
	assert_array(_seen).contains([&"pad_sank"])
	assert_int(song.verses).is_equal(0)


## Doprostřed jezera se nedoskočí, kuřátko proto dojde jen na břeh.
func test_pad_out_of_reach_is_only_water() -> void:
	_open(&"web_meadow")
	_chick().position = Vector2(8.0, 0.3)
	assert_bool(_thing(&"pad", Vector2(15.3, 0.0)).is_useful).is_false()


## Kratší skok tím směrem by skončil na jiném leknínu a sloka by se zkazila.
func test_pad_out_of_reach_never_makes_the_chick_jump() -> void:
	for id: StringName in [&"red", &"rainbow"]:
		var who: CharacterData = load("res://content/chicks/%s/chick.tres" % id)
		# Po prvním správném skoku z leknínu na leknín o dva dál, ze břehu a z louky.
		for from: Vector2 in [Vector2(10.75, 0.05), Vector2(9.0, 1.5), Vector2(3.65, 2.6)]:
			for pad: Vector2 in [Vector2(18.2, -1.54), Vector2(13.81, 0.08), Vector2(16.63, 1.55)]:
				var is_on_pad := from.x == 10.75
				_open(&"web_meadow", who)
				_chick().position = from
				if is_on_pad:
					_game.level.song.land(from)
				var message := "%s z %s na %s" % [id, from, pad]
				_tap(&"pad", pad)
				_arrive()
				_run(0.5)
				assert_array(_seen).override_failure_message(message).not_contains([&"jumped"])
				# Došlo na kraj, který je k leknínu blíž.
				var moved := _chick().position.x - from.x
				assert_float(moved).override_failure_message(message).is_greater(0.5)
				var next := _game.level.song.next_pad()
				assert_int(next).override_failure_message(message).is_equal(1 if is_on_pad else 6)


func _wait_for_the_end_of_the_song(song: FrogSong) -> void:
	for _i in 600:
		_run(TICK)
		if song._is_sung and not song.is_singing():
			return


func _land() -> void:
	_arrive()
	_run(TICK)
	for _i in 60:
		if not _chick().leap.is_airborne() and not _chick().brain.is_holding():
			return
		_run(TICK)


func _prepare(ready: StringName) -> void:
	var meadow := _game.meadow
	var chick := _chick()
	match ready:
		&"water":
			chick.carrying = &"water"
		&"free_stick":
			meadow.stick.is_free = true
			meadow.stone_quest.tries = StoneQuest.NEEDED
			meadow.stone.position += Vector2(0, -1.1)
		&"has_stick":
			meadow.water.cups = WaterQuest.NEEDED
			meadow.quest.has_dropped = true
			chick.carrying = &"stick"
		&"open_stump":
			meadow.stump.is_open = true
		&"worm":
			_roll_a_rock()
		&"dug":
			FoodFixture.worm(_game)
		&"sickle":
			chick.things = [&"sickle"]
		&"letter":
			chick.remember(Finale.SEEN)
		&"free_mouse":
			(_game.level as WebLevel).web_cuts = WebLevel.WEB_CUTS
			(_game.level as WebLevel).key_given = true
		&"branch":
			chick.remember(&"branch_cut")
		&"rod":
			chick.things = [&"rod"]
			chick.remember(&"branch_cut")
		&"fish":
			chick.things = [&"rod", &"fish"]
			chick.remember(&"branch_cut")
		&"open_trap":
			chick.remember(&"trap_open")
		&"key":
			chick.things = [&"key"]
			chick.remember(&"wolf_fed")
			_game.visit(&"wolf_forest")


func _roll_a_rock() -> void:
	var rocks := _game.level.rocks
	var none: Array[ObstacleData] = []
	rocks.luck = func() -> float: return 0.0
	_chick().position = rocks.rocks[0].position + Vector2(0, 1.4)
	while not rocks.is_rolled(0):
		rocks.push(0, none, Vector2.INF)
