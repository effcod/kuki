extends GdUnitTestSuite
## Vlk po otevření pasti uhne, aby obě kuřátka i předání píšťalky bylo vidět, ať hráč přišel
## odkudkoli. Měří se skutečný obrys postav z pohledu kamery.

const CHICKS: Array[StringName] = [&"red", &"rainbow"]
const TRAP := Vector2(3.2, -1.5)
## Odkud hráč k pasti přijde. Nahoře na obrazovce ho vlk zakrýval.
const SIDES: Array[Vector2] = [
	Vector2(0, -1),
	Vector2(-0.7, -0.7),
	Vector2(0.6, -0.8),
	Vector2(-1, -0.1),
	Vector2(1, 0.1),
	Vector2(0.1, 1)
]

var _main: Main
var _seen: Array[StringName] = []


func after_test() -> void:
	Main.chosen = &"red"


func after() -> void:
	GameFixture.forget_save()


func _open_trap(id: StringName, side: Vector2) -> void:
	GameFixture.forget_save()
	Main.chosen = id
	Main.difficulty = GameFixture.difficulty_of(id)
	var scene: PackedScene = load("res://world/main.tscn")
	_main = auto_free(scene.instantiate())
	_main.save_path = SaveFile.NOWHERE
	_main.opens_with_hatching = false
	add_child(_main)
	GameFixture.keep_assets()
	_main.set_process(false)
	var game := _main.game
	game.chick.deeds = [&"mouse_free", &"branch_cut", &"wolf_fed"]
	game.chick.things = [&"key"]
	game.visit(&"wolf_forest")
	_main._show_map()
	game._appear_at(TRAP + side * 3.0)
	GameFixture.run(game, 1.5, -side)
	_seen.clear()
	game.happened.connect(func(event: WorldEvent) -> void: _seen.append(event.kind))
	game.act()
	_play_until(&"trap_opened")
	# Větve odtahuje spec_080, tady se kuřátka přivítají hned u vlka.
	game.chick.remember(Friend.FREE)


func _play(seconds: float) -> void:
	for _i in roundi(seconds / GameFixture.TICK):
		_main.game.tick(GameFixture.TICK)
		_main._show_world(GameFixture.TICK)


func _play_until(event: StringName) -> void:
	for _i in 300:
		if _seen.has(event):
			return
		_play(GameFixture.TICK)
	fail("%s nepřišlo" % event)


func _assert_seen(when: String, with_friend: bool = true) -> void:
	var wolf := BodyShape.new(_main._company._wolf._body)
	var bodies: Array[ChickBody] = [_main._chick]
	if with_friend:
		bodies.append(_main._company._friend)
	for body in bodies:
		var shape := BodyShape.new(body)
		var hidden := shape.share_hidden_by(wolf, shape.bones, wolf.bones)
		var message := "%s: vlk zakrývá %d %% kuřátka" % [when, roundi(hidden * 100)]
		assert_float(hidden).override_failure_message(message).is_less(0.1)


func test_freed_wolf_hides_no_chick_wherever_the_player_came_from() -> void:
	for id in CHICKS:
		for side in SIDES:
			_open_trap(id, side)
			var who := "%s %s" % [id, side]
			assert_vector(_main.game.wolf.character.position).is_equal(TRAP)
			_play(0.5)
			_assert_seen(who + " po otevření", false)
			_play_until(&"friend_met")
			_assert_seen(who + " přivítání")
			_play(1.0)
			_assert_seen(who + " radost")
			while _main.game.wolf.phase == &"rejoicing":
				_play(GameFixture.TICK)
			_play(0.5)
			_assert_seen(who + " ukazuje píšťalku")
			_play_until(&"whistle_given")
			_assert_seen(who + " předání")
			_play(0.6)
			_assert_seen(who + " má píšťalku")
			_main.free()


## Uhýbá po svých, nikdy nepřeskočí.
func test_freed_wolf_runs_aside_and_never_jumps_there() -> void:
	_open_trap(&"red", Vector2(-1, -0.1))
	var wolf := _main.game.wolf.character
	var before := wolf.position
	for _i in 60:
		_play(GameFixture.TICK)
		assert_float(wolf.position.distance_to(before)).is_less(0.25)
		before = wolf.position
	assert_float(before.distance_to(TRAP)).is_greater(1.0)
	assert_str(String(wolf.action())).is_not_equal("run")


## Kdo si při radosti stoupne za vlka, tomu vlk uhne taky.
func test_wolf_makes_room_again_for_a_chick_that_walked_behind_him() -> void:
	_open_trap(&"red", Vector2(0.1, 1))
	_play_until(&"friend_met")
	_play(1.5)
	var game := _main.game
	game._walk._home_walk.stop()
	game.chick.position = game.wolf.character.position + Vector2(0, -1.3)
	_play(1.0)
	assert_bool(game.wolf._walk.is_in_way()).is_false()
	_play_until(&"whistle_given")
	_assert_seen("Předání")
