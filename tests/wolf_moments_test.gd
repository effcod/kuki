extends GdUnitTestSuite
## Drobnosti vlka v pasti a volného vlka, které v záznamu chování vidět nejsou
## (docs/specs/040-safety-net.md). Na soukromé proměnné nesahá.

const TICK := GameFixture.TICK

var _game: Game
var _seen: Array[StringName] = []


func after() -> void:
	GameFixture.forget_save()


## Kuřátko odešlo. Vlk ještě vteřinu stojí a dovrčí, teprve pak si lehne a zakňučí.
func test_the_trapped_wolf_finishes_its_growl() -> void:
	var wolf := _open_trap()
	_game.chick.position = wolf.character.position + Vector2(-3.0, 0.0)
	_game.tick(TICK)
	assert_str(String(wolf.character.action())).is_equal("growl")
	_game.chick.position = wolf.character.position + Vector2(-9.0, 0.0)
	_seen.clear()
	GameFixture.run(_game, 0.8)
	assert_str(String(wolf.character.action())).is_equal("growl")
	assert_array(_seen).not_contains([&"wolf_whimpered"])
	GameFixture.run(_game, 0.4)
	assert_str(String(wolf.character.action())).is_equal("trapped")
	assert_array(_seen).contains([&"wolf_whimpered"])


## Najedený vlk si v lehčí hře říká o klíč a po dvou vteřinách ukáže myšku. Kdo klíč má,
## tomu už myšku neukazuje.
func test_the_fed_wolf_asks_for_the_key_and_shows_the_mouse() -> void:
	var wolf := _open_trap()
	_game.chick.remember(&"wolf_fed")
	wolf.settle()
	var wishes: Array[StringName] = []
	GameFixture.run(_game, 0.5)
	for _i in 4:
		wishes.append(wolf.character.wish)
		GameFixture.run(_game, 1.0)
	assert_array(wishes).contains_exactly([&"key", &"key", &"mouse", &"mouse"])
	_game.chick.things.append(&"key")
	for _i in 4:
		GameFixture.run(_game, 1.0)
		assert_str(String(wolf.character.wish)).is_equal("key")


## Kuřátko chytá ryby. Vlk si stoupne tak, aby od splávku byl aspoň 2,5 metru.
func test_the_wolf_stands_away_from_the_float() -> void:
	_open_trap()
	var wolf := _game.wolf
	# Volné místo, kde se vlk vejde ze všech stran.
	_game.chick.position = _game.map.door + Vector2(5.0, 0.0)
	_game.chick.facing = Vector2.DOWN
	wolf.phase = &"staying"
	wolf.stays_left = 20.0
	wolf.arrive()
	var usual := wolf.character.position
	var fishing := Intent.new(&"fish", 50, 10.0)
	fishing.is_tapped = true
	fishing.target = usual
	_game.chick.brain.start(fishing)
	wolf.arrive()
	assert_float(wolf.character.position.distance_to(usual)).is_greater_equal(2.5)


## Komu vlk dává píšťalku, tomu si stoupne před oči. Kdo ho jen zavolal, tomu ve výhledu nestojí.
func test_the_wolf_faces_the_chick_only_with_the_whistle() -> void:
	for is_giving: bool in [true, false]:
		_open_trap()
		var wolf := _game.wolf
		_game.chick.position = _game.map.door + Vector2(8.0, 0.0)
		_game.chick.facing = Vector2.LEFT
		var from := _game.chick.position + Vector2(-5.0, 0.0)
		# Druhé kuřátko je stranou, aby nerozhodovalo o tom, kde je místo.
		_game.friend.chick.position = _game.chick.position + Vector2(0.0, -6.0)
		if is_giving:
			wolf.perceive(WorldEvent.new(&"trap_opened", from))
		else:
			wolf.phase = &"leaving"
			wolf.character.position = from
			wolf.perceive(WorldEvent.new(&"whistled", _game.chick.position))
		var arrived := func() -> bool:
			# Kuřátko se pořád dívá k místu, odkud vlk běží.
			_game.chick.facing = Vector2.LEFT
			return wolf.character.action() == &"give" or wolf.phase == &"staying"
		_wait_for(arrived)
		var way := _game.chick.position.direction_to(wolf.character.position)
		if is_giving:
			assert_float(way.dot(Vector2.LEFT)).is_greater(0.9)
		else:
			assert_float(way.dot(Vector2.LEFT)).is_less(0.8)


## Kuřátko zapískalo, zrovna když vlk skákal do pelíšku. Vlk hned vyskočí ven a přiběhne.
func test_the_wolf_hears_the_whistle_while_hopping_into_its_bed() -> void:
	_open_trap()
	_game.chick.remember(&"wolf_free")
	_game.chick.things.append(&"whistle")
	_game.visit(&"meadow")
	var wolf := _game.wolf
	var bed := _game.map.places[&"wolf_bed"]
	_game.chick.position = bed + Vector2(5.0, 2.0)
	wolf.phase = &"leaving"
	wolf.character.position = bed + Vector2(3.0, 0.0)
	_wait_for(func() -> bool: return wolf.character.leap.is_airborne())
	assert_str(String(wolf.phase)).is_equal("leaving")
	_seen.clear()
	_game.whistle()
	assert_array(_seen).contains([&"whistled"])
	_wait_for(func() -> bool: return _seen.has(&"wolf_came"))
	assert_str(String(wolf.phase)).is_equal("staying")
	assert_float(wolf.distance()).is_less(3.3)


## Čeká nejvýš 12 herních vteřin.
func _wait_for(happens: Callable) -> void:
	for _i in roundi(12.0 / TICK):
		if happens.call():
			return
		_game.tick(TICK)
	fail("Nedočkal se.")


## Lehčí hra v lese s vlkem v pasti.
func _open_trap() -> TrappedWolf:
	GameFixture.forget_save()
	_game = GameFixture.open(GameFixture.chick())
	_game.happened.connect(func(event: WorldEvent) -> void: _seen.append(event.kind))
	_seen.clear()
	_game.visit(&"wolf_forest")
	return (_game.level as ForestLevel).wolf
