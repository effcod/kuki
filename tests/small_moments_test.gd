extends GdUnitTestSuite
## Drobnosti, které v záznamu chování vidět nejsou (docs/specs/040-safety-net.md). Každý test hlídá
## jednu věc, která by se při dělení game.gd, spider_den.gd, bear.gd, free_wolf.gd a friend.gd
## mohla ztratit. Na soukromé proměnné nesahá, aby přežil i přesun kódu do jiných souborů.

const TICK := GameFixture.TICK
const BY_THE_BEAR := Vector2(-6.0, 3.0)
const FINALE := "res://tests/saves/0.1.2/5_finale.json"

var _game: Game
var _seen: Array[StringName] = []


func after() -> void:
	GameFixture.forget_save()


# --- pavouk


## Když je od něj kuřátko 5 metrů, honičku vzdá.
func test_the_spider_gives_up_at_five_meters() -> void:
	for gap: float in [4.8, 5.2]:
		var den := _chased_by_the_spider()
		_game.chick.position = _spider().position + Vector2.LEFT * gap
		_game.tick(TICK)
		assert_str(String(den.phase)).is_equal("chasing" if gap < 5.0 else "returning")


## Kdo k pelíšku přijde, zatímco se pavouk vrací, toho si všimne hned, ne až si lehne.
func test_the_spider_wakes_up_on_its_way_home() -> void:
	var den := _chased_by_the_spider()
	_game.chick.position = _spider().position + Vector2.LEFT * 6.0
	_game.tick(TICK)
	assert_str(String(den.phase)).is_equal("returning")
	_seen.clear()
	_game.chick.position = _den() + Vector2(-1.5, 1.5)
	_game.tick(TICK)
	assert_array(_seen).contains([&"spider_rushed"])
	assert_str(String(den.phase)).is_equal("rushing")


## Cestu zpátky z minulé návštěvy zapomene. Jinak by se po další honičce vracel oklikou.
func test_the_spider_forgets_its_way_when_the_chick_leaves_the_map() -> void:
	var den := _chased_by_the_spider()
	_run_from_the_spider(2.0)
	assert_float(_spider().position.distance_to(_den())).is_greater(3.0)
	_game.visit(&"meadow")
	_game.visit(&"web_meadow")
	assert_vector(_spider().position).is_equal(_den())
	_wake_the_spider()
	_game.chick.position = _den() + Vector2(-9.0, 1.5)
	_wait_for(func() -> bool: return den.phase == &"returning")
	var farthest := _spider().position.distance_to(_den()) + 0.1
	for _i in roundi(6.0 / TICK):
		_game.tick(TICK)
		assert_float(_spider().position.distance_to(_den())).is_less(farthest)
	assert_str(String(den.phase)).is_equal("sleeping")


## U pelíšku odhodí kuřátko na 3,4 m od něj, při honičce o 1,5 m dál, než kde ho dohonil.
func test_the_spider_throws_farther_during_a_chase() -> void:
	_open(&"web_meadow")
	var den := (_game.level as WebLevel).den
	_game.chick.position = _den() + Vector2(-2.0, 0.0)
	assert_float(den.throws()).is_equal_approx(3.4, 0.001)
	_game.chick.position = _den() + Vector2(-4.5, 0.0)
	assert_float(den.throws()).is_equal_approx(6.0, 0.001)


# --- medvěd a vlk


## Kuřátko usnulo. Medvěd, který zrovna koukal jedním okem, spí dál.
func test_the_watching_bear_falls_asleep_with_the_chick() -> void:
	var bear := _open_bear_forest()
	_game.chick.position = bear.character.position + Vector2(-4.0, 3.0)
	_game.jump()
	_wait_for(func() -> bool: return bear.phase == &"watching")
	bear.calm_down()
	assert_str(String(bear.phase)).is_equal("sleeping")
	assert_str(String(bear.character.action())).is_equal("sleep")


## Vlk stojí od medvěda co nejdál, 3,4 m, když je tam místo.
func test_the_wolf_holds_the_bear_from_afar() -> void:
	var bear := _held_bear()
	GameFixture.run(_game, 1.0)
	var gap := _game.wolf.character.position.distance_to(bear.character.position)
	assert_float(gap).is_equal_approx(3.4, 0.1)


## Hráč se objevil jinde a vlk s ním. Medvěd nezůstane stát, jako by ho pořád držel.
func test_the_wolf_lets_the_bear_go_when_the_player_is_moved() -> void:
	var bear := _held_bear()
	_game.wolf.arrive()
	assert_str(String(_game.wolf.phase)).is_equal("staying")
	assert_str(String(bear.phase)).is_equal("roaring")


## Když je medvěd moc blízko, vlk uskočí, i když má zrovna radost a nikam nejde.
func test_the_wolf_jumps_aside() -> void:
	_open(&"wolf_forest")
	var wolf := _game.wolf
	wolf.perceive(WorldEvent.new(&"trap_opened", _game.map.places[&"wolf"]))
	_game.tick(TICK)
	var bear := ObstacleData.create(&"bear", wolf.character.position + Vector2(0.3, 0.0), 1.9)
	_game.level.dangers = [bear]
	GameFixture.run(_game, 0.4)
	assert_str(String(wolf.phase)).is_equal("rejoicing")
	var gap := wolf.character.position.distance_to(bear.position)
	assert_float(gap).is_greater_equal(bear.radius + FreeWolf.RADIUS - 0.05)


## Komu vlk stojí v obrázku, tomu uhne za 0,8 s.
func test_the_wolf_makes_room_soon() -> void:
	_open(&"wolf_forest")
	var wolf := _game.wolf
	wolf.phase = &"staying"
	wolf.stays_left = 20.0
	_game.chick.position = _game.map.door
	wolf.character.position = _game.chick.position + Vector2(0.0, 1.5)
	var from := wolf.character.position
	var waited := _wait_for(func() -> bool: return wolf.character.position != from)
	assert_float(waited).is_equal_approx(0.85, 0.08)


# --- druhé kuřátko


## Příběh druhé kuřátko odvedl jinam. Na to, kam mělo namířeno předtím, zapomene.
func test_the_friend_forgets_where_it_was_going() -> void:
	_open(&"wolf_forest")
	var friend := _game.friend
	_game.chick.remember(Friend.JOINS_AFTER)
	_wait_for(func() -> bool: return friend.is_out())
	assert_array(_seen).contains([&"friend_came_out"])
	friend.chick.leap.land()
	var place := _game.chick.position + Vector2(1.6, 0.0)
	friend.chick.position = place
	friend.resume()
	GameFixture.run(_game, 0.5)
	assert_float(friend.chick.position.distance_to(place)).is_less(1.0)


## Hráč zašel za kámen a příběh pak druhé kuřátko postavil k němu. Po staré stopě se nevrací.
func test_the_friend_forgets_the_trail() -> void:
	_open(&"web_meadow")
	var friend := _game.friend
	# Louka, kde kromě přidaného kamene nic nestojí.
	var from := Vector2(-5.0, -2.0)
	_game.chick.position = from
	_game.chick.remember(Friend.JOINS_AFTER)
	_game.tick(TICK)
	var rock := ObstacleData.create(&"rock", from + Vector2(2.5, 0.0), 1.0)
	_game.map.obstacles.append(rock)
	friend.chick.position = from
	_game.chick.position = from + Vector2(5.0, 0.0)
	_wait_for(func() -> bool: return friend.chick.walking)
	var place := _game.chick.position + Vector2(1.6, 0.0)
	friend.chick.position = place
	friend.resume()
	GameFixture.run(_game, 0.4)
	assert_vector(friend.chick.position).is_equal(place)


# --- pořadí v jednom kroku hry


## Co udělá druhé kuřátko, se ohlásí dřív než to, co udělá vlk. I když kuřátko zrovna přišlo
## o všechna srdíčka.
func test_the_friend_goes_before_the_wolf() -> void:
	for is_defeated: bool in [false, true]:
		_open(&"wolf_forest")
		if is_defeated:
			_game.chick.hearts.value = 1
			_game.chick.position = _game.map.places[&"wolf"] + Vector2(-1.8, 0.0)
			_wait_for(_game.is_defeated)
		_game.wolf.phase = &"staying"
		_game.wolf.stays_left = 20.0
		_game.wolf.perceive(WorldEvent.new(&"whistled", _game.chick.position))
		_game.chick.remember(Friend.JOINS_AFTER)
		_seen.clear()
		_game.tick(TICK)
		assert_bool(_game.is_defeated()).is_equal(is_defeated)
		var both := _seen.filter(
			func(kind: StringName) -> bool: return kind in [&"friend_came_out", &"wolf_cheered"]
		)
		assert_array(both).is_equal([&"friend_came_out", &"wolf_cheered"])


## Mapa se pohne dřív než druhé kuřátko, to proto uhýbá medvědovi tam, kde je teď.
## Totéž platí, když se kuřátko vrací po ztrátě srdíček.
func test_the_friend_avoids_the_bear_where_it_is_now() -> void:
	var bear := _held_bear()
	_game.wolf.arrive()
	_wait_for(func() -> bool: return bear.character.walking)
	_check_that_friend_avoids(bear)
	# Vlk by ho jinak chytil znovu.
	_game.wolf.phase = &"away"
	_game.chick.hearts.value = 1
	_wait_for(_game.is_defeated)
	bear.character.position += Vector2(0.5, 0.0)
	_game.tick(TICK)
	_check_that_friend_avoids(bear)


## Komu se mají zvířata na mapě vyhnout: stojícímu vlkovi.
func test_animals_know_about_the_wolf() -> void:
	_open(&"web_meadow")
	_game.wolf.phase = &"staying"
	_game.wolf.stays_left = 20.0
	_game.wolf.character.position = _game.chick.position + Vector2(2.0, 0.0)
	_game.tick(TICK)
	_game.tick(TICK)
	assert_array(_game.level.avoids).is_not_empty()


# --- noci a načtení


## Po ztrátě všech srdíček začíná nové ráno a noci venku se počítají od začátku.
func test_nights_outside_are_forgotten_after_a_defeat() -> void:
	_open(&"web_meadow")
	_settle_the_spider()
	_game.nights_outside = 2
	_game.chick.hearts.value = 1
	_wake_the_spider()
	_wait_for(_game.is_defeated)
	_wait_for(func() -> bool: return not _game.is_defeated())
	assert_int(_game.clock.day).is_equal(2)
	assert_int(_game.nights_outside).is_equal(0)


## Medvědí les po ztrátě srdíček začíná znovu, ale nové ráno ne. Žížalky v něm přesto jsou.
func test_there_are_worms_after_a_defeat_by_the_bear() -> void:
	var bear := _open_bear_forest()
	_game.chick.hearts.value = 1
	_game.chick.position = bear.character.position + BY_THE_BEAR
	bear.hear_whistle()
	_wait_for(_game.is_defeated)
	_wait_for(func() -> bool: return not _game.is_defeated())
	assert_int(_game.clock.day).is_equal(1)
	assert_int(_game.worms.size()).is_equal(_game.map.soils.size())
	assert_array(_game.worms).is_not_empty()


## Noc po závěru spí všichni doma, i když předtím kuřátko spalo venku.
func test_nights_outside_are_forgotten_after_the_finale() -> void:
	DirAccess.copy_absolute(FINALE, GameFixture.save_path())
	_game = GameFixture.load_game()
	assert_int(_game.nights_outside).is_equal(1)
	_wait_for(func() -> bool: return _game.finale == null, 200.0)
	assert_int(_game.nights_outside).is_equal(0)
	assert_int(SaveFile.new(GameFixture.save_path()).read().nights_outside).is_equal(0)


## Ve starší hře mělo kuřátko pírko i potom, co mámu osvobodilo. Po načtení ho má máma.
func test_the_feather_from_an_older_game_goes_to_the_mother() -> void:
	var saved: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(FINALE))
	saved["things"] = ["whistle", "feather"]
	var file := FileAccess.open(GameFixture.save_path(), FileAccess.WRITE)
	file.store_string(JSON.stringify(saved))
	file.close()
	assert_array(GameFixture.load_game().chick.things).is_equal([&"whistle"])


## Usne za bílého dne, a než se probudí, je půlnoc.
func test_it_gets_dark_during_the_sleep() -> void:
	_open(&"meadow")
	GameFixture.go_out(_game)
	_game.chick.energy.value = 0.0
	_wait_for(_game.is_sleeping)
	assert_float(_game.clock.time).is_less(0.5)
	var latest := 0.0
	while _game.is_sleeping():
		latest = maxf(latest, _game.clock.time)
		_game.tick(TICK)
	assert_float(latest).is_greater(0.97)
	assert_int(_game.clock.day).is_equal(2)


# --- příprava


## Těžší hra na dané mapě: pavouk v ní honí a kouše.
func _open(map: StringName) -> void:
	GameFixture.forget_save()
	var red: CharacterData = load("res://content/chicks/red/chick.tres")
	_game = GameFixture.open(red)
	_game.happened.connect(func(event: WorldEvent) -> void: _seen.append(event.kind))
	_seen.clear()
	_game.visit(map)


## Čeká nejvýš daný počet herních vteřin. Vrátí, jak dlouho to trvalo.
func _wait_for(happens: Callable, limit: float = 12.0) -> float:
	for i in roundi(limit / TICK):
		if happens.call():
			return i * TICK
		_game.tick(TICK)
	fail("Nedočkal se.")
	return INF


func _spider() -> Character:
	return (_game.level as WebLevel).spider


func _den() -> Vector2:
	return _game.map.places[&"den"]


func _settle_the_spider() -> void:
	var level := _game.level as WebLevel
	level.web_cuts = WebLevel.WEB_CUTS
	level.key_given = true
	level.nest_shown = true
	level.repair.settle()


func _wake_the_spider() -> void:
	_seen.clear()
	_game.chick.position = _den() + Vector2(-1.5, 1.5)
	_wait_for(func() -> bool: return _seen.has(&"spider_rushed"))


func _run_from_the_spider(seconds: float) -> void:
	GameFixture.run(_game, seconds, _den().direction_to(_game.chick.position))


## Pavouk kuřátko kousl, to utíká a pavouk ho začal honit.
func _chased_by_the_spider() -> SpiderDen:
	_open(&"web_meadow")
	_settle_the_spider()
	_wake_the_spider()
	_wait_for(func() -> bool: return _seen.has(&"spider_bit"))
	var den := (_game.level as WebLevel).den
	for _i in 200:
		if den.phase == &"chasing":
			break
		_run_from_the_spider(TICK)
	assert_str(String(den.phase)).is_equal("chasing")
	return den


func _open_bear_forest() -> Bear:
	_open(&"wolf_forest")
	BearLevel.prepare(_game.chick)
	_game.visit(&"bear_forest")
	return (_game.level as BearLevel).bear


## Kuřátko zapískalo a přivolaný vlk medvěda drží.
func _held_bear() -> Bear:
	var bear := _open_bear_forest()
	_game.chick.position = bear.character.position + BY_THE_BEAR
	_game.whistle()
	_wait_for(func() -> bool: return bear.phase == &"held")
	return bear


func _check_that_friend_avoids(bear: Bear) -> void:
	var places: Array[Vector2] = []
	for thing in _game.friend.avoids:
		if thing.kind == &"bear":
			places.append(thing.position)
	assert_array(places).is_equal([bear.character.position])
