extends GdUnitTestSuite
## Medvědí les a průchod do něj ve skutečné scéně bez okna.

var _main: Main


func before_test() -> void:
	GameFixture.forget_save()
	Main.chosen = &"red"
	Main.difficulty = GameFixture.difficulty_of(Main.chosen)
	var scene: PackedScene = load("res://world/main.tscn")
	_main = auto_free(scene.instantiate())
	_main.save_path = SaveFile.NOWHERE
	_main.opens_with_hatching = false
	add_child(_main)
	GameFixture.keep_assets()
	_main.set_process(false)


func after() -> void:
	GameFixture.forget_save()


func _show(map: StringName) -> void:
	_main.game.visit(map)
	_main._show_map()
	_step()


func _step() -> void:
	_main.game.tick(GameFixture.TICK)
	_main._show_world(GameFixture.TICK)
	_main._show_ui()


func test_dark_trees_disappear_from_the_passage_when_the_wolf_is_free() -> void:
	_show(&"wolf_forest")
	assert_bool(_main._meadow._uncut.visible).is_true()
	assert_int(_main.game.map.gates[1].trees.size()).is_equal(21)
	_main.game.chick.remember(&"wolf_free")
	_step()
	assert_bool(_main._meadow._uncut.visible).is_false()
	assert_bool(_main._meadow._mown.visible).is_true()


func test_bear_sleeps_and_snores_louder_from_near() -> void:
	BearLevel.prepare(_main.game.chick)
	_show(&"bear_forest")
	var story := _main._story as BearStory
	assert_vector(story._bear.position).is_equal(Vector3(0, 0, -1.3))
	assert_str(String(story.bubbles()[0].icon)).is_equal("sleep")
	assert_float(story.loops()[&"snore"]).is_equal(0.0)
	_main.game.chick.position = Vector2(-4, 2.8)
	var quiet := story.loops()[&"snore"]
	_main.game.chick.position = Vector2(0, 1.0)
	assert_float(quiet).is_greater(0.0)
	assert_float(story.loops()[&"snore"]).is_greater(quiet)


func test_gloom_darkens_the_day_but_not_the_night() -> void:
	var light := _main._daylight
	light.refresh(0.0, 1.0)
	assert_bool(light._shade.visible).is_true()
	assert_float(light._shade.color.get_luminance()).is_between(0.5, 0.85)
	light.refresh(1.0, 1.0)
	assert_that(light._shade.color).is_equal(Daylight.tint(1.0))
	light.refresh(0.0)
	assert_bool(light._shade.visible).is_false()


func _open_bear_forest() -> BearStory:
	BearLevel.prepare(_main.game.chick)
	_show(&"bear_forest")
	return _main._story as BearStory


func _run(seconds: float) -> void:
	for _i in roundi(seconds / GameFixture.TICK):
		_step()


func test_silence_exclamation_mark_and_eye_warn_before_the_bear_wakes() -> void:
	var story := _open_bear_forest()
	var bear := (_main.game.level as BearLevel).bear
	_main.game._appear_at(Vector2(-4, 1.6))
	assert_array(story.loops().keys()).contains([&"snore"])
	bear._until_change = 0.0
	_step()
	assert_str(String(story.bubbles()[0].icon)).is_equal("alert")
	assert_dict(story.loops()).is_empty()
	_run(0.9)
	assert_str(String(story.bubbles()[0].icon)).is_equal("eye")
	assert_dict(story.loops()).is_empty()
	assert_str(String(story.mood())).is_equal("calm")
	assert_vector(story.glance()).is_equal(Vector2.ZERO)
	for _i in 15:
		_main.game.tick(GameFixture.TICK, Vector2.LEFT)
	_step()
	assert_str(String(bear.phase)).is_equal("roaring")
	assert_str(String(story.mood())).is_equal("danger")
	assert_str(String(_main._sounds._mood)).is_equal("danger")
	# Kamera se podívá k medvědovi, aby bylo vidět, kdo řve.
	assert_float(story.glance().normalized().dot(bear.offset().normalized())).is_greater(0.99)
	assert_float(story.glance().length()).is_between(1.0, 3.4)
	var chick := _main._chick.position
	for _i in 60:
		_main._show_world(GameFixture.TICK)
	assert_float(_main._camera._center.x - chick.x).is_greater(1.0)
	bear.settle()
	assert_vector(story.glance()).is_equal(Vector2.ZERO)
	assert_str(String(story.mood())).is_equal("calm")


func test_feather_hangs_on_the_thorns_until_the_chick_takes_it() -> void:
	var story := _open_bear_forest()
	assert_bool(story._feather.visible).is_true()
	_main.game._appear_at(_main.game.map.places[&"feather"] + Vector2(0, 1.5))
	_run(0.2)
	assert_object(story._feather).is_null()
	assert_array(_main._hud.things).contains([&"feather"])
	assert_bool(ResourceLoader.exists("res://assets/ui/feather.svg")).is_true()
	# Kdo ho má, tomu tam podruhé neroste.
	_show(&"wolf_forest")
	_show(&"bear_forest")
	assert_object((_main._story as BearStory)._feather).is_null()


func test_paw_falls_in_the_picture_when_it_hurts() -> void:
	var data := load(Bear.BEAR) as BearData
	assert_float(data.swipes_after).is_equal_approx(BearBody.HITS_AT, 0.001)


func test_feathers_stay_on_the_ground_only_after_the_last_heart() -> void:
	var story := _open_bear_forest()
	for stays: bool in [false, true]:
		var before := story.get_child_count()
		Feathers.fall(story, _main._chick, stays)
		assert_int(story.get_child_count() - before).is_equal(6)
		await get_tree().create_timer(2.5).timeout
		assert_int(story.get_child_count() - before).is_equal(6 if stays else 0)


func test_every_bear_event_has_its_sound() -> void:
	for kind: StringName in [
		BearLevel.FEATHER,
		&"bear_stirred",
		&"bear_roared",
		&"bear_stomped",
		&"bear_swung",
		&"clawed",
		&"bear_gave_up",
	]:
		assert_array(Sounds.EVENTS.keys()).contains([kind])
		var file: String = Sounds.EVENTS[kind][0]
		assert_bool(ResourceLoader.exists(Sounds.FOLDER + file)).is_true()


func test_chick_goes_on_tiptoe_near_the_sleeping_bear() -> void:
	_open_bear_forest()
	_main.game._appear_at(Vector2(-5, 1.6))
	for _i in 6:
		_main.game.tick(GameFixture.TICK, Vector2.LEFT)
	_main._show_world(GameFixture.TICK)
	assert_str(String(_main.game.chick.action())).is_equal("sneak")
	var sneaking := _main._chick._wanted_pose(0.3)
	assert_float(sneaking[&"perk"]).is_greater(0.2)
