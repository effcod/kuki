extends GdUnitTestSuite
## Kdo přijde o všechna srdíčka, začne level od začátku (H245 a H246). Ať měl cokoli, dohraje ho.

const TICK := GameFixture.TICK
const JULI := &"red"
const CHICKS: Array[StringName] = [JULI, &"rainbow"]
const WEB := &"web_meadow"
const WOODS := &"wolf_forest"
const DARK := &"bear_forest"
const BY_BUSH := Vector2(-8.5, -4.6)
const BY_POND := Vector2(-4.6, 5.4)
const WOLF := Vector2(3.2, -1.5)

## Jak daleko je kuřátko s myškou a s vlkem.
const MICE: Array[StringName] = [&"caught", &"half_cut", &"free", &"leading", &"nest"]
const WOLVES: Array[StringName] = [&"unseen", &"seen", &"bush_cut", &"rod", &"fish", &"fed"]

var _game: Game


func after() -> void:
	GameFixture.forget_save()


func _start(id: StringName) -> void:
	GameFixture.forget_save()
	_load(id)
	_game.meadow.stump.sickle_taken = true
	_game.meadow.cuts = Level.CUTS_NEEDED
	_game.chick.things.append(&"sickle")


func _load(id: StringName) -> void:
	var data: ChickData = load("res://content/chicks/%s/chick.tres" % id)
	_game = GameFixture.open(data)
	_game.clock.day_seconds = 100000.0


func _lose_all_hearts() -> void:
	_game.chick.hearts.value = 1
	_game._hurt(_game.chick.position + Vector2.LEFT, 2.0)
	assert_bool(_game.is_defeated()).is_true()
	GameFixture.run(_game, 3.0)
	assert_bool(_game.is_defeated()).is_false()


func _check_at_the_entrance(map: StringName) -> void:
	assert_str(_game.map.resource_path).contains("/%s/" % map)
	assert_vector(_game.chick.position).is_equal(_game.map.door)
	assert_int(_game.chick.hearts.value).is_equal(3)


## Nastaví postup s vlkem a potom s myškou. Srp se láme jako ve hře.
func _come_so_far(mouse: StringName, wolf: StringName) -> void:
	var chick := _game.chick
	if wolf != &"unseen":
		_game.visit(WOODS)
	var stage := WOLVES.find(wolf)
	if stage >= WOLVES.find(&"bush_cut"):
		chick.remember(&"branch_cut")
	if stage >= WOLVES.find(&"rod"):
		chick.things.append(&"rod")
	if wolf == &"fish":
		chick.things.append(&"fish")
	if wolf == &"fed":
		chick.remember(&"wolf_fed")
	_game.visit(WEB)
	var web := _game.level as WebLevel
	if mouse == &"half_cut":
		web.web_cuts = WebLevel.WEB_CUTS - 1
	elif mouse != &"caught":
		web.web_cuts = WebLevel.WEB_CUTS
	if web.is_mouse_free():
		web.leaves.is_gone = true
		chick.remember(&"leaves_cleared")
	web.nest_shown = mouse == &"nest"
	if mouse in [&"leading", &"nest"]:
		web.key_given = true
		web.repair.settle()
		chick.things.append(&"key")
	web._break_sickle()


## Počká, až kuřátko dokončí, co dělá.
func _act() -> void:
	_game.act()
	_game.tick(TICK)
	while _game.chick.brain.is_holding():
		_game.tick(TICK)


## Dohraje level 2 a po něm level 3 jen tím, co může i hráč.
func _finish_both(message: String) -> void:
	var web := _game.level as WebLevel
	while web.web_cuts < WebLevel.WEB_CUTS:
		_game.chick.position = _game.map.places[&"web"] + Vector2(0, 1.2)
		assert_str(String(_game.context())).override_failure_message(message).is_equal("cut")
		_act()
	assert_bool(web.is_mouse_free()).is_true()
	for _i in roundi(90.0 / TICK):
		if web.key_given:
			break
		_game.chick.position = web.mouse.position + Vector2(-0.9, 0)
		_game.tick(TICK)
	assert_int(_game.chick.things.count(&"key")).override_failure_message(message).is_equal(1)
	# Nejdřív se z klíče doraduje.
	GameFixture.run(_game, 3.0)
	_game.visit(WOODS)
	var woods := _game.level as ForestLevel
	if not woods.is_wolf_fed():
		if not _game.chick.things.has(&"rod"):
			_game.chick.position = BY_BUSH
			_act()
			_act()
			GameFixture.run(_game, 3.0)
		assert_int(_game.chick.things.count(&"rod")).override_failure_message(message).is_equal(1)
		if not _game.chick.things.has(&"fish"):
			_catch_fish(woods)
		_game.chick.position = WOLF + Vector2.LEFT * 4.4
		_act()
	GameFixture.run(_game, 5.0)
	_game.chick.position = WOLF + Vector2.LEFT * 2.0
	_game.tick(TICK)
	_act()
	GameFixture.run(_game, 2.0)
	assert_bool(woods.is_trap_open()).override_failure_message(message).is_true()
	assert_array(_game.chick.things).not_contains([&"key"])
	# Kdo prut nepotřeboval, tomu srp zůstane.
	assert_bool(_game.chick.things.has(&"sickle")).is_not_equal(woods.is_bush_cut())


func _catch_fish(woods: ForestLevel) -> void:
	_game.chick.position = BY_POND
	_game.act()
	GameFixture.run(_game, 0.8)
	for _i in 3:
		for _k in roundi(30.0 / TICK):
			if woods.fishing.is_biting():
				break
			_game.tick(TICK)
		_game.act()
		_game.tick(TICK)
	GameFixture.run(_game, 3.0)


## Dojde ze břehu až k vodě a potopí hlavu, jednou naprázdno a jednou pro rybu.
func _catch_with_the_head() -> void:
	_game.chick.position = BY_POND
	GameFixture.run(_game, 1.0, Vector2.DOWN)
	for luck: float in [Tuning.DUNK_FISH_CHANCE, 0.0]:
		assert_array(_game.chick.things).not_contains([&"fish"])
		assert_str(String(_game.nearby)).is_equal("dunk")
		_game._actions._dunk.luck = func() -> float: return luck
		_act()
		GameFixture.run(_game, 3.0)
	assert_array(_game.chick.things).contains([&"sickle", &"fish"]).not_contains([&"rod"])
	assert_str(String(_game.nearby)).is_empty()


## Nakrmený vlk už rybu nechce, kuřátko ji sní samo.
func _eat_with_the_head() -> void:
	_game.chick.position = BY_POND
	GameFixture.run(_game, 1.0, Vector2.DOWN)
	_game._actions._dunk.luck = func() -> float: return 0.0
	_game._night.has_eaten = false
	_game.chick.energy.value = 0.2
	_act()
	assert_float(_game.chick.energy.value).is_greater(0.8)
	assert_bool(_game._night.has_eaten).is_true()
	assert_array(_game.chick.things).not_contains([&"fish"])


## Srp celý i zlomený, klíč v ruce, uříznutý keř, prut i ryba, poprvé i po návratu z levelu 3,
## hned i po načtení uložené hry.
func test_second_level_can_be_finished_again_from_any_state() -> void:
	for mouse in MICE:
		for wolf in WOLVES:
			for loads: bool in [false, true]:
				var message := "myška %s, vlk %s, načtená %s" % [mouse, wolf, loads]
				_start(JULI)
				_come_so_far(mouse, wolf)
				_lose_all_hearts()
				if loads:
					_load(JULI)
				_check_at_the_entrance(WEB)
				var web := _game.level as WebLevel
				assert_int(web.web_cuts).override_failure_message(message).is_equal(0)
				assert_array([web.nest_shown, web.key_given, web.leaves.is_gone]).is_equal(
					[false, false, false]
				)
				assert_str(String(web.repair.phase)).is_empty()
				assert_int(_game.chick.things.count(&"sickle")).is_equal(1)
				assert_array(_game.chick.things).not_contains([&"key"])
				var has_rod := WOLVES.find(wolf) >= WOLVES.find(&"rod")
				assert_bool(_game.chick.things.has(&"rod")).is_equal(has_rod)
				_finish_both(message)


## Rybu pro vlka chytil hlavou a prut nikdy neměl. S rybou hru načetl, nebo po ní přišel o srdíčka.
## Keř pak po něm nic nechce a na klíč a past to nemá vliv (H790).
func test_wolf_fed_without_a_rod_never_blocks_the_story() -> void:
	for loses_with: StringName in [&"", &"fish", &"fed"]:
		_start(JULI)
		_game.visit(WOODS)
		_catch_with_the_head()
		if loses_with == &"fish":
			_lose_all_hearts()
			_catch_with_the_head()
		_load(JULI)
		assert_array(_game.chick.things).contains_exactly_in_any_order([&"sickle", &"fish"])
		_game.chick.position = WOLF + Vector2.LEFT * 4.4
		_act()
		GameFixture.run(_game, 5.0)
		assert_bool((_game.level as ForestLevel).is_wolf_fed()).is_true()
		var seen: Array[StringName] = []
		_game.happened.connect(func(event: WorldEvent) -> void: seen.append(event.kind))
		for away: float in [2.0, 0.0]:
			_game.chick.position = BY_BUSH + Vector2.DOWN * away
			GameFixture.run(_game, 1.0)
			assert_str(String(_game.context())).is_empty()
		assert_array(seen).not_contains([&"bush_rustled"])
		_eat_with_the_head()
		if loses_with == &"fed":
			_lose_all_hearts()
			assert_bool((_game.level as ForestLevel).is_wolf_fed()).is_false()
		_game.visit(WEB)
		_finish_both("srdíčka ztratí s: %s" % loses_with)


## Klíčem už otevřel past. Myška je volná dál, jinak by přišel o klíč, který už nepotřebuje.
func test_second_level_stays_done_when_the_trap_is_open() -> void:
	_start(JULI)
	_come_so_far(&"nest", &"fed")
	_game.chick.things.erase(&"key")
	for deed: StringName in [&"trap_open", &"wolf_free"]:
		_game.chick.remember(deed)
	_game.chick.things.append(&"whistle")
	var things := _game.chick.things.duplicate()
	_lose_all_hearts()
	for loads: bool in [false, true]:
		if loads:
			_load(JULI)
		else:
			_check_at_the_entrance(WEB)
		var web := _game.level as WebLevel
		assert_bool(web.is_mouse_free()).is_true()
		assert_bool(web.key_given and web.leaves.is_gone).is_true()
		assert_str(String(web.den.phase)).is_equal("sleeping")
		assert_array(_game.chick.things).is_equal(things)


## Mapa se postaví znovu, ostatní levely zůstanou, jak byly.
func test_only_the_lost_level_starts_again() -> void:
	for id in CHICKS:
		_start(id)
		_come_so_far(&"nest", &"unseen")
		var web := _game.level
		_game.visit(WOODS)
		var woods := _game.level
		_lose_all_hearts()
		_check_at_the_entrance(WOODS)
		assert_object(_game.level).is_not_same(woods)
		assert_bool(_game.meadow.is_open()).is_true()
		_game.visit(WEB)
		assert_object(_game.level).is_same(web)
		assert_bool((_game.level as WebLevel).key_given).is_true()


## Úl spadl a v tomtéž kroku přišlo poslední srdíčko. Medvěd utekl, level je hotový a nevrátí se.
func test_dark_forest_stays_done_when_the_hive_has_just_fallen() -> void:
	for id in CHICKS:
		_start(id)
		BearLevel.prepare(_game.chick)
		_game.visit(DARK)
		var level := _game.level as BearLevel
		_game._appear_at(level.hive.place)
		level.bear.character.position = level.hive.place + Vector2(-3, 0)
		level.bear.release()
		level.hive.hits = Tuning.HIVE_JUMPS - 1
		level.hive._until_hit = 0.0
		_game.tick(TICK)
		assert_bool(level.bear.is_fleeing()).is_true()
		_lose_all_hearts()
		_check_at_the_entrance(DARK)
		assert_array(_game.chick.things).contains([&"feather"])
		GameFixture.run(_game, 10.0)
		level = _game.level as BearLevel
		assert_bool(level.is_bear_gone()).is_true()
		assert_bool(level.hive.is_there()).is_false()


## Level 4 od začátku: mámino pírko kuřátku zůstane. Den běží dál.
func test_dark_forest_starts_again_the_same_day() -> void:
	for id in CHICKS:
		_start(id)
		BearLevel.prepare(_game.chick)
		_game.visit(DARK)
		_lose_all_hearts()
		_check_at_the_entrance(DARK)
		assert_int(_game.clock.day).is_equal(1)
		assert_int(_game.chick.things.count(&"feather")).is_equal(1)
