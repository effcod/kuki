extends GdUnitTestSuite
## Náhodná chůze, skoky a lety po všech mapách s druhým kuřátkem: nikdy neskončí v překážce
## ani ve vodě mimo leknín, a když se vzdálí, do dvou vteřin je zpátky.

const MAPS: Array[StringName] = [&"meadow", &"web_meadow", &"wolf_forest"]


func after() -> void:
	GameFixture.forget_save()


func test_random_walk_never_loses_the_friend() -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 13
	for map in MAPS:
		var game := GameFixture.new_game()
		game.clock.day_seconds = 100000.0
		game.chick.remember(&"trap_open")
		game.chick.remember(Friend.FREE)
		game.chick.leap.flight_skill = 0.8
		game.visit(map)
		if game.level.song.frog:
			game.level.song.finish()
		assert_str(_walk(game, random)).is_empty()


## Vrátí, co je špatně, prázdné znamená nic.
func _walk(game: Game, random: RandomNumberGenerator) -> String:
	var friend := game.friend.chick
	var far_for := 0.0
	for _leg in 130:
		var wanted := Vector2.from_angle(random.randf() * TAU) * random.randf_range(0.0, 1.4)
		game.chick.energy.value = 1.0
		for _i in random.randi_range(5, 60):
			if random.randf() < 0.02:
				game.jump()
			game.tick(GameFixture.TICK, wanted)
			var is_far := friend.position.distance_to(game.chick.position) > 8.0
			far_for = far_for + GameFixture.TICK if is_far else 0.0
			if not GameFixture.is_friend_well_placed(game) or far_for > 2.0:
				return "Druhé kuřátko %s, hráč %s" % [friend.position, game.chick.position]
	return ""
