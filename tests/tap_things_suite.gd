class_name TapThingsSuite
extends GdUnitTestSuite
## Společná příprava sad spec_050_*: ťuknutí na věc bez obrazu, jen přes Game.

const TICK := GameFixture.TICK

var _game: Game
var _seen: Array[StringName] = []
## Co kuřátko začalo dělat, v pořadí.
var _done: Array[StringName] = []


## Hra bez líhnutí, ve které se nestmívá a kuřátko má pořád sílu.
func _open(map: StringName, who: CharacterData = GameFixture.chick()) -> void:
	GameFixture.forget_save()
	_game = GameFixture.open(who)
	_game.clock.day_seconds = 100000.0
	if map != &"meadow":
		_game.visit(map)
	_seen.clear()
	_done.clear()
	_game.happened.connect(func(event: WorldEvent) -> void: _seen.append(event.kind))


func _chick() -> Character:
	return _game.chick


func _run(seconds: float) -> void:
	for _i in ceili(seconds / TICK):
		_game.tick(TICK)
		var doing := _chick().brain.current
		var kind := doing.kind if doing else &""
		if not kind.is_empty() and (_done.is_empty() or _done[-1] != kind):
			_done.append(kind)


## Věc, která na mapě je. Když jich je víc, ta nejblíž místu by.
func _thing(what: StringName, by: Vector2 = Vector2.INF) -> TapGoal:
	var best: TapGoal = null
	for goal in _game.tap_things:
		if goal.what != what:
			continue
		if best == null or goal.seen_at().distance_to(by) < best.seen_at().distance_to(by):
			best = goal
	if best:
		best.settle()
	return best


func _tap(what: StringName, by: Vector2 = Vector2.INF) -> TapGoal:
	var goal := _thing(what, by)
	assert_object(goal).override_failure_message("Věc „%s“ na mapě není" % what).is_not_null()
	_game.go(goal)
	return goal


## Jde, dokud nedojde a nedodělá, co začalo.
func _arrive(seconds: float = 25.0) -> void:
	var left := seconds
	while left > 0.0 and (_game.is_going or _chick().brain.is_holding()):
		_run(TICK)
		left -= TICK


## Volná místa kolem bodu, ze kterých se k věci jde.
func _starts(around: Vector2, away: float, count: int = 6) -> Array[Vector2]:
	var walkable := Walkable.new(_game.map)
	var starts: Array[Vector2] = []
	for i in count:
		var place := around + Vector2.from_angle(TAU * i / count + 0.3) * away
		var is_dry := _game.map.is_dry(place, 0.42)
		if is_dry and walkable.is_free(place, 0.42, _game.level.obstacles()):
			starts.append(place)
	return starts
