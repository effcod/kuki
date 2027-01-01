extends GdUnitTestSuite
## Co se stane tomu, kdo radu doslova poslechne (docs/specs/045-advice.md): na konci stop má
## tlačítko, medvěd ho nehoní a obrázek v bublině mu nic nevezme.

const TICK := GameFixture.TICK
const LONGEST_WAIT := 35.0
const CHICKS: Array[StringName] = [&"red", &"rainbow"]
## Tolik před koncem stop se zastaví ten, kdo po nich jde.
const SHORT_OF := 0.3
## Za jak dlouho si hráč všimne, že stopy zmizely.
const REACTS := 0.4

var _game: Game
var _heard: Array[WorldEvent] = []


func after() -> void:
	GameFixture.forget_save()


func _open(chick: StringName, map: StringName = &"meadow") -> void:
	GameFixture.forget_save()
	_game = GameFixture.open(load("res://content/chicks/%s/chick.tres" % chick) as CharacterData)
	_game.clock.day_seconds = 1000000.0
	_heard.clear()
	_game.happened.connect(func(event: WorldEvent) -> void: _heard.append(event))
	GameFixture.go_out(_game)
	if map == &"bear_forest":
		BearLevel.prepare(_game.chick)
		_game.chick.remember(BearLevel.FEATHER)
	elif map != &"meadow":
		_game.chick.things.append(&"sickle")
	if map != &"meadow":
		_game.visit(map)


func _wait() -> void:
	for _i in roundi(LONGEST_WAIT / TICK):
		_game.tick(TICK)
		if _game.advice.step:
			return
	assert_object(_game.advice.step).is_not_null()


# --- tlačítko na konci cesty


## Ze všech míst mapy, po dvou metrech.
func test_way_ends_where_the_button_is_offered() -> void:
	_open(&"red")
	_try_from_everywhere(&"water")
	_game.chick.carrying = &"water"
	_try_from_everywhere(&"pour")
	_game.chick.carrying = &""
	_game.meadow.water.cups = WaterQuest.NEEDED
	_try_from_everywhere(&"stone")
	_game.meadow.stone_quest.tries = StoneQuest.NEEDED
	_game.meadow.quest.solve()
	_game.meadow.stump.is_open = true
	_game.meadow.stump.sickle_taken = true
	_game.chick.things.append(&"sickle")
	_try_from_everywhere(&"grass")
	_open(&"red", &"bear_forest")
	_try_from_everywhere(&"log")


func _try_from_everywhere(kind: StringName) -> void:
	var ways := AdviceWay.new()
	var walkable := Walkable.new(_game.map)
	var chick := _game.chick
	var radius := chick.data.radius
	var walls := _game.level.obstacles()
	var tried := 0
	var half := Vector2i(_game.map.half_size)
	for x in range(-half.x, half.x, 2):
		for y in range(-half.y, half.y, 2):
			var from := Vector2(x, y)
			if not walkable.is_free(from, radius, walls) or _game.map.is_on_home(from):
				continue
			tried += 1
			chick.position = from
			var step := NextStep.find(_game.level, chick, _game.wolf)
			assert_str(String(step.kind)).is_equal(String(kind))
			var way := ways.find(chick, step.place, _game.level)
			var last := way[-1].move_toward(way[-2], SHORT_OF)
			while not walkable.is_free(last, radius, walls) and last != way[-2]:
				last = last.move_toward(way[-2], 0.02)
			chick.position = last
			chick.facing = way[-2].direction_to(way[-1])
			var note := "%s z %s na %s" % [kind, from, last]
			assert_str(String(_game.main_action)).override_failure_message(note).is_equal(
				String(step.action)
			)
	assert_int(tried).is_greater(90)


# --- medvěd


## Jde po stopách, dokud je vidí. Když zmizí, zastaví se, a to je u medvěda správně.
func test_nobody_who_obeys_the_advice_is_chased_by_the_bear() -> void:
	for chick in CHICKS:
		var cut := 0
		for dice in 12:
			_open(chick, &"bear_forest")
			var bear := (_game.level as BearLevel).bear
			bear._random.seed = dice
			_game.chick.position = bear.character.position + Vector2(-5, 1.0 - 0.4 * (dice % 5))
			_wait()
			cut += _obey(8.0, bear)
			var note := "%s %d: medvěd %s" % [chick, dice, bear.phase]
			assert_bool(bear.is_lying()).override_failure_message(note).is_true()
		# Bez toho by test nic nezkusil.
		assert_int(cut).is_greater(3)


## Vrátí, jestli radu medvěd přerušil.
func _obey(patience: float, bear: Bear) -> int:
	var way := _game.advice.way
	var next := 1
	var sees := 0.0
	var is_cut := 0
	for _i in roundi(patience / TICK):
		if _game.advice.step:
			sees = REACTS
			assert_bool(_game.level.allows_advice).is_true()
			way = _game.advice.way
		else:
			sees -= TICK
			is_cut = 1
		var wanted := Vector2.ZERO
		if sees > 0.0 and next < way.size():
			wanted = _game.chick.position.direction_to(way[next])
			next += int(_game.chick.position.distance_to(way[next]) < 0.2)
		_game.tick(TICK, wanted)
		if not bear.is_lying():
			break
	return is_cut


## Přerušená rada přijde znovu, jakmile je klid, ale jen jednou. Potom se zase čeká 30 vteřin.
func test_advice_cut_by_the_bear_comes_back_once() -> void:
	_open(&"red", &"bear_forest")
	var bear := (_game.level as BearLevel).bear
	_game.chick.position = bear.character.position + Vector2(-5, 1)
	_wait()
	var before := _shown()
	for _i in 2:
		bear._enter(&"stirring")
		bear._until_change = 1.0
		_game.tick(TICK)
		assert_object(_game.advice.step).is_null()
		assert_bool(_game.chick.is_showing()).is_false()
		GameFixture.run(_game, 0.5)
		assert_int(_shown()).is_equal(before)
		bear.settle()
		GameFixture.run(_game, 2.0)
		before = mini(before + 1, 2)
		assert_int(_shown()).is_equal(before)


## Koho mezitím nebezpečí porazilo, ten začíná od začátku a hned po návratu mu nikdo neradí.
func test_advice_cut_before_a_defeat_does_not_come_back() -> void:
	_open(&"red", &"bear_forest")
	var bear := (_game.level as BearLevel).bear
	_game.chick.position = bear.character.position + Vector2(-5, 1)
	_wait()
	bear._enter(&"stirring")
	bear._until_change = 1.0
	_game.tick(TICK)
	assert_object(_game.advice.step).is_null()
	var before := _shown()
	_game.chick.deeds.erase(BearLevel.FEATHER)
	GameFixture.run(_game, 1.0)
	bear.settle()
	GameFixture.run(_game, 10.0)
	assert_int(_shown()).is_equal(before)


func _shown() -> int:
	return _heard.filter(func(event: WorldEvent) -> bool: return event.kind == Advice.SHOWN).size()


## Kdo zapíská u klády, kam ho rada poslala, a potom běží k úlu, kam ukáže vlk, úl shodí na první
## zavolání a medvěd mu nic neudělá.
func test_whistling_by_the_log_really_helps() -> void:
	for chick in CHICKS:
		for dice in 6:
			_open(chick, &"bear_forest")
			_game.chick.remember(FallenLog.TRIED)
			var level := _game.level as BearLevel
			level.bear._random.seed = dice
			_game.chick.position = _game.map.places[&"log"] + Vector2(-0.2, 1.05)
			var hearts := _game.chick.hearts.value
			_wait()
			assert_str(String(_game.advice.step.kind)).is_equal("call")
			assert_str(String(_game.advice.button(_game.context()))).is_equal("whistle")
			assert_str(String(_game.main_action)).is_equal("whistle")
			_game.whistle()
			var target := Vector2.INF
			for _i in roundi(40.0 / TICK):
				for event in _heard:
					if event.kind == &"bear_held":
						target = event.target
				var way := Vector2.ZERO
				if target.is_finite() and _game.chick.position.distance_to(target) > 1.0:
					way = _game.chick.position.direction_to(target)
				elif target.is_finite() and not _game.chick.leap.is_airborne():
					_game.jump()
				_game.tick(TICK, way)
				if not level.hive.is_there():
					break
			var note := "%s %d: úl %d" % [chick, dice, level.hive.hits]
			assert_bool(level.hive.is_there()).override_failure_message(note).is_false()
			assert_int(_game.chick.hearts.value).is_equal(hearts)


# --- obrázek v bublině


func test_small_noises_do_not_take_the_picture_away() -> void:
	for noise: StringName in [&"acorn_fell", &"mouse_squeaks", &"wolf_whimpered", &"place_shown"]:
		for chick in CHICKS:
			_open(chick)
			_wait()
			_game.chick.perceive(WorldEvent.new(noise, _game.chick.position, 9.0, Vector2.ZERO))
			assert_str(String(_game.chick.icon())).is_equal("drink")
			GameFixture.run(_game, Advice.SECONDS - 0.5)
			assert_str(String(_game.chick.icon())).is_equal("drink")


func test_danger_takes_the_picture_away() -> void:
	for noise: StringName in [&"bear_stirred", &"bear_woke", &"wolf_growled", &"spider_rushed"]:
		for chick in CHICKS:
			_open(chick)
			_wait()
			_game.chick.perceive(WorldEvent.new(noise, _game.chick.position, 9.0, Vector2.ZERO))
			assert_str(String(_game.chick.icon())).is_equal("alert")


# --- žába a myška


## Žába nerozsvítí jiný leknín, než na který rada vede: nejdřív dozpívá a potom počká.
func test_frog_is_quiet_while_the_advice_leads_to_a_pad() -> void:
	for chick in CHICKS:
		_open(chick, &"web_meadow")
		var level := _game.level as WebLevel
		level.web_cuts = WebLevel.WEB_CUTS
		level.key_given = true
		_game.chick.position = Vector2(8.6, 0.6)
		var sang := 0
		for _i in 3:
			_game.advice.forget()
			for _j in roundi(LONGEST_WAIT / TICK):
				_game.tick(TICK)
				sang += int(level.song.is_singing())
				if _game.advice.step:
					break
			assert_str(String(_game.advice.step.kind)).is_equal("song")
			for _j in roundi((Advice.LASTS - 0.1) / TICK):
				assert_bool(level.song.is_singing()).is_false()
				_game.tick(TICK)
		assert_int(sang).is_greater(30)


## Kruh nezůstane tam, odkud myška utekla.
func test_advice_ends_when_the_mouse_runs_away() -> void:
	_open(&"red", &"web_meadow")
	var level := _game.level as WebLevel
	level.web_cuts = WebLevel.WEB_CUTS
	level.mouse.position = _game.chick.position + Vector2(6, 0)
	_wait()
	assert_str(String(_game.advice.step.kind)).is_equal("mouse")
	level.mouse.position = _game.advice.step.place + Vector2(Advice.RAN_AWAY + 0.5, 0)
	GameFixture.run(_game, 1.0)
	assert_object(_game.advice.step).is_null()
