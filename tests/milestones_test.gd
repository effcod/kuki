extends GdUnitTestSuite
## Kdy se hra sama uloží (H343 až H345): na začátku každého levelu a s každým důležitým nálezem.
## Pokaždé se hra hned „vypne“ a načte znovu.

const CHICKS: Array[StringName] = [&"red", &"rainbow"]

var _game: Game


func after_test() -> void:
	GameFixture.forget_everything()


func _open(id: StringName) -> void:
	GameFixture.forget_save()
	_game = GameFixture.open(load("res://content/chicks/%s/chick.tres" % id) as CharacterData)


func _saved() -> SaveData:
	return SaveFile.new(GameFixture.save_path()).read()


## Hra po zabití aplikace a novém spuštění.
func _reload() -> Game:
	_game = GameFixture.open(_game.chick.data)
	return _game


func _leave_through(gate: GateData) -> void:
	_game.chick.leap.land()
	_game.chick.position = gate.place
	_game.tick(GameFixture.TICK)


func test_every_level_is_saved_at_its_beginning() -> void:
	for id in CHICKS:
		_open(id)
		GameFixture.go_to_second_map(_game)
		assert_str(String(_saved().map)).is_equal("web_meadow")
		var gate := _reload().map.gates[-1]
		assert_object(_game.level).is_instanceof(WebLevel)
		assert_vector(_game.chick.position).is_equal(_game.map.door)
		assert_array(_game.chick.things).contains([&"sickle"])
		assert_bool(_game.meadow.is_open()).is_true()
		_leave_through(gate)
		assert_str(String(_saved().map)).is_equal("wolf_forest")
		_reload()
		assert_object(_game.level).is_instanceof(ForestLevel)
		BearLevel.prepare(_game.chick)
		_leave_through(_game.map.gates[-1])
		assert_str(String(_saved().map)).is_equal("bear_forest")
		assert_object(_reload().level).is_instanceof(BearLevel)
		assert_bool(_game.friend.is_out()).is_true()
		# I cesta zpátky se uloží, hráč pokračuje tam, kde byl.
		_leave_through(_game.map.gates[0])
		assert_str(String(_reload().map.resource_path)).contains("wolf_forest")


## První sezení malého dítěte nesmí přijít nazmar: plné korýtko a odvalený kámen se uloží hned.
func test_water_and_the_stone_in_the_first_level_are_saved_at_once() -> void:
	for id in CHICKS:
		_open(id)
		var meadow := _game.meadow
		for cup in WaterQuest.NEEDED:
			assert_object(_saved()).is_null()
			meadow._carry(&"water")
			_game.chick.position = _game.map.bowl + Vector2(0, 0.9)
			_game.act()
			GameFixture.run(_game, MeadowLevel.POUR_SECONDS + 0.1)
		_reload()
		assert_bool(_game.meadow.water.solved).is_true()
		assert_str(String(_game.meadow.squirrel.wish)).is_not_equal("thirsty")
		for push in StoneQuest.NEEDED:
			assert_int(_saved().stone_tries).is_equal(0)
			_game.chick.position = _game.map.stone + Vector2(0, _game.map.stone_radius + 0.4)
			_game.act()
			GameFixture.run(_game, MeadowLevel.PUSH_SECONDS + 0.1)
		_reload()
		assert_bool(_game.meadow.stone_quest.solved).is_true()
		assert_bool(_game.meadow.water.solved).is_true()
		assert_bool(GameFixture.walk_to(_game, _game.meadow.stick.position)).is_true()
		assert_str(String(_game.context())).is_equal("stick")


## Odvalený kámen, prázdný důlek i snědená duhová žížalka se uloží hned, v každém levelu (H382).
func test_rolled_rock_and_eaten_rainbow_worm_are_saved_at_once() -> void:
	for id in CHICKS:
		for map: StringName in [&"meadow", &"web_meadow", &"wolf_forest", &"bear_forest"]:
			_open(id)
			BearLevel.prepare(_game.chick)
			_game.visit(map)
			for index in 2:
				var is_empty := index == 1
				_game.level.rocks.luck = func() -> float: return 1.0 if is_empty else 0.0
				_roll_rock(index)
				var energy := _game.chick.energy.value
				_reload()
				assert_bool(_game.level.rocks.is_rolled(index)).is_true()
				assert_bool(_game.level.rocks.is_worm_out(index)).is_equal(not is_empty)
				assert_float(_game.chick.energy.value).is_equal_approx(energy, 0.01)
			assert_bool(_game.has_eaten).is_false()
			_game.chick.position = _game.level.rocks.rocks[0].worm + Vector2(0, 0.3)
			_game.act()
			GameFixture.run(_game, Game.DIG_SECONDS + 0.1)
			_reload()
			assert_bool(_game.level.rocks.is_worm_out(0)).is_false()
			assert_bool(_game.chick.energy.is_rainbow).is_true()
			assert_float(_game.chick.energy.value).is_equal(1.0)
			# Kdo by se uložil jako hladový, měl by ráno málo energie.
			assert_bool(_game.has_eaten).is_true()


## Kuřátko obejde kámen, dokud nenajde stranu, ze které se odvalí.
func _roll_rock(index: int) -> void:
	var rocks := _game.level.rocks
	var rock := rocks.rocks[index]
	_game.chick.energy.value = 1.0
	for i in 24:
		_game.chick.position = rock.position
		_game.chick.position += Vector2.from_angle(TAU * i / 24.0) * (rock.radius + 0.5)
		if rocks.rock_here() == index and _game.context() == &"push":
			break
	for _i in _game.chick.rules.rock_pushes + 3:
		if not rocks.is_rolled(index):
			_game.act()
			GameFixture.run(_game, Level.PUSH_SECONDS + 0.1)


## Věc, kterou kuřátko najde, už mu nikdo nevezme.
func test_sickle_is_saved_at_once() -> void:
	for id in CHICKS:
		_open(id)
		_game.meadow.stump.is_open = true
		_game.chick.position = _game.map.stump + Vector2(0, _game.map.stump_radius + 0.5)
		_game.act()
		GameFixture.run(_game, 1.0)
		_reload()
		assert_array(_game.chick.things).contains_exactly([&"sickle"])
		assert_bool(_game.meadow.stump.sickle_taken).is_true()


func test_key_from_the_mouse_is_saved_at_once() -> void:
	for id in CHICKS:
		_open(id)
		_game.visit(&"web_meadow")
		var level := _game.level as WebLevel
		level.web_cuts = WebLevel.WEB_CUTS
		_game.chick.remember(&"mouse_free")
		for _i in 3000:
			if level.key_given:
				break
			_game.chick.position = level.mouse.position + Vector2(0, 1.5)
			_game.tick(GameFixture.TICK)
		assert_bool(level.key_given).is_true()
		_reload()
		assert_array(_game.chick.things).contains([&"key"])
		assert_bool((_game.level as WebLevel).key_given).is_true()
		assert_bool((_game.level as WebLevel).nest_shown).is_true()
		GameFixture.run(_game, 5.0)
		assert_int(_game.chick.things.count(&"key")).is_equal(1)


func test_finished_song_is_saved_at_once() -> void:
	_open(&"red")
	_game.visit(&"web_meadow")
	_game.level.song.verses = _game.map.songs.size() - 1
	for pad: int in _game.map.songs[-1]:
		for event in _game.level.song.land(Vector2(_game.map.pads[pad].x, _game.map.pads[pad].y)):
			_game._announce(event)
	assert_bool(_reload().level.song.is_over()).is_true()


func test_rod_is_saved_with_the_broken_sickle() -> void:
	for id in CHICKS:
		_open(id)
		_game.visit(&"wolf_forest")
		_game.chick.remember(&"mouse_free")
		_game.chick.position = _game.map.places[&"bush"] + Vector2(0, 1.6)
		_game.act()
		GameFixture.run(_game, 1.0)
		_reload()
		assert_array(_game.chick.things).contains_exactly([&"rod"])
		assert_bool((_game.level as ForestLevel).is_bush_cut()).is_true()


func test_fish_and_the_fed_wolf_are_saved_at_once() -> void:
	for id in CHICKS:
		_open(id)
		_game.visit(&"wolf_forest")
		_game.chick.deeds.append_array([&"mouse_free", &"branch_cut"] as Array[StringName])
		_game.chick.things = [&"key", &"rod"]
		_game.chick.position = Vector2(-4.6, 5.4)
		_game.act()
		var level := _game.level as ForestLevel
		assert_bool(level.is_fishing()).is_true()
		for _i in 3000:
			if _game.chick.things.has(&"fish"):
				break
			if level.fishing.is_biting():
				_game.act()
			_game.tick(GameFixture.TICK)
		_reload()
		assert_array(_game.chick.things).contains_exactly([&"key", &"rod", &"fish"])
		level = _game.level as ForestLevel
		_game.chick.position = level.wolf.character.position + Vector2(-3.0, 0)
		assert_str(String(_game.context())).is_equal("fish")
		_game.act()
		GameFixture.run(_game, ForestLevel.THROW_SECONDS + 0.1)
		_reload()
		assert_array(_game.chick.things).contains_exactly([&"key"])
		level = _game.level as ForestLevel
		assert_bool(level.is_wolf_fed()).is_true()
		assert_bool(level.wolf.is_calm()).is_true()
		_game.chick.position = level.wolf.character.position + Vector2(-1.8, 0)
		assert_str(String(_game.context())).is_equal("key")


## Jídlo platí do rána, i když se hra mezitím vypne. Bez něj unavené po noci doma nevstane plné sil.
func test_food_of_the_day_counts_after_loading() -> void:
	for id in CHICKS:
		for has_eaten: bool in [true, false]:
			_open(id)
			_game.has_eaten = has_eaten
			GameFixture.go_to_second_map(_game)
			_reload()
			assert_bool(_game.has_eaten).is_equal(has_eaten)
			_game.visit(&"meadow")
			_game.chick.position = GameFixture.nest(_game)
			_game.chick.energy.value = 0.1
			_game._night.fall_asleep(_game.level, true)
			GameFixture.run(_game, Game.SLEEP_SECONDS + 0.2)
			assert_int(_game.clock.day).is_equal(2)
			var energy := Energy.FULL if has_eaten else Energy.AFTER_BAD_NIGHT
			assert_float(_game.chick.energy.value).is_equal_approx(energy, 0.01)
			# Ráno je nový den, včerejší jídlo už neplatí.
			assert_bool(_reload().has_eaten).is_false()


## Druhá noc venku po sobě je horší než první, ani to se vypnutím nezapomene.
func test_nights_outside_count_after_loading() -> void:
	_open(&"red")
	_game.nights_outside = 1
	GameFixture.go_to_second_map(_game)
	_reload()
	_game.has_eaten = true
	_game._night.fall_asleep(_game.level, false)
	GameFixture.run(_game, Game.SLEEP_SECONDS + 0.2)
	assert_int(_game.nights_outside).is_equal(2)
	assert_float(_game.chick.energy.value).is_equal_approx(Energy.AFTER_BAD_NIGHT, 0.01)


## Snědená duhová žížalka se po načtení nevrátí, zůstat proto musí i její účinek do rána.
func test_rainbow_worm_works_until_the_morning_even_after_loading() -> void:
	for id in CHICKS:
		_open(id)
		_game.chick.energy.value = 0.2
		_game.meadow.rocks.eat(0)
		GameFixture.go_to_second_map(_game)
		_reload()
		assert_bool(_game.chick.energy.is_rainbow).is_true()
		_game.chick.energy.spend(0.5)
		assert_float(_game.chick.energy.value).is_equal(Energy.FULL)
		_game._night.fall_asleep(_game.level, false)
		GameFixture.run(_game, Game.SLEEP_SECONDS + 0.2)
		assert_bool(_game.chick.energy.is_rainbow).is_false()
		_game._save()
		assert_bool(_reload().chick.energy.is_rainbow).is_false()


## Kdo hru po smrti v medvědím lese vypne, je na tom stejně jako ten, kdo hraje dál.
func test_game_closed_after_a_defeat_by_the_bear_goes_on_with_all_hearts() -> void:
	for id in CHICKS:
		_open(id)
		BearLevel.prepare(_game.chick)
		_game.visit(&"bear_forest")
		_game.chick.hearts.value = 1
		_game.chick.position = _game.map.places[&"feather"] + Vector2(0, 1.6)
		GameFixture.run(_game, 0.2)
		assert_array(_saved().things).contains([&"feather"])
		assert_int(_saved().hearts).is_equal(1)
		_game._hurt(_game.chick.position + Vector2(1, 0), 1.0)
		GameFixture.run(_game, Game.DEFEAT_SECONDS + 0.2)
		assert_bool(_game.is_defeated()).is_false()
		var on := _game
		_reload()
		assert_object(_game.level).is_instanceof(BearLevel)
		assert_int(_game.chick.hearts.value).is_equal(on.chick.hearts.most)
		assert_vector(_game.chick.position).is_equal(_game.map.door)
		assert_array(_game.chick.things).is_equal(on.chick.things).not_contains([&"feather"])
		assert_array(_game.chick.deeds).is_equal(on.chick.deeds)
		assert_int(_game.clock.day).is_equal(on.clock.day)


## Kdo medvěda vyhnal, nemusí to dělat znovu. Zbývá jen zavolat vlka na kládu.
func test_bear_that_left_does_not_come_back() -> void:
	for id in CHICKS:
		_open(id)
		BearLevel.prepare(_game.chick)
		_game.visit(&"bear_forest")
		var level := _game.level as BearLevel
		level.hive.drop()
		level.bear.flee(0.1)
		for _i in 1200:
			if level.is_bear_gone():
				break
			_game.tick(GameFixture.TICK)
		assert_bool(level.is_bear_gone()).is_true()
		level = _reload().level as BearLevel
		assert_bool(level.is_bear_gone()).is_true()
		assert_bool(level.hive.is_there()).is_false()
		assert_bool(level.trunk.is_there()).is_true()
		assert_bool(level.is_mother_free()).is_false()
		_game.tick(GameFixture.TICK)
		assert_array(level.hints).contains([&"whistle"])
		_game.chick.position = _game.map.places[&"log"] + Vector2(0, 2.5)
		_game.whistle()
		for _i in 1800:
			if level.is_leading:
				break
			_game.tick(GameFixture.TICK)
		assert_bool(level.is_leading).is_true()


## Hra zavřená během závěru ho po načtení pustí znovu a po něm se pokračuje u domečku.
func test_game_closed_during_the_finale_can_be_finished() -> void:
	for id in CHICKS:
		_open(id)
		Finale.prepare(_game.chick)
		_game._save()
		assert_object(_reload().finale).is_not_null()
		GameFixture.run(_game, 3.0)
		assert_object(_reload().finale).is_not_null()
		_game.finale.skip()
		for _i in 300:
			if _game.finale == null:
				break
			_game.tick(GameFixture.TICK)
		assert_object(_reload().finale).is_null()
		assert_bool(_game.level == _game.meadow).is_true()
		assert_bool(_game.chick.deeds.has(Finale.SEEN)).is_true()


## Pírko je milník: kdo hru hned po něm vypne, má ho a stojí na kraji medvědího lesa.
func test_found_feather_is_saved_at_once() -> void:
	for id: String in ["red", "rainbow"]:
		GameFixture.forget_save()
		var data: CharacterData = load("res://content/chicks/%s/chick.tres" % id)
		var game := GameFixture.open(data)
		BearLevel.prepare(game.chick)
		game.visit(&"bear_forest")
		game.chick.hearts.value = 2
		game.chick.position = game.map.places[&"feather"] + Vector2(0, 1.6)
		GameFixture.run(game, 0.2)
		var again := GameFixture.open(data)
		assert_object(again.level).is_instanceof(BearLevel)
		assert_vector(again.chick.position).is_equal(again.map.door)
		assert_array(again.chick.things).contains([&"feather"])
		assert_int(again.chick.hearts.value).is_equal(2)
		GameFixture.run(again, 0.5)
		assert_int(again.chick.things.count(&"feather")).is_equal(1)


## Zkušená píšťalka po načtení nepulzuje, nic jiného se ale mimo domeček neuloží (H23).
func test_first_whistle_is_remembered_and_nothing_else_is_saved() -> void:
	var game := GameFixture.new_game()
	game.chick.deeds = [&"mouse_free", &"branch_cut", &"trap_open", FreeWolf.FREE]
	game.chick.things = [&"whistle"]
	game._save()
	game.chick.remember(&"feather_found")
	game.chick.energy.value = 0.3
	game.whistle()
	var saved := _saved()
	assert_array(saved.deeds).contains([FreeWolf.CALLED]).not_contains([&"feather_found"])
	assert_float(saved.energy).is_greater(0.9)
	game.whistle()
	assert_int(game._progress.data.deeds.count(FreeWolf.CALLED)).is_equal(1)
	assert_array(GameFixture.load_game().chick.deeds).contains([FreeWolf.CALLED])
