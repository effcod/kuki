extends GdUnitTestSuite
## Druhé kuřátko ve skutečné scéně bez okna: kdy je vidět, jeho bublina a přechod na jinou mapu.

var _main: Main


func before_test() -> void:
	GameFixture.forget_save()
	# V těžší hře druhé kuřátko z roští nevykoukne. Náročnost by tu jinak zbyla po předchozí sadě.
	Main.difficulty = DifficultyData.EASY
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


func _step(seconds: float = GameFixture.TICK) -> void:
	for _i in roundi(seconds / GameFixture.TICK):
		_main.game.tick(GameFixture.TICK)
		_main._show_world(GameFixture.TICK)
	_main._show_ui()


func _friend() -> ChickBody:
	return _main._company._friend


func test_body_appears_only_when_the_friend_is_seen() -> void:
	_show(&"wolf_forest")
	assert_bool(_friend().visible).is_false()
	_main.game.chick.position = Vector2(9.6, -3.0)
	_step(1.0)
	assert_bool(_friend().visible).is_true()
	assert_str(String(_main._company.bubbles()[0].icon)).is_equal("wolf")
	_step(2.0)
	assert_bool(_friend().visible).is_false()
	assert_str(String(_main._company.bubbles()[0].icon)).is_empty()
	_main.game.chick.remember(&"trap_open")
	_main.game.chick.remember(Friend.FREE)
	_step(0.1)
	assert_bool(_friend().visible).is_true()


func test_the_same_body_goes_to_every_map() -> void:
	_main.game.chick.remember(&"trap_open")
	_main.game.chick.remember(Friend.FREE)
	var body := _friend()
	for map: StringName in [&"wolf_forest", &"web_meadow", &"meadow"]:
		_show(map)
		assert_object(_friend()).is_same(body)
		assert_bool(body.visible).is_true()
		var at := _main.game.friend.chick.position
		assert_float(Vector2(body.position.x, body.position.z).distance_to(at)).is_less(0.01)


## I ve středu obrazu, kde stojí hráčovo kuřátko, zůstanou tlačítka i jeho bublina navrchu.
func test_buttons_and_the_chicks_bubble_are_drawn_over_the_friend() -> void:
	var ui := _main.get_node("Ui")
	var friends := ui.get_node("AnimalIcons").get_index()
	assert_int(ui.get_node("ChickIcon").get_index()).is_greater(friends)
	assert_int(ui.get_node("Controls").get_index()).is_greater(friends)
