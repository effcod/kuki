extends GdUnitTestSuite
## Vyčerpané kuřátko vede rada k jídlu a ne k příběhu (docs/specs/045-advice.md).

const TICK := GameFixture.TICK
const STARVING := 0.0
## Kolikrát nejmíň se na mapách rada k jídlu vyzkouší.
const SENT := 40

var _game: Game
var _heard: Array[StringName] = []


func before_test() -> void:
	_game = GameFixture.new_game()
	_game.clock.day_seconds = 1000000.0
	_heard.clear()
	_game.happened.connect(func(event: WorldEvent) -> void: _heard.append(event.kind))
	GameFixture.go_out(_game)


func after() -> void:
	GameFixture.forget_save()


func _wait_for_advice() -> void:
	for _i in roundi(35.0 / TICK):
		_game.chick.energy.value = STARVING
		_game.tick(TICK)
		if _game.advice.step:
			return
	assert_object(_game.advice.step).is_not_null()


func _check(place: Vector2) -> void:
	var step := NextStep.food(_game.level, _game.chick)
	assert_object(step).is_not_null()
	assert_vector(step.place).is_equal(place)


func test_nearest_grass_is_the_goal_and_the_log_only_for_who_stands_by_it() -> void:
	_game.chick.position = FoodFixture.grass(_game)
	_check(_game.chick.position)
	_game.chick.position = _game.map.food_logs[0] + Vector2(0, 0.95)
	_check(_game.map.food_logs[0])
	# Z vyjedeného kmene i z cesty do trávy kousek vedle.
	FoodFixture.eat_everything(_game)
	for from: Vector2 in [_game.chick.position, Vector2(-4, -0.4)]:
		_game.chick.position = from
		var step := NextStep.food(_game.level, _game.chick)
		assert_str(String(step.action)).is_equal("dig_grass")
		assert_float(step.place.distance_to(from)).is_less(2.0)
	FoodFixture.no_food(_game)
	assert_object(NextStep.food(_game.level, _game.chick)).is_null()


func test_food_under_the_leaves_or_across_the_lake_is_no_goal() -> void:
	_game.visit(&"web_meadow")
	FoodFixture.no_food(_game)
	_game.level.worms.fill(1)
	assert_object(NextStep.food(_game.level, _game.chick)).is_null()
	_game.level.is_soil_covered = false
	_check(_game.map.soil_center(0))
	_game.chick.position = Vector2(20.5, 0.1)
	assert_object(NextStep.food(_game.level, _game.chick)).is_null()


## Kuřátko dojde po stopách, vyhrabe žížalku a rada tím skončí. Veverka u toho nehází.
func test_starving_chick_finds_the_worm_by_the_arrows() -> void:
	_game.level.dug.luck = func() -> float: return 0.0
	_wait_for_advice()
	assert_array(_heard).contains([&"way_shown"]).not_contains([&"acorn_led"])
	assert_str(String(_game.chick.icon())).is_equal("worm")
	assert_bool(_game.advice.is_here).is_false()
	assert_str(String(_game.advice.button(_game.nearby))).is_empty()
	_game.chick.position = _game.advice.way[-1]
	_game.tick(TICK)
	assert_str(String(_game.advice.button(_game.nearby))).is_equal("dig")
	for _i in 2:
		_game.act()
		GameFixture.run(_game, 2.0)
	assert_array(_heard).contains([&"worm_found"])
	assert_object(_game.advice.step).is_null()


## Na místě, kde už se žížalka našla, se nehrabe a stopy vedou kousek vedle.
func test_empty_soil_is_not_taken_for_the_goal() -> void:
	_game.chick.position = FoodFixture.worm(_game)
	_game.level.dug.spots[0].dig(true)
	_game.tick(TICK)
	assert_str(String(_game.nearby)).is_empty()
	var step := NextStep.food(_game.level, _game.chick)
	assert_float(step.place.distance_to(_game.chick.position)).is_between(0.5, 2.0)


## Kde jídlo není, vede rada k příběhu a v bublině je příběh, ne žížalka.
func test_without_food_the_bubble_shows_where_the_arrows_lead() -> void:
	FoodFixture.no_food(_game)
	_wait_for_advice()
	assert_str(String(_game.advice.step.kind)).is_equal("water")
	assert_str(String(_game.chick.icon())).is_equal("drink")
	# Ani kdo hned vykročí, neuvidí žížalku, dokud vedou stopy k vodě.
	GameFixture.run(_game, 0.2, Vector2.LEFT)
	assert_bool(_game.chick.is_showing()).is_false()
	for _i in roundi((Advice.LASTS - 0.6) / TICK):
		_game.tick(TICK)
		assert_str(String(_game.chick.icon())).is_equal("drink")
	GameFixture.run(_game, 0.6)
	assert_str(String(_game.chick.icon())).is_equal("worm")


## Za šera je jídlo dřív než postel, bez jídla vede rada do postele.
func test_hunger_goes_before_the_bed_at_dusk() -> void:
	_game.clock.time = 0.70
	_wait_for_advice()
	assert_str(String(_game.advice.step.kind)).is_equal("food")
	FoodFixture.no_food(_game)
	_game.advice.step = null
	_wait_for_advice()
	assert_str(String(_game.advice.step.kind)).is_equal("bed")


## Kdo nemá energii, dojde pomalu i přes celý les. Rada ho proto k jídlu pošle i od klády,
## u které už všechno vyjedl.
func test_even_who_has_no_energy_is_sent_to_far_food() -> void:
	for id: String in ["red", "rainbow"]:
		_open(id, &"bear_forest")
		_game.chick.things.append(&"whistle")
		_game.chick.remember(FamilyFeather.FOUND)
		_game.chick.remember(FallenLog.TRIED)
		FoodFixture.no_food(_game)
		_game.level.food.spots[0].grow()
		for energy: float in [0.09, 0.0]:
			_advise_at(_game.map.places[&"log"] + Vector2(-0.2, 1.05), energy)
			assert_str(String(_game.advice.step.kind)).is_equal("food")
			assert_str(String(_game.chick.icon())).is_equal("worm")


## Kam rada k jídlu pošle, tam kuřátko po stopách i dojde. Zkouší se celé mapy.
func test_who_is_sent_to_food_gets_there_by_the_arrows() -> void:
	var sent := 0
	for id: String in ["red", "rainbow"]:
		for map: StringName in [&"meadow", &"wolf_forest", &"bear_forest"]:
			_open(id, map)
			_game.chick.remember(FamilyFeather.FOUND)
			_game.chick.remember(FallenLog.TRIED)
			var walkable := Walkable.new(_game.map)
			var half := _game.map.half_size
			for x in range(ceili(-half.x) + 2, floori(half.x) - 1, 5):
				for y in range(ceili(-half.y) + 2, floori(half.y) - 1, 5):
					var at := Vector2(x, y)
					if not walkable.is_free(at, 0.6, _game.level.obstacles()):
						continue
					for energy: float in [0.099, 0.0]:
						_advise_at(at, energy)
						var step := _game.advice.step
						if step and step.kind == NextStep.FOOD:
							sent += 1
							var message := "%s %s %s %s" % [id, map, at, energy]
							assert_bool(_follows()).override_failure_message(message).is_true()
	assert_int(sent).is_greater(SENT)


func _open(id: String, map: StringName) -> void:
	GameFixture.forget_save()
	_game = GameFixture.open(load("res://content/chicks/%s/chick.tres" % id) as CharacterData)
	_game.clock.day_seconds = 1000000.0
	BearLevel.prepare(_game.chick)
	_game.visit(map)


## Postaví kuřátko na místo a počká na radu, na kterou by jinak čekalo půl minuty.
func _advise_at(at: Vector2, energy: float) -> void:
	_game.chick.brain.stop()
	_game.chick.position = at
	_game.chick.energy.value = energy
	GameFixture.run(_game, 0.6)
	_game.advice.step = null
	_game.advice._idle = 100.0
	for _i in roundi(5.0 / TICK):
		_game.tick(TICK)
		if _game.advice.step:
			return


func _follows() -> bool:
	for place in _game.advice.way:
		for _i in roundi(40.0 / TICK):
			var chick := _game.chick
			if _game.is_sleeping() or _game.is_defeated():
				return false
			if chick.position.distance_to(place) < 0.15:
				break
			# Kdy medvěd otevře oko, je náhoda a na cestě k jídlu nic nemění.
			if _game.level is BearLevel:
				(_game.level as BearLevel).bear.settle()
			_game.tick(TICK, chick.position.direction_to(place))
	if _game.level is BearLevel:
		(_game.level as BearLevel).bear.settle()
	return _game.nearby in [&"dig", ChickActions.GRASS]


## Po konci příběhu už se neradí nic, ani cesta k jídlu.
func test_after_the_story_nobody_is_led_to_food() -> void:
	Finale.prepare(_game.chick)
	_game.chick.deeds.append_array([Finale.SEEN, Letter.TAKEN, Letter.ENDED] as Array[StringName])
	for _i in roundi(40.0 / TICK):
		_game.chick.energy.value = STARVING
		_game.tick(TICK)
		assert_object(_game.advice.step).is_null()
	assert_object(NextStep.food(_game.level, _game.chick)).is_not_null()
	assert_str(String(_game.chick.icon())).is_equal("worm")
