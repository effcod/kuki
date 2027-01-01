extends GdUnitTestSuite
## Úvodní obrazovka na louce u domečku (H367 až H372): louka nic nezakryje a nezůstane po sobě,
## a klepnutí na otázku nepropadne na kuřátko, které stojí pod ní.

## Počítač, telefon a tablet.
const SCREENS: Array[Vector2i] = [Vector2i(1280, 720), Vector2i(1600, 720), Vector2i(1280, 960)]


func after_test() -> void:
	GameFixture.forget_everything()


func _open(size: Vector2i = SCREENS[0]) -> Choose:
	var screen: SubViewport = auto_free(SubViewport.new())
	screen.size = size
	add_child(screen)
	var choose: Choose = auto_free((load("res://world/choose.tscn") as PackedScene).instantiate())
	choose.opens_game = false
	screen.add_child(choose)
	choose.set_process(false)
	GameFixture.keep_assets()
	return choose


func _tap(choose: Choose, at: Vector2) -> void:
	var event := InputEventScreenTouch.new()
	event.position = at
	event.pressed = true
	choose.get_viewport().push_input(event, true)


func _wait(choose: Choose) -> void:
	choose._panel._process(ChoicePanel.DEAF_FOR + 0.01)


## Kuřátka stojí celá mezi nadpisem a jmény a před nimi nic neroste.
func test_nothing_covers_the_chicks_on_the_meadow() -> void:
	for size in SCREENS:
		var choose := _open(size)
		for chick in Choose.PLACES:
			var feet := choose._camera.unproject_position(Choose.PLACES[chick])
			var head := choose._camera.unproject_position(Choose.PLACES[chick] + Vector3(0, 1.3, 0))
			assert_float(head.y).is_greater(Choose.TITLE_TOP + 124.0 * Choose.TITLE_SIZE)
			assert_float(feet.y).is_less(choose.name_area(chick).get_center().y)
			var at := Choose.SPOT + Vector2(Choose.PLACES[chick].x, 0)
			for picture in choose._meadow._plants.crowds:
				for plant in choose._meadow._plants.crowds[picture]:
					var away := Vector2(plant.x, plant.y) - at
					var is_before := away.y > 0.0 and away.y < 1.0
					var what := "%s před %s: %s" % [picture, chick, away]
					(
						assert_bool(is_before and absf(away.x) < 0.5 + absf(plant.z) / 2.0)
						. override_failure_message(what)
						. is_false()
					)


## Motýlci a pyl na úvodu žijí, ale před kuřátka nevletí.
func test_small_butterflies_fly_and_stay_behind_the_chicks() -> void:
	var choose := _open()
	choose._process(GameFixture.TICK)
	var life := choose._meadow.wildlife
	var from := life._butterflies[0].position
	choose._process(GameFixture.TICK)
	assert_vector(life._butterflies[0].position).is_not_equal(from)
	for _i in 6000:
		life.refresh(0.05, Choose.SPOT, 0.0)
		for butterfly in life._butterflies:
			var at := butterfly.global_position
			if at.z < 0.0:
				continue
			var on := choose._camera.unproject_position(at)
			for chick in Choose.PLACES:
				assert_float(on.distance_to(choose.center_of(chick))).is_greater(100.0)


## Po návratu ze hry se staví nová louka, stará nesmí zůstat v paměti.
func test_meadow_goes_away_with_the_screen() -> void:
	var choose := _open()
	var meadow: WeakRef = weakref(choose._meadow)
	assert_object(meadow.get_ref()).is_not_null()
	choose.free()
	assert_object(meadow.get_ref()).is_null()


## Dvojí „Ano“ nebo „Ne“ jen odpoví. Dřív druhé klepnutí spustilo hru kuřátka pod tlačítkem.
func test_second_tap_on_an_answer_never_starts_a_game() -> void:
	for size in SCREENS:
		var choose := _open(size)
		for chick in Choose.PLACES:
			for answer in Choose.SURE.size():
				for other in Choose.PLACES:
					choose._games[other] = &"easy"
				_tap(choose, choose.again_center(chick))
				_wait(choose)
				var button := choose._panel.button_place(answer)
				for _i in 3:
					_tap(choose, button)
				assert_bool(choose._panel.visible).is_false()
				assert_bool(choose.has_game(chick)).is_equal(answer != Choose.YES)
				assert_str(String(choose.chosen)).is_empty()
				_wait(choose)
		# Za chvíli už obrazovka zase poslouchá.
		choose._games[&"red"] = &"easy"
		_tap(choose, choose.center_of(&"red"))
		assert_str(String(choose.chosen)).is_equal("red")


## Klepat pořád na totéž místo hru nesmaže, ať dítě začalo kdekoli na obrazovce u kuřátka.
func test_tapping_one_place_never_erases_a_game() -> void:
	for size in SCREENS:
		var choose := _open(size)
		for chick in Choose.PLACES:
			choose._games[chick] = &"easy"
		for chick in Choose.PLACES:
			for _i in 6:
				_tap(choose, choose.again_center(chick))
				_wait(choose)
			assert_bool(choose.has_game(chick)).is_true()
			assert_str(String(choose.chosen)).is_empty()
			choose._panel.cancel()
			_wait(choose)
