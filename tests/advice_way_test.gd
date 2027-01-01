extends GdUnitTestSuite
## Kudy vedou stopy rady (docs/specs/045-advice.md, H467): ne skrz překážky, obloukem kolem
## nebezpečných a přes vodu jen po leknínech.

const TICK := GameFixture.TICK

var _game: Game
var _ways := AdviceWay.new()


func before_test() -> void:
	_game = GameFixture.new_game()
	_game.clock.day_seconds = 1000000.0
	GameFixture.go_out(_game)


func after() -> void:
	GameFixture.forget_save()


func _find(from: Vector2) -> PackedVector2Array:
	_game.chick.position = from
	var step := NextStep.find(_game.level, _game.chick, _game.wolf)
	return _ways.find(_game.chick, step.place, _game.level)


func _nearest(way: PackedVector2Array, to: Vector2) -> float:
	var nearest := INF
	for i in range(1, way.size()):
		var there := Geometry2D.get_closest_point_to_segment(to, way[i - 1], way[i])
		nearest = minf(nearest, there.distance_to(to))
	return nearest


func _can_stand(place: Vector2) -> bool:
	var radius := _game.chick.data.radius
	var is_free := Walkable.new(_game.map).is_free(place, radius, _game.level.obstacles())
	return is_free and _game.map.is_dry(place, radius)


## Vede cesta skrz něco, co na mapě stojí? Voda se nepočítá, přes tu jsou lekníny.
func _hits(way: PackedVector2Array) -> bool:
	for thing: ObstacleData in _game.map.obstacles + _game.level.obstacles():
		if thing.kind != MapData.WATER and _nearest(way, thing.position) < thing.radius:
			return true
	return false


## Level 2 se spícím pavoukem v pelíšku, písnička má za sebou tolik slok.
func _open_the_lake(verses: int) -> WebLevel:
	_game.chick.things.append(&"sickle")
	_game.chick.remember(&"mouse_free")
	_game.visit(&"web_meadow")
	var level := _game.level as WebLevel
	level.web_cuts = WebLevel.WEB_CUTS
	level.nest_shown = true
	level.key_given = true
	level.song.verses = verses
	level.repair.settle()
	return level


## Pavučina je překážka a cesta k jejímu středu končila za ní a za smrkem, kde kuřátko není vidět.
func test_way_to_the_web_ends_in_front_of_it() -> void:
	_game.chick.things.append(&"sickle")
	_game.visit(&"web_meadow")
	var web := _game.map.places[WebLevel.WEB]
	for from: Vector2 in [
		Vector2(-21.4, 0.3), Vector2(-6, -2), Vector2(-1, -1), Vector2(1, -1), Vector2(9, -1.5)
	]:
		var way := _find(from)
		for corner in way:
			assert_float(corner.y).override_failure_message("z %s" % from).is_greater(web.y + 1.0)
		assert_bool(_can_stand(way[-1])).is_true()
		_game.chick.position = way[-1]
		assert_str(String(_game.context())).is_equal("cut")


func _pad(index: int) -> Vector2:
	return Vector2(_game.map.pads[index].x, _game.map.pads[index].y)


## Ze všech míst, kde se dá na levém břehu stát, po metru. K písničce i přes jezero po ní.
func test_way_to_the_pads_goes_around_everything_from_everywhere() -> void:
	for verses: int in [0, 1, 2, 3]:
		before_test()
		_open_the_lake(verses)
		var den := _game.map.places[&"den"]
		var tried := 0
		for x in range(-22, 10):
			for y in range(-12, 13):
				var from := Vector2(x, y)
				if not _can_stand(from):
					continue
				tried += 1
				var way := _find(from)
				var where := "%d sloky, z %s: %s" % [verses, from, way]
				assert_bool(_hits(way)).override_failure_message(where).is_false()
				if from.distance_to(den) > SpiderDen.WAKES_AT + 0.5:
					var gap := _nearest(way, den)
					assert_float(gap).override_failure_message(where).is_greater(SpiderDen.WAKES_AT)
		assert_int(tried).is_greater(400)


## Od druhé sloky začíná žába uprostřed jezera. Dojde se tam po těch, co už drží.
func test_way_to_a_far_pad_goes_over_the_finished_ones() -> void:
	for verses: int in [1, 2]:
		before_test()
		var level := _open_the_lake(verses)
		var way := _find(Vector2(6.0, 1.0))
		assert_vector(way[-1]).is_equal(_pad(level.song.next_pad()))
		var last := way[0]
		for point in way:
			if not _game.map.is_dry(point, 0.0):
				assert_float(last.distance_to(point)).is_less_equal(FrogSong.LONGEST_HOP + 0.5)
			last = point


func test_way_goes_around_the_sleeping_bear() -> void:
	BearLevel.prepare(_game.chick)
	_game.visit(&"bear_forest")
	_game.chick.remember(BearLevel.FEATHER)
	var bear := (_game.level as BearLevel).bear.character.position
	var way := _find(bear + Vector2(-7, 0))
	assert_float(_nearest(way, bear)).is_greater(2.5)
	assert_vector(way[-1]).is_equal_approx(_game.map.places[&"log"], Vector2(2, 2))


## Z druhé strany, než kde je tůně, by to rovně vedlo přímo přes něj.
func test_way_goes_around_the_hungry_wolf() -> void:
	for chick: StringName in [&"red", &"rainbow"]:
		GameFixture.forget_save()
		_game = GameFixture.open(
			load("res://content/chicks/%s/chick.tres" % chick) as CharacterData
		)
		_game.chick.things.append(&"rod")
		_game.chick.deeds.append_array([&"mouse_free", &"branch_cut"] as Array[StringName])
		_game.visit(&"wolf_forest")
		var wolf := _game.map.places[&"wolf"]
		var growls := TrappedWolf.GROWLS_AT * _game.chick.rules.wolf_range
		var pond := NextStep.find(_game.level, _game.chick, _game.wolf).place
		var from := wolf + pond.direction_to(wolf) * (growls + 1.0)
		assert_bool(_can_stand(from)).is_true()
		assert_float(_nearest(PackedVector2Array([from, pond]), wolf)).is_less(1.0)
		assert_float(_nearest(_find(from), wolf)).is_greater(growls - 0.1)


## Kdo už u něj stojí, toho cesta vede od něj, ne přes něj.
func test_way_from_the_spider_does_not_cross_it() -> void:
	_open_the_lake(0)
	var den := _game.map.places[&"den"]
	var tried := 0
	for i in 16:
		var from := den + Vector2.from_angle(TAU * i / 16.0) * 2.0
		if _can_stand(from):
			tried += 1
			assert_float(_nearest(_find(from), den)).is_greater(1.4)
	assert_int(tried).is_greater(4)


## Z domečku se vychází po rampě.
func test_way_out_of_the_house_goes_down_the_ramp() -> void:
	var way := _find(GameFixture.nest(_game))
	for place in _game.map.home_route:
		assert_float(_nearest(way, place)).is_less(0.6)
