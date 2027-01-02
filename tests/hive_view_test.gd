extends GdUnitTestSuite
## Zavalený strom, úl a roj ve skutečné scéně bez okna: co z příběhu dítě uvidí a uslyší.

const TICK := GameFixture.TICK
const HIVE := Vector2(12.2, 6.0)
const BY_LOG := Vector2(12.6, -3.1)

var _main: Main
var _level: BearLevel
var _story: BearStory


func before_test() -> void:
	GameFixture.forget_save()
	var scene: PackedScene = load("res://world/main.tscn")
	_main = auto_free(scene.instantiate())
	_main.save_path = SaveFile.NOWHERE
	_main.opens_with_hatching = false
	add_child(_main)
	GameFixture.keep_assets()
	_main.set_process(false)
	BearLevel.prepare(_main.game.chick)
	_main.game.chick.remember(FreeWolf.CALLED)
	_main.game.chick.remember(FamilyFeather.FOUND)
	_main.game.visit(&"bear_forest")
	_main._show_map()
	_level = _main.game.level as BearLevel
	_story = _main._story as BearStory


func after() -> void:
	GameFixture.forget_save()


func _go(at: Vector2) -> void:
	_main.game._appear_at(at)
	_main._camera.jump_to(at)
	_run(TICK)


func _run(seconds: float, wanted: Vector2 = Vector2.ZERO) -> void:
	for _i in roundi(seconds / TICK):
		_main._passage.tick(TICK)
		_main.game.tick(TICK, wanted)
		_main._show_world(TICK)
		_main._show_ui()


func _hold() -> void:
	_level.bear._wake(_level.bear._news)
	_main.game.whistle()
	for _i in 360:
		if _level.bear.phase == &"held":
			return
		_run(TICK)


func _bubble() -> Bubble:
	return _story.bubbles()[1]


## Kde je právě nakreslená bublina s touhle ikonou, od 0 do 1.
func _on_screen_now(kind: StringName) -> Vector2:
	for icon: HeadIcon in _main._animal_icons.get_children():
		if icon.is_pointing() and icon._kind == kind:
			return icon.position / _main.get_viewport().get_visible_rect().size
	return Vector2.INF


## Kde by místo na mapě bylo na obrazovce, od 0 do 1.
func _on_screen(place: Vector3) -> Vector2:
	return _main._camera.unproject_position(place) / _main.get_viewport().get_visible_rect().size


## Kudy vede rada ke kládě, tam dub kuřátko schoval celé. Úl před ním zůstává vidět.
func test_chick_is_seen_behind_the_tree_with_the_hive() -> void:
	var tree := _main._meadow._tree
	var hive := _story.find_children("*", "HiveView", true, false)[0] as HiveView
	# Průsvitný dub se kreslí až po úlu a přemaloval by ho, kdyby úl nebyl blíž ke kameře.
	assert_float((hive._pivot.position - tree.position).dot(Picture.toward())).is_greater(0.05)
	_go(Vector2(12.2, 6.4))
	assert_float(tree.modulate.a).is_equal(1.0)
	for place: Vector2 in [Vector2(14.2, 2.7), Vector2(14.2, 1.8), Vector2(12.2, 2.4)]:
		_go(place)
		_run(0.5)
		assert_float(tree.modulate.a).is_equal_approx(0.6, 0.01)
		# Do hloubky nepíše, jinak by kuřátko za ním bylo schované dál.
		assert_int(tree.alpha_cut).is_equal(SpriteBase3D.ALPHA_CUT_DISABLED)
	_go(Vector2(9.5, 3.6))
	_run(0.5)
	assert_float(tree.modulate.a).is_equal(1.0)


func test_eyes_blink_in_the_tree_when_the_mother_clucks() -> void:
	var eyes := _story._tree._eyes
	assert_bool(eyes.visible).is_false()
	_go(Vector2(6.8, -3.0))
	assert_bool(eyes.visible).is_true()
	# Dívají se z tmavé dutiny nad kládou, ne vedle ní.
	assert_float(eyes.position.x).is_equal_approx(13.2, 0.4)
	await get_tree().create_timer(0.8).timeout
	assert_float(eyes.scale.y).is_greater(0.9)
	await get_tree().create_timer(0.43).timeout
	assert_float(eyes.scale.y).is_less(0.6)
	await get_tree().create_timer(3.8).timeout
	assert_bool(eyes.visible).is_false()


func test_log_wobbles_and_stays_where_it_was() -> void:
	_go(BY_LOG)
	_run(1.0)
	var picture := _story._tree._picture
	var home := picture.position
	var log_home := _story._tree._log.position
	_main.game.act()
	_run(0.1)
	var farthest := 0.0
	for _i in 12:
		await get_tree().create_timer(0.1).timeout
		farthest = maxf(farthest, absf(picture.rotation.z))
	assert_float(farthest).is_greater(0.02)
	await get_tree().create_timer(0.8).timeout
	assert_vector(picture.position).is_equal_approx(home, Vector3.ONE * 0.001)
	assert_float(picture.rotation.z).is_equal_approx(0.0, 0.001)
	# Strčení doběhne a kláda je o kousek dál.
	_run(2.0)
	assert_float(_story._tree._log.position.distance_to(log_home)).is_between(0.1, 1.0)
	_level.trunk.remove()
	_run(TICK)
	# Odtažená zůstane ležet vedle vchodu.
	assert_bool(_story._tree._log.visible).is_true()
	assert_vector(_story._tree._log.position - log_home).is_equal_approx(
		Vector3(-2.6, 0, 1.2), Vector3.ONE * 0.001
	)


func test_whistle_button_pulses_by_the_log_that_cracked() -> void:
	_go(BY_LOG)
	_run(1.0)
	assert_bool(_main._controls.hints_whistle).is_false()
	_level.trunk.has_cracked = true
	_run(TICK)
	assert_bool(_main._controls.hints_whistle).is_true()
	assert_str(String(_main._controls.action_icon)).is_equal("push")
	_main.game.whistle()
	_run(0.2)
	assert_bool(_main._controls.hints_whistle).is_false()


func test_hive_is_shown_over_the_wolf_and_on_the_way_to_the_hive() -> void:
	_go(BY_LOG)
	_hold()
	_run(0.5)
	assert_str(String(_main._company.bubbles()[1].icon)).is_equal("hive")
	assert_str(String(_main.game.chick.icon())).is_equal("hive")
	assert_str(String(_bubble().icon)).is_empty()
	# Kamera ukáže vlka s medvědem a zase se vrátí.
	assert_float(_story.glance().x).is_less(-2.0)
	_run(2.5)
	assert_vector(_story.glance()).is_equal(Vector2.ZERO)
	_main._camera.jump_to(_main.game.chick.position)
	assert_str(String(_bubble().icon)).is_equal("hive")
	_run(1.0)
	var at := _on_screen_now(&"hive")
	# Úl je od klády přímo dolů.
	assert_float(at.x).is_between(0.35, 0.6)
	assert_float(at.y).is_between(0.75, 0.95)
	# Blíž už je bublina přímo nad úlem.
	_main.game.chick.position = Vector2(9.0, 4.0)
	_run(TICK)
	assert_str(String(_bubble().icon)).is_equal("hive")
	assert_float(_bubble().place.x).is_equal_approx(HIVE.x, 0.01)


func test_jump_is_asked_for_under_the_hive() -> void:
	_go(HIVE)
	_hold()
	_run(0.2)
	assert_str(String(_bubble().icon)).is_equal("jump")
	assert_bool(_main._controls.hints_jump).is_true()
	assert_str(String(_main._controls.jump_icon)).is_equal("jump")
	var at := _on_screen(_bubble().place)
	var chick := _on_screen(_main._chick.position + _main._chick.above_head())
	assert_float(at.y).is_between(0.04, chick.y - 0.1)
	_go(HIVE + Vector2(-4, 0))
	assert_bool(_main._controls.hints_jump).is_false()


func test_bees_buzz_and_circle_around_the_hive() -> void:
	_go(Vector2(-18.0, 0.3))
	assert_array(_story.loops().keys()).not_contains([&"bees"])
	_go(HIVE + Vector2(-6.0, 0.0))
	var from_afar := _story.loops()[&"bees"]
	_go(HIVE)
	assert_float(_story.loops()[&"bees"]).is_greater(from_afar)
	assert_float(_story.loops()[&"bees"]).is_greater(0.7)
	var hive := _story._hive
	assert_int(hive._bees.size()).is_between(3, 8)
	var before := hive._bees[0].position
	_run(0.5)
	assert_float(hive._bees[0].position.distance_to(before)).is_greater(0.2)
	for bee in hive._bees:
		assert_float(Vector2(bee.position.x, bee.position.z).distance_to(HIVE)).is_less(3.0)


func test_swarm_follows_the_bear_out_and_the_music_calms_down() -> void:
	_go(HIVE)
	_hold()
	var hive := _story._hive
	assert_str(String(_main._sounds._mood)).is_equal("danger")
	for _i in 3:
		_main.game.jump()
		_run(1.1)
	assert_bool(_level.hive.is_there()).is_false()
	# Pád kreslí Tween, ten potřebuje skutečný čas.
	await get_tree().create_timer(0.7).timeout
	assert_bool(hive._pivot.visible).is_false()
	assert_int(hive._bees.size()).is_greater(15)
	_run(2.5)
	var bear := _level.bear.character
	assert_str(String(bear.action())).is_equal("stung")
	assert_float(Vector2(hive._center.x, hive._center.z).distance_to(bear.position)).is_less(1.0)
	assert_str(String(_story.mood())).is_equal("danger")
	for _i in 400:
		if _level.is_bear_gone():
			break
		_run(TICK)
	_run(0.2)
	assert_bool(_story._bear.visible).is_false()
	assert_int(hive._bees.size()).is_equal(0)
	assert_str(String(_story.mood())).is_equal("calm")
	assert_str(String(_main._sounds._mood)).is_equal("calm")
	assert_dict(_story.loops()).is_empty()
	# Po návratu na mapu leží úl na zemi a medvěd tu pořád není.
	_main._show_map()
	_run(TICK)
	_story = _main._story as BearStory
	assert_bool(_story._bear.visible).is_false()
	assert_bool(_story._hive._pivot.visible).is_false()
	assert_int(_story._hive._bees.size()).is_equal(0)


## 082: medvěd je zahnaný, bublina ke kládě vede i bez vlka a píšťalka nepulzuje.
func test_push_shows_over_the_log_when_the_bear_is_gone() -> void:
	_level.hive.drop()
	_level.bear.leave()
	_go(BY_LOG)
	_run(TICK)
	assert_str(String(_bubble().icon)).is_equal("push")
	assert_float(_bubble().place.x).is_equal_approx(13.2, 0.01)
	assert_float(_bubble().place.z).is_equal_approx(-4.2, 0.6)
	assert_bool(_main._controls.hints_whistle).is_false()
	# Z dálky vede bublina ke kládě.
	_go(HIVE + Vector2(-9.0, 0.0))
	_run(1.0)
	var at := _on_screen_now(&"push")
	assert_float(at.x).is_between(0.6, 0.98)
	assert_float(at.y).is_between(0.02, 0.5)


func test_hive_swings_when_touched() -> void:
	_go(HIVE)
	_main.game.jump()
	var most := 0.0
	for _i in 36:
		_run(TICK)
		most = maxf(most, absf(_story._hive._pivot.rotation.z))
	assert_float(most).is_greater(0.08)
	_run(2.0)
	assert_float(_story._hive._pivot.rotation.z).is_equal_approx(0.0, 0.001)


func test_every_event_has_its_sound() -> void:
	for kind: StringName in [
		&"mother_heard",
		&"mother_called",
		&"log_heaved",
		&"log_slid",
		&"log_creaked",
		&"log_cracked",
		&"log_released",
		&"log_moved",
		&"bear_held",
		&"wolf_defended",
		&"hive_shaken",
		&"hive_fell",
		&"bear_stung",
		&"bear_left",
	]:
		assert_array(Sounds.EVENTS.keys()).contains([kind])
		var file: String = Sounds.EVENTS[kind][0]
		assert_bool(ResourceLoader.exists(Sounds.FOLDER + file)).is_true()
