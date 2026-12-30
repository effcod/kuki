extends "res://tests/wolf_home_suite.gd"
## Řádky tabulky ze zadání docs/specs/017-wolf-at-home.md, každý za obě kuřátka.
## Zapískání a návrat vlka jsou ve spec_017_whistle_test.gd, obraz ve wolf_bed_view_test.gd.

const TRAP := Vector2(3.2, -1.5)

# Vlk ještě není volný: u domečku nic nového není.


func test_there_is_no_bed_until_the_wolf_is_free() -> void:
	for id in CHICKS:
		_start(id)
		for deeds: Array in [[], [&"wolf_fed"]]:
			_game.chick.deeds.assign(deeds)
			_game.visit(&"meadow")
			GameFixture.run(_game, 1.0)
			assert_bool(_has_bed()).is_false()
			assert_bool(_wolf().is_shown()).is_false()
		# Tudy se dřív chodilo a chodí dál.
		_stand(BED + Vector2(2.0, 0.0))
		GameFixture.run(_game, 1.5, Vector2.LEFT)
		assert_float(_game.chick.position.x).is_less(BED.x)


## Past je otevřená, ale vlk píšťalku teprve nese. Pelíšek nevyroste hráči před očima.
func test_bed_waits_for_the_whistle_and_for_the_player_to_look_away() -> void:
	for id in CHICKS:
		_start(id)
		_game.chick.deeds = [&"mouse_free", &"branch_cut", &"wolf_fed"]
		_game.chick.things = [&"key"]
		_game.visit(&"wolf_forest")
		_game.chick.position = TRAP + Vector2(-1.6, 0.6)
		_game.act()
		assert_float(_wait_for(&"trap_opened")).is_greater(0.0)
		_game.visit(&"meadow")
		assert_bool(_has_bed()).is_false()
		assert_float(_wait_for(&"whistle_given", 9.0)).is_greater(0.0)
		assert_bool(_sees_bed()).is_true()
		for _i in 240:
			_game.tick(GameFixture.TICK)
			assert_bool(_has_bed()).is_false()
		_stand(Vector2(12.0, 0.4))
		assert_float(_wait_until(_is_asleep, 1.0)).is_greater_equal(0.0)
		assert_bool(_has_bed()).is_true()
		assert_vector(_wolf().character.position).is_equal(BED)


# Vlk je volný: u domečku je pelíšek a vlk v něm spí.


func test_free_wolf_sleeps_in_his_bed() -> void:
	for id in CHICKS:
		_be_friends(id)
		for _i in 300:
			_game.tick(GameFixture.TICK)
			assert_bool(_is_asleep()).is_true()
			assert_vector(_wolf().character.position).is_equal(BED)
		assert_bool(_wolf().is_shown()).is_true()
		assert_bool(_has_bed()).is_true()
		assert_float(_wolf().height()).is_greater(0.2)


func test_wolf_sleeps_in_his_bed_after_loading() -> void:
	for id in CHICKS:
		_be_friends(id)
		_game._save()
		_load(id)
		assert_bool(_is_asleep()).is_true()
		assert_vector(_wolf().character.position).is_equal(BED)
		# Hra uložená mezi otevřením pasti a předáním píšťalky.
		_game.chick.deeds.erase(&"wolf_free")
		_game._save()
		_load(id)
		assert_bool(_is_asleep()).is_true()
		assert_bool(_has_bed()).is_true()


func test_bed_is_only_on_the_meadow() -> void:
	for id in CHICKS:
		for map: StringName in [&"web_meadow", &"wolf_forest"]:
			_be_friends(id, map)
			GameFixture.run(_game, 1.0)
			assert_str(String(_wolf().phase)).is_equal("away")
			assert_bool(_wolf().is_shown()).is_false()
			for obstacle in _game.level.obstacles():
				assert_str(String(obstacle.kind)).is_not_equal("wolf_bed")
			_game.visit(&"meadow")
			assert_bool(_is_asleep()).is_true()
			assert_vector(_wolf().character.position).is_equal(BED)


## Skrz pelíšek ani jeden z nich neprojde.
func test_chicks_do_not_walk_through_the_bed() -> void:
	for id in CHICKS:
		_be_friends(id)
		for i in 8:
			var way := Vector2.from_angle(TAU * i / 8.0)
			_stand(BED - way * 2.6)
			for _step in 60:
				_game.tick(GameFixture.TICK, way)
				assert_float(_game.chick.position.distance_to(BED)).is_greater(1.6)
				assert_float(_game.friend.chick.position.distance_to(BED)).is_greater(1.6)


# Kuřátko přijde do 2,5 m.


func test_wolf_opens_his_eyes_at_two_and_a_half_meters_and_falls_asleep_again() -> void:
	for id in CHICKS:
		for i in 8:
			var way := Vector2.from_angle(TAU * i / 8.0)
			_be_friends(id)
			_stand(BED + way * 2.6)
			GameFixture.run(_game, 1.0)
			assert_str(_action()).is_equal("sleep")
			_stand(BED + way * 2.4)
			_game.tick(GameFixture.TICK)
			assert_str(_action()).is_equal("peek_awake")
			assert_float(_wait_until(_is_asleep, 6.0)).is_between(1.0, 5.0)
			assert_vector(_wolf().character.position).is_equal(BED)
			# Kuřátko u něj zůstalo, vlk ale spí dál.
			for _step in 300:
				_game.tick(GameFixture.TICK)
				assert_str(_action()).is_equal("sleep")


func test_wolf_does_not_blink_at_a_chick_on_the_border() -> void:
	_be_friends(&"red")
	var peeks := 0
	var awake := 0.0
	var was_asleep := true
	for i in 1200:
		_stand(BED + Vector2(2.4 if i % 20 < 10 else 2.6, 0.0))
		_game.tick(GameFixture.TICK)
		peeks += 1 if was_asleep and not _is_asleep() else 0
		awake += 0.0 if _is_asleep() else GameFixture.TICK
		was_asleep = _is_asleep()
	assert_int(peeks).is_equal(1)
	assert_float(awake).is_less(5.0)
	# Kdo odejde a zase přijde, na toho se podívá znovu.
	_stand(BED + Vector2(4.0, 0.0))
	_game.tick(GameFixture.TICK)
	_stand(BED + Vector2(2.4, 0.0))
	_game.tick(GameFixture.TICK)
	assert_str(_action()).is_equal("peek_awake")


## Hned druhý pohled by přetrhl první.
func test_peek_is_never_cut_short() -> void:
	_be_friends(&"red")
	_stand(BED + Vector2(2.4, 0.0))
	_game.tick(GameFixture.TICK)
	_stand(BED + Vector2(6.0, 0.0))
	GameFixture.run(_game, 1.0)
	assert_str(_action()).is_equal("peek_awake")
	assert_float(_wait_until(_is_asleep, 4.0)).is_greater(0.5)


# Noc a spánek kuřátka.


func test_wolf_sleeps_through_the_night() -> void:
	for id in CHICKS:
		_be_friends(id)
		_stand(BED + Vector2(2.6, 0.0))
		_game.clock.time = DayClock.NIGHT
		_game.tick(GameFixture.TICK)
		assert_bool(_game.is_sleeping()).is_true()
		_game.chick.position = BED + Vector2(2.2, 0.0)
		while _game.is_sleeping():
			assert_bool(_is_asleep()).is_true()
			_game.tick(GameFixture.TICK)
		# Ráno se na kuřátko, které vedle něj přespalo, podívá.
		_game.tick(GameFixture.TICK)
		assert_str(_action()).is_equal("peek_awake")


## Kuřátko usne, když je vlk u něj. Vlk počká, a když mu čas dojde, jde do pelíšku.
func test_wolf_beside_a_sleeping_chick_goes_to_bed_too() -> void:
	for id in CHICKS:
		_be_friends(id)
		_stand(Vector2(-6.0, 1.0))
		_call_wolf()
		assert_float(_wait_for(&"wolf_came")).is_greater(0.0)
		_game.clock.time = DayClock.NIGHT
		_game.tick(GameFixture.TICK)
		assert_bool(_game.is_sleeping()).is_true()
		_wolf().stays_left = 0.5
		assert_float(_wait_until(_is_asleep, 3.4)).is_greater(0.5)
		assert_vector(_wolf().character.position).is_equal(BED)


# Pelíšek nepřekáží.


func test_bed_stands_out_of_the_way() -> void:
	_be_friends(&"red")
	var map := _game.map
	assert_vector(_game.meadow.bed.at).is_equal(BED)
	# Kdo jde po cestě, široké 1,4 m, vlka ani nebudí.
	for i in map.path.size() - 1:
		var near := Geometry2D.get_closest_point_to_segment(BED, map.path[i], map.path[i + 1])
		assert_float(near.distance_to(BED) - 0.7).is_greater(2.5)
	assert_float(BED.distance_to(map.door)).is_greater(2.5)
	for i in map.soils.size():
		assert_float(BED.distance_to(map.soil_center(i)) - map.soils[i].z).is_greater(2.5)
	for place: Vector2 in [map.stone, map.tree, map.gift, map.stump, map.bowl, map.exit]:
		assert_float(BED.distance_to(place)).is_greater(6.0)
	# Mezi pelíškem a čímkoli jiným projde kuřátko i vlk.
	for obstacle in map.obstacles:
		var gap := BED.distance_to(obstacle.position) - obstacle.radius - 1.3
		assert_float(gap).override_failure_message("%s" % obstacle.kind).is_greater(1.0)


func test_everything_is_still_reachable_with_the_bed() -> void:
	_be_friends(&"red")
	var map := _game.map
	var walls: Array[ObstacleData] = [_game.meadow.stone]
	walls.append_array(_game.meadow.bed.obstacles())
	var cells: Dictionary[Vector2i, Vector2i] = GameFixture.reachable(_game, map.door, walls)
	var places: Array[Vector2] = [map.exit, GameFixture.nest(_game), map.gift + Vector2(0, 0.5)]
	places.append_array([map.stone + Vector2(0, 1.1), map.stump + Vector2(0, 1.1)])
	places.append(map.bowl + Vector2(0, WaterQuest.BOWL_REACH - 0.2))
	for i in map.soils.size():
		places.append(map.soil_center(i))
	# Kolem pelíšku se dá obejít dokola.
	for i in 16:
		places.append(BED + Vector2.from_angle(TAU * i / 16.0) * 2.0)
	for place in places:
		var cell := Vector2i((place / GameFixture.CELL).round())
		assert_bool(cells.has(cell)).override_failure_message("Nedojde na %s" % place).is_true()
	assert_bool(cells.has(Vector2i((BED / GameFixture.CELL).round()))).is_false()
