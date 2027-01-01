extends GdUnitTestSuite
## Věci v zobáčku a v tlamičce nesmí přemalovat tráva, která roste až za nimi (H283).


func _start(body: Body) -> Body:
	auto_free(body)
	add_child(body)
	return body


func _assert_hides_what_is_behind(body: Body, least: int) -> void:
	var things := body.find_children("*", "Sprite3D", true, false)
	assert_int(things.size()).is_greater_equal(least)
	for thing: Sprite3D in things:
		assert_int(thing.alpha_cut).is_equal(SpriteBase3D.ALPHA_CUT_OPAQUE_PREPASS)
		assert_bool(thing.no_depth_test).is_false()


## Dřívko, ryba, kapka, klíč, píšťalka, prut a věc v křídle.
func test_things_of_both_chicks_are_never_covered_by_the_grass_behind() -> void:
	for id: StringName in [&"red", &"rainbow"]:
		var chick := ChickBody.new()
		chick.build(id)
		_assert_hides_what_is_behind(_start(chick), 7)


## Klíč myšky, píšťalka a ryba vlka.
func test_things_of_the_mouse_and_the_wolf_too() -> void:
	_assert_hides_what_is_behind(_start(MouseBody.new()), 1)
	_assert_hides_what_is_behind(_start(WolfBody.new()), 2)
