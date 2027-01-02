extends GdUnitTestSuite
## Řádky tabulky ze zadání docs/specs/007-mouse-in-the-web.md.

const BY_WEB := Vector2(3.05, -5.3)
const BY_NEST := Vector2(-11.8, 10.2)

var _game: Game
var _level: WebLevel
var _seen: Array[StringName] = []


func before_test() -> void:
	_watch(GameFixture.new_game())
	GameFixture.go_to_second_map(_game)
	_level = _game.level as WebLevel
	_game.clock.day_seconds = 100000.0


func after() -> void:
	GameFixture.forget_save()


func _watch(game: Game) -> void:
	_game = game
	_seen.clear()
	_game.happened.connect(func(event: WorldEvent) -> void: _seen.append(event.kind))


func _cut() -> void:
	_game.act()
	GameFixture.run(_game, Level.CUT_SECONDS + 0.1)


func _free_mouse() -> void:
	_game.chick.position = BY_WEB
	for _i in WebLevel.WEB_CUTS:
		_cut()


## Jde za myškou jako hráč: pořád k ní.
func _follow_mouse(seconds: float) -> void:
	for _i in int(seconds / GameFixture.TICK):
		if _level.key_given:
			return
		var gap := _level.mouse.position - _game.chick.position
		_game.tick(GameFixture.TICK, gap.normalized() if gap.length() > 1.6 else Vector2.ZERO)


## Počká, až kuřátko dokouká na dárek, odejde a vrátí se k pelíšku.
func _go_to_nest() -> void:
	GameFixture.run(_game, 3.5)
	_game.chick.position = BY_NEST + Vector2(8, -4)
	GameFixture.run(_game, 0.1)
	_game.chick.position = BY_NEST
	GameFixture.run(_game, Night.STANDS + 0.1)


func test_caught_mouse_squeaks_and_the_chick_looks_there() -> void:
	var entrance := Vector2(-21.4, 0.3)
	assert_vector(_game.chick.position).is_equal(entrance)
	GameFixture.run(_game, 1.7)
	assert_array(_seen).contains([&"mouse_squeaks"])
	assert_str(String(_level.mouse.icon())).is_equal("alert")
	assert_str(String(_game.chick.action())).is_equal("point")
	assert_float(_game.chick.facing.dot(entrance.direction_to(BY_WEB))).is_greater(0.99)


## Kdo už u myšky byl, toho zdaleka nezastavuje. Hlasitost události platí i pro zvuk.
func test_mouse_calls_from_afar_only_until_the_chick_comes_near() -> void:
	var loudness: Array[float] = []
	_game.happened.connect(
		func(event: WorldEvent) -> void:
			if event.kind == &"mouse_squeaks":
				loudness.append(event.loudness)
	)
	GameFixture.run(_game, 1.7)
	assert_array(loudness).is_equal([30.0])
	_game.chick.position = BY_WEB
	GameFixture.run(_game, 0.1)
	_game.chick.position = Vector2(-21.4, 0.3)
	GameFixture.run(_game, 3.0)
	var facing := _game.chick.facing
	GameFixture.run(_game, 3.0)
	assert_array(loudness).is_equal([30.0, 11.0])
	assert_str(String(_game.chick.action())).is_equal("idle")
	assert_vector(_game.chick.facing).is_equal(facing)


func test_last_cut_frees_the_mouse_and_the_sickle_stays() -> void:
	_game.chick.position = BY_WEB
	assert_str(String(_game.context())).is_equal("cut")
	for _i in WebLevel.WEB_CUTS - 1:
		_cut()
	assert_bool(_level.is_mouse_free()).is_false()
	assert_array(_seen).not_contains([&"mouse_freed"])
	_cut()
	assert_bool(_level.is_mouse_free()).is_true()
	assert_array(_seen).contains([&"mouse_freed"])
	assert_bool(_game.chick.things.has(&"sickle")).is_true()
	assert_str(String(_level.mouse.carrying)).is_empty()
	assert_str(String(_game.context())).is_empty()


func test_cutting_is_offered_everywhere_around_the_web_but_only_with_a_sickle() -> void:
	var walkable := Walkable.new(_game.map)
	var web := _game.map.places[&"web"]
	for x in range(-14, 15):
		for y in range(0, 15):
			var place := web + Vector2(x, y) * 0.15
			if (
				place.distance_to(web) > 2.1
				or not walkable.is_free(place, 0.25, _level.obstacles())
			):
				continue
			_game.chick.position = place
			assert_str(String(_game.context())).override_failure_message(str(place)).is_equal("cut")
	_game.chick.things.clear()
	_game.chick.position = BY_WEB
	assert_str(String(_game.context())).is_empty()


func test_mouse_leads_to_the_hidden_nest_and_gives_the_key() -> void:
	_free_mouse()
	assert_bool(_level.nest_shown).is_false()
	_follow_mouse(60.0)
	assert_bool(_level.nest_shown).is_true()
	assert_bool(_level.key_given).is_true()
	assert_array(_game.chick.things).contains_exactly([&"sickle", &"key"])
	assert_array(_seen).contains([&"nest_shown", &"key_given"])


func test_chick_far_away_gets_the_key_only_after_it_returns() -> void:
	_free_mouse()
	for _i in 600:
		if not _level.nest_shown:
			_follow_mouse(0.1)
	assert_bool(_level.nest_shown).is_true()
	_game.chick.position = BY_WEB
	GameFixture.run(_game, 10.0)
	assert_array(_game.chick.things).contains_exactly([&"sickle"])
	assert_str(String(_level.mouse.carrying)).is_equal("key")
	_follow_mouse(20.0)
	assert_array(_game.chick.things).contains_exactly([&"sickle", &"key"])


func test_mouse_waits_and_squeaks_when_the_chick_stays_behind() -> void:
	_free_mouse()
	_seen.clear()
	GameFixture.run(_game, 20.0)
	assert_float(_level.mouse.position.distance_to(_game.chick.position)).is_less(6.0)
	assert_str(String(_level.mouse.icon())).is_equal("alert")
	assert_array(_seen).contains([&"mouse_squeaks"])
	assert_bool(_level.nest_shown).is_false()


func test_mouse_never_runs_through_an_obstacle() -> void:
	_free_mouse()
	var walkable := Walkable.new(_game.map)
	for _i in 1200:
		var gap := _level.mouse.position - _game.chick.position
		_game.tick(GameFixture.TICK, gap.normalized() if gap.length() > 1.6 else Vector2.ZERO)
		var at := _level.mouse.position
		assert_bool(walkable.is_free(at, 0.25)).override_failure_message(str(at)).is_true()


func test_spider_is_hidden_until_the_mouse_is_free_and_then_mends_the_web() -> void:
	GameFixture.run(_game, 70.0)
	assert_str(String(_level.repair.phase)).is_empty()
	_free_mouse()
	_seen.clear()
	GameFixture.run(_game, 19.5)
	assert_array(_seen).not_contains([&"spider_came"])
	GameFixture.run(_game, 41.5)
	assert_array(_seen).contains([&"spider_came"])
	GameFixture.run(_game, 20.0)
	assert_array(_seen).contains([&"web_mended"])
	assert_str(String(_level.repair.phase)).is_equal("asleep")
	assert_float(_level.repair.mended()).is_equal(1.0)


## Čas je náhodný, meze ukáže až hodně pavouků.
func test_spider_comes_after_20_to_60_seconds() -> void:
	var shortest := INF
	var longest := 0.0
	for _i in 400:
		var repair := SpiderRepair.new(_level.spider, Vector2.ZERO, Vector2.ONE)
		var seconds := 0.0
		while repair.phase.is_empty() and seconds < 100.0:
			repair.tick(0.1)
			seconds += 0.1
		shortest = minf(shortest, seconds)
		longest = maxf(longest, seconds)
	assert_float(shortest).is_greater_equal(20.0)
	assert_float(longest).is_less_equal(60.2)


## Kuřátko nikdy nestojí uvnitř hotové pavučiny ani pod spícím pavoukem.
## Na druhé kuřátko pavouk nečeká, to samo uhne.
func test_spider_waits_for_the_chick_but_not_for_its_friend() -> void:
	_free_mouse()
	_level._until_squeak = 1000.0
	_stay_in_the_web()
	_stay_in_the_den()
	_leave_the_friend_there()


func _stay_in_the_web() -> void:
	for side: float in [0.0, -1.0]:
		_send_spider()
		_seen.clear()
		var place := _game.map.places[&"web"] + Vector2(side, 0.0)
		_game.chick.position = place
		GameFixture.run(_game, 90.0)
		assert_vector(_game.chick.position).is_equal(place)
		assert_str(String(_level.repair.phase)).is_equal("mending")
		assert_array(_seen).contains([&"spider_came"]).not_contains([&"web_mended"])
		_can_go_anywhere_from(place)
		_game.chick.position = BY_WEB
		GameFixture.run(_game, 1.0)
		assert_array(_seen).contains([&"web_mended"])
		assert_float(_level.repair.mended()).is_equal(1.0)


func _stay_in_the_den() -> void:
	var den := _game.map.places[&"den"]
	for place: Vector2 in [den, den + Vector2(-1.0, -0.6)]:
		_send_spider()
		_game.chick.position = place
		GameFixture.run(_game, 30.0)
		assert_vector(_game.chick.position).is_equal(place)
		assert_float(_level.repair.mended()).is_equal(1.0)
		assert_str(String(_level.repair.phase)).is_equal("leaving")
		assert_bool(_level.spider.walking).is_false()
		var room := WebLevel.SPIDER_RADIUS + _game.chick.data.radius
		assert_float(_level.spider.position.distance_to(place)).is_greater_equal(room - 0.01)
		_can_go_anywhere_from(place)
		_game.chick.position = BY_WEB
		GameFixture.run(_game, 3.0)
		assert_str(String(_level.repair.phase)).is_equal("asleep")
		assert_vector(_level.spider.position).is_equal(den)


func _leave_the_friend_there() -> void:
	_game.chick.remember(&"trap_open")
	_game.chick.remember(Friend.FREE)
	GameFixture.run(_game, 0.1)
	for what: StringName in [&"web", &"den"]:
		var place := _game.map.places[what]
		_send_spider()
		_game.chick.position = place + Vector2(0, 1.9)
		_game.friend.arrive()
		for _i in roundi(30.0 / GameFixture.TICK):
			# Zůstává v cestě, dokud pavouk neusne.
			if _level.repair.phase != &"asleep":
				_game.friend.chick.position = place
			_game.tick(GameFixture.TICK)
		assert_str(String(_level.repair.phase)).is_equal("asleep")
		assert_bool(GameFixture.is_friend_well_placed(_game)).is_true()


## Pavouk jde opravovat znovu a hned.
func _send_spider() -> void:
	var web := _game.map.places[&"web"] + Vector2(0, 0.5)
	_level.repair = SpiderRepair.new(_level.spider, web, _game.map.places[&"den"])
	_level.repair._left = 0.0


func _can_go_anywhere_from(place: Vector2) -> void:
	for side: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
		_game.chick.position = place
		GameFixture.run(_game, 0.2, side)
		var moved := (_game.chick.position - place).dot(side)
		assert_float(moved).override_failure_message("%s: %s" % [place, side]).is_greater(0.2)


func test_nest_is_a_bed_only_after_the_mouse_shows_it() -> void:
	_game.chick.position = BY_NEST
	assert_bool(_game._night.is_offered(_game.level)).is_false()
	_free_mouse()
	_follow_mouse(60.0)
	_go_to_nest()
	assert_str(String(_game.context())).is_equal("sleep")


func test_sleeping_in_the_nest_saves_and_the_game_goes_on_there() -> void:
	_free_mouse()
	_follow_mouse(60.0)
	_go_to_nest()
	_game.has_eaten = true
	_game.act()
	GameFixture.run(_game, Game.SLEEP_SECONDS + 0.3)
	assert_float(_game.chick.energy.value).is_greater(0.99)
	assert_int(_game.nights_outside).is_equal(0)
	var again := GameFixture.load_game()
	var level := again.level as WebLevel
	assert_object(level).is_not_null()
	assert_bool(level.nest_shown and level.key_given and level.is_mouse_free()).is_true()
	assert_array(again.chick.things).contains_exactly([&"sickle", &"key"])
	assert_vector(again.chick.position).is_equal(again.map.places[&"bed"])
	assert_bool(again.meadow.is_open()).is_true()


func test_progress_of_the_second_map_survives_saving_at_home() -> void:
	_free_mouse()
	_follow_mouse(60.0)
	_go_to_nest()
	for _i in 2:
		_game.chick.position = _game.map.gates[0].place
		GameFixture.run(_game, 0.1)
		GameFixture.stand_by_nest(_game)
		_game.act()
		GameFixture.run(_game, Game.SLEEP_SECONDS + 0.3)
		_watch(GameFixture.load_game())
		assert_object(_game.level).is_same(_game.meadow)
		_game.chick.position = _game.map.gates[0].place
		GameFixture.run(_game, 0.1)
		assert_bool((_game.level as WebLevel).key_given).is_true()


## Kdo nejedl, plný sil nevstane, o energii ale spánkem nepřijde (H717).
func test_sleeping_there_without_food_keeps_the_energy() -> void:
	_free_mouse()
	_follow_mouse(60.0)
	_go_to_nest()
	_game.chick.energy.value = 0.7
	_game.act()
	GameFixture.run(_game, Game.SLEEP_SECONDS + 0.1)
	assert_float(_game.chick.energy.value).is_equal_approx(0.7, 0.01)


func test_lake_returns_the_chick_to_the_shore_it_came_from() -> void:
	_game.chick.position = Vector2(9.8, 0.2)
	GameFixture.run(_game, 0.1)
	_game.chick.position = Vector2(17.5, 0.2)
	assert_bool(_game.is_in_water()).is_true()
	_game.jump()
	assert_bool(_game.chick.leap.is_airborne()).is_false()
	# Na břehu by kuřátko s tímhle přáním hned zase vykročilo na první leknín.
	for _i in 150:
		if _game.is_in_water():
			_game.tick(GameFixture.TICK, Vector2.RIGHT)
	assert_bool(_game.map.is_dry(_game.chick.position, 0.4)).is_true()
	assert_float(_game.chick.position.x).is_less(11.0)


func test_only_a_trained_chick_flies_over_the_lake() -> void:
	for skill: float in [0.0, 1.0]:
		_game.chick.position = Vector2(4.2 if skill < 0.5 else 6.0, 0.2)
		_game.chick.leap.flight_skill = skill
		GameFixture.run(_game, 1.35, Vector2.RIGHT)
		_game.jump()
		assert_bool(_game.chick.leap.flying).is_true()
		GameFixture.run(_game, 2.4, Vector2.RIGHT)
		var is_over := not _game.is_in_water() and _game.chick.position.x > 18.0
		assert_bool(is_over).override_failure_message(str(_game.chick.position)).is_equal(
			skill > 0.5
		)


func test_squeak_during_the_flight_does_not_drop_the_chick_into_the_lake() -> void:
	for wanted: Vector2 in [Vector2.RIGHT, Vector2.ZERO]:
		_level._until_squeak = 1000.0
		_game.chick.brain.stop()
		_game.chick.position = Vector2(6.0, 0.2)
		_game.chick.leap.flight_skill = 1.0
		GameFixture.run(_game, 1.35, Vector2.RIGHT)
		_game.jump()
		# U kraje jezera ho poslední krok může stočit k leknínu.
		_game.chick.facing = Vector2.RIGHT
		assert_bool(_game.chick.leap.flying).is_true()
		_seen.clear()
		_level._until_squeak = 0.1
		GameFixture.run(_game, 0.2, wanted)
		assert_array(_seen).contains([&"mouse_squeaks"])
		assert_str(String(_game.chick.icon())).is_equal("alert")
		assert_vector(_game.chick.facing).is_equal(Vector2.RIGHT)
		GameFixture.run(_game, 2.2, wanted)
		assert_bool(_game.chick.leap.is_airborne()).is_false()
		assert_bool(_game.is_in_water()).is_false()
		assert_float(_game.chick.position.x).is_greater(18.0)
