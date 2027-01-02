extends GdUnitTestSuite
## Rada skončí, jakmile už neplatí: přiběhl vlk, žába po chybě zpívá znovu
## (docs/specs/045-advice.md).

const TICK := GameFixture.TICK
const CHICKS: Array[StringName] = [&"red", &"rainbow"]

var _game: Game


func after() -> void:
	GameFixture.forget_save()


func _open(chick: StringName, map: StringName) -> void:
	GameFixture.forget_save()
	_game = GameFixture.open(load("res://content/chicks/%s/chick.tres" % chick) as CharacterData)
	_game.clock.day_seconds = 1000000.0
	BearLevel.prepare(_game.chick)
	_game.visit(map)


func _wait_for_advice(kind: String) -> void:
	for _i in roundi(35.0 / TICK):
		_game.chick.energy.value = Energy.FULL
		_game.tick(TICK)
		if _game.advice.step:
			break
	assert_object(_game.advice.step).is_not_null()
	assert_str(String(_game.advice.step.kind)).is_equal(kind)


## Po špatném skoku žába zpívá a svítí. Stopa by přitom ukazovala na jiný leknín.
func test_wrong_pad_ends_the_advice_before_the_frog_sings() -> void:
	for id in CHICKS:
		_open(id, &"web_meadow")
		var level := _game.level as WebLevel
		level.web_cuts = WebLevel.WEB_CUTS
		level.key_given = true
		var song := level.song
		for i: int in [0, 1]:
			song.land(_pad(_game.map.songs[0][i]))
		_game.chick.position = _pad(_game.map.songs[0][1])
		_wait_for_advice("song")
		var wrong := 0
		while song.is_solid(wrong) or wrong == song.next_pad():
			wrong += 1
		for event in song.land(_pad(wrong)):
			_game._announce(event)
		assert_object(_game.advice.step).is_null()
		var has_sung := false
		for _i in roundi(4.0 / TICK):
			_game.tick(TICK)
			has_sung = has_sung or song.is_singing()
			assert_object(_game.advice.step).is_null()
		assert_bool(has_sung).is_true()


## Kdo hned po přechodu odejde na úvodní obrazovku a vrátí se, nesmí vidět stopy ze staré mapy.
func test_advice_does_not_go_to_another_map() -> void:
	_open(&"red", &"bear_forest")
	_wait_for_advice("log")
	_game.visit(&"wolf_forest")
	assert_object(_game.advice.step).is_null()


func _pad(index: int) -> Vector2:
	return Vector2(_game.map.pads[index].x, _game.map.pads[index].y)
