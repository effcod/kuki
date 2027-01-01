extends GdUnitTestSuite
## docs/specs/032: lucerna svítí jen za šera a v noci a z květin občas vyletí motýl.

const TICK := GameFixture.TICK
const CHICKS: Array[StringName] = [&"red", &"rainbow"]
const SCREEN := Vector2i(1280, 720)
const MEADOW := Vector2(-4, 1.2)

var _main: Main
var _game: Game


func after_test() -> void:
	Main.chosen = &"red"
	GameFixture.forget_save()


func _open(chick: StringName, map: StringName = &"meadow") -> void:
	GameFixture.forget_save()
	Main.chosen = chick
	Main.difficulty = GameFixture.difficulty_of(chick)
	var screen: SubViewport = auto_free(SubViewport.new())
	screen.size = SCREEN
	add_child(screen)
	_main = auto_free((load("res://world/main.tscn") as PackedScene).instantiate())
	_main.save_path = SaveFile.NOWHERE
	_main.opens_with_hatching = false
	_main.opens_menu = false
	screen.add_child(_main)
	_main.set_process(false)
	GameFixture.keep_assets()
	_game = _main.game
	if map != &"meadow":
		_game.visit(map)
		_main._show_map()
	else:
		_game.chick.position = MEADOW


## Zadavatel 30. 12. 2026: ve dne nesvítí, v noci ano. Strčení ani blízkost s tím nic nedělá.
func test_lantern_shines_only_when_it_gets_dark() -> void:
	for chick in CHICKS:
		_open(chick)
		assert_int(_main._meadow._lanterns.size()).is_greater(0)
		for lantern in _main._meadow._lanterns:
			_shine_at(0.5)
			assert_float(lantern.light()).is_equal(0.0)
			assert_bool(lantern._lit.visible or lantern._glow.visible).is_false()
			_game.chick.position = Vector2(lantern._lit.position.x, lantern._lit.position.z + 0.8)
			_game.act()
			_main._process(TICK)
			assert_float(lantern.light()).is_equal(0.0)
			_shine_at(DayClock.DUSK + (DayClock.NIGHT - DayClock.DUSK) * 0.5)
			var at_dusk := lantern.light()
			assert_float(at_dusk).is_between(0.05, 0.95)
			_shine_at(DayClock.NIGHT)
			assert_float(lantern.light()).is_equal(1.0)
			assert_bool(lantern._glow.visible).is_true()
			_shine_at(0.0)
			assert_float(lantern.light()).is_equal(0.0)


## V plné noci je kolem lucerny teplý kruh. Při líhnutí ani v závěru ne, tam svítí slaběji.
func test_circle_of_light_lies_round_the_lantern_only_at_night() -> void:
	for chick in CHICKS:
		_open(chick)
		var shade := _main._daylight._shade
		var lantern := _main._meadow._lanterns[0]
		_shine_at(0.3)
		_main._show_lights()
		assert_object(shade.material).is_same(_main._daylight._plain)
		_shine_at(DayClock.NIGHT)
		_main._show_lights()
		assert_object(shade.material).is_same(_main._daylight._with_lamp)
		var at: Vector2 = _main._daylight._with_lamp.get_shader_parameter(&"lamp")
		var expected := _main._camera.unproject_position(lantern.middle())
		assert_vector(at).is_equal_approx(expected, Vector2.ONE)
		lantern.shine(Main.HATCHING_LAMP)
		assert_float(lantern.light_around()).is_equal(0.0)


func _shine_at(time: float) -> void:
	_game.clock.time = time
	_main._show_world(TICK)


func test_butterfly_flies_out_of_flowers_the_chick_runs_through() -> void:
	for chick in CHICKS:
		_open(chick)
		var butterfly := (_main._story as MeadowStory)._butterfly
		assert_int(butterfly.flowers.size()).is_greater(5)
		_game.chick.position = butterfly.flowers[0]
		# Stojícímu kuřátku ani hned po příchodu nevyletí.
		_run_past(butterfly, false, 5.0)
		assert_bool(butterfly.visible).is_false()
		_run_past(butterfly, true, TICK * 2.0)
		assert_bool(butterfly.visible).is_true()
		var from := butterfly.position
		_run_past(butterfly, true, 2.0)
		assert_float(butterfly.position.y).is_greater(from.y + 0.4)
		_run_past(butterfly, true, 3.5)
		assert_bool(butterfly.visible).is_false()
		# Chvíli je klid a za šera už nelétá žádný.
		_run_past(butterfly, true, 8.0)
		assert_bool(butterfly.visible).is_false()
		_run_past(butterfly, true, 30.0, 0.6)
		assert_bool(butterfly.visible).is_false()


func _run_past(
	butterfly: MeadowButterfly, walks: bool, seconds: float, darkness: float = 0.0
) -> void:
	_game.chick.walking = walks
	for _i in ceili(seconds / TICK):
		butterfly.refresh(TICK, _game.chick, darkness)
