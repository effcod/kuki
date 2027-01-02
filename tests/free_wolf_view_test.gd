extends GdUnitTestSuite
## Volný vlk ve skutečné scéně bez okna: otevřená past, tělo, bublina, píšťalka a okraj obrazu.

const WOLF := Vector2(3.2, -1.5)
## Nejširší telefon, se kterým hra počítá.
const WIDEST := 20.0 / 9.0

var _main: Main


func before_test() -> void:
	GameFixture.forget_save()
	var scene: PackedScene = load("res://world/main.tscn")
	_main = auto_free(scene.instantiate())
	_main.save_path = SaveFile.NOWHERE
	_main.opens_with_hatching = false
	add_child(_main)
	GameFixture.keep_assets()
	_main.set_process(false)


func after() -> void:
	GameFixture.forget_save()


func _step(seconds: float = GameFixture.TICK) -> void:
	for _i in roundi(seconds / GameFixture.TICK):
		_main.game.tick(GameFixture.TICK)
		_main._show_world(GameFixture.TICK)
	_main._show_ui()


func _open_trap() -> void:
	_main.game.chick.deeds = [&"mouse_free", &"branch_cut", &"wolf_fed"]
	_main.game.chick.things = [&"key"]
	_main.game.visit(&"wolf_forest")
	_main._show_map()
	_main.game.chick.position = WOLF + Vector2(-1.6, 0.6)
	_step()
	assert_str(String(_main._controls.action_icon)).is_equal("key")
	_main.game.act()
	_step(0.5)
	assert_bool(_main._chick._key.visible).is_true()
	assert_bool(_open_trap_picture().visible).is_false()
	while not _story()._level.is_trap_open():
		_step()


func _wait_for_phase(phase: StringName) -> void:
	for _i in 600:
		if _main.game.wolf.phase == phase:
			return
		_step()
	fail("Vlk se nedostal do stavu %s" % phase)


func _story() -> ForestStory:
	return _main._story as ForestStory


func _open_trap_picture() -> Sprite3D:
	return _story()._open_trap


func _view() -> FreeWolfView:
	return _main._company._wolf


func test_only_one_wolf_is_seen_and_the_open_trap_stays() -> void:
	_open_trap()
	assert_bool(_view().visible).is_true()
	assert_bool(_story()._wolf.visible).is_false()
	assert_bool(_open_trap_picture().visible).is_true()
	var paw := _view()._body.position + _view()._body.trap_place()
	assert_float(Vector2(paw.x, paw.z).distance_to(_story()._wolf.trap_at)).is_less(0.3)
	assert_bool(_view()._body.is_trapped).is_false()
	_wait_for_phase(&"away")
	_step()
	assert_bool(_view().visible).is_false()
	assert_bool(_open_trap_picture().visible).is_true()


func test_wolf_shows_the_whistle_and_drops_it_when_the_body_does() -> void:
	assert_float(FreeWolf.GIVES_AFTER).is_equal(WolfBody.GIVES_AT)
	_open_trap()
	_wait_for_phase(&"giving")
	_step(0.2)
	assert_bool(_view()._body._whistle.visible).is_true()
	assert_str(String(_main._company.bubbles()[1].icon)).is_equal("whistle")
	assert_bool(_main._controls.things.has(&"whistle")).is_false()
	while not _main.game.chick.things.has(&"whistle"):
		_step()
	_step()
	assert_bool(_view()._body._whistle.visible).is_false()
	assert_str(String(_main._company.bubbles()[1].icon)).is_empty()
	assert_bool(_main._controls.things.has(&"whistle")).is_true()


## Nové tlačítko pulzuje, dokud ho hráč nezkusí.
func test_new_whistle_button_calls_for_the_first_press() -> void:
	_main.game.chick.remember(&"trap_open")
	_main.game.chick.remember(Friend.FREE)
	_main.game.visit(&"meadow")
	_step()
	assert_bool(_main._hud.column.hinted == &"whistle").is_true()
	_main.game.whistle()
	_step()
	assert_bool(_main._controls.hints_whistle).is_false()
	assert_str(String(_main._chick_icon._kind)).is_equal("note")


func test_the_same_body_comes_on_every_map() -> void:
	_main.game.chick.remember(&"trap_open")
	_main.game.chick.remember(Friend.FREE)
	var body: WolfBody = null
	for map: StringName in [&"meadow", &"web_meadow", &"wolf_forest"]:
		_main.game.visit(map)
		_main._show_map()
		_main.game.whistle()
		_step(4.0)
		assert_bool(_view().visible).is_true()
		var at := _main.game.wolf.character.position
		var seen := Vector2(_view()._body.position.x, _view()._body.position.z)
		assert_float(seen.distance_to(at)).is_less(0.01)
		assert_bool(body == null or body == _view()._body).is_true()
		body = _view()._body


## Co Sight považuje za neviditelné, to skutečná kamera ani na nejširším telefonu neukáže.
func test_wolf_out_of_sight_is_really_out_of_the_picture() -> void:
	for map: StringName in [&"meadow", &"web_meadow", &"wolf_forest"]:
		_main.game.visit(map)
		_main._show_map()
		var data := _main.game.map
		for share: Vector2 in [
			Vector2.ZERO, Vector2(-0.8, 0.1), Vector2(0.5, 0.7), Vector2(0, -0.8)
		]:
			var around := data.half_size * share
			_main._camera.jump_to(around)
			for x in range(-24, 25):
				for y in range(-14, 15):
					var place := Vector2(x, y)
					if not Sight.shows(data, around, place):
						_check_is_not_seen(place)


## Vlk měří na délku asi 2,6 m a na výšku 2 m.
func _check_is_not_seen(place: Vector2) -> void:
	var camera := _main._camera
	var most := tan(deg_to_rad(camera.fov / 2.0))
	for part: Vector3 in [Vector3.ZERO, Vector3(1.3, 1, 0), Vector3(-1.3, 1, 0), Vector3(0, 2, 0)]:
		var seen := Vector3(place.x, 0, place.y) + part - camera.position
		seen = camera.basis.inverse() * seen
		var is_in := absf(seen.y) < -seen.z * most and absf(seen.x) < -seen.z * most * WIDEST
		assert_bool(is_in).override_failure_message("%s je vidět" % place).is_false()
