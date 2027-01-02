extends GdUnitTestSuite
## Spaní uvnitř travnatého domečku v levelu 2 (H260 až H262), za obě kuřátka.

const CHICKS: Array[StringName] = [&"red", &"rainbow"]
const BED := Vector2(-11.8, 9.1)
## Odkud všude se jde spát: zleva, zprava, zepředu a z místa na spaní.
const AROUND: Array[Vector2] = [
	Vector2(-12.6, 10.0), Vector2(-11.0, 10.0), Vector2(-11.8, 10.3), Vector2(-11.8, 9.1)
]

var _game: Game
var _level: WebLevel


func before_test() -> void:
	GameFixture.forget_save()


func after() -> void:
	GameFixture.forget_save()


func _start(id: StringName, with_friend: bool) -> void:
	GameFixture.forget_save()
	var data: CharacterData = load("res://content/chicks/%s/chick.tres" % id)
	_game = GameFixture.open(data)
	_game.clock.day_seconds = 100000.0
	_game.chick.deeds.assign([&"mouse_free", &"branch_cut"])
	if with_friend:
		_game.chick.deeds.append_array([&"trap_open", Friend.FREE, &"wolf_free"])
	_game.visit(&"web_meadow")
	_level = _game.level as WebLevel
	_level.web_cuts = WebLevel.WEB_CUTS
	_level.nest_shown = true
	_level.key_given = true


func _stand(place: Vector2) -> void:
	_game.chick.position = place
	_game.friend.arrive()
	# Spánek se nabídne, až když tu chvíli klidně stojí (H442).
	GameFixture.run(_game, Night.STANDS + 0.1)


func _is_asleep(who: Character) -> bool:
	return who.action() == &"sleep"


func test_the_chick_hops_inside_and_sleeps_there() -> void:
	for id in CHICKS:
		for place in AROUND:
			_start(id, false)
			_stand(place)
			assert_str(String(_game.context())).is_equal("sleep")
			_game.act()
			GameFixture.run(_game, 1.2)
			assert_vector(_game.chick.position).is_equal_approx(BED, Vector2(0.05, 0.05))
			assert_bool(_is_asleep(_game.chick)).is_true()


func test_both_chicks_sleep_inside_side_by_side() -> void:
	for id in CHICKS:
		for place in AROUND:
			_start(id, true)
			_stand(place)
			_game.act()
			GameFixture.run(_game, 2.2)
			var message := "%s %s" % [id, place]
			for who: Character in [_game.chick, _game.friend.chick]:
				assert_bool(_is_asleep(who)).override_failure_message(message).is_true()
				# Otvor domečku je široký asi 2,3 m, ležící kuřátko necelý metr.
				var away := (who.position - BED).abs()
				assert_float(away.x).override_failure_message(message).is_less(0.7)
				assert_float(away.y).override_failure_message(message).is_less(0.1)
			var gap := _game.chick.position.distance_to(_game.friend.chick.position)
			assert_float(gap).override_failure_message(message).is_greater(0.95)


## I kdo usne únavou, vleze si dovnitř, když je hned u domečku.
func test_an_exhausted_chick_falls_asleep_inside() -> void:
	_start(&"red", false)
	_stand(Vector2(-14.0, 8.9))
	GameFixture.fall_asleep(_game)
	GameFixture.run(_game, 1.2)
	assert_vector(_game.chick.position).is_equal_approx(BED, Vector2(0.05, 0.05))
	assert_int(_game.nights_outside).is_equal(0)


func test_in_the_morning_sleep_is_offered_only_after_going_out() -> void:
	for id in CHICKS:
		_start(id, false)
		_game.has_eaten = true
		_stand(AROUND[2])
		_game.act()
		GameFixture.run(_game, 3.8)
		assert_int(_game.clock.day).is_equal(2)
		assert_float(_game.chick.energy.value).is_equal_approx(1.0, 0.01)
		assert_vector(_game.chick.facing).is_equal(Vector2.DOWN)
		assert_str(String(_game.context())).is_empty()
		GameFixture.run(_game, 1.2, Vector2.DOWN)
		assert_float(_game.chick.position.y).is_greater(11.0)
		GameFixture.run(_game, 0.8, Vector2.UP)
		GameFixture.run(_game, Night.STANDS + 0.1)
		assert_str(String(_game.context())).is_equal("sleep")


## Dovnitř a kolem domečku zepředu se projde, za jeho obrázek se kuřátko schovat nemůže.
func test_the_way_goes_in_front_of_the_house_and_never_behind_it() -> void:
	_start(&"red", false)
	var walkable := Walkable.new(_game.map)
	var walls := _level.obstacles()
	for x in range(-18, 19):
		for y in range(-24, -11):
			var place := BED + Vector2(x, y) * 0.1
			assert_bool(walkable.is_free(place, 0.4, walls)).is_false()
	_stand(Vector2(-14.6, 9.4))
	for goal: Vector2 in [BED, Vector2(-11.8, 10.2), Vector2(-9.1, 9.2)]:
		for _i in 120:
			var way := goal - _game.chick.position
			_game.tick(GameFixture.TICK, way.normalized() if way.length() > 0.1 else Vector2.ZERO)
		assert_float(_game.chick.position.distance_to(goal)).is_less(0.15)


func test_the_mouse_waits_outside_and_the_house_shows_only_when_found() -> void:
	_start(&"red", false)
	var trail := _game.map.trails[&"to_nest"]
	assert_float(trail[-1].x - BED.x).is_between(1.9, 2.6)
	var view: NestView = auto_free(NestView.new())
	view.build(BED)
	for is_shown: bool in [false, true]:
		view.refresh(is_shown)
		assert_bool(view._house.visible).is_equal(is_shown)
		assert_bool(view._cover.visible).is_equal(not is_shown)


## Pavouk z pelíšku na Juli dosáhne do 3,7 m, k domečku ani na cestu za myškou ne.
func test_the_spider_reaches_neither_the_house_nor_the_way_to_it() -> void:
	_start(&"red", true)
	_level.repair.settle()
	var den := _game.map.places[&"den"]
	assert_float(den.distance_to(BED)).is_greater(20.0)
	var trail := _game.map.trails[&"to_nest"]
	for i in trail.size() - 1:
		var near := Geometry2D.get_closest_point_to_segment(den, trail[i], trail[i + 1])
		assert_float(near.distance_to(den)).is_greater(SpiderDen.CHASES_TO + 0.8)
	for i in trail.size():
		_stand(trail[i])
		GameFixture.run(_game, 1.5)
		assert_int(_game.chick.hearts.value).is_equal(Hearts.START)
	_stand(AROUND[0])
	_game.act()
	GameFixture.run(_game, 3.8)
	GameFixture.run(_game, 1.0, Vector2.DOWN)
	assert_int(_game.chick.hearts.value).is_equal(Hearts.START)
