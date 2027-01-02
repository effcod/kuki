extends GdUnitTestSuite
## Spadlý oříšek jde nohou odkopnout (H317 a H318), za obě kuřátka.

const TICK := GameFixture.TICK
const CHICKS: Array[StringName] = [&"red", &"rainbow"]
## Volné místo před veverčiným stromem.
const LIES := Vector2(4.2, -1.4)

var _main: Main
var _acorns: Acorns


func after_test() -> void:
	Main._paused.clear()
	Main.chosen = &"red"
	GameFixture.forget_save()


func _open(id: StringName) -> void:
	GameFixture.forget_save()
	Main.chosen = id
	Main.difficulty = GameFixture.difficulty_of(id)
	_main = auto_free((load("res://world/main.tscn") as PackedScene).instantiate())
	_main.save_path = SaveFile.NOWHERE
	_main.opens_with_hatching = false
	_main.opens_menu = false
	add_child(_main)
	GameFixture.keep_assets()
	_main.set_process(false)
	_main.game.clock.day_seconds = 100000.0
	_acorns = (_main._story as MeadowStory)._acorns


## Shodí oříšek a počká, až dopadne.
func _drop() -> void:
	_main._story.react(WorldEvent.new(&"acorn_fell", LIES, 7.0))
	await await_millis(650)


func _step(seconds: float, way: Vector2 = Vector2.ZERO) -> void:
	for _i in roundi(seconds / TICK):
		_main.game.tick(TICK, way)
		_main._show_world(TICK)


func _lies_at() -> Vector2:
	return _acorns._place(_acorns._lying[-1])


func test_a_chick_that_walks_into_an_acorn_kicks_it_a_bit_away() -> void:
	for id in CHICKS:
		var way := Vector2.RIGHT if id == &"red" else Vector2.DOWN
		_open(id)
		var quest := _main.game.meadow.quest
		var stick := _main.game.meadow.stick.position
		await _drop()
		assert_vector(_lies_at()).is_equal_approx(LIES, Vector2(0.01, 0.01))
		_main.game.chick.position = LIES - way * 1.0
		_step(0.3, way)
		await await_millis(800)
		var rolled := _lies_at() - LIES
		assert_float(rolled.length()).override_failure_message("%s %s" % [way, rolled]).is_between(
			0.7, 1.45
		)
		assert_float(rolled.normalized().dot(way)).is_greater(0.2)
		# Zastavil se a zůstane ležet.
		var stopped := _lies_at()
		_step(0.5)
		await await_millis(100)
		assert_vector(_lies_at()).is_equal(stopped)
		# Úkoly o tom nevědí.
		assert_bool(quest.solved or quest.has_dropped).is_false()
		assert_vector(_main.game.meadow.stick.position).is_equal(stick)
		assert_str(String(_main.game.chick.carrying)).is_empty()


func test_a_standing_or_flying_chick_kicks_nothing() -> void:
	for id in CHICKS:
		_open(id)
		await _drop()
		_main.game.chick.position = LIES + Vector2(0.2, 0)
		_step(0.5)
		_main.game.chick.leap.start(false)
		_main.game.chick.walking = true
		_acorns.refresh(_main.game.chick)
		assert_array(_acorns._moving).is_empty()


## Ať leží kdekoli a kopne se odkudkoli, neskončí ve vodě, v překážce ani za okrajem louky.
func test_a_kicked_acorn_never_ends_in_water_or_in_something() -> void:
	_open(&"red")
	var map := _main.game.map
	var walls := _main.game.level.obstacles()
	var walkable := Walkable.new(map, false)
	var wrong := PackedStringArray()
	var rolled := 0
	for x in range(-17, 18):
		for y in range(-12, 13):
			var from := Vector2(x, y) * 0.83
			if not walkable.is_free(from, 0.2, walls):
				continue
			for i in 8:
				var to := _acorns._find_place(from, Vector2.from_angle(TAU * i / 8.0))
				rolled += int(to != from)
				var is_dry := map.water_distance(to) >= 0.15
				if not (is_dry and walkable.is_free(to, 0.19, walls)) or to.distance_to(from) > 1.5:
					wrong.append("%s až %s" % [from, to])
	assert_array(wrong).is_empty()
	assert_int(rolled).is_greater(2500)


## Odvalený kámen oříšek zastaví na novém místě. Přes důlek po něm se oříšek kutálí volně.
func test_acorns_know_where_the_rolled_rock_is() -> void:
	for id in CHICKS:
		_open(id)
		var rocks := _main.game.meadow.rocks
		var rock := rocks.rocks[2]
		var below := Vector2(0, rock.radius + 0.4)
		var hollow := _acorns._find_place(rock.position + below, Vector2.UP)
		assert_float(hollow.distance_to(rock.position)).is_greater(rock.radius)
		rocks._place(2, rock.rolls_to[1])
		hollow = _acorns._find_place(rock.position + below, Vector2.UP)
		assert_float(hollow.distance_to(rock.position)).is_less(rock.radius)
		var stopped := _acorns._find_place(rock.rolls_to[1] + below, Vector2.UP)
		assert_float(stopped.distance_to(rock.rolls_to[1])).is_greater(rock.radius)


## Žalud za vodu (075) leží a kutálí se stejně.
func test_an_acorn_for_water_can_be_kicked_too() -> void:
	_open(&"red")
	_main._story.react(WorldEvent.new(&"acorn_tossed", Vector2(6, -3), 9.0, LIES))
	await await_millis(1200)
	assert_vector(_lies_at()).is_equal_approx(LIES, Vector2(0.01, 0.01))
	_main.game.chick.position = LIES - Vector2.RIGHT
	_step(0.3, Vector2.RIGHT)
	await await_millis(800)
	assert_float(_lies_at().distance_to(LIES)).is_greater(0.7)
