extends "res://tests/finale_view_suite.gd"
## Závěr spolu se zbytkem hry: jmenovky, tempo, zatmění a věci v zobáčku.


## Vlastní tempo násobí jen tělo samo, i u mámy v závěru a potom u domečku.
func test_mother_gets_her_tempo_once() -> void:
	_begin()
	_play_to(5.0)
	_main.game.meadow.mother.character.tempo = 2.0
	var filmed := _view()._mother
	var before := filmed._since
	_main._show_world(0.05)
	assert_float(filmed._since - before).is_equal_approx(0.1, 0.0001)
	_main._controls.skip_pressed.emit()
	_step()
	_step()
	var at_home := _home()._mother
	before = at_home._since
	_main._show_world(0.05)
	assert_float(at_home._since - before).is_equal_approx(0.1, 0.0001)


## Vlka kuřátko ještě jménem nezná a leží hned vedle. Jmenovka přijde až ráno.
func test_no_name_tag_in_the_finale() -> void:
	_begin()
	_main._passage.shade = 0.0
	for second: float in [5.0, 11.0, 14.0, 42.0, 60.0]:
		_play_to(second)
		_main._show_name(STEP)
		assert_bool(_main._name_tag.visible).is_false()
	assert_array(_main.game.chick.deeds).not_contains([&"met_wolf"])
	_main._controls.skip_pressed.emit()
	_step()
	_step()
	_main._passage.shade = 0.0
	_main.game.chick.position = _main.game.wolf.character.position + Vector2(2.0, 0)
	_step()
	_main._camera.jump_to(_main.game.chick.position)
	_main._show_ui()
	_main._show_name(STEP)
	assert_bool(_main._name_tag.visible).is_true()
	assert_str(_main._name_tag._text).is_equal("Tara")


## Máma jméno nemá, jmenovku u ní kuřátko neuvidí.
func test_mother_has_no_name_tag() -> void:
	_finish()
	_main._passage.shade = 0.0
	_main.game.chick.remember(&"met_wolf")
	_main.game.chick.remember(&"met_squirrel")
	_main.game.chick.position = _main.game.meadow.mother.character.position + Vector2(0, 1.5)
	_step()
	_main._show_name(STEP)
	assert_bool(_home()._mother.is_visible_in_tree()).is_true()
	assert_object(_main._stranger()).is_null()
	assert_bool(_main._name_tag.visible).is_false()


## První snímek po otevření uprostřed závěru i první po jeho konci je tmavý, nic neblikne.
func test_nothing_blinks_at_the_edges() -> void:
	_begin()
	_play_to(30.0)
	_main.leave_to_menu()
	_open()
	assert_float(_main._hud.travel_shade).is_equal(1.0)
	_play_to(200.0)
	assert_object(_main.game.finale).is_null()
	assert_float(_main._hud.travel_shade).is_equal(1.0)


## Fotku nese kuřátko nad hlavou, v zobáčku přitom nic nemá.
func test_beak_is_empty_with_the_photo() -> void:
	_begin()
	_main.game.chick.things.append(&"key")
	_play_to(18.0)
	assert_str(String(_main.game.chick.carrying)).is_equal("photo")
	var chick := _main._chick
	for thing: Sprite3D in [chick._drop, chick._stick, chick._fish, chick._key]:
		assert_bool(thing.visible).is_false()
