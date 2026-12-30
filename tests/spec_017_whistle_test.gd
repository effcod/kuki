extends "res://tests/wolf_home_suite.gd"
## Zapískání u pelíšku a cesta domů ze zadání docs/specs/017-wolf-at-home.md.

## Rychleji se vlk nepohybuje, větší posun by znamenal, že zmizel a objevil se jinde.
const LONGEST_STEP := 11.0 * GameFixture.TICK + 0.05

# Hráč zapíská na louce.


func test_wolf_closer_than_twelve_meters_runs_out_of_his_bed() -> void:
	for id in CHICKS:
		_be_friends(id)
		for place in _places():
			if place.distance_to(BED) >= 12.0:
				continue
			_wolf()._vanish()
			_stand(place)
			var message := "%s" % place
			assert_vector(_call_wolf()).override_failure_message(message).is_equal(BED)
			var came := _wait_for(&"wolf_came")
			assert_float(came).override_failure_message(message).is_between(0.3, 5.0)
			assert_float(_wolf().distance()).override_failure_message(message).is_less(3.0)


func test_wolf_farther_than_twelve_meters_comes_from_the_edge() -> void:
	for id in CHICKS:
		_be_friends(id)
		# Nahoře na louce není z 12 metrů na pelíšek vidět.
		for far: float in [11.9, 12.1]:
			_wolf()._vanish()
			_stand(BED + Vector2(sqrt(far * far - 25.0), -5.0))
			assert_bool(_sees_bed()).is_false()
			var is_from_bed := _call_wolf() == BED
			assert_bool(is_from_bed).is_equal(far < 12.0)
			assert_float(_wait_for(&"wolf_came")).is_between(0.3, 5.0)


## Na jiné mapě pelíšek není, i když by tam na stejném místě byl blízko.
func test_wolf_comes_from_the_edge_on_other_maps() -> void:
	for id in CHICKS:
		for map: StringName in [&"web_meadow", &"wolf_forest"]:
			_be_friends(id, map)
			_stand(_game.level.nearest_shore(BED + Vector2(3.0, 0.0)))
			var from := _call_wolf()
			assert_bool(Sight.shows(_game.map, _game.chick.position, from)).is_false()
			assert_float(_wait_for(&"wolf_came")).is_between(0.3, 5.0)


## Kdekoli hráč pískne, vlk z pelíšku na očích nezmizí a na očích se ani neobjeví.
func test_wolf_never_disappears_or_pops_up_in_sight() -> void:
	_be_friends(&"red")
	var far_but_seen := 0
	for place in _places():
		_wolf()._vanish()
		_stand(place)
		var from := _call_wolf()
		var message := "%s z %s" % [place, from]
		if from == BED:
			far_but_seen += 1 if place.distance_to(BED) > 12.0 else 0
			continue
		assert_bool(_sees_bed()).override_failure_message(message).is_false()
		var is_seen := Sight.shows(_game.map, place, from)
		assert_bool(is_seen).override_failure_message(message).is_false()
	# Taková místa na louce opravdu jsou, jinak by test nic nehlídal.
	assert_int(far_but_seen).is_greater(3)


# Vlk je u kuřátka: pelíšek je prázdný.


func test_bed_is_empty_while_the_wolf_is_with_the_chick() -> void:
	for id in CHICKS:
		_be_friends(id)
		_stand(Vector2(-3.0, 1.0))
		_call_wolf()
		assert_float(_wait_for(&"wolf_came")).is_greater(0.0)
		while _wolf().phase == &"staying":
			assert_float(_wolf().character.position.distance_to(BED)).is_greater(1.7)
			assert_float(_wolf().height()).is_equal(0.0)
			assert_bool(_has_bed()).is_true()
			_game.tick(GameFixture.TICK)


## Ani u kuřátka, které stojí hned vedle pelíšku, si vlk nestoupne do něj.
func test_wolf_stands_next_to_his_bed_not_in_it() -> void:
	_be_friends(&"red")
	for i in 12:
		_wolf()._vanish()
		_stand(BED + Vector2.from_angle(TAU * i / 12.0) * 1.9)
		_call_wolf()
		assert_float(_wait_for(&"wolf_came")).is_between(0.3, 5.0)
		GameFixture.run(_game, 3.0)
		assert_float(_wolf().character.position.distance_to(BED)).is_greater(1.7)


# Vlk odejde.


func test_wolf_runs_back_to_bed_and_falls_asleep() -> void:
	for id in CHICKS:
		_be_friends(id)
		for place: Vector2 in [
			Vector2(-3.0, 1.0), Vector2(0.0, 9.0), Vector2(12.0, 0.4), Vector2(-7.4, -1.7)
		]:
			_stand(place)
			_call_wolf()
			assert_float(_wait_for(&"wolf_came")).is_greater(0.0)
			_wolf().stays_left = 0.0
			var last := _wolf().character.position
			var ran := 0.0
			while not _is_asleep() and ran < 10.0:
				_game.tick(GameFixture.TICK)
				ran += GameFixture.TICK
				# Domů opravdu běží, nikde nepřeskočí.
				var step := _wolf().character.position.distance_to(last)
				assert_float(step).is_less(LONGEST_STEP)
				last = _wolf().character.position
			assert_float(ran).override_failure_message("z %s" % place).is_between(0.5, 8.0)
			assert_vector(last).is_equal(BED)


## I vyběhnutí je jeden souvislý pohyb.
func test_wolf_jumps_out_and_runs_without_a_break() -> void:
	_be_friends(&"red")
	_stand(Vector2(-3.0, 1.0))
	_call_wolf()
	var last := BED
	var highest := 0.0
	while _wolf().phase == &"coming":
		_game.tick(GameFixture.TICK)
		var step := _wolf().character.position.distance_to(last)
		assert_float(step).is_less(LONGEST_STEP)
		last = _wolf().character.position
		highest = maxf(highest, _wolf().character.leap.height)
	assert_float(highest).is_greater(0.3)
	assert_array(_seen).contains([&"wolf_came"])


func test_wolf_runs_off_on_other_maps_and_waits_in_bed_at_home() -> void:
	for id in CHICKS:
		_be_friends(id, &"web_meadow")
		_stand(Vector2(-4.0, 2.0))
		_call_wolf()
		assert_float(_wait_for(&"wolf_came")).is_greater(0.0)
		_send_home()
		# Hráč přejde domů, když vlk ještě běží, nebo až když je pryč.
		if id == &"rainbow":
			assert_float(_wait_until(_wolf_is_away, 6.0)).is_greater(0.3)
			var at := _wolf().character.position
			assert_bool(Sight.shows(_game.map, _game.chick.position, at)).is_false()
		_game.visit(&"meadow")
		assert_bool(_is_asleep()).is_true()
		assert_vector(_wolf().character.position).is_equal(BED)


## Pískat se dá i cestou domů, i ve chvíli, kdy vlk skáče do pelíšku nebo z něj.
func test_whistle_works_at_every_moment_of_the_way_home() -> void:
	for wait in range(0, 60, 3):
		_be_friends(&"red")
		_stand(Vector2(-6.0, 1.0))
		_call_wolf()
		assert_float(_wait_for(&"wolf_came")).is_greater(0.0)
		_send_home()
		GameFixture.run(_game, wait * GameFixture.TICK)
		_call_wolf()
		GameFixture.run(_game, 0.2)
		_game.whistle()
		var came := _wait_for(&"wolf_came")
		assert_float(came).override_failure_message("po %d krocích" % wait).is_between(0.0, 5.0)
		assert_float(_wolf().character.position.distance_to(BED)).is_greater(1.7)


## Kdo stojí hned u pelíšku, přes toho vlk nepřeskočí.
func test_wolf_does_not_jump_over_the_chicks() -> void:
	_be_friends(&"red")
	for i in 8:
		_wolf()._vanish()
		_stand(BED + Vector2.from_angle(TAU * i / 8.0) * 1.9)
		_call_wolf()
		while _wolf().phase == &"coming":
			_game.tick(GameFixture.TICK)
			if _wolf().character.leap.is_airborne():
				assert_float(_wolf().distance()).is_greater(0.9)
