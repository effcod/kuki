extends GdUnitTestSuite
## Druhé kuřátko a medvěd, kterého drží vlk. Hráč se kolem něj protáhne, druhé kuřátko ne.

const TICK := GameFixture.TICK
const DEN := Vector2(0, -1.3)

var _game: Game
var _bear: Bear


func before_test() -> void:
	GameFixture.forget_save()
	var juli: ChickData = load("res://content/chicks/red/chick.tres")
	_game = Game.new(juli, SaveFile.new(GameFixture.save_path()))
	_game.clock.day_seconds = 1000000.0
	BearLevel.prepare(_game.chick)
	_game.chick.remember(BearLevel.FEATHER)
	_game.visit(&"bear_forest")
	_bear = (_game.level as BearLevel).bear


func after() -> void:
	GameFixture.forget_save()


func _place(at: Vector2) -> void:
	_game.chick.brain.stop()
	_game.chick.leap.land()
	_game.chick.hearts.refill()
	_game.chick.energy.value = 1.0
	_game._appear_at(at)


## Hráč se protáhne těsně kolem medvěda, kterého drží vlk. Druhé kuřátko tam za ním nesmí:
## počká opodál, nikam nepřeskočí, a když hráč odejde, zase ho dojde.
func test_friend_waits_away_from_the_held_bear() -> void:
	var friend := _game.friend.chick
	for i in 16:
		# Obejde kus kruhu kolem medvěda a pak jde rovně těsně kolem něj na druhou stranu.
		var side := Vector2.from_angle(TAU * i / 8.0)
		var turn := 1.0 if i < 8 else -1.0
		_bear.settle()
		_game.wolf._vanish()
		_place(DEN + side * 5.0)
		_game.whistle()
		GameFixture.run(_game, 6.0)
		var goals: Array[Vector2] = [side * 3.0]
		for part: float in [0.5, 1.0, 1.5]:
			goals.append(side.rotated(turn * part) * 3.0)
		goals.append(side.rotated(turn * 2.8) * 0.9)
		goals.append(side.rotated(turn * 2.8) * 4.0)
		for goal in goals:
			for _step in roundi(1.2 / TICK):
				var before := friend.position
				var way := DEN + goal - _game.chick.position
				_game.tick(TICK, way.limit_length(1.0) if way.length() > 0.1 else Vector2.ZERO)
				var message := "%d %s %s" % [i, goal, friend.position]
				var far := friend.position.distance_to(_bear.character.position)
				assert_float(far).override_failure_message(message).is_greater(1.3)
				var step := friend.position.distance_to(before)
				assert_float(step).override_failure_message(message).is_less(0.6)
		assert_str(String(_bear.phase)).is_equal("held")
		GameFixture.run(_game, 1.0)
		assert_float(friend.position.distance_to(_game.chick.position)).is_less(3.0)


## Hráč se zastaví přímo u medvěda, kterého drží vlk. Druhé kuřátko k němu nepřeskočí,
## ani když se tam má rovnou objevit.
func test_friend_does_not_jump_to_the_held_bear() -> void:
	var friend := _game.friend.chick
	_place(DEN + Vector2(5.0, 1.0))
	_game.whistle()
	GameFixture.run(_game, 6.0)
	assert_str(String(_bear.phase)).is_equal("held")
	_place(Vector2(1.93, -0.4))
	friend.position = Vector2(2.28, -2.95)
	_game.friend.resume()
	for _step in roundi(3.0 / TICK):
		var before := friend.position
		var way := Vector2(-0.29, -0.65) - _game.chick.position
		_game.tick(TICK, way.limit_length(1.0) if way.length() > 0.1 else Vector2.ZERO)
		assert_float(friend.position.distance_to(before)).is_less(0.6)
	# Ani když se k němu delší dobu nemůže dostat.
	var waits_at := friend.position
	_game.friend._stuck = Friend.STUCK_AFTER
	friend.walking = false
	_game.friend._mind_being_stuck(TICK)
	assert_vector(friend.position).is_equal(waits_at)
	_game.friend.arrive()
	assert_float(friend.position.distance_to(_bear.character.position)).is_greater(2.0)
	assert_float(friend.position.distance_to(_game.chick.position)).is_less(3.0)
