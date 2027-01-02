extends ReunionFinaleSuite
## Od přivítání v lese přes tmu až domů, ve skutečné scéně bez okna a za obě kuřátka.

## Od téhle tmy už není vidět, že se obraz vyměnil.
const DARK := 0.999
const HEARTS: Dictionary[StringName, StringName] = {&"red": &"heart", &"rainbow": &"heart_rainbow"}


func _reunion() -> Reunion:
	return (_main.game.level as BearLevel).reunion


func _run_to_hug() -> void:
	_run_until(func() -> bool: return _reunion().is_tucked(), 30.0)


func _shade_color() -> Color:
	return _main._daylight._shade.color


## V lese se nikdo nehne ani nezmizí, barvy ani kamera neskočí, dokud není úplná tma. Po ní je
## rodina doma, zase celá a máma jen jedna. Ukazatele zmizí pod tmou, ne před ní.
func test_family_gets_home_without_a_blink() -> void:
	for id in CHICKS:
		for day_time: float in [0.3, 0.83]:
			_open(id, day_time)
			_run_to_hug()
			assert_float(_main._hud.travel_shade).is_equal(0.0)
			var bodies: Array[ChickBody] = [_main._chick, _main._company.friend_body()]
			while _main.game.finale == null or not _main.game.finale.has_reached(&"gather"):
				var places := bodies.map(func(body: ChickBody) -> Vector3: return body.position)
				var camera := _main._camera.position
				var color := _shade_color()
				var was_dark := _main._hud.travel_shade >= DARK
				_step()
				assert_int(_mothers()).is_equal(1)
				for i in bodies.size():
					assert_bool(bodies[i].is_visible_in_tree()).is_true()
					if not was_dark and _main._hud.travel_shade < DARK:
						var place: Vector3 = places[i]
						assert_float(bodies[i].position.distance_to(place)).is_less(0.35)
				if was_dark or _main._hud.travel_shade >= DARK:
					continue
				assert_float(_main._camera.position.distance_to(camera)).is_less(0.5)
				var change := absf(_shade_color().get_luminance() - color.get_luminance())
				assert_float(change).is_less(0.02)
				if _main.game.finale and not _main.game.finale.is_at_home():
					assert_bool(_main._hud.is_story).is_false()
					assert_bool(_main._hud.is_shade_over).is_true()
			assert_str(String(_main.game.map.resource_path)).contains("meadow")
			assert_bool(_main._hud.is_story).is_true()
			assert_bool(_main._hud.is_shade_over).is_false()


## Srdíčko od mámy, v řadě i v titulcích má barvu kuřátka.
func test_every_heart_has_the_color_of_the_chick() -> void:
	for id in CHICKS:
		_open(id)
		_run_until(func() -> bool: return _main._hud.gift > 0.0, 40.0)
		assert_str(String(_main._hud.heart)).is_equal(HEARTS[id])
		_run_to_finale()
		_run_to_step(&"titles")
		assert_str(String(_main._finale._screen.heart)).is_equal(HEARTS[id])


## Když máma vyběhne, les do vteřiny zezlátne, chvíli tak zůstane a plynule zase zesvětlá (H766).
func test_forest_turns_golden_when_the_mother_runs_out() -> void:
	for id in CHICKS:
		for day_time: float in [0.3, 0.9]:
			_open(id, day_time)
			_run_until(func() -> bool: return _reunion().has_reached(&"spot"), 30.0)
			assert_float(_warmth()).is_less(0.01)
			_run_until(func() -> bool: return _reunion().has_reached(&"run"), 10.0)
			_run_seconds(1.0)
			assert_float(_warmth()).is_greater(0.3)
			_run_seconds(3.0)
			assert_float(_warmth()).is_greater(0.3)
			_run_seconds(4.5)
			assert_float(_warmth()).is_less(0.01)
			_run_to_finale()
			_skip_finale()
			_check_plain_visit()
			_main.game._save()
			_turn_on(id)
			_check_plain_visit()


## I kdo dojde za mámou až večer, vidí objetí v teplém světle. Potom je v lese zase obyčejná noc.
func test_hug_at_dusk_is_warm() -> void:
	for id in CHICKS:
		_open(id, 0.83)
		_run_until(func() -> bool: return _reunion().has_reached(&"spot"), 30.0)
		var before := _shade_color()
		assert_float(before.b).is_greater(before.r)
		_run_until(func() -> bool: return _reunion().has_reached(&"hug"), 30.0)
		var after := _shade_color()
		assert_float(after.r - after.b).is_greater(0.3)
		assert_float(after.get_luminance()).is_greater(before.get_luminance() + 0.1)
		_run_to_finale()
		_skip_finale()
		_visit_forest()
		_main.game.clock.time = 0.83
		_step()
		assert_float(_shade_color().b).is_greater(_shade_color().r)


func _run_seconds(seconds: float) -> void:
	for _i in roundi(seconds / TICK):
		_step()


## Teplé světlo má víc červené než modré, noční naopak.
func _warmth() -> float:
	return _shade_color().r - _shade_color().b if _main._daylight._shade.visible else 0.0


func _check_plain_visit() -> void:
	_visit_forest()
	_main.game.clock.time = 0.3
	_step()
	assert_bool(_main._daylight._shade.visible).is_false()
