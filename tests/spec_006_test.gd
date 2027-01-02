extends GdUnitTestSuite
## Řádky tabulky ze zadání docs/specs/006-second-map.md.

var _game: Game
var _seen: Array[StringName] = []


func before_test() -> void:
	_game = GameFixture.new_game()
	_seen.clear()
	_game.happened.connect(func(event: WorldEvent) -> void: _seen.append(event.kind))


func after() -> void:
	GameFixture.forget_save()


func _cut() -> void:
	_game.act()
	GameFixture.run(_game, Level.CUT_SECONDS + 0.1)


func _reaches(place: Vector2) -> bool:
	var cells := GameFixture.reachable(_game, _game.chick.position, _game.level.obstacles())
	return cells.has(Vector2i((place / GameFixture.CELL).round()))


func test_without_sickle_the_tall_grass_stays_closed() -> void:
	_game.chick.position = _game.map.exit
	assert_str(String(_game.context())).is_not_equal("cut")
	GameFixture.run(_game, 3.0, Vector2.RIGHT)
	assert_object(_game.level).is_same(_game.meadow)
	var gate := _game.map.gates[0]
	assert_float(_game.chick.position.distance_to(gate.place)).is_greater(gate.reach)
	# Kdyby se do trávy přece jen dostalo, dál ho nepustí ani přechod.
	_game.chick.position = gate.place
	GameFixture.run(_game, 0.1)
	assert_object(_game.level).is_same(_game.meadow)


func test_three_cuts_open_the_way_to_the_second_map() -> void:
	_game.chick.things.append(&"sickle")
	assert_bool(GameFixture.walk_to(_game, _game.map.exit)).is_true()
	assert_str(String(_game.context())).is_equal("cut")
	_cut()
	_cut()
	assert_array(_seen).not_contains([&"grass_opened"])
	# Po druhém seknutí se kuřátko raduje z mámina pírka.
	while _game.chick.brain.is_holding():
		_game.tick(GameFixture.TICK)
	_cut()
	assert_array(_seen).contains([&"grass_opened"])
	GameFixture.run(_game, 1.0, Vector2.RIGHT)
	assert_object(_game.level).is_not_same(_game.meadow)
	assert_bool(_game.map.is_in_home(_game.chick.position)).is_false()


func test_screen_goes_dark_for_a_moment_on_the_way() -> void:
	var main: Main = auto_free((load("res://world/main.tscn") as PackedScene).instantiate())
	main.save_path = SaveFile.NOWHERE
	main.opens_with_hatching = false
	add_child(main)
	GameFixture.keep_assets()
	main.set_process(false)
	var hud := main.get_node("Ui/Hud") as Hud
	# Ze tmy začíná i samotná hra, aby po výběru kuřátka nic nebliklo.
	assert_float(hud.travel_shade).is_equal(1.0)
	for _i in 30:
		main._process(GameFixture.TICK)
	assert_float(hud.travel_shade).is_equal(0.0)
	GameFixture.go_to_second_map(main.game)
	main._process(GameFixture.TICK)
	assert_float(hud.travel_shade).is_greater(0.9)
	for _i in 30:
		main._process(GameFixture.TICK)
	assert_float(hud.travel_shade).is_equal(0.0)


func test_the_way_back_leads_to_the_meadow_and_nothing_bounces() -> void:
	GameFixture.go_to_second_map(_game)
	var second := _game.level
	GameFixture.run(_game, 1.0)
	assert_object(_game.level).is_same(second)
	GameFixture.run(_game, 2.0, Vector2.LEFT)
	assert_object(_game.level).is_same(_game.meadow)
	GameFixture.run(_game, 1.0)
	assert_object(_game.level).is_same(_game.meadow)
	assert_bool(GameFixture.walk_to(_game, _game.map.door)).is_true()


func test_there_is_no_food_by_the_gate_of_the_second_map() -> void:
	GameFixture.go_to_second_map(_game)
	assert_str(String(_game.nearby)).is_empty()
	_game.act()
	GameFixture.run(_game, Game.DIG_SECONDS + 0.1)
	assert_array(_seen).not_contains([&"worm_found", &"grass_dug"])
	# Hlína v dutém kmeni je pod listím, viz 018.
	_seen.clear()
	_game.chick.brain.stop()
	_game.chick.position = Vector2(-2.1, 9.4)
	_game.chick.facing = Vector2.UP
	assert_bool(_game.level.is_soil_covered).is_true()
	assert_str(String(_game.nearby)).is_empty()
	_game.act()
	GameFixture.run(_game, Game.DIG_SECONDS + 0.1)
	assert_array(_seen).not_contains([&"worm_found", &"grass_dug"])


func test_important_places_are_reachable_but_the_far_shore_is_not() -> void:
	GameFixture.go_to_second_map(_game)
	for place: Vector2 in [
		Vector2(3, -5.8), Vector2(8, -3.6), Vector2(-14.25, 8.75), Vector2(-0.5, 8.5)
	]:
		assert_bool(_reaches(place)).override_failure_message(str(place)).is_true()
	assert_bool(_reaches(Vector2(20.0, 0.25))).is_false()


func test_night_on_the_second_map_is_a_night_outside_and_is_not_saved() -> void:
	GameFixture.go_to_second_map(_game)
	_game.has_eaten = true
	GameFixture.fall_asleep(_game)
	GameFixture.run(_game, Game.SLEEP_SECONDS + 0.3)
	assert_int(_game.clock.day).is_equal(2)
	assert_float(_game.chick.energy.value).is_equal_approx(Energy.AFTER_NIGHT_OUTSIDE, 0.05)
	# Uložený je jen příchod do levelu, noc venku nic neukládá.
	assert_int(SaveFile.new(GameFixture.save_path()).read().day).is_equal(1)


func test_worms_do_not_grow_back_when_the_chick_only_walks_away() -> void:
	FoodFixture.no_food(_game)
	GameFixture.go_to_second_map(_game)
	GameFixture.run(_game, 2.0, Vector2.LEFT)
	assert_object(_game.level).is_same(_game.meadow)
	assert_object(NextStep.food(_game.level, _game.chick)).is_null()


func test_cut_grass_stays_cut_after_loading() -> void:
	_game.meadow.cuts = Level.CUTS_NEEDED
	GameFixture.stand_by_nest(_game)
	_game.act()
	GameFixture.run(_game, Game.SLEEP_SECONDS + 0.2)
	assert_bool(GameFixture.load_game().meadow.is_open()).is_true()


## Nový level je nová složka. Přechod musí vést na volné místo a ne zase do přechodu.
func test_every_gate_of_every_map_leads_somewhere_safe() -> void:
	for folder in DirAccess.get_directories_at("res://content/maps"):
		var here := Levels.open(folder, _game.chick)
		for gate in here.map.gates:
			var there := Levels.open(gate.leads_to, _game.chick)
			var walkable := Walkable.new(there.map)
			assert_bool(walkable.is_free(gate.arrives_at, 0.4, there.obstacles())).is_true()
			for back in there.map.gates:
				assert_float(gate.arrives_at.distance_to(back.place)).is_greater(back.reach + 0.3)
