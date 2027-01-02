extends GdUnitTestSuite
## Kámen s dřívkem podle náročnosti (H265).

const JULI := &"red"
const MAJA := &"rainbow"

var _game: Game


func after() -> void:
	Main.chosen = JULI
	GameFixture.forget_save()


func _open(id: StringName) -> void:
	GameFixture.forget_save()
	var data: ChickData = load("res://content/chicks/%s/chick.tres" % id)
	_game = GameFixture.open(data)
	_game.clock.day_seconds = 100000.0
	_game.chick.position = _game.map.stone + Vector2(0, 1.1)


func _push() -> void:
	assert_str(String(_game.context())).is_equal("push")
	_game.act()
	GameFixture.run(_game, MeadowLevel.PUSH_SECONDS + 1.0)


func test_one_push_costs_juli_twice_as_much() -> void:
	var costs: Dictionary[StringName, float] = {MAJA: 0.0133, JULI: 0.0267}
	for id in costs:
		_open(id)
		_push()
		assert_float(1.0 - _game.chick.energy.value).is_equal_approx(costs[id], 0.0001)


func test_only_maja_sees_how_many_pushes_are_left() -> void:
	_open(MAJA)
	assert_vector(_game.meadow.pushes).is_equal(Vector2i.ZERO)
	_game.act()
	GameFixture.run(_game, 0.3)
	assert_vector(_game.meadow.pushes).is_equal(Vector2i(StoneQuest.NEEDED, 0))
	GameFixture.run(_game, MeadowLevel.PUSH_SECONDS + 0.7)
	if StoneQuest.NEEDED > 1:
		assert_vector(_game.meadow.pushes).is_equal(Vector2i(StoneQuest.NEEDED, 1))
	_game.chick.position = _game.map.stone + Vector2(0, 3)
	assert_vector(_game.meadow.pushes).is_equal(Vector2i.ZERO)
	_game.chick.position = _game.map.stone + Vector2(0, 1.1)
	for _i in StoneQuest.NEEDED - 1:
		_push()
	assert_bool(_game.meadow.stone_quest.solved).is_true()
	assert_vector(_game.meadow.pushes).is_equal(Vector2i.ZERO)
	_open(JULI)
	_push()
	assert_vector(_game.meadow.pushes).is_equal(Vector2i.ZERO)


## Dojde ke kameni z domečku, odvalí ho, nají se, donese dřívko a večer je doma.
func test_even_juli_rolls_the_stone_away_in_a_day_and_gets_home() -> void:
	_open(JULI)
	_game.chick.position = _game.map.door
	_game.clock.day_seconds = 210.0
	assert_bool(GameFixture.walk_to(_game, _game.map.stone + Vector2(0, 1.1))).is_true()
	for _i in StoneQuest.NEEDED:
		_push()
	assert_float(_game.chick.energy.value).is_greater(0.3)
	assert_bool(GameFixture.walk_to(_game, FoodFixture.worm(_game))).is_true()
	_game.act()
	GameFixture.run(_game, Game.DIG_SECONDS + 1.0)
	assert_bool(_game.has_eaten).is_true()
	assert_float(_game.chick.energy.value).is_greater(0.55)
	assert_bool(GameFixture.walk_to(_game, _game.map.door)).is_true()
	assert_int(_game.clock.day).is_equal(1)
	assert_float(_game.clock.time).is_less(DayClock.DUSK)


## Komu při strkání dojde energie, ten strká dál.
func test_exhausted_juli_goes_on_pushing() -> void:
	_open(JULI)
	_game.chick.energy.value = 0.01
	for _i in StoneQuest.NEEDED:
		assert_str(String(_game.context())).is_equal("push")
		_push()
	assert_float(_game.chick.energy.value).is_equal(0.0)
	assert_bool(_game.is_sleeping()).is_false()
	assert_bool(_game.meadow.stone_quest.solved).is_true()


func test_the_row_is_drawn_over_the_head_of_maja_only() -> void:
	for id: StringName in [MAJA, JULI]:
		Main.chosen = id
		Main.difficulty = GameFixture.difficulty_of(id)
		var main: Main = (load("res://world/main.tscn") as PackedScene).instantiate()
		main.opens_with_hatching = false
		main.opens_menu = false
		add_child(main)
		main.set_process(false)
		main.game.chick.position = main.game.map.stone + Vector2(0, 1.1)
		main._process(0.03)
		main.game.act()
		main._process(0.03)
		var bubbles := main._story.bubbles()
		assert_int(bubbles.size()).is_equal(2 if id == MAJA else 1)
		if id == MAJA:
			var row := bubbles[1]
			assert_str(String(row.icon)).is_equal("push")
			assert_int(row.total).is_equal(StoneQuest.NEEDED)
			assert_int(row.done).is_equal(0)
			assert_vector(row.place).is_equal(main._chick.position + main._chick.above_head())
		main.free()


## Máma stojí po závěru vedle cesty. Kámen do ní nedojede, ani když se odvalí ještě před ním,
## a kuřátko mezi nimi projde (0,6 + 0,7 + 2 krát 0,4 m).
func test_the_stone_leaves_room_for_mother_before_and_after_she_comes() -> void:
	for is_home: bool in [false, true]:
		for i in 32:
			_open(MAJA)
			if is_home:
				_game.chick.remember(Finale.SEEN)
			var side := Vector2.from_angle(TAU * i / 32.0) * 1.1
			_game.chick.position = _game.map.stone + side
			_game.meadow.stone_quest.tries = StoneQuest.NEEDED - 1
			_game.act()
			GameFixture.run(_game, MeadowLevel.PUSH_SECONDS + 0.1)
			var stone := _game.meadow.stone.position
			var message := "strčení od %s, kámen na %s" % [side, stone]
			var rolled := stone.distance_to(_game.map.stone)
			assert_float(rolled).override_failure_message(message).is_greater(0.9)
			var gap := stone.distance_to(_game.map.places[&"mother"])
			assert_float(gap).override_failure_message(message).is_greater_equal(2.1)
			gap = stone.distance_to(_game.map.places[&"wolf_bed"])
			assert_float(gap).override_failure_message(message).is_greater(0.6 + 1.3 + 0.8)


## Zapamatovaný stisk (H271) neudělá z dvojího ťuknutí dvě strčení.
func test_pressing_twice_pushes_once() -> void:
	_open(MAJA)
	_game.act()
	GameFixture.run(_game, 0.5)
	_game.act()
	GameFixture.run(_game, 3.0)
	assert_int(_game.meadow.stone_quest.tries).is_equal(1)
