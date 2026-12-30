extends GdUnitTestSuite
## Tlačítko s klíčem u pasti, jak ho najde hráč: celá scéna, prst na obrazovce a tlačítka.
## Od myšky po otevřenou past, v obou pořadích a za obě kuřátka (zadání 007, 015 a 016).

const CHICKS: Array[StringName] = [&"red", &"rainbow"]
const TRAP := Vector2(3.2, -1.5)
const BY_POND := Vector2(-4.6, 5.4)
const FINGER := Vector2(300, 480)

var _main: Main
var _game: Game
var _finder: Pathfinder
var _finder_map: MapData


func after_test() -> void:
	Main.chosen = &"red"
	Main._paused.clear()
	GameFixture.forget_save()


func _open(id: StringName) -> void:
	Main.chosen = id
	Main.difficulty = GameFixture.difficulty_of(id)
	Main._paused.clear()
	var scene: PackedScene = load("res://world/main.tscn")
	_main = auto_free(scene.instantiate())
	_main.save_path = GameFixture.save_path()
	_main.opens_with_hatching = false
	add_child(_main)
	GameFixture.keep_assets()
	# Čas posouvá test, na rychlosti počítače pak nezáleží.
	_main.set_process(false)
	_game = _main.game
	_game.clock.day_seconds = 100000.0
	_step()


func _travel(map: StringName) -> void:
	_game.visit(map)
	_main._show_map()
	_step()


func _step(seconds: float = GameFixture.TICK) -> void:
	for _i in ceili(seconds / GameFixture.TICK):
		_main._process(GameFixture.TICK)


func _controls() -> Controls:
	return _main.get_node("Ui/Controls") as Controls


## Skutečné události okna, projdou celou hrou jako od hráče.
func _touch(at: Vector2, pressed: bool, finger: int = 0) -> void:
	var event := InputEventScreenTouch.new()
	event.position = _main.get_viewport().get_final_transform() * at
	event.pressed = pressed
	event.index = finger
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _drag(to: Vector2) -> void:
	var event := InputEventScreenDrag.new()
	event.position = _main.get_viewport().get_final_transform() * to
	event.index = 0
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _press_action() -> void:
	_touch(_controls().action_center(), true, 1)
	_touch(_controls().action_center(), false, 1)
	_step()


## Drží prst směrem k místu, dokud tam kuřátko není, nepřejde na jinou mapu, nedojde čas
## nebo se neukáže tlačítko.
func _steer(to: Vector2, near: float, seconds: float, button: StringName = &"") -> bool:
	var level := _game.level
	var finger := FINGER
	_touch(FINGER, true)
	for _i in roundi(seconds / GameFixture.TICK):
		var gap := to - _game.chick.position
		var is_offered := not button.is_empty() and _controls().action_icon == button
		if gap.length() <= near or is_offered or _game.level != level:
			break
		var pull := FINGER + gap.normalized() * 85.0
		if pull.distance_to(finger) > 1.0:
			finger = pull
			_drag(finger)
		_step()
	_touch(FINGER, false)
	_step()
	return _game.chick.position.distance_to(to) <= near


## Dojde na místo kolem překážek. Když se cestou ukáže tlačítko, zastaví.
func _walk(to: Vector2, button: StringName = &"") -> void:
	if _finder_map != _game.map:
		_finder_map = _game.map
		_finder = Pathfinder.new(_game.map, _game.chick.data.radius + 0.05)
	_game.chick.energy.value = 1.0
	# Bez snímků enginu by se nahromadila práce za celou hru a její úklid trval déle než test.
	await get_tree().process_frame
	for point in _finder.path(_game.chick.position, to, _game.level.obstacles()):
		_steer(point, 0.15, 12.0, button)
		if not button.is_empty() and _controls().action_icon == button:
			return


func _wait(happens: Callable, seconds: float) -> bool:
	for _i in roundi(seconds / GameFixture.TICK):
		if happens.call():
			return true
		_step()
	return happens.call()


func _has(thing: StringName) -> bool:
	return _game.chick.things.has(thing)


func _button() -> String:
	return String(_controls().action_icon)


## Vysvobodí myšku a dojde s ní pro klíč.
func _get_key() -> void:
	_travel(&"web_meadow")
	await _walk(_game.map.places[&"web"] + Vector2(0, 1.6), &"cut")
	for _i in 3:
		assert_bool(_wait(func() -> bool: return _button() == "cut", 5.0)).is_true()
		_press_action()
		_step(1.0)
	var mouse := (_game.level as WebLevel).mouse
	for _i in 60:
		if _has(&"key"):
			break
		if _game.chick.position.distance_to(mouse.position) > 1.6:
			await _walk(mouse.position + mouse.position.direction_to(_game.chick.position) * 1.3)
		_step(0.5)
	assert_array(_game.chick.things).contains([&"key"])


## Uřízne prut, chytí rybu a hodí ji vlkovi.
func _feed_wolf() -> void:
	_travel(&"wolf_forest")
	await _walk(_game.map.places[&"bush"], &"cut")
	_press_action()
	assert_bool(_wait(func() -> bool: return _has(&"rod"), 4.0)).is_true()
	_step(3.0)
	await _walk(BY_POND)
	assert_str(_button()).is_equal("rod")
	_press_action()
	var fishing := (_game.level as ForestLevel).fishing
	for _i in 60:
		if _has(&"fish"):
			break
		if _wait(func() -> bool: return fishing.is_biting(), 8.0):
			_press_action()
	assert_array(_game.chick.things).contains([&"fish"])
	_step(4.0)
	await _walk(TRAP, &"fish")
	assert_str(_button()).is_equal("fish")
	_press_action()
	(
		assert_bool(_wait(func() -> bool: return (_game.level as ForestLevel).wolf.is_calm(), 6.0))
		. is_true()
	)


func _open_trap(message: String) -> void:
	_steer(TRAP, 0.1, 6.0, &"key")
	assert_str(_button()).override_failure_message("tlačítko: " + message).is_equal("key")
	_press_action()
	var is_open := _wait(func() -> bool: return _game.chick.deeds.has(&"trap_open"), 2.0)
	assert_bool(is_open).override_failure_message("past: " + message).is_true()


func test_fish_first_and_the_key_later() -> void:
	for id in CHICKS:
		_open(id)
		await _feed_wolf()
		assert_str(_button()).is_empty()
		await _get_key()
		_travel(&"wolf_forest")
		await _walk(TRAP + Vector2(-2.6, 1.6))
		_open_trap(String(id))
		GameFixture.forget_save()


func test_key_first_and_the_fish_later() -> void:
	for id in CHICKS:
		_open(id)
		await _get_key()
		await _feed_wolf()
		_open_trap(String(id))
		GameFixture.forget_save()


## Klíč už má a vlk dojedl. Kde kuřátko právě je, je jedno, k pasti dojde.
func _have_both(id: StringName) -> void:
	_open(id)
	_game.chick.things.assign([&"key", &"rod", &"fish"])
	_game.chick.deeds.assign([&"mouse_free", &"branch_cut"])
	_travel(&"wolf_forest")
	await _walk(TRAP, &"fish")
	_press_action()
	assert_bool(_wait(func() -> bool: return _game.chick.deeds.has(&"wolf_fed"), 2.0)).is_true()


## Dítě drží prst směrem k vlkovi. Odkudkoli přijde, tlačítko se ukáže dřív, než ho vlk zastaví.
func test_button_is_there_from_every_side() -> void:
	for id in CHICKS:
		await _have_both(id)
		_step(4.0)
		for i in 16:
			var way := Vector2.from_angle(TAU * i / 16.0)
			await _walk(TRAP + way * 3.2)
			assert_float(_game.chick.position.distance_to(TRAP)).is_greater(2.6)
			assert_str(_button()).is_empty()
			_steer(TRAP, 0.1, 6.0, &"key")
			var message := "%s ze směru %s" % [id, way]
			assert_str(_button()).override_failure_message(message).is_equal("key")
			# Kdo prst nepustí a tlačí se dál, tomu tlačítko nezmizí.
			_steer(TRAP, 0.1, 1.0)
			assert_str(_button()).override_failure_message(message).is_equal("key")
		_open_trap(String(id))
		GameFixture.forget_save()


## Kdo od jedícího vlka odejde do levelu 2, ten po návratu past taky otevře.
func test_button_waits_until_the_chick_comes_back() -> void:
	for id in CHICKS:
		await _have_both(id)
		await _walk(_game.map.gates[0].place)
		assert_object(_game.level).is_instanceof(WebLevel)
		_step(1.0)
		_steer(_game.map.gates[1].place, 0.3, 4.0)
		assert_object(_game.level).is_instanceof(ForestLevel)
		await _walk(TRAP + Vector2(-2.6, 1.6))
		_step(4.0)
		_open_trap(String(id))
		GameFixture.forget_save()


## Hra se uloží spánkem v hnízdě a otevře znovu.
func test_button_is_there_after_loading() -> void:
	for id in CHICKS:
		await _have_both(id)
		_travel(&"web_meadow")
		(_game.level as WebLevel).nest_shown = true
		await _walk(_game.map.places[&"nest"] + Vector2(-1.5, 0.6), &"sleep")
		assert_str(_button()).is_equal("sleep")
		_press_action()
		_step(5.0)
		remove_child(_main)
		_open(id)
		assert_object(_game.level).is_instanceof(WebLevel)
		assert_array(_game.chick.things).contains([&"key"])
		_travel(&"wolf_forest")
		await _walk(TRAP + Vector2(-2.6, 1.6))
		_open_trap(String(id))
		GameFixture.forget_save()
