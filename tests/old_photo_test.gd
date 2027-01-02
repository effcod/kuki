extends "res://tests/finale_view_suite.gd"
## Stará fotografie v domečku: kdo je ve stínu, kdo svítí a kdy se kdo rozsvítí, za obě kuřátka.

const IN_ROOM := Vector2(-9.1, -4.6)
const FAR_FROM_HOME := Vector2(4.0, 0.5)
## Světlo na fotografii v pořadí Juli, Maja, máma, když je doma jen hrané kuřátko.
const ALONE: Dictionary[StringName, Vector3] = {
	&"red": Vector3(1, 0, 0), &"rainbow": Vector3(0, 1, 0)
}
const BOTH := Vector3(1, 1, 0)
const ALL := Vector3(1, 1, 1)

var _seen: Array[StringName] = []


func _start(id: StringName) -> void:
	GameFixture.forget_save()
	_open(id)
	_listen()


func _listen() -> void:
	_seen.clear()
	_main.game.clock.day_seconds = 100000.0
	_main.game.happened.connect(func(event: WorldEvent) -> void: _seen.append(event.kind))


func _run(seconds: float) -> void:
	for _i in roundi(seconds / STEP):
		_step()


func _go(at: Vector2) -> void:
	_main.game._appear_at(at)
	_step()


func _old_photo() -> OldPhotoView:
	return (_main._story as MeadowStory)._old_photo


func _lit() -> Vector3:
	return _old_photo()._light.get_shader_parameter("lit")


## Vlk je z pasti venku a druhé kuřátko chodí s námi.
func _find_friend() -> void:
	_main.game.visit(&"wolf_forest")
	_main._show_map()
	_main.game.chick.remember(&"trap_open")
	_main.game.chick.remember(Friend.FREE)
	_main.game._appear_at(_main.game.map.door)


func _come_home(at: Vector2) -> void:
	_main.game.visit(&"meadow")
	_main._show_map()
	_go(at)


func test_only_the_played_chick_shines_on_the_first_morning() -> void:
	for id in CHICKS:
		_start(id)
		_run(3.0)
		assert_vector(_lit()).is_equal(ALONE[id])
		assert_bool(_old_photo()._shade.is_visible_in_tree()).is_true()
		var shade: float = _old_photo()._light.get_shader_parameter("shade")
		assert_float(shade).is_between(0.4, 0.7)
		assert_array(_seen).not_contains([&"photo_lit"])


## Večer při líhnutí zakrývá stín celá světlá fotografie s vajíčkem, ráno zmizí.
func test_photo_is_bright_while_the_egg_hatches() -> void:
	for id in CHICKS:
		_start(id)
		_main.game.hatch()
		_main._open_hatching()
		_step()
		var egg := _main._hatching._photo
		var shade := _old_photo()._shade
		assert_bool(egg.visible).is_true()
		assert_vector(egg.texture.get_size()).is_equal(shade.texture.get_size())
		assert_vector(egg.offset).is_equal(shade.offset)
		var ahead := (egg.global_position - shade.global_position).dot(Picture.toward())
		assert_float(ahead).is_greater(0.005)
		assert_float(egg.sorting_offset).is_greater(shade.sorting_offset)
		while not _main.game.hatching.has_reached(&"stretch"):
			_step()
		assert_bool(egg.visible).is_false()
		assert_vector(_lit()).is_equal(ALONE[id])


func test_friend_lights_up_when_the_player_first_comes_home() -> void:
	for id in CHICKS:
		for at: Vector2 in [_door(), IN_ROOM]:
			_start(id)
			_find_friend()
			_run(3.0)
			_come_home(FAR_FROM_HOME)
			_run(3.0)
			assert_vector(_lit()).is_equal(ALONE[id])
			assert_array(_seen).not_contains([&"photo_lit"])
			_go(at)
			_run(0.8)
			# Nejdřív je vidět, že je ještě ve stínu.
			assert_vector(_lit()).is_equal(ALONE[id])
			_run(0.6)
			assert_array(_seen).contains([&"photo_lit"])
			_check_leap(1 if id == &"red" else 0)
			assert_bool(_lit().is_equal_approx(ALONE[id])).is_false()
			assert_bool(_lit().is_equal_approx(BOTH)).is_false()
			_run(1.0)
			assert_vector(_lit()).is_equal(BOTH)
			_run(5.0)
			assert_array(_leaping()).is_empty()
			assert_int(_seen.count(&"photo_lit")).is_equal(1)
	assert_array(Sounds.EVENTS[&"photo_lit"]).contains(["chick/first_peep.wav"])


## Pod dveřmi je fotografie nahoře za srdíčky. Hráč by rozsvícení neviděl, proto se počká.
func test_friend_waits_until_the_player_can_see_the_photo() -> void:
	for id in CHICKS:
		_start(id)
		_find_friend()
		for step: Vector2 in [Vector2(0.4, 0.9), Vector2(-1.2, 1.5), Vector2(0, 0.5)]:
			_come_home(_door() + step)
			_run(3.0)
			assert_array(_seen).not_contains([&"photo_lit"])
			assert_vector(_lit()).is_equal(ALONE[id])
		_go(_door() + Vector2(0, 0.2))
		_run(1.4)
		assert_array(_seen).contains([&"photo_lit"])
		assert_bool(_is_under_hearts(1 if id == &"red" else 0)).is_false()


## Kryjí na obrazovce srdíčka obličej na fotografii?
func _is_under_hearts(who: int) -> bool:
	_main._show_ui()
	_main._camera.jump_to(_main.game.chick.position)
	var figure := _old_photo()._figures[who]
	var high := figure.texture.get_size().y
	var feet := figure.offset + Vector2(OldPhotoView.FEET[who].x, high - OldPhotoView.FEET[who].y)
	var place := _old_photo()._rest * (Vector3(feet.x, feet.y, 0) * figure.pixel_size)
	var on_screen := _main._camera.unproject_position(_old_photo().to_global(place))
	return on_screen.y < Hud.HEART_PLACE.y + Hud.HEART_SIZE


## Obličej, který přibyl, z fotografie povyskočí.
func _check_leap(who: int) -> void:
	_run(0.3)
	assert_array(_leaping()).contains_exactly([who])


func _leaping() -> Array:
	var figures := _old_photo()._figures
	return range(figures.size()).filter(func(i: int) -> bool: return figures[i].visible)


func _door() -> Vector2:
	return (load("res://content/maps/meadow/map.tres") as MapData).door


func test_who_was_found_shines_for_good() -> void:
	for id in CHICKS:
		_start(id)
		_find_friend()
		_come_home(IN_ROOM)
		_run(3.0)
		_lose_all_hearts()
		_come_home(IN_ROOM)
		assert_vector(_lit()).is_equal(BOTH)
		_main.game._save()
		_open(id)
		_listen()
		_go(IN_ROOM)
		assert_vector(_lit()).is_equal(BOTH)
		_run(3.0)
		assert_array(_seen).not_contains([&"photo_lit"])


func _lose_all_hearts() -> void:
	_main.game.visit(&"bear_forest")
	_main._show_map()
	_main.game.chick.hearts.value = 1
	_main.game._hurt(_main.game.chick.position + Vector2.LEFT, 2.0)
	while _main.game.is_defeated():
		_step()


## Mámu rozsvítí závěr. Kdo ho přeskočil, uvidí ji rozsvítit se ráno.
func test_mother_shines_after_the_finale() -> void:
	for id in CHICKS:
		_begin(id)
		_listen()
		_play_to(100.0)
		_run(3.0)
		assert_vector(_lit()).is_equal(ALL)
		assert_array(_seen).not_contains([&"photo_lit"])
		_finish(id)
		_listen()
		assert_vector(_lit()).is_equal(ALONE[id])
		_run(5.0)
		assert_vector(_lit()).is_equal(ALL)
		assert_int(_seen.count(&"photo_lit")).is_equal(2)
