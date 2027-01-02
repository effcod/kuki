extends ReunionViewSuite
## Přivítání s mámou ve skutečné scéně bez okna: co z něj dítě uvidí a uslyší, za obě kuřátka.

const LOG := Vector2(13.2, -4.2)
const HUG := Vector2(13.7, -2.2)
const NEARLY := Vector3.ONE * 0.001


func _on_screen(at: Vector2, height: float) -> Vector2:
	return _main._camera.unproject_position(Vector3(at.x, height, at.y))


func _is_seen(place: Vector2) -> bool:
	if not _main.get_viewport().get_visible_rect().has_point(place):
		return false
	return not _main._hud.taken().any(func(area: Rect2) -> bool: return area.has_point(place))


func test_mother_comes_out_of_the_dark_and_is_big_in_the_picture() -> void:
	for id in CHICKS:
		_open(id)
		_run_to(&"gather")
		assert_object(_mother()).is_null()
		var far := _on_screen(LOG, 0.0).distance_to(_on_screen(LOG + Vector2(1, 0), 0.0))
		_run_to(&"hush", 1.0)
		# Chvilku je u stromu ticho a nikdo tam není.
		assert_object(_mother()).is_null()
		_run_to(&"hush", 1.4)
		assert_float(_mother().dark).is_greater(0.8)
		_run_to(&"peek", 2.8)
		assert_float(_mother().dark).is_equal(0.0)
		assert_bool(_is_seen(_on_screen(_reunion.mother.position, 1.4))).is_true()
		var near := _on_screen(LOG, 0.0).distance_to(_on_screen(LOG + Vector2(1, 0), 0.0))
		assert_float(near / far).is_greater(1.4)


func test_whole_family_is_in_the_picture_and_not_under_the_bars() -> void:
	for id in CHICKS:
		_open(id)
		for moment: Array in [
			[&"spot", 1.4],
			[&"hug", 1.0],
			[&"hug", 5.0],
			[&"friend_heart", 1.0],
			[&"heart", 0.5],
			[&"heart", 3.2],
			[&"rest", 1.5]
		]:
			var step: StringName = moment[0]
			var passed: float = moment[1]
			_run_to(step, passed)
			assert_bool(_is_seen(_on_screen(_reunion.mother.position, 1.6))).is_true()
			for chick: Character in [_main.game.chick, _main.game.friend.chick]:
				assert_bool(_is_seen(_on_screen(chick.position, 0.8))).is_true()
				assert_bool(_is_seen(_on_screen(chick.position, 0.1))).is_true()
		assert_vector(_mother().position).is_equal_approx(Vector3(HUG.x, 0, HUG.y), NEARLY)
		assert_bool(_mother().tucks_left and _mother().tucks_right).is_true()


## Kláda jede doopravdy: obrázek jede s ní a zůstane ležet vedle vchodu.
func test_picture_of_the_log_slides_over_the_ground() -> void:
	for id in CHICKS:
		_open(id)
		_run(TICK)
		_main.game.act()
		var node := _story._tree._log
		var before := node.position.x
		while not _reunion.is_on():
			_run(TICK)
			assert_bool(node.visible).is_true()
			assert_float(node.position.x).is_between(before - 0.25, before)
			before = node.position.x
		_run_to_end()
		assert_vector(node.position).is_equal_approx(Vector3(-2.6, 0, 1.2), NEARLY)


func test_extra_heart_flies_from_the_family_to_the_row_of_hearts() -> void:
	for id in CHICKS:
		_open(id)
		var hud := _main._hud
		_run_to(&"hug", 5.0)
		assert_int(hud.most_hearts).is_equal(3)
		assert_float(hud.gift).is_equal(0.0)
		_run_to(&"heart", 0.3)
		# Místo na čtvrté srdíčko už je vidět, ale prázdné.
		assert_int(hud.most_hearts).is_equal(4)
		assert_int(hud.hearts).is_equal(3)
		assert_float(hud._gift_place(hud.gift).distance_to(hud.gift_from)).is_less(30.0)
		assert_bool(_is_seen(hud.gift_from)).is_true()
		_run_to(&"heart", 1.7)
		assert_float(hud._gift_place(hud.gift).distance_to(hud.gift_from)).is_greater(60.0)
		_run_to(&"heart", 2.2)
		assert_float(hud._gift_place(1.0).distance_to(hud.heart_place(3))).is_less(0.5)
		_run(TICK)
		assert_int(hud.hearts).is_equal(4)
		_run_to_end()
		_run(TICK)
		assert_float(hud.gift).is_equal(0.0)


## Jak moc má máma hlavu natočenou k danému kuřátku, záporné číslo je k tomu druhému.
func _looks_at(chick: Character) -> float:
	return _mother()._part(&"head").y * signf(chick.position.x - _reunion.mother.position.x)


## Srdíčko dostanou obě: nejdřív druhé kuřátko, potom hrané, každé svoje (H308).
func test_mother_sends_a_heart_to_each_chick_and_looks_at_it() -> void:
	for id in CHICKS:
		_open(id)
		var hud := _main._hud
		var chick := _main.game.chick
		var friend := _main.game.friend.chick
		_run_to(&"friend_heart", 0.9)
		assert_float(hud.friend_gift).is_between(0.5, 1.0)
		assert_float(hud.gift).is_equal(0.0)
		assert_float(_looks_at(friend)).is_greater(5.0)
		assert_int(hud.hearts).is_equal(3)
		assert_bool(_is_seen(hud.friend_gift_to)).is_true()
		var breast := _on_screen(friend.position, 0.6)
		assert_float(hud.friend_gift_to.distance_to(breast)).is_less(60.0)
		assert_str(String(friend.action())).is_equal("curl")
		_run_to(&"friend_heart", 1.4)
		assert_str(String(friend.action())).is_equal("glad")
		assert_str(String(chick.action())).is_equal("curl")
		_run_to(&"heart", 1.2)
		assert_float(hud.friend_gift).is_equal(0.0)
		assert_float(hud.gift).is_greater(0.5)
		assert_float(_looks_at(chick)).is_greater(5.0)
		_run_to(&"heart", 2.4)
		assert_str(String(chick.action())).is_equal("glad")
		assert_int(hud.hearts).is_equal(4)
		var hearts: Array[StringName] = [&"heart", &"heart_rainbow"]
		if id == &"rainbow":
			hearts.reverse()
		assert_array([hud.heart, hud.friend_heart]).is_equal(hearts)
		# Srdíčka druhého kuřátka se tím nemění, je to jen obrázek.
		assert_int(friend.hearts.most).is_equal(3)


func test_nothing_but_the_story_is_on_the_screen() -> void:
	for id in CHICKS:
		_open(id)
		_main.game.chick.energy.value = 0.08
		_run_to(&"drop", 0.5)
		for _i in 900:
			_run(TICK)
			if _reunion.is_over():
				break
			# Bubliny se zmenšují v čase obrazovky, proto se zkouší, co jim obraz říká.
			for icon: HeadIcon in [_main._chick_icon] + _main._animal_icons.get_children():
				assert_float(icon._size).is_less(0.05)
			assert_bool(_story._tree._eyes.visible and _reunion.has_reached(&"spot")).is_false()


func test_silence_comes_before_the_mother_and_music_with_her() -> void:
	for id in CHICKS:
		_open(id)
		var sounds := _main._sounds
		_run_to(&"hush", 0.5)
		assert_str(String(sounds._mood)).is_empty()
		_run_to(&"peek", 2.5)
		assert_str(String(sounds._mood)).is_empty()
		assert_float(sounds._music_strength[&"calm"]).is_equal(0.0)
		_run_to(&"hug", 2.0)
		assert_str(String(sounds._mood)).is_equal("finale")
		assert_float(sounds._music_strength[&"finale"]).is_greater(0.9)


## Kdo se do lesa vrátí po závěru, najde ho bez mámy a kládu vedle vchodu.
func test_forest_is_empty_after_the_finale() -> void:
	for id in CHICKS:
		_open(id)
		_run_to_end()
		_run(Tuning.SKIPS_AFTER + TICK)
		_main._controls.skip_pressed.emit()
		_run(TICK * 2)
		assert_object(_main.game.finale).is_null()
		_main.game.visit(&"bear_forest")
		_take_level()
		_run(TICK)
		assert_object(_mother()).is_null()
		assert_float(_story.shot().w).is_equal(0.0)
		assert_vector(_story._tree._log.position).is_equal_approx(Vector3(-2.6, 0, 1.2), NEARLY)


## Vlk čeká u klády, bublina k němu ukáže cestu.
func test_bubble_leads_to_the_wolf_that_waits() -> void:
	for id in CHICKS:
		_open(id)
		_main.game._appear_at(Vector2(-15.0, 1.0))
		_main._camera.jump_to(Vector2(-15.0, 1.0))
		for _i in 300:
			if _level.is_wolf_waiting:
				break
			_run(TICK)
		_run(TICK)
		var bubbles := _story.bubbles().filter(
			func(bubble: Bubble) -> bool: return bubble.icon == &"wolf"
		)
		assert_int(bubbles.size()).is_equal(1)
		_run_to(&"gather")
		_run(TICK)
		assert_bool(_level.is_wolf_waiting).is_false()
