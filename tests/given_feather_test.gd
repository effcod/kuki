extends "res://tests/reunion_suite.gd"
## Mámino pírko dá kuřátko při přivítání mámě a dál už ho nemá (H285).


func _open_with_feather(id: StringName) -> void:
	_open(id, BY_LOG)


func test_chick_gives_the_feather_to_mother_when_she_hugs_it() -> void:
	for id in CHICKS:
		_open_with_feather(id)
		_wait_for(&"hug")
		assert_array(_game.chick.things).contains([&"feather"])
		_wait_for(&"heart")
		assert_array(_game.chick.things).not_contains([&"feather"])
		assert_array(_game.chick.things).contains([&"whistle"])
		_finish()
		_skip_finale()
		assert_bool(_game.chick.deeds.has(FamilyFeather.FOUND)).is_true()
		assert_array(_game.chick.things).not_contains([&"feather"])


func test_feather_flashes_in_the_row_only_when_it_is_given() -> void:
	var column := ThingColumn.new()
	column.tick([&"key", &"feather"], false, TICK)
	assert_array(column.vanishing()).is_empty()
	column.tick([&"key"], false, TICK)
	assert_array(column.vanishing()).is_equal([&"feather"])
	column.tick([&"key"], false, 1.0)
	assert_array(column.vanishing()).is_empty()
	# Co zmizí ve tmě, to se neblýskne.
	column.tick([&"key", &"feather"], false, TICK)
	column.tick([&"key"], true, TICK)
	assert_array(column.vanishing()).is_empty()
