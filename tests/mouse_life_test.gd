extends GdUnitTestSuite
## Myška po předání klíče žije vlastním životem u travnatého domečku (H313 až H316), za obě kuřátka.

const TICK := GameFixture.TICK
const CHICKS: Array[StringName] = [&"red", &"rainbow"]
const HOME := Vector2(-8.8, 9.5)
const BED := Vector2(-11.8, 9.1)
const FAR := Vector2(-4.0, -1.0)
## Poloměr kuřátka a myšky dohromady.
const TOUCH := 0.7

var _game: Game
var _level: WebLevel
var _seen: Array[StringName] = []


func after() -> void:
	GameFixture.forget_save()


func _start(id: StringName, has_key: bool = true, time: float = 0.3) -> void:
	GameFixture.forget_save()
	_open(id)
	_game.visit(&"web_meadow")
	_level = _game.level as WebLevel
	_game.chick.deeds.assign([&"mouse_free", &"branch_cut"])
	_level.web_cuts = 3
	_level.mouse.wish = &""
	_level.nest_shown = true
	_level.repair.settle()
	_level.guide._next = _level.map.trails[&"to_nest"].size()
	_level.mouse.position = Vector2(-9.7, 9.7)
	_level.key_given = has_key
	_level.life._random.seed = 4
	_level.life.acorns._random.seed = 4
	_game.clock.time = time
	_game.clock.day_seconds = 100000.0
	_game.chick.position = FAR


func _open(id: StringName) -> void:
	var data: CharacterData = load("res://content/chicks/%s/chick.tres" % id)
	_game = GameFixture.open(data)
	_seen.clear()
	_game.happened.connect(func(event: WorldEvent) -> void: _seen.append(event.kind))


func _is_asleep() -> bool:
	return _level.mouse.action() == &"sleep"


func _gap() -> float:
	return _level.mouse.position.distance_to(_game.chick.position)


## Odejde myška do té doby jinam? Místa si vybírá náhodně, na konci už může být zase zpátky.
func _sets_off(seconds: float) -> bool:
	var stood := _level.mouse.position
	var has_left := false
	for _i in roundi(seconds / TICK):
		_game.tick(TICK)
		has_left = has_left or _level.mouse.position.distance_to(stood) > 0.5
	return has_left


## Projde den mimo mapu: na louku a zpátky v danou denní dobu.
func _leave_and_come_back(time: float) -> void:
	_game._enter(&"meadow")
	_game._appear_at(_game.map.door)
	_game.tick(TICK)
	_game.clock.time = time
	_game._enter(&"web_meadow")
	_game._appear_at(Vector2(-21.4, 0.3))
	_game.tick(TICK)


func test_the_mouse_walks_around_only_after_it_gave_the_key() -> void:
	for id in CHICKS:
		_start(id, false)
		GameFixture.run(_game, 20.0)
		assert_vector(_level.mouse.position).is_equal(Vector2(-9.7, 9.7))
		_game.chick.position = Vector2(-9.7, 11.0)
		GameFixture.run(_game, 2.0)
		assert_array(_seen).contains([&"key_given"])
		_seen.clear()
		_game.chick.position = FAR
		var walkable := Walkable.new(_level.map)
		var visited: Array[Vector2] = []
		var sniffed := 0.0
		var wrong := PackedStringArray()
		var before := _level.mouse.position
		for _i in roundi(90.0 / TICK):
			_game.tick(TICK)
			var at := _level.mouse.position
			sniffed += TICK if _level.mouse.action() == &"sniff" else 0.0
			# Neskáče z místa na místo a drží se u domečku.
			if at.distance_to(before) > 0.12 or at.distance_to(BED) > 8.5:
				wrong.append(str(at))
			if not walkable.is_free(at, 0.24, _level.obstacles()):
				wrong.append("překážka %s" % at)
			before = at
			if not _level.mouse.walking and visited.all(_is_away_from(at)):
				visited.append(at)
		assert_array(wrong).is_empty()
		assert_int(visited.size()).override_failure_message(str(visited)).is_greater(3)
		assert_float(sniffed).is_greater(3.0)
		assert_array(_seen).not_contains([&"mouse_squeaks", &"nest_shown", &"key_given"])
		assert_str(String(_level.mouse.icon())).is_empty()


func _is_away_from(at: Vector2) -> Callable:
	return func(place: Vector2) -> bool: return place.distance_to(at) > 1.0


## Mezi všemi místy se projde rovně a žádné není u pavouka, ve vodě ani v domečku.
func test_every_place_of_the_mouse_is_free_and_away_from_the_beds() -> void:
	_start(&"red")
	var spots := _level.map.trails[&"mouse"]
	var walkable := Walkable.new(_level.map, false)
	assert_vector(spots[0]).is_equal(HOME)
	assert_int(spots.size()).is_equal(5)
	for from in spots:
		# Kuřátka v domečku spí nejdál 0,52 m od středu.
		assert_float(from.distance_to(BED)).is_greater(0.52 + TOUCH)
		assert_float(from.distance_to(Vector2(8, -5))).is_greater(15.0)
		assert_float(_level.map.water_distance(from)).is_greater(5.0)
		for to in spots:
			for i in 41:
				var place := from.lerp(to, i / 40.0)
				var is_free := walkable.is_free(place, 0.3, _level.obstacles())
				# Okraj domečku je na obrázku před ním, myšku by přeřízl.
				is_free = is_free and not NestView.covers(BED, place)
				assert_bool(is_free).override_failure_message("%s až %s" % [from, to]).is_true()


func test_the_mouse_looks_back_at_a_chick_that_comes_near() -> void:
	for id in CHICKS:
		_start(id)
		GameFixture.run(_game, 12.0)
		for side: Vector2 in [Vector2(2.0, 0.6), Vector2(-2.0, 0.6)]:
			_game.chick.position = FAR
			GameFixture.run(_game, 0.2)
			_game.chick.position = _level.mouse.position + side
			GameFixture.run(_game, 0.3)
			var way := _level.mouse.position.direction_to(_game.chick.position)
			assert_float(_level.mouse.facing.dot(way)).is_greater(0.99)
			assert_bool(_level.mouse.walking).is_false()
			assert_str(String(_level.mouse.action())).is_equal("idle")
		# Dlouho ji to nezdrží, jde si zase po svém.
		assert_bool(_sets_off(10.0)).is_true()


func test_in_the_evening_it_goes_home_sleeps_and_gets_up_in_the_morning() -> void:
	for id in CHICKS:
		_start(id, true, 0.6)
		_level.mouse.position = Vector2(-3.8, 9.9)
		GameFixture.run(_game, 1.0)
		assert_bool(_is_asleep()).is_false()
		_game.clock.time = 0.70
		# Nejvýš dočmuchá (8 s) a dojde (3 s).
		GameFixture.run(_game, 12.0)
		assert_bool(_is_asleep()).is_true()
		assert_float(_level.mouse.position.distance_to(HOME)).is_less(0.2)
		assert_str(String(_level.mouse.icon())).is_empty()
		_game.clock.time = 0.0
		GameFixture.run(_game, 1.0)
		assert_bool(_is_asleep()).is_true()
		_game.clock.time = 0.03
		GameFixture.run(_game, 6.0)
		assert_bool(_is_asleep()).is_false()
		assert_float(_level.mouse.position.distance_to(HOME)).is_greater(1.0)


## Kuřátko si může jít lehnout kdykoli. Než se rozední, spí i myška, a ne tam, kde ono.
func test_the_mouse_sleeps_when_the_chick_does_but_not_in_its_bed() -> void:
	for id in CHICKS:
		for place: Vector2 in [BED, HOME, HOME + Vector2(0.4, 0.3)]:
			_start(id, true, 0.4)
			_level.mouse.position = Vector2(-5, 9.5)
			_game.chick.position = place
			_game.chick.energy.value = 0.0
			_game.tick(TICK)
			assert_bool(_game.is_sleeping()).is_true()
			var before := _level.mouse.position
			while _game.is_sleeping():
				_game.tick(TICK)
				# Dojde tam po svých, neobjeví se tam.
				assert_float(_level.mouse.position.distance_to(before)).is_less(0.2)
				before = _level.mouse.position
			assert_int(_game.clock.day).is_equal(2)
			assert_bool(_is_asleep()).override_failure_message(str(place)).is_true()
			assert_float(_level.mouse.position.distance_to(HOME)).is_less(1.3)
			assert_float(_gap()).is_greater(TOUCH - 0.02)


func test_after_coming_to_the_map_the_mouse_is_where_it_should_be() -> void:
	for id in CHICKS:
		_start(id)
		_leave_and_come_back(0.75)
		assert_bool(_is_asleep()).is_true()
		assert_vector(_level.mouse.position).is_equal(HOME)
		_leave_and_come_back(0.4)
		assert_bool(_is_asleep()).is_false()
		assert_array(_level.map.trails[&"mouse"].slice(1)).contains([_level.mouse.position])
		_leave_and_come_back(0.01)
		assert_bool(_is_asleep()).is_true()
		assert_vector(_level.mouse.position).is_equal(HOME)


## Po načtení je ráno. Uložená hra o životě myšky nic neví.
func test_after_loading_the_mouse_gets_up_at_home() -> void:
	for id in CHICKS:
		_start(id)
		_game.chick.position = BED
		GameFixture.run(_game, Night.STANDS + 0.1)
		_game.act()
		GameFixture.run(_game, 3.8)
		assert_int(_game.clock.day).is_equal(2)
		_open(id)
		_level = _game.level as WebLevel
		assert_bool(_level.key_given).is_true()
		assert_vector(_level.mouse.position).is_equal(HOME)
		assert_bool(_is_asleep()).is_true()
		assert_bool(_sets_off(14.0)).is_true()
		assert_bool(_is_asleep()).is_false()


## Uhne i ze spaní, kuřátko projde a myška si jde zase lehnout.
func test_the_sleeping_mouse_makes_way_and_lies_down_again() -> void:
	for id in CHICKS:
		_start(id, true, 0.75)
		_level.life.start_day()
		assert_bool(_is_asleep()).is_true()
		_game.chick.position = HOME + Vector2(2.0, 0.0)
		for _i in roundi(1.0 / TICK):
			_game.tick(TICK, Vector2.LEFT)
			assert_float(_gap()).is_greater(TOUCH - 0.12)
		assert_bool(_is_asleep()).is_false()
		assert_float(_game.chick.position.x).is_less(HOME.x)
		_game.chick.position = FAR
		GameFixture.run(_game, 6.0)
		assert_bool(_is_asleep()).is_true()


## Po ztrátě všech srdíček je zase v pavučině, dokud kuřátko neotevřelo past.
func test_after_losing_all_hearts_the_mouse_is_caught_again() -> void:
	for id in CHICKS:
		_start(id)
		_game.chick.things.append(&"key")
		GameFixture.run(_game, 8.0)
		_game.chick.hearts.value = 1
		_game._hurt(FAR + Vector2.RIGHT, 1.0)
		GameFixture.run(_game, 4.0)
		var level := _game.level as WebLevel
		assert_bool(level.is_mouse_free()).is_false()
		assert_bool(level.key_given).is_false()
		var web := level.mouse.position
		assert_float(web.distance_to(Vector2(3.05, -7.2))).is_less(0.5)
		_game.clock.time = 0.75
		GameFixture.run(_game, 10.0)
		assert_vector(level.mouse.position).is_equal(web)
		assert_str(String(level.mouse.action())).is_equal("idle")


func test_the_sleeping_mouse_has_closed_eyes() -> void:
	_start(&"red", true, 0.75)
	var body: MouseBody = auto_free(MouseBody.new())
	add_child(body)
	body.is_caught = false
	for is_asleep: bool in [false, true, false]:
		if is_asleep:
			_level.life.start_day()
		else:
			_level.mouse.brain.stop()
		for _i in 20:
			body.refresh(_level.mouse, TICK, Vector3.ZERO)
		assert_float(body._lids.x).is_equal_approx(1.0 if is_asleep else 0.0, 0.01)
		assert_float(body._lids.y).is_equal_approx(1.0 if is_asleep else 0.0, 0.01)


## Hráč nepozná, proč by myška kus od něj mlčela, když zrovna přechází.
func test_the_mouse_answers_a_peep_on_its_way_too() -> void:
	for id in CHICKS:
		_start(id)
		for _i in roundi(60.0 / TICK):
			_game.tick(TICK)
			if _level.mouse.walking:
				break
		assert_bool(_level.mouse.walking).is_true()
		_game.chick.position = _level.mouse.position + Vector2(4.5, 0)
		_game.peep()
		GameFixture.run(_game, 0.7)
		assert_array(_seen).contains([&"mouse_answered"])


## Od čmuchání se nechá vyrušit, ze spaní ne.
func test_the_mouse_answers_a_peep_while_sniffing_but_not_asleep() -> void:
	for id in CHICKS:
		_start(id)
		for _i in roundi(60.0 / TICK):
			_game.tick(TICK)
			if _level.mouse.action() == &"sniff":
				break
		assert_str(String(_level.mouse.action())).is_equal("sniff")
		_game.chick.position = _level.mouse.position + Vector2(4.5, 0)
		_game.peep()
		GameFixture.run(_game, 0.8)
		assert_str(String(_level.mouse.action())).is_equal("sniff")
		assert_array(_seen).contains([&"mouse_answered"])
		_leave_and_come_back(0.8)
		assert_bool(_is_asleep()).is_true()
		_seen.clear()
		_game.chick.position = _level.mouse.position + Vector2(4.5, 0)
		GameFixture.run(_game, 5.0)
		_game.peep()
		GameFixture.run(_game, 2.0)
		assert_bool(_is_asleep()).is_true()
		assert_array(_seen).contains([&"peeped"]).not_contains([&"mouse_answered"])
