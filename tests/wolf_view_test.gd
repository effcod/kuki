extends GdUnitTestSuite
## Vlk v pasti ve skutečné scéně bez okna: past u tlapky, bublina, pírka, hozená ryba a zatmění.

var _main: Main


func before_test() -> void:
	GameFixture.forget_save()
	var scene: PackedScene = load("res://world/main.tscn")
	_main = auto_free(scene.instantiate())
	_main.save_path = GameFixture.save_path()
	_main.opens_with_hatching = false
	add_child(_main)
	GameFixture.keep_assets()
	_main.set_process(false)
	_main.game.visit(&"wolf_forest")
	_main._show_map()
	_step()


func after() -> void:
	GameFixture.forget_save()


func _step(seconds: float = GameFixture.TICK) -> void:
	for _i in roundi(seconds / GameFixture.TICK):
		_main.game.tick(GameFixture.TICK)
		_main._show_world(GameFixture.TICK)
	_main._show_ui()


func _view() -> TrappedWolfView:
	return (_main._story as ForestStory)._wolf


func _wolf() -> TrappedWolf:
	return (_main.game.level as ForestLevel).wolf


func _pictures(name: String) -> Array[Node]:
	return _view().get_children().filter(
		func(node: Node) -> bool:
			return node is Sprite3D and (node as Sprite3D).texture == Picture.texture(name)
	)


func test_paw_stays_between_the_jaws_whatever_the_wolf_does() -> void:
	var back := _pictures("scenery/trap_back")[0] as Sprite3D
	var front := _pictures("scenery/trap_front")[0] as Sprite3D
	assert_float(front.position.z - back.position.z).is_equal_approx(0.3, 0.001)
	for i in 8:
		_main.game.chick.hearts.refill()
		_main.game.chick.position = Vector2(3.2, -1.5) + Vector2.from_angle(TAU * i / 8.0) * 1.75
		for _tick in 60:
			_step()
			var paw := _view()._body.position + _view()._body.trap_place()
			var off := paw - back.position - Vector3(0, 0, 0.12)
			(
				assert_float(Vector2(off.x, off.z).length())
				. override_failure_message("Tlapka je %s vedle pasti, směr %d" % [off, i])
				. is_less(0.12)
			)
		_main.game.chick.position = Vector2(-10, 0)
		_step(1.5)


func test_trap_is_turned_the_way_the_wolf_looks() -> void:
	assert_bool((_pictures("scenery/trap_front")[0] as Sprite3D).flip_h).is_false()
	for jaw in TrappedWolfView.stand_trap(_view(), Vector3.ZERO, true):
		assert_bool(jaw.flip_h).is_true()


func test_teeth_snap_at_the_same_time_in_the_game_and_in_the_picture() -> void:
	assert_float(TrappedWolf.SNAPS_AFTER).is_equal(WolfBody.BITES_AT)


func test_head_rises_with_every_whine() -> void:
	_step(3.0)
	var resting := _view()._body.snout().y
	assert_float(_wolf()._until_whine).is_between(2.0, 4.0)
	_step(_wolf()._until_whine + 0.6)
	assert_float(_view()._body.snout().y).is_greater(resting + 0.2)


func test_bubble_says_what_the_wolf_wants() -> void:
	assert_str(String(_main._story.bubbles()[0].icon)).is_equal("fish")
	_main.game.chick.remember(&"trap_open")
	_step()
	assert_bool(_view().visible).is_false()
	assert_str(String(_main._story.bubbles()[0].icon)).is_empty()


func test_bite_throws_a_few_feathers_and_one_small_drop() -> void:
	var before := _view().find_children("*", "MeshInstance3D", false, false).size()
	_main.game.chick.position = Vector2(1.5, -1.5)
	_step(0.4)
	assert_int(_pictures("scenery/feather").size()).is_equal(6)
	var after_bite := _view().find_children("*", "MeshInstance3D", false, false).size()
	assert_int(after_bite - before).is_equal(1)
	assert_int((_main.get_node("Ui/Hud") as Hud).hearts).is_equal(2)


func test_thrown_fish_is_seen_flying_and_then_in_the_mouth() -> void:
	_main.game.chick.things.append(&"fish")
	_main.game.chick.position = Vector2(-1.0, -1.5)
	_step()
	assert_bool(_main._chick._fish.visible).is_true()
	assert_str(String(_main._controls.action_icon)).is_equal("fish")
	_main.game.act()
	_step(0.55)
	assert_int(_pictures("scenery/fish").size()).is_equal(1)
	assert_bool(_main._chick._fish.visible).is_false()
	assert_bool(_view()._body._fish.visible).is_false()
	_step(0.7)
	assert_bool(_view()._body._fish.visible).is_true()
	_step(3.0)
	assert_bool(_view()._body._fish.visible).is_false()
	assert_str(String(_main._story.bubbles()[0].icon)).is_equal("key")
