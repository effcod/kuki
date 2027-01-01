class_name TapWalkSuite
extends GdUnitTestSuite
## Společná příprava sad spec_049_*: hra bez obrazu, ťuknutí a čekání, až kuřátko dojde.

const LONG := 40.0

var _game: Game


func before_test() -> void:
	_open(&"meadow")


func _open(map: StringName, chick: StringName = &"rainbow") -> void:
	GameFixture.forget_save()
	_game = GameFixture.open(load("res://content/chicks/%s/chick.tres" % chick) as CharacterData)
	_game.clock.day_seconds = 100000.0
	if map != &"meadow":
		_game.visit(map)
	GameFixture.run(_game, 0.1)


func _go(to: Vector2) -> void:
	assert_bool(_game.go(TapGoal.new(to))).is_true()
	assert_bool(_game.is_going).is_true()


## Jde, dokud nedojde. Vrátí, jak blízko přitom byl k danému místu.
func _arrive(watched: Vector2 = Vector2.ZERO) -> float:
	var nearest := INF
	for _i in roundi(LONG / GameFixture.TICK):
		if not _game.is_going:
			return nearest
		_game.tick(GameFixture.TICK)
		nearest = minf(nearest, _game.chick.position.distance_to(watched))
	fail("Ani za %d s nedošlo" % LONG)
	return nearest


func _stands_still() -> bool:
	var before := _game.chick.position
	GameFixture.run(_game, 1.0)
	return _game.chick.position == before and not _game.chick.walking


func _bear() -> Bear:
	var bear := (_game.level as BearLevel).bear
	bear._until_change = 1000.0
	return bear
