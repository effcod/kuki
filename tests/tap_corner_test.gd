extends GdUnitTestSuite
## Kam kuřátko dojde, odtamtud ho dostane pryč i ten, kdo jen ťuká (049).

const TICK := GameFixture.TICK
## Kouty za křovím a za trním v medvědím lese. Vede do nich jen škvíra, o které síť cest neví,
## u posledního jen 4 cm široká a přes další kout. Vedle každého je, kam hráč ťukne.
const POCKETS: Dictionary[Vector2, Vector2] = {
	Vector2(-1.155, 12.58): Vector2(-5.1, 12.0),
	Vector2(20.31, 4.04): Vector2(17.5, 1.2),
	Vector2(-13.31, -6.64): Vector2(-13.3, -2.6),
	Vector2(3.6, -9.46): Vector2(3.6, -5.5),
	Vector2(-16.1, -7.65): Vector2(-15.0, -4.0),
}
const HOME_CORNER := Vector2(-10.9851, -6.183977)

var _game: Game


func before_test() -> void:
	_game = GameFixture.new_game()
	_game.clock.day_seconds = 1000000.0
	GameFixture.go_out(_game)


func after() -> void:
	GameFixture.forget_save()


func _tap(from: Vector2, to: Vector2) -> void:
	_game._walk.put(from)
	assert_bool(_game.go(TapGoal.new(to))).is_true()
	for _i in roundi(20.0 / TICK):
		_game.tick(TICK)
		if not _game.is_going:
			return


func test_one_tap_leads_out_of_every_pocket_in_the_bear_forest() -> void:
	BearLevel.prepare(_game.chick)
	_game.visit(&"bear_forest")
	var walkable := Walkable.new(_game.map)
	for from in POCKETS:
		var message := str(from)
		var is_free := walkable.is_free(from, _game.chick.data.radius, _game.level.obstacles())
		assert_bool(is_free).override_failure_message(message).is_true()
		_tap(from, POCKETS[from])
		var gap := _game.chick.position.distance_to(POCKETS[from])
		assert_float(gap).override_failure_message(message).is_less(0.3)


func test_one_tap_leads_out_of_the_corner_by_the_nest() -> void:
	for to: Vector2 in [_game.map.door + Vector2(1, 1), Vector2(-3.2, -9.4), Vector2(-13.7, -3.4)]:
		_tap(HOME_CORNER, to)
		assert_float(_game.chick.position.distance_to(to)).is_less(0.3)
