extends GdUnitTestSuite
## Travnatý domeček a ráno (docs/specs/070-grass-house-and-morning.md). Kdo u myšky poskakuje
## nebo tluče do tlačítka, hlídá spec_042_nest_test.gd, jak ho obchází myška, mouse_guide_test.gd.

const TICK := GameFixture.TICK
## Stěny podle obrázku, od místa na spaní: kraj otvoru, pata a zadní roh. Střed kuřátka nikdy není
## za nimi. Druhá strana je zrcadlově.
const OUTLINE: Array[Vector2] = [
	Vector2(-1.15, 0.16), Vector2(-2.07, -0.34), Vector2(-1.9, -1.5), Vector2(-1.2, -2.9)
]
## Odkud se dovnitř nesmí. Dopředu je otvor.
const SIDES: Array[Vector2] = [
	Vector2(-3.4, -0.4), Vector2(-3.4, -1.2), Vector2(-3.2, 0.05), Vector2(-2.4, -3.6)
]
const BEHIND := Vector2(0.0, -4.2)
const IN_FRONT: Array[Vector2] = [Vector2(0.0, 2.2), Vector2(-0.8, 2.0), Vector2(0.8, 2.0)]

var _game: Game
var _level: WebLevel
var _bed: Vector2


func after_test() -> void:
	GameFixture.forget_save()


func _open(is_company_here: bool = false) -> void:
	GameFixture.forget_save()
	_game = GameFixture.new_game()
	_enter(is_company_here)


func _enter(is_company_here: bool) -> void:
	_game.clock.day_seconds = 100000.0
	if is_company_here:
		BearLevel.prepare(_game.chick)
		for deed: StringName in [Friend.JOINS_AFTER, &"trap_open", FreeWolf.FREE]:
			_game.chick.deeds.append(deed)
	_game.visit(&"web_meadow")
	_level = _game.level as WebLevel
	_bed = _game.map.places[WebLevel.BED]
	_level.web_cuts = WebLevel.WEB_CUTS
	_level.mouse.wish = &""


func _show_nest() -> void:
	_level.nest_shown = true
	_level.key_given = true
	_level.guide._next = _level.map.trails[&"to_nest"].size()


## Přešlo kuřátko mezi dvěma kroky stěnu?
func _crossed(from: Vector2, to: Vector2) -> bool:
	for side: float in [1.0, -1.0]:
		for i in OUTLINE.size() - 1:
			var start := _bed + OUTLINE[i] * Vector2(side, 1.0)
			var end := _bed + OUTLINE[i + 1] * Vector2(side, 1.0)
			if Geometry2D.segment_intersects_segment(from, to, start, end) != null:
				return true
	var back := Vector2(OUTLINE[-1].x, OUTLINE[-1].y)
	return (
		Geometry2D.segment_intersects_segment(
			from, to, _bed + back, _bed + back * Vector2(-1.0, 1.0)
		)
		!= null
	)


## Jde nebo letí z místa from rovnou k target. Vrátí, jestli přitom neprošlo stěnou.
func _goes_clean(from: Vector2, target: Vector2, flies: bool) -> bool:
	_game.chick.leap.land()
	_game.chick.brain.stop()
	_game.chick.energy.value = 1.0
	_game.chick.position = _bed + from
	_game.chick.leap.flight_skill = 1.0
	_game.chick.leap.running = 10.0 if flies else 0.0
	for i in roundi(3.0 / TICK):
		var before := _game.chick.position
		var way := before.direction_to(_bed + target)
		if flies and i == 1:
			_game.jump()
			assert_bool(_game.chick.leap.is_airborne()).is_true()
		_game.tick(TICK, way if before.distance_to(_bed + target) > 0.1 else Vector2.ZERO)
		if _crossed(before, _game.chick.position):
			return false
	return true


## Myška dovedla kuřátko k hnízdu a dala mu klíč. Stačí chvíli stát a je den, nebo noc.
func test_the_moon_comes_right_after_the_key_by_day_and_by_night() -> void:
	for time: float in [0.3, 0.8]:
		_open()
		_game.clock.time = time
		_game.chick.energy.value = 1.0
		for _i in ceili(90.0 / TICK):
			if _level.key_given:
				break
			var aim := _bed + Vector2(0, 0.6) if _level.nest_shown else _level.mouse.position
			_game.chick.position = aim if _level.nest_shown else aim + Vector2(0, 1.2)
			_game.tick(TICK)
			if time < 0.5:
				assert_str(String(_game.main_action)).is_not_equal("sleep")
		assert_bool(_level.key_given).is_true()
		GameFixture.run(_game, Night.AFTER_JUMP + 1.0)
		assert_str(String(_game.main_action)).is_equal("sleep")
		_game.act()
		GameFixture.run(_game, Game.SLEEP_SECONDS + 0.2)
		assert_bool(_game.is_sleeping()).is_false()
		assert_int(_game.clock.day).is_equal(2)


## Kdo hru načetl v hnízdě dřív, než klíč dostal, taky nemusí nejdřív ven.
func test_who_loads_the_game_in_the_nest_sleeps_after_the_key() -> void:
	_open()
	_level.nest_shown = true
	_game._save()
	_game = GameFixture.load_game()
	_level = _game.level as WebLevel
	_game.clock.day_seconds = 100000.0
	assert_bool(_level.nest_shown and not _level.key_given).is_true()
	assert_vector(_game.chick.position).is_equal_approx(_bed, Vector2(0.1, 0.1))
	for _i in ceili(30.0 / TICK):
		if _level.key_given:
			break
		_game.tick(TICK)
		assert_str(String(_game.main_action)).is_not_equal("sleep")
	assert_bool(_level.key_given).is_true()
	GameFixture.run(_game, Night.AFTER_JUMP + 1.0)
	assert_str(String(_game.main_action)).is_equal("sleep")


func test_nobody_gets_in_through_the_walls_but_the_front_is_open() -> void:
	_open()
	_show_nest()
	for flies: bool in [false, true]:
		for side: float in [1.0, -1.0]:
			for from in SIDES:
				for target: Vector2 in [Vector2.ZERO, Vector2(0, -0.6), Vector2(-from.x, from.y)]:
					var mirror := Vector2(side, 1.0)
					var message := "z %s na %s, letí %s" % [from * mirror, target * mirror, flies]
					(
						assert_bool(_goes_clean(from * mirror, target * mirror, flies))
						. override_failure_message(message)
						. is_true()
					)
		assert_bool(_goes_clean(BEHIND, Vector2.ZERO, flies)).is_true()
		assert_float(_game.chick.position.y).is_less(_bed.y - 2.5)
		for from in IN_FRONT:
			assert_bool(_goes_clean(from, Vector2.ZERO, flies)).is_true()
			assert_float(_game.chick.position.distance_to(_bed)).is_less(0.3)


## Na posteli hra začíná i po načtení a spí se vedle ní ve dvou. Nikdo tam nesmí být ve stěně.
func test_nobody_is_stuck_in_the_walls_after_loading_or_sleeping() -> void:
	_open(true)
	_show_nest()
	_game.wolf.phase = &"staying"
	_game.wolf.stays_left = 1000.0
	_game._save()
	_game = GameFixture.load_game()
	_enter(true)
	_game.wolf.phase = &"staying"
	_game.wolf.stays_left = 1000.0
	_game._appear_at(_level.start_place())
	_check_free("po načtení")
	GameFixture.run(_game, 1.0)
	_check_way_out("po načtení")
	_game.chick.position = _bed
	GameFixture.run(_game, 3.0)
	_game._night.fall_asleep(_level, true)
	GameFixture.run(_game, Game.SLEEP_SECONDS + 0.2)
	assert_bool(_game.is_sleeping()).is_false()
	_check_free("ráno")
	_check_way_out("ráno")


## Kuřátko obejde domeček a druhé kuřátko, vlk ani myška za ním nezůstanou.
func test_company_follows_around_the_walls() -> void:
	_open(true)
	_show_nest()
	_game.wolf.phase = &"staying"
	_game.wolf.stays_left = 1000.0
	_game._appear_at(_bed + Vector2(0, 2.2))
	for target: Vector2 in [
		Vector2(-3.0, 0.6),
		Vector2(-3.0, -2.6),
		Vector2(0, -4.2),
		Vector2(3.0, -2.6),
		Vector2(3.0, 0.6),
		Vector2(0, 2.2),
		Vector2(0, 0.3)
	]:
		for _i in roundi(4.0 / TICK):
			var gap := _bed + target - _game.chick.position
			_game.tick(TICK, gap.limit_length(1.0) if gap.length() > 0.2 else Vector2.ZERO)
		GameFixture.run(_game, 4.0)
		_check_free("u %s" % target)
		var friend := _game.friend.chick.position.distance_to(_game.chick.position)
		var wolf := _game.wolf.character.position.distance_to(_game.chick.position)
		assert_float(friend).override_failure_message("kuřátko u %s" % target).is_less(3.5)
		assert_float(wolf).override_failure_message("vlk u %s" % target).is_less(4.5)


## Nikdo nestojí ve stěně: ani hráč, ani druhé kuřátko, ani vlk, ani myška.
func _check_free(when: String) -> void:
	var walkable := Walkable.new(_level.map)
	var walls := _level._nest_walls
	var those: Dictionary[String, Character] = {
		"kuřátko": _game.chick,
		"druhé kuřátko": _game.friend.chick,
		"vlk": _game.wolf.character,
		"myška": _level.mouse
	}
	for who: String in those:
		var at := those[who].position
		var radius := 0.24 if who == "myška" else 0.38
		(
			assert_bool(walkable.is_free(at, radius, walls))
			. override_failure_message("%s: %s je ve stěně na %s" % [when, who, at - _bed])
			. is_true()
		)


## Z postele se dá dojít ven a druhé kuřátko přijde za hráčem.
func _check_way_out(when: String) -> void:
	var out := _bed + Vector2(0, 2.4)
	for _i in roundi(2.0 / TICK):
		_game.tick(TICK, (out - _game.chick.position).limit_length(1.0))
	(
		assert_float(_game.chick.position.distance_to(out))
		. override_failure_message("%s: kuřátko nevyšlo ven" % when)
		. is_less(0.3)
	)
	GameFixture.run(_game, 3.0)
	(
		assert_float(_game.friend.chick.position.distance_to(_game.chick.position))
		. override_failure_message("%s: druhé kuřátko zůstalo v domečku" % when)
		. is_less(3.0)
	)


## Domeček na louce, travnatý domeček i úkryt v lese. Kdo nejedl, vstane s tím, s čím usnul.
func test_sleep_in_a_bed_never_takes_energy() -> void:
	for map: StringName in [&"meadow", &"web_meadow", &"bear_forest"]:
		for has_eaten: bool in [false, true]:
			for energy: float in [0.1, 0.5, 0.9]:
				_open(map == &"bear_forest")
				_show_nest()
				_game.visit(map)
				var bed := GameFixture.nest(_game) if map == &"meadow" else _bed
				if map == &"bear_forest":
					bed = _game.map.places[&"burrow_1"]
				_game._appear_at(bed)
				GameFixture.run(_game, 1.0)
				_game.has_eaten = has_eaten
				_game.nights_outside = 2
				_game.chick.energy.value = energy
				(
					assert_bool(_game.level.is_at_bed)
					. override_failure_message("%s: %s" % [map, _game.chick.position - bed])
					. is_true()
				)
				_game._night.fall_asleep(_game.level, true)
				GameFixture.run(_game, Game.SLEEP_SECONDS + 0.1)
				var least := Energy.FULL if has_eaten else maxf(energy, Energy.AFTER_BAD_NIGHT)
				(
					assert_float(_game.chick.energy.value)
					. override_failure_message("%s, jedlo %s, %.1f" % [map, has_eaten, energy])
					. is_equal_approx(least, 0.01)
				)


## Venku platí, co platilo.
func test_sleep_outside_stays_as_it_was() -> void:
	for has_eaten: bool in [false, true]:
		_open()
		_game.visit(&"meadow")
		_game._appear_at(Vector2(-4.0, 1.4))
		_game.has_eaten = has_eaten
		_game.chick.energy.value = 0.9
		_game._night.fall_asleep(_game.level, false)
		GameFixture.run(_game, Game.SLEEP_SECONDS + 0.1)
		var expected := Energy.AFTER_NIGHT_OUTSIDE if has_eaten else Energy.AFTER_BAD_NIGHT
		assert_float(_game.chick.energy.value).is_equal_approx(expected, 0.01)
