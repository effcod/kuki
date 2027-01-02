extends "res://tests/reunion_suite.gd"
## Přeskočení přivítání (docs/specs/077-skip-the-reunion.md), bez obrazu a za obě kuřátka: ať hráč
## stiskne kdykoli, skončí přesně tam, kam by došel, kdyby se díval.

## Odkdy tlačítko reaguje, i s rezervou na zaokrouhlení.
const REACTS := Tuning.SKIPS_AFTER + TICK


## Kuřátko je u úlu, má pírko, chybí mu srdíčka a v křídle drží píšťalku. Náhoda je vždy stejná.
func _begin(id: StringName, has_wolf: bool = true) -> void:
	_open(id, BY_LOG, has_wolf)
	SameDice.new(_game)
	_game.chick.hearts.value = 1
	_game.chick.energy.value = 0.3
	_game.hold(&"whistle")
	_push_the_log()


func _saved() -> String:
	return FileAccess.get_file_as_string(GameFixture.save_path())


## Kde kdo je a co dělá, věci, skutky a srdíčka. K tomu celá uložená hra.
func _state() -> String:
	var lines := PackedStringArray([_saved(), _game.map.resource_path])
	for who: Character in [
		_game.chick, _game.friend.chick, _game.wolf.character, _game.meadow.mother.character
	]:
		var body := [who.position, who.facing, who.action(), who.walking, who.carrying, who.wish]
		lines.append("%s" % [body + [who.in_wing, who.leap.is_airborne()]])
	var chick := _game.chick
	lines.append("%s %s" % [chick.things, chick.deeds])
	lines.append("%s %s" % [chick.hearts.value, chick.hearts.most])
	lines.append("%s %s %s" % [chick.energy.value, _game.clock.day, _game.clock.time])
	lines.append("%s %s %s" % [_game.wolf.phase, _game.friend.is_out(), _level.trunk.offset()])
	lines.append("%s" % [_level.reunion.mother.position])
	return "\n".join(lines)


## Přivítání bez zásahu a závěr až k prvnímu večeru u domečku.
func _watch_all() -> void:
	_finish()
	_wait_until(func() -> bool: return _game.finale != null and _game.finale.is_at_home())


func _check_evening(expected: String, when: String) -> void:
	assert_bool(_reunion.is_over()).override_failure_message(when).is_true()
	assert_object(_game.finale).override_failure_message(when).is_not_null()
	assert_str(String(_game.finale.step())).override_failure_message(when).is_equal("evening")
	assert_str(_state()).override_failure_message(when + "\n" + _state()).is_equal(expected)


## Okamžiky, ve kterých se přeskakuje: začátek, prostředek a poslední snímek každého kroku.
## První vteřina chybí, tehdy tlačítko nereaguje.
func _moments(id: StringName, has_wolf: bool) -> Array[int]:
	_begin(id, has_wolf)
	var starts: Array[int] = [0]
	var step := _reunion.step()
	var ticks := 0
	while _reunion.is_on():
		_game.tick(TICK)
		ticks += 1
		if _reunion.step() != step:
			step = _reunion.step()
			starts.append(ticks)
	assert_int(starts.size()).is_equal(Reunion.STEPS.size() + 1)
	var moments: Array[int] = []
	for i in starts.size() - 1:
		for at: int in [starts[i], (starts[i] + starts[i + 1]) / 2, starts[i + 1] - 1]:
			if at * TICK >= REACTS and not moments.has(at):
				moments.append(at)
	return moments


func test_skipping_any_moment_ends_exactly_like_watching() -> void:
	for id in CHICKS:
		for has_wolf: bool in [true, false]:
			_check_skips(id, has_wolf)


func _check_skips(id: StringName, has_wolf: bool) -> void:
	_begin(id, has_wolf)
	_watch_all()
	var watched := _state()
	assert_bool(_game.chick.deeds.has(BearLevel.MOTHER)).is_true()
	assert_int(_game.chick.hearts.value).is_equal(4)
	assert_array(_game.chick.things).not_contains([Reunion.FEATHER])
	var skipped: Array[StringName] = []
	for at in _moments(id, has_wolf):
		_begin(id, has_wolf)
		for _i in at:
			_game.tick(TICK)
		var step := _reunion.step()
		if not skipped.has(step):
			skipped.append(step)
		_game.skip()
		_check_evening(watched, "%s, vlk %s, krok %s, snímek %d" % [id, has_wolf, step, at])
	# Každý krok se opravdu zkusil. První skončí dřív, než tlačítko začne reagovat.
	assert_int(skipped.size()).is_equal(Reunion.STEPS.size() - 1)
	assert_array(skipped).not_contains([&"gather"])


## Co se při přeskočení odehrálo, není slyšet ani vidět. Jen závěr už začal.
func test_nothing_is_heard_from_the_skipped_part() -> void:
	for id in CHICKS:
		_begin(id)
		_wait_for(&"hush")
		_seen.clear()
		_game.skip()
		assert_array(_seen).is_equal([&"mother_happy"])


func test_first_second_and_a_double_press_skip_nothing_more() -> void:
	for id in CHICKS:
		_begin(id)
		# Ťuká od začátku bez přestání, platí až první stisk po vteřině.
		var waited := 0.0
		while _reunion.is_on():
			_game.skip()
			if _reunion.is_on():
				_game.tick(TICK)
				waited += TICK
		assert_float(waited).is_between(Tuning.SKIPS_AFTER - 0.001, REACTS + 0.001)
		# Kdo ťuká dál, závěr první vteřinu nepřeskočí, potom ano.
		waited = 0.0
		while _game.finale and waited < 5.0:
			_game.skip()
			_game.tick(TICK)
			waited += TICK
		assert_float(waited).is_between(Tuning.SKIPS_AFTER, REACTS + TICK)
		assert_bool(_game.chick.deeds.has(Finale.SEEN)).is_true()


## Stisk přijde až ve chvíli, kdy přivítání samo skončilo. Patřil jemu, závěr se hraje.
func test_press_just_after_the_end_does_not_skip_the_finale() -> void:
	for id in CHICKS:
		_begin(id)
		_finish()
		_game.skip()
		for _i in 5:
			_game.tick(TICK)
			_game.skip()
		assert_object(_game.finale).is_not_null()
		assert_bool(_game.finale.is_over()).is_false()


## Hra zavřená hned po stisku, ještě ve tmě, začne závěrem a nic z přivítání nechybí.
func test_game_closed_right_after_the_skip_loses_nothing() -> void:
	for id in CHICKS:
		_begin(id)
		_wait_for(&"hush")
		_game.skip()
		_game = GameFixture.open(_data(id))
		assert_str(String(_game.finale.step())).is_equal("evening")
		assert_int(_game.chick.hearts.value).is_equal(4)
		assert_int(_game.chick.hearts.most).is_equal(4)
		assert_array(_game.chick.things).not_contains([Reunion.FEATHER])
		_game.skip()
		_game.tick(TICK)
		assert_object(_game.finale).is_null()
		_come()
		assert_bool(_level.trunk.is_there()).is_false()
		assert_bool(_level.is_bear_gone()).is_true()
