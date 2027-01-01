extends ScatteredRocksSuite
## Odvalování rozházených kamenů: kolik stojí a kudy uhne druhé kuřátko (H375 až H380).
## Zbytek je ve scattered_rocks_test.gd, vlastní soubor je kvůli délce, viz verify.sh.


## Kamarád se rád postaví zrovna tam, kam se má kámen skutálet. Uhne, jinak by to nešlo.
func test_the_friend_steps_out_of_the_way_of_a_rock() -> void:
	for map in MAPS:
		GameFixture.forget_save()
		_open(MAJA, map, 77)
		for index in _rocks().rocks.size():
			var rock := _rocks().rocks[index]
			for to in rock.rolls_to:
				_stand_by(index)
				_game.friend.arrive()
				_game.friend.chick.position = to
				GameFixture.run(_game, 2.5)
				var friend := _game.friend.chick
				var body := ObstacleData.create(&"chick", friend.position, friend.data.radius)
				var way := _rocks()._way_for(rock, [body], Vector2.INF)
				assert_int(way).override_failure_message("%s %s" % [map, to]).is_not_equal(-1)


## Místa, ke kterým se dá ke kameni postavit, dokola po čtvrtinách.
func _sides(index: int, turn: float) -> Array[Vector2]:
	var sides: Array[Vector2] = []
	var rock := _rocks().rocks[index]
	var walkable := Walkable.new(_game.map)
	for i in 4:
		var side := rock.position + Vector2.from_angle(TAU * i / 4.0 + turn) * (rock.radius + 0.5)
		if walkable.is_free(side, RADIUS, _game.level.obstacles()):
			sides.append(side)
	return sides


## Kameni uhne dál, než odkud jinak vychází za hráčem. Nesmí se pak vracet a uhýbat pořád dokola.
func test_the_friend_does_not_run_back_and_forth_by_a_rock() -> void:
	for map: StringName in [&"meadow", &"web_meadow", &"wolf_forest", &"bear_forest"]:
		for number in 4:
			GameFixture.forget_save()
			_open(JULI, map, number * 991)
			for index in _rocks().rocks.size():
				for side in _sides(index, number):
					_game._appear_at(side)
					# Rada by kuřátko otočila a druhé by si po právu stouplo jinam.
					_game.advice.forget()
					GameFixture.run(_game, 3.0)
					var walked := 0.0
					for _i in 150:
						var before := _game.friend.chick.position
						_game.tick(GameFixture.TICK)
						walked += before.distance_to(_game.friend.chick.position)
					var message := "%s, hra %d, kámen %d z %s" % [map, number * 991, index, side]
					assert_float(walked).override_failure_message(message).is_less(3.0)


## Když v cestě někdo stojí, kámen se jen zakýve a energie neubude. Až odejde, jde odvalit.
func test_a_push_that_does_not_count_costs_nothing() -> void:
	for id: StringName in [MAJA, JULI]:
		for map: StringName in [&"meadow", &"web_meadow", &"wolf_forest", &"bear_forest"]:
			GameFixture.forget_save()
			_open(id, map)
			_stand_by(0)
			var level := _game.level
			var rock := _rocks().rocks[0]
			var energy := _game.chick.energy
			var price := _game.chick.rules.push_energy
			for to in rock.rolls_to:
				level.avoids.append(ObstacleData.create(&"wolf", to, FreeWolf.RADIUS))
			energy.value = 1.0
			for i in _game.chick.rules.rock_pushes - 1:
				level.finish(&"push")
				assert_float(energy.value).is_equal_approx(1.0 - price * (i + 1), 0.001)
			var left := energy.value
			for _i in 5:
				assert_str(String(level.finish(&"push")[0].kind)).is_equal("stone_shaken")
			assert_float(energy.value).is_equal(left)
			level.avoids.clear()
			level.friend_at = Vector2.INF
			assert_str(String(level.finish(&"push")[0].kind)).is_equal("rock_rolled")
			assert_float(energy.value).is_equal_approx(left - price, 0.001)


## Zadání c): kameny jdou odvalit v každém levelu a v těžší hře to stojí víc energie.
func test_rolling_a_rock_costs_more_in_the_harder_game_in_every_level() -> void:
	for map in MAPS:
		var costs: Dictionary[StringName, float] = {}
		for id: StringName in [MAJA, JULI]:
			GameFixture.forget_save()
			_open(id, map)
			for index in _rocks().rocks.size():
				_game.chick.energy.is_rainbow = false
				_game.chick.energy.value = 1.0
				_roll(index)
				costs[id] = 1.0 - _game.chick.energy.value
				var paid: float = _game.chick.rules.rock_pushes * _game.chick.rules.push_energy
				assert_float(costs[id]).is_equal_approx(paid, 0.001)
			_game.chick.energy.value = 0.2
			_eat(0)
			assert_float(_game.chick.energy.value).is_equal(1.0)
			assert_bool(_game.chick.energy.is_rainbow).is_true()
		assert_float(costs[JULI]).is_greater(costs[MAJA] * 2.0)


## I vyčerpané kuřátko v těžší hře usne, ráno má zase sílu a kámen nakonec odvalí.
func test_nobody_gets_stuck_without_energy_by_a_rock() -> void:
	for map in MAPS:
		GameFixture.forget_save()
		_open(JULI, map)
		_game.chick.energy.value = 0.1
		_stand_by(0)
		var slept := 0
		for _i in 80:
			if _rocks().is_rolled(0):
				break
			if _game.is_sleeping():
				slept += 1
				GameFixture.run(_game, Game.SLEEP_SECONDS + 0.5)
				assert_float(_game.chick.energy.value).is_greater_equal(
					Energy.AFTER_BAD_NIGHT - 0.01
				)
				continue
			_game.act()
			GameFixture.run(_game, Level.PUSH_SECONDS + 0.2)
		assert_bool(_rocks().is_rolled(0)).override_failure_message(str(map)).is_true()
		assert_int(slept).is_between(1, 5)
		assert_bool(_game.is_defeated()).is_false()
