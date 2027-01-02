extends GdUnitTestSuite
## Kde je další krok příběhu ve chvílích, do kterých se plynulá hra v advice_story_test.gd
## nedostane: návrat na jinou mapu, čekání, šero a nebezpečí po cestě.

const TICK := GameFixture.TICK

var _game: Game


func before_test() -> void:
	_game = GameFixture.new_game()
	_game.clock.day_seconds = 1000000.0
	GameFixture.go_out(_game)


func after() -> void:
	GameFixture.forget_save()


func _next() -> NextStep:
	return NextStep.find(_game.level, _game.chick)


func _check(kind: StringName, place: Vector2, icon: StringName) -> void:
	var step := _next()
	assert_object(step).is_not_null()
	assert_str(String(step.kind)).is_equal(String(kind))
	assert_vector(step.place).is_equal_approx(place, Vector2(0.01, 0.01))
	assert_str(String(step.icon)).is_equal(String(icon))


func _visit(map: StringName) -> void:
	BearLevel.prepare(_game.chick)
	_game.visit(map)


func _remember(deeds: Array[StringName]) -> void:
	for deed in deeds:
		_game.chick.remember(deed)


func _gate(to: StringName) -> Vector2:
	for gate in _game.map.gates:
		if gate.leads_to == to:
			return gate.place
	return Vector2.INF


func _advise() -> PackedVector2Array:
	for _i in roundi(35.0 / TICK):
		_game.tick(TICK)
		if _game.advice.step:
			break
	assert_object(_game.advice.step).is_not_null()
	return _game.advice.way


## Sám H47 ukazuje jen do 8 m od stromu a jednou za den.
func test_tall_grass_is_shown_from_the_other_end_of_the_meadow() -> void:
	_game.meadow.water.cups = WaterQuest.NEEDED
	_game.meadow.stone_quest.tries = StoneQuest.NEEDED
	_game.meadow.quest.solve()
	_check(&"sickle", _game.map.stump, &"knock")
	_game.meadow.stump.is_open = true
	_check(&"sickle", _game.map.stump, &"sickle")
	_game.meadow.stump.sickle_taken = true
	_check(&"grass", _game.map.exit, &"cut")
	_game.meadow.cuts = Level.CUTS_NEEDED
	_check(&"go", _gate(&"web_meadow"), &"photo")


## Pro dřívko veverka neslézá, dokud kuřátko nevidí. Kdo jí ho dal a utekl, má se vrátit.
func test_squirrel_with_a_stick_waits_for_the_chick() -> void:
	_game.meadow.water.cups = WaterQuest.NEEDED
	_game.meadow.stone_quest.tries = StoneQuest.NEEDED
	_game.meadow.stick.is_given = true
	_game.meadow.stick.position = _game.map.gift
	_game.chick.position = _game.map.door
	_check(&"board", _game.map.gift, &"stick")
	assert_vector(_advise()[-1]).is_equal(_game.map.gift)
	assert_str(String(_game.advice.step.kind)).is_equal("board")
	_game.chick.position = _game.map.gift + Vector2(0, 0.6)
	for _i in roundi(20.0 / TICK):
		_game.tick(TICK)
		if _game.meadow.errands.trip.is_away():
			break
	assert_object(_next()).is_null()


## Když je medvěd pryč, jde se zase ke kládě, ať tu vlk je, nebo není (082).
func test_log_comes_again_when_the_bear_is_gone() -> void:
	_visit(&"bear_forest")
	var level := _game.level as BearLevel
	_remember([FallenLog.TRIED])
	level.hive.drop()
	level.bear.flee(0.1)
	assert_object(_next()).is_null()
	level.bear.leave()
	for phase: StringName in [&"away", &"hauling"]:
		_game.wolf.phase = phase
		_check(&"log", _game.map.places[&"log"] + FallenLog.SHOWN_AT, &"push")
	_game.wolf.phase = &"away"
	_game.chick.position = _game.map.places[&"hive"]
	assert_vector(_advise()[-1]).is_equal_approx(_game.map.places[&"log"], Vector2(2, 2))
	assert_str(String(_game.advice.step.kind)).is_equal("log")
	level.trunk.remove()
	assert_object(_next()).is_null()


## Nejdřív ke kládě, potom k úlu, ať medvěd spí, nebo ho drží vlk.
func test_who_tried_the_log_goes_to_the_hive() -> void:
	_visit(&"bear_forest")
	_check(&"log", _game.map.places[&"log"] + FallenLog.SHOWN_AT, &"push")
	_remember([FallenLog.TRIED])
	_check(&"hive", _game.map.places[&"hive"], &"hive")
	(_game.level as BearLevel).bear.hold()
	_check(&"hive", _game.map.places[&"hive"], &"hive")


# --- na jiné mapě


func test_chick_without_the_key_goes_back_for_it() -> void:
	_game.chick.things.append(&"sickle")
	_game.visit(&"wolf_forest")
	_remember([&"mouse_free", &"branch_cut", &"wolf_fed"])
	assert_bool((_game.level as ForestLevel).is_wolf_fed()).is_true()
	_check(&"go", _gate(&"web_meadow"), &"mouse")
	_game.chick.things.append(&"key")
	_check(&"trap", _game.map.places[&"wolf"], &"key")


## Nejdřív druhé kuřátko, k medvědovi teprve, když se smrky rozestoupí (080). Kdo mezitím odešel
## na louku, toho rada vede zpátky.
func test_open_trap_leads_to_the_thicket_and_then_to_the_bear() -> void:
	_remember([&"mouse_free", &"branch_cut", &"wolf_fed", &"trap_open"])
	_game.visit(&"wolf_forest")
	_check(&"friend", _game.map.places[&"thicket"], FriendRescue.OFFER)
	_remember([FreeWolf.FREE])
	_check(&"friend", _game.map.places[&"thicket"], FriendRescue.OFFER)
	_remember([Friend.FREE])
	_check(&"go", _gate(&"bear_forest"), &"photo")
	_game.chick.deeds.erase(FreeWolf.FREE)
	assert_object(_next()).is_null()


func test_letter_after_the_finale_leads_home_from_every_map() -> void:
	Finale.prepare(_game.chick)
	_remember([Finale.SEEN])
	_game.visit(&"bear_forest")
	_check(&"go", _gate(&"wolf_forest"), &"mailbox")
	_game.visit(&"wolf_forest")
	_check(&"go", _gate(&"web_meadow"), &"mailbox")
	_game.visit(&"meadow")
	_check(&"mailbox", _game.meadow.letter.at, &"mailbox")
	_remember([Letter.TAKEN])
	for map in NextStep.MAPS:
		_game.visit(map)
		assert_object(_next()).is_null()


## Přes jezero se vede z leknínu na leknín, tam i zpátky, a každý z nich je nad vodou.
func test_way_across_the_lake_goes_from_pad_to_pad() -> void:
	var rows: Dictionary[StringName, Array] = {
		DifficultyData.EASY: [6, 7, 8, 9, 10, 11], DifficultyData.HARD: [6, 1, 8, 15, 10, 11]
	}
	for difficulty in rows:
		var chick: CharacterData = load("res://content/chicks/rainbow/chick.tres")
		GameFixture.forget_save()
		_game = Game.new(chick, SaveFile.new(GameFixture.save_path()), difficulty)
		Finale.prepare(_game.chick)
		_game.visit(&"web_meadow")
		var level := _game.level as WebLevel
		level.web_cuts = WebLevel.WEB_CUTS
		level.key_given = true
		level.song.verses = _game.map.songs.size()
		var row: Array = rows[difficulty].duplicate()
		for is_back: bool in [false, true]:
			if is_back:
				_remember([Finale.SEEN])
				row.reverse()
			var gate := _gate(&"meadow" if is_back else &"wolf_forest")
			_game.chick.position = Vector2(20.0 if is_back else 9.2, 0.1)
			for pad: int in row:
				var message := "%s, leknín %d" % [difficulty, pad]
				var there := Vector2(_game.map.pads[pad].x, _game.map.pads[pad].y)
				assert_vector(_next().place).override_failure_message(message).is_equal(there)
				assert_bool(level.song.is_solid(pad)).override_failure_message(message).is_true()
				_game.chick.position = there
			assert_vector(_next().place).is_equal(gate)


# --- za šera


## Z leknínu ani z druhé strany jezera se do hnízda pěšky nedojde, tam se radí příběh.
func test_nest_across_the_lake_is_no_bed() -> void:
	_game.visit(&"web_meadow")
	var level := _game.level as WebLevel
	level.nest_shown = true
	level.song.verses = _game.map.songs.size()
	_game.chick.position = Vector2(9.0, 0.1)
	assert_object(NextStep.bed(level, _game.chick)).is_not_null()
	var pad := _game.map.pads[level.song.crossing[0]]
	_game.chick.position = Vector2(pad.x, pad.y)
	assert_object(NextStep.bed(level, _game.chick)).is_null()
	_game.chick.position = Vector2(20.5, 0.1)
	assert_object(NextStep.bed(level, _game.chick)).is_null()


## Kdo se doma vzbudil a celý den nevyšel, tomu se spánek nenabízí a postel by mu nepomohla.
func test_chick_who_stayed_home_all_day_is_sent_out_even_at_dusk() -> void:
	_game.chick.position = GameFixture.nest(_game)
	_game._night.is_still_home = true
	_game.clock.time = DayClock.DUSK
	assert_vector(_advise()[-1]).is_not_equal(_game.map.nest())
	assert_str(String(_game.advice.step.kind)).is_equal("water")


func test_dusk_leads_to_bed_where_there_is_one() -> void:
	var home := NextStep.bed(_game.level, _game.chick)
	assert_vector(home.place).is_equal(_game.map.nest())
	assert_str(String(home.icon)).is_equal("sleep")
	_game.visit(&"web_meadow")
	assert_object(NextStep.bed(_game.level, _game.chick)).is_null()
	(_game.level as WebLevel).nest_shown = true
	var nest := NextStep.bed(_game.level, _game.chick)
	assert_vector(nest.place).is_equal(_game.map.places[WebLevel.BED])
	_game.visit(&"wolf_forest")
	assert_object(NextStep.bed(_game.level, _game.chick)).is_null()


## Spát se nemusí: kdo v noci neusne, toho rada vede příběhem, i když stojí vedle domečku.
func test_advice_for_a_rested_chick_is_the_story_even_at_night() -> void:
	_game.chick.position = Vector2(2, 0.5)
	for time: float in [DayClock.DUSK, DayClock.NIGHT]:
		_game.clock.time = time
		_game.chick.energy.value = 0.21
		assert_vector(_advise()[-1]).is_not_equal(_game.map.nest())
		assert_str(String(_game.advice.step.kind)).is_equal("water")


func test_advice_to_go_to_bed_ends_when_the_chick_eats() -> void:
	_game.chick.position = Vector2(2, 0.5)
	_game.clock.time = DayClock.DUSK
	_game.chick.energy.value = 0.19
	_advise()
	assert_str(String(_game.advice.step.kind)).is_equal("bed")
	_game.chick.energy.value = 0.8
	_game.tick(GameFixture.TICK)
	assert_object(_game.advice.step).is_null()


func test_advice_at_dusk_is_bed_and_the_squirrel_does_not_throw() -> void:
	var heard: Array[WorldEvent] = []
	_game.happened.connect(func(event: WorldEvent) -> void: heard.append(event))
	_game.chick.position = Vector2(2, 0.5)
	_game.clock.time = DayClock.DUSK
	_game.chick.energy.value = 0.19
	GameFixture.run(_game, 32.0)
	var shown: Array[WorldEvent] = heard.filter(
		func(event: WorldEvent) -> bool: return event.kind in [Advice.SHOWN, Advice.THROWN]
	)
	assert_int(shown.size()).is_equal(1)
	assert_str(String(shown[0].kind)).is_equal("way_shown")
	assert_vector(shown[0].target).is_equal(_game.map.nest())
	# Cesta vede dveřmi po rampě, ne přes zeď.
	assert_array(_game.advice.way).contains([_game.map.door])
