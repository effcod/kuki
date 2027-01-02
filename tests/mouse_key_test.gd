extends GdUnitTestSuite
## Klíč od myšky a hnízdo se neztratí a příběh se nezasekne, ať hráč po vysvobození myšky udělá
## cokoli (docs/specs/007-mouse-in-the-web.md, H785 a H786). Za obě kuřátka.

const TICK := GameFixture.TICK
const CHICKS: Array[StringName] = [&"red", &"rainbow"]
const BY_WEB := Vector2(3.05, -5.3)
const AWAY := Vector2(-16.0, 0.3)

var _game: Game
var _level: WebLevel
var _seen: Array[StringName] = []


func after() -> void:
	GameFixture.forget_save()


func _open(id: StringName) -> void:
	_game = GameFixture.open(load("res://content/chicks/%s/chick.tres" % id) as CharacterData)
	_game.clock.day_seconds = 100000.0
	_level = _game.level as WebLevel
	_seen.clear()
	_game.happened.connect(func(event: WorldEvent) -> void: _seen.append(event.kind))


## Přeřízne pavučinu. Klíč ještě nemá.
func _free_mouse(id: StringName) -> void:
	GameFixture.forget_save()
	_open(id)
	_game.visit(&"web_meadow")
	_level = _game.level as WebLevel
	_game.chick.position = BY_WEB
	while not _level.is_mouse_free():
		_game.act()
		_game.tick(TICK)
	assert_bool(_level.key_given).is_false()


## Klíč už má a myška běží ke hnízdu.
func _get_the_key(id: StringName) -> void:
	_free_mouse(id)
	GameFixture.run(_game, 1.5)
	_check_key()
	assert_bool(_level.nest_shown).is_false()


func _check_key() -> void:
	assert_bool(_level.key_given).is_true()
	assert_int(_game.chick.things.count(&"key")).is_equal(1)
	assert_str(String(_level.mouse.carrying)).is_not_equal("key")


## Hnízdo je odhrnuté, myška žije kolem něj a kuřátko má právě jeden klíč.
func _check_done() -> void:
	_check_key()
	assert_bool(_level.nest_shown).is_true()
	GameFixture.run(_game, 1.0)
	var nearest := INF
	for spot in _level.map.trails[&"mouse"]:
		nearest = minf(nearest, spot.distance_to(_level.mouse.position))
	assert_float(nearest).is_less(3.0)


func test_the_key_comes_right_by_the_web_and_is_saved() -> void:
	for id in CHICKS:
		_get_the_key(id)
		assert_array(_seen).contains([&"key_given"])
		assert_float(_level.mouse.position.distance_to(BY_WEB)).is_less(3.0)
		assert_array([&"key", &"alert"]).not_contains([_level.mouse.icon()])
		# Hra se uložila sama. Po načtení myška na nikoho nečeká a je už u hnízda.
		_open(id)
		_check_done()


## Odejít se dá hned po říznutí, s klíčem i uprostřed cesty za myškou.
func test_who_leaves_the_map_finds_the_nest_open() -> void:
	for id in CHICKS:
		for seconds: float in [0.0, 1.0, 1.5, 4.0, 9.0]:
			_free_mouse(id)
			GameFixture.run(_game, seconds)
			_game.chick.position = _game.map.gates[0].place
			GameFixture.run(_game, 0.1)
			assert_str(String(_game.map.id())).is_equal("meadow")
			assert_int(_game.chick.things.count(&"key")).is_equal(1)
			_game.visit(&"web_meadow")
			_check_done()
			_open(id)
			assert_int(_game.chick.things.count(&"key")).is_equal(1)


## Kdo usne dřív, než myška doběhne, najde ráno hnízdo odhrnuté.
func test_who_falls_asleep_finds_the_nest_open() -> void:
	for id in CHICKS:
		for seconds: float in [0.0, 1.5, 4.0]:
			_free_mouse(id)
			GameFixture.run(_game, seconds)
			_game.chick.position = AWAY
			_game.clock.time = 0.9
			GameFixture.fall_asleep(_game)
			while _game.is_sleeping():
				_game.tick(TICK)
			_check_done()


## Hra z 0.3.3: myška je volná, klíč ale měla dát až u hnízda.
func test_old_game_with_a_free_mouse_gets_the_key() -> void:
	for id in CHICKS:
		for nest_shown: bool in [false, true]:
			_free_mouse(id)
			_level.nest_shown = nest_shown
			_game._save()
			_open(id)
			_check_done()
			_game._save()
			_open(id)
			_check_done()


## O srdíčka přijde, když myška běží ke hnízdu. Je zase v pavučině, klíč má ona a jde to znovu.
func test_who_loses_all_hearts_on_the_way_can_do_it_again() -> void:
	for seconds: float in [0.5, 1.5, 4.0]:
		_free_mouse(&"red")
		GameFixture.run(_game, seconds)
		_game.chick.hearts.value = 0
		_game._come_back()
		_level = _game.level as WebLevel
		assert_bool(_level.is_mouse_free() or _level.key_given or _level.nest_shown).is_false()
		assert_array(_game.chick.things).not_contains([&"key"]).contains([&"sickle"])
		_open(&"red")
		assert_array(_game.chick.things).not_contains([&"key"])
		_game.visit(&"web_meadow")
		_level = _game.level as WebLevel
		_game.chick.position = BY_WEB
		for _i in roundi(60.0 / TICK):
			if _level.nest_shown:
				break
			_game.act()
			_game.tick(TICK)
		_check_done()


## Kdo jde dál, na toho myška chvíli čeká, přitom na pípnutí odpoví, a potom doběhne sama.
## Rada mezitím vede k písničce.
func test_who_goes_on_does_not_have_to_follow() -> void:
	for id in CHICKS:
		_get_the_key(id)
		assert_str(String(NextStep.find(_level, _game.chick).kind)).is_equal("song")
		GameFixture.run(_game, 2.0)
		_game.peep()
		GameFixture.run(_game, 2.0)
		assert_array(_seen).contains([&"mouse_answered"])
		var waited := 0.0
		for _i in roundi(60.0 / TICK):
			_game.tick(TICK)
			waited += TICK if _level.guide.is_waiting() else 0.0
			if _level.nest_shown:
				break
		assert_float(waited).is_between(Tuning.MOUSE_WAITS - 2.5, Tuning.MOUSE_WAITS + 0.1)
		assert_vector(_game.chick.position).is_equal(BY_WEB)
		_check_done()
