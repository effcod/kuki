extends "res://tests/things_suite.gd"
## Co se v řadě hýbe: věc přiletí, zmizí a ostatní se posunou (docs/specs/043-things-in-hand.md).


func test_new_thing_flies_to_its_place_from_the_chick() -> void:
	_open(&"red", [&"sickle"])
	_chick().things.append(&"key")
	_step()
	var column := _column()
	var chick := _main._camera.unproject_position(_main._chick.position)
	assert_bool(column.is_flying(&"key")).is_true()
	assert_float(column.where(&"key").distance_to(chick)).is_less(150.0)
	_step(0.7)
	assert_bool(column.is_flying(&"key")).is_true()
	_step(0.2)
	assert_bool(column.is_flying(&"key")).is_false()
	assert_vector(column.where(&"key")).is_equal(PLACES[1])


func test_lost_thing_vanishes_and_the_others_move_up() -> void:
	_open(&"red", [&"sickle", &"key", &"rod"])
	_tap(0)
	_step()
	_is(&"sickle")
	_chick().things.erase(&"sickle")
	_step()
	_is(&"")
	assert_str(String(_in_wing())).is_empty()
	assert_array(_column().vanishing()).is_equal([&"sickle"])
	assert_vector(_column().where(&"sickle")).is_equal(Vector2.INF)
	assert_vector(_column().where(&"key")).is_equal(PLACES[1])
	_step(1.5)
	assert_array(_column().vanishing()).is_empty()
	assert_float(_column().where(&"key").distance_to(PLACES[0])).is_less(1.0)
	assert_float(_column().where(&"rod").distance_to(PLACES[1])).is_less(1.0)
	# Kdo o věc přišel a zase ji získal, ten ji v křídle nemá.
	_chick().things.append(&"sickle")
	_step()
	_is(&"")


func test_tap_takes_the_thing_that_is_seen_there_while_the_column_moves() -> void:
	_open(&"red", [&"sickle", &"key", &"rod"])
	var from := _chick().position
	_chick().things.erase(&"sickle")
	_step(0.2)
	_tap(1)
	_is(&"key")
	_tap(2)
	_is(&"rod")
	# Kde srp právě mizí, není co vzít, kuřátko tam ale ani neskočí, ani nejde.
	_tap(0)
	_is(&"rod")
	_step(0.1)
	assert_array(_seen).not_contains([&"jumped", &"petted"])
	assert_vector(_chick().position).is_equal(from)
	_step(1.5)
	_tap(0)
	_is(&"key")


## Prut přilétá na místo, kde klíč ještě stojí, protože srp zrovna mizí.
func test_standing_thing_goes_before_the_one_that_is_flying_there() -> void:
	_open(&"red", [&"sickle", &"key"])
	_chick().things.assign([&"key", &"rod"])
	_step(0.2)
	assert_bool(_column().is_flying(&"rod")).is_true()
	_tap(1)
	_is(&"key")
	# Klíč už odjíždí a prst je blíž místu prutu, vidět je tam ale pořád klíč.
	_step(0.25)
	var at := Vector2(56, 215)
	assert_bool(_column().is_flying(&"rod")).is_true()
	assert_float(_column().where(&"key").distance_to(at)).is_greater(at.distance_to(PLACES[1]))
	_touch(at, true)
	_touch(at, false)
	_is(&"")
	_step(1.5)
	_tap(1)
	_is(&"rod")


## Zmizí první a osmá věc a devátá jede z druhého sloupce dolů přes ostatní. Platí ta pod prstem.
func test_nearest_thing_is_taken_when_two_meet() -> void:
	var column := ThingColumn.new()
	column.tick(NINE, false, TICK)
	var left := NINE.slice(1, 7)
	left.append(NINE[8])
	var meetings := 0
	for _i in ceili(1.5 / TICK):
		column.tick(left, false, TICK)
		var at := column.where(NINE[8])
		for other: StringName in NINE.slice(1, 7):
			meetings += int(ThingColumn.touch_area(column.where(other)).has_point(at))
		assert_str(String(column.thing_at(at))).is_equal(String(NINE[8]))
	assert_int(meetings).is_greater(3)


func test_nothing_flies_in_the_dark() -> void:
	_open(&"red", [&"sickle", &"key"])
	_main._hud.travel_shade = 1.0
	_main._hud.things = [&"key", &"rod"]
	_main._hud._process(TICK)
	assert_array(_column().vanishing()).is_empty()
	assert_bool(_column().is_flying(&"rod")).is_false()
	assert_vector(_column().where(&"key")).is_equal(PLACES[0])
	assert_vector(_column().where(&"rod")).is_equal(PLACES[1])
