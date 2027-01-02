extends GdUnitTestSuite
## Veverka pije za korýtkem čelem k hráči a neskočí tam, kde stojí kuřátko (zadání 078).


func after_test() -> void:
	GameFixture.forget_save()


func test_she_waits_for_room_and_then_drinks_behind_the_trough() -> void:
	var game := GameFixture.new_game()
	var errands := game.meadow.errands
	game.meadow.water.cups = WaterQuest.NEEDED
	errands.is_thirsty = true
	var spots := SquirrelErrands.BOWL_SIDES.map(
		func(side: Vector2) -> Vector2: return game.map.bowl + side * SquirrelTrip.BESIDE
	)
	var between: Vector2 = (spots[0] + spots[1]) / 2.0
	game.chick.position = between
	GameFixture.run(game, 1.0)
	assert_bool(errands.trip.is_away()).is_false()
	assert_bool(errands.is_thirsty).is_true()
	game.chick.position = game.map.bowl + Vector2(-1.5, 1.0)
	GameFixture.run(game, SquirrelTrip.JUMP_SECONDS + 0.2)
	var squirrel := game.meadow.squirrel
	assert_str(String(squirrel.brain.current.kind)).is_equal("drink")
	assert_float(squirrel.position.y).is_less(game.map.bowl.y)
	assert_float(squirrel.facing.y).is_greater(0.0)
	GameFixture.run(game, SquirrelErrands.DRINK_SECONDS + SquirrelTrip.JUMP_SECONDS)
	assert_bool(errands.trip.is_away()).is_false()
	assert_bool(errands.is_thirsty).is_false()
