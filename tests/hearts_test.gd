extends GdUnitTestSuite
## Srdíčka, odhození, návrat po jejich ztrátě, milníky a klepnutí při činnosti.
## Zkouší je malá pomocná mapa, příběhové levely mají vlastní sady.

const FOREST := &"wolf_forest"
const START := Vector2(-11.5, -0.2)

var _game: Game
var _level: TrialLevel
var _seen: Array[StringName] = []
var _travels: int = 0


## Les, ve kterém se dá kdykoli kousnout, splnit milník nebo chytat.
class TrialLevel:
	extends Level
	var coming: Array[WorldEvent] = []
	var is_fishing: bool = false
	var taps: int = 0
	var times_forgotten: int = 0
	var gate_is_open: bool = true
	var walls: Array[ObstacleData] = []

	func _init(map_data: MapData, chick: Character) -> void:
		super(map_data, chick)
		hits = {&"bitten": 2.0}
		milestones = [&"friend_free"]

	func tick(_delta: float, _day_time: float) -> Array[WorldEvent]:
		var now := coming
		coming = []
		return now

	func help() -> bool:
		taps += int(is_fishing)
		return is_fishing

	func forget() -> bool:
		times_forgotten += 1
		return false

	func is_gate_open(gate: GateData) -> bool:
		return gate_is_open and super(gate)

	func obstacles() -> Array[ObstacleData]:
		return super() + walls


func before_test() -> void:
	_game = GameFixture.new_game()
	var map: MapData = load("res://content/maps/wolf_forest/map.tres")
	_level = TrialLevel.new(map, _game.chick)
	_level.start_day()
	_game._levels[FOREST] = _level
	_game.visit(FOREST)
	_game.chick.position = START
	_game.clock.day_seconds = 100000.0
	_seen.clear()
	_travels = 0
	# Trsy s žížalkou se vrtí samy od sebe.
	_game.happened.connect(
		func(event: WorldEvent) -> void:
			if event.kind != &"bark_rustled":
				_seen.append(event.kind)
	)
	_game.travelled.connect(func() -> void: _travels += 1)


func after() -> void:
	GameFixture.forget_save()


func _bite(from: Vector2) -> void:
	_level.coming.append(WorldEvent.new(&"bitten", from, 5.0))
	_game.tick(GameFixture.TICK)


## Kousne třikrát. Mezi kousnutími kuřátko dopadne.
func _lose_all_hearts() -> void:
	for i in 3:
		_bite(_game.chick.position + Vector2(0.8, 0))
		if i < 2:
			GameFixture.run(_game, 1.2)


func test_hearts_count_down_and_never_below_zero() -> void:
	var hearts := Hearts.new()
	assert_array([hearts.value, hearts.most]).is_equal([3, 3])
	for left: int in [2, 1, 0, 0]:
		hearts.lose()
		assert_int(hearts.value).is_equal(left)
	assert_bool(hearts.is_empty()).is_true()
	hearts.most = 4
	hearts.refill()
	assert_int(hearts.value).is_equal(4)


func test_bite_takes_one_heart_and_throws_the_chick_two_meters_away() -> void:
	var wolf := _game.chick.position + Vector2(1.0, 0.3)
	_bite(wolf)
	assert_int(_game.chick.hearts.value).is_equal(2)
	assert_array(_seen).is_equal([&"bitten", &"heart_lost"])
	assert_bool(_game.chick.leap.is_airborne()).is_true()
	GameFixture.run(_game, 1.2)
	assert_bool(_game.chick.leap.is_airborne()).is_false()
	assert_float(_game.chick.position.distance_to(wolf)).is_greater_equal(2.0)
	assert_bool(_game.is_defeated()).is_false()


func test_throwing_does_not_train_jumping_or_cost_energy() -> void:
	var energy := _game.chick.energy.value
	_bite(_game.chick.position + Vector2(1.0, 0))
	GameFixture.run(_game, 1.2)
	assert_float(_game.chick.leap.jump_skill).is_equal(0.0)
	assert_float(_game.chick.energy.value).is_equal(energy)


## Ze všech volných míst kolem každé překážky musí let skončit na volném suchu a nic nepřeletět.
func test_thrown_chick_lands_on_a_free_place_and_passes_no_obstacle() -> void:
	var walkable := Walkable.new(_game.map)
	var checked := 0
	for obstacle in _game.map.obstacles:
		for i in 8:
			var side := Vector2.from_angle(TAU * i / 8.0)
			var from := obstacle.position + side * (obstacle.radius + 0.45)
			if not walkable.is_free(from, 0.4):
				continue
			checked += 1
			var danger := from + side
			var to := walkable.thrown(from, danger, 2.0, 0.4, [])
			assert_bool(walkable.is_free(to, 0.4)).override_failure_message(str(from)).is_true()
			for step in 21:
				var place := from.lerp(to, step / 20.0)
				(
					assert_bool(walkable.is_free(place, 0.39, [], true))
					. override_failure_message("Letí překážkou z %s" % from)
					. is_true()
				)
	assert_int(checked).is_greater(100)


func test_chick_in_a_corner_stays_in_it() -> void:
	var at := _game.chick.position
	for i in 12:
		var side := Vector2.from_angle(TAU * i / 12.0)
		_level.walls.append(ObstacleData.create(&"rock", at + side * 1.2, 0.5))
	_bite(at + Vector2(0.6, 0))
	GameFixture.run(_game, 1.2)
	assert_float(_game.chick.position.distance_to(at)).is_less(0.4)
	assert_int(_game.chick.hearts.value).is_equal(2)


## Zvíře, které kousne, bývá samo překážkou a kuřátko se ho dotýká.
func test_biting_animal_does_not_hold_the_chick() -> void:
	var at := _game.chick.position
	_level.walls.append(ObstacleData.create(&"wolf", at + Vector2(0.9, 0), 0.9))
	_bite(at + Vector2(0.9, 0))
	GameFixture.run(_game, 1.2)
	assert_float(_game.chick.position.distance_to(at + Vector2(0.9, 0))).is_greater_equal(2.0)


func test_chick_is_not_thrown_to_another_map() -> void:
	var gate := _game.map.gates[0]
	_game.chick.position = gate.place + Vector2(1.6, 0)
	_bite(_game.chick.position + Vector2(1.0, 0))
	GameFixture.run(_game, 1.2)
	assert_object(_game.level).is_same(_level)
	assert_float(_game.chick.position.distance_to(gate.place)).is_greater(gate.reach)


func test_bite_interrupts_digging() -> void:
	_game.chick.position = FoodFixture.grass(_game)
	_game.act()
	assert_str(String(_game.chick.action())).is_equal("dig")
	_bite(_game.chick.position + Vector2(1.0, 0))
	GameFixture.run(_game, 2.0)
	assert_array(_seen).not_contains([&"nothing_found"])


func test_sleeping_does_not_refill_hearts() -> void:
	_bite(_game.chick.position + Vector2(1.0, 0))
	GameFixture.run(_game, 1.2)
	GameFixture.fall_asleep(_game)
	GameFixture.run(_game, Game.SLEEP_SECONDS + 0.3)
	assert_int(_game.clock.day).is_equal(2)
	assert_int(_game.chick.hearts.value).is_equal(2)


func test_after_the_last_heart_the_chick_starts_at_the_entrance_the_next_morning() -> void:
	_game.chick.energy.value = 0.6
	_game.clock.time = 0.5
	_game.chick.remember(&"mouse_free")
	_game.meadow.cuts = 3
	_lose_all_hearts()
	assert_bool(_game.is_defeated()).is_true()
	assert_float(_game.defeat_shade()).is_equal(0.0)
	assert_int(_travels).is_equal(0)
	GameFixture.run(_game, 2.4)
	assert_float(_game.defeat_shade()).is_greater(0.95)
	GameFixture.run(_game, 0.4)
	assert_bool(_game.is_defeated()).is_false()
	assert_float(_game.defeat_shade()).is_equal(0.0)
	assert_object(_game.level).is_same(_level)
	assert_vector(_game.chick.position).is_equal(_game.map.door)
	assert_int(_game.clock.day).is_equal(2)
	assert_float(_game.clock.time).is_less(0.01)
	assert_float(_game.chick.energy.value).is_equal(1.0)
	assert_int(_game.chick.hearts.value).is_equal(3)
	assert_int(_level.times_forgotten).is_equal(1)
	assert_int(_travels).is_equal(1)
	# Všechno ostatní zůstalo, i po načtení.
	for game: Game in [_game, GameFixture.load_game()]:
		assert_array(game.chick.things).contains([&"sickle"])
		assert_array(game.chick.deeds).contains([&"mouse_free", &"saw_forest"])
		assert_str(game.map.resource_path).contains("wolf_forest")
		assert_bool(game.meadow.is_open()).is_true()
		assert_int(game.chick.hearts.value).is_equal(3)
		assert_int(game.clock.day).is_equal(2)


func test_map_can_start_again_the_same_day() -> void:
	_level.restarts_in_the_morning = false
	_game.clock.time = 0.5
	_game.chick.energy.value = 0.6
	_lose_all_hearts()
	GameFixture.run(_game, 2.8)
	assert_object(_game.level).is_same(_level)
	assert_vector(_game.chick.position).is_equal(_game.map.door)
	assert_int(_game.clock.day).is_equal(1)
	assert_float(_game.clock.time).is_equal_approx(0.5, 0.01)
	assert_float(_game.chick.energy.value).is_equal_approx(0.6, 0.01)
	assert_int(_game.chick.hearts.value).is_equal(3)
	assert_int(_travels).is_equal(1)
	# Kdo hru hned vypne, pokračuje stejně, jen má zase ráno (H388).
	var again := GameFixture.load_game()
	assert_vector(again.chick.position).is_equal(again.map.door)
	assert_int(again.clock.day).is_equal(1)
	assert_float(again.chick.energy.value).is_equal_approx(0.6, 0.01)
	assert_int(again.chick.hearts.value).is_equal(3)


func test_defeated_chick_obeys_nobody_and_nobody_bites_it_again() -> void:
	_lose_all_hearts()
	GameFixture.run(_game, 1.2)
	var place := _game.chick.position
	_seen.clear()
	_level.is_fishing = true
	_game.chick.things.append(&"whistle")
	_game.act()
	_game.jump()
	_game.pet()
	_game.whistle()
	assert_bool(_game.help()).is_false()
	_level.coming.append(WorldEvent.new(&"bitten", place, 5.0))
	GameFixture.run(_game, 0.5, Vector2.LEFT)
	assert_vector(_game.chick.position).is_equal(place)
	assert_array(_seen).is_empty()
	assert_int(_level.taps).is_equal(0)


func test_story_milestone_saves_the_game_and_other_events_do_not() -> void:
	_level.coming.append(WorldEvent.new(&"nothing_special", Vector2.ZERO))
	_game.tick(GameFixture.TICK)
	assert_object(SaveFile.new(GameFixture.save_path()).read()).is_null()
	_game.chick.remember(&"wolf_free")
	_game.chick.hearts.lose()
	_level.coming.append(WorldEvent.new(&"friend_free", Vector2.ZERO))
	_game.tick(GameFixture.TICK)
	var again := GameFixture.load_game()
	assert_array(again.chick.deeds).contains([&"wolf_free"])
	assert_int(again.chick.hearts.value).is_equal(2)
	assert_str(again.map.resource_path).contains("wolf_forest")


func test_taps_go_to_the_level_while_something_is_played_by_tapping() -> void:
	_game.act()
	assert_int(_level.taps).is_equal(0)
	GameFixture.run(_game, Game.DIG_SECONDS + 0.1)
	_level.is_fishing = true
	_game.chick.brain.stop()
	_game.chick.brain.start(Intent.new(&"dig", 50, 100.0))
	_game.act()
	_game.jump()
	_game.pet()
	assert_bool(_game.help()).is_true()
	assert_int(_level.taps).is_equal(4)
	assert_bool(_game.chick.leap.is_airborne()).is_false()


func test_level_decides_whether_its_gate_is_open() -> void:
	_level.gate_is_open = false
	_game.chick.position = _game.map.gates[0].place
	_game.tick(GameFixture.TICK)
	assert_object(_game.level).is_same(_level)
	_level.gate_is_open = true
	_game.tick(GameFixture.TICK)
	assert_object(_game.level).is_not_same(_level)


func test_freeing_the_mouse_is_remembered_everywhere() -> void:
	var web := Levels.open(&"web_meadow", _game.chick) as WebLevel
	_game.chick.position = web.map.places[&"web"]
	for cut in WebLevel.WEB_CUTS:
		assert_bool(_game.chick.deeds.has(&"mouse_free")).is_false()
		web.finish(&"cut")
	assert_int(_game.chick.deeds.count(&"mouse_free")).is_equal(1)


func test_forest_is_remembered_only_once() -> void:
	_game.visit(&"meadow")
	_game.visit(FOREST)
	assert_int(_game.chick.deeds.count(&"saw_forest")).is_equal(1)


## Srdíčko je život, radost má usměvavou tvář (H113).
func test_no_character_shows_joy_as_a_heart() -> void:
	var joys := 0
	for folder: String in ["res://content/animals", "res://content/chicks"]:
		for name in DirAccess.get_directories_at(folder):
			for file in DirAccess.get_files_at(folder.path_join(name)):
				var data := load(folder.path_join(name).path_join(file)) as CharacterData
				for reaction in data.reactions:
					assert_str(String(reaction.icon)).is_not_equal("heart")
					joys += int(reaction.icon == &"joy")
	assert_int(joys).is_equal(30)
