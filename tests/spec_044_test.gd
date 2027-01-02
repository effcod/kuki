extends GdUnitTestSuite
## Kde je ten, kdo od kuřátka něco chce: bublina u okraje obrazu a šipka,
## podle zadání docs/specs/044-who-needs-me.md.

const TICK := 1.0 / 30.0
const SCREENS: Array[Vector2i] = [Vector2i(1280, 720), Vector2i(1600, 720)]
const MAPS: Array[StringName] = [&"meadow", &"web_meadow", &"wolf_forest", &"bear_forest"]
## Co kdo na které mapě hned od příchodu chce.
const WANTED: Dictionary[StringName, StringName] = {
	&"meadow": &"thirsty", &"web_meadow": &"alert", &"wolf_forest": &"fish", &"bear_forest": &"wolf"
}
const FAR := Vector2(-9, 5)

var _main: Main
var _screen: Vector2


func before_test() -> void:
	GameFixture.forget_everything()


func after_test() -> void:
	GameFixture.forget_everything()
	await get_tree().process_frame


func _open(map: StringName, size: Vector2i = SCREENS[0]) -> void:
	var viewport: SubViewport = auto_free(SubViewport.new())
	viewport.size = size
	add_child(viewport)
	_screen = Vector2(size)
	_main = (load("res://world/main.tscn") as PackedScene).instantiate()
	_main.save_path = SaveFile.NOWHERE
	_main.opens_menu = false
	_main.opens_with_hatching = false
	viewport.add_child(_main)
	GameFixture.keep_assets()
	_main.set_process(false)
	_main.game.clock.day_seconds = 100000.0
	if map != &"meadow":
		if map == &"bear_forest":
			BearLevel.prepare(_main.game.chick)
		_main.game.visit(map)
		_main._show_map()
	if map == &"bear_forest":
		var level := _main.game.level as BearLevel
		level.hive.drop()
		level.bear.leave()
		level.is_wolf_waiting = true
	_main._passage.shade = 0.0
	_main._show_world(TICK)


func _run(seconds: float, wanted: Vector2 = Vector2.ZERO) -> void:
	for _i in roundi(seconds / TICK):
		_main.game.tick(TICK, wanted)
		_main._show_world(TICK)
		_main._show_ui(TICK)


## Kuřátko i kamera jsou hned na místě a bubliny dojely, kam mají.
func _look_from(at: Vector2) -> void:
	_main.game.chick.position = at
	_main._chick.position = Vector3(at.x, 0, at.y)
	_main._camera.jump_to(at)
	_main._show_ui(1.0)


func _pointing() -> Array[HeadIcon]:
	var those: Array[HeadIcon] = []
	for icon: HeadIcon in _main._animal_icons.get_children():
		if icon.is_pointing():
			those.append(icon)
	return those


func _kinds() -> Array[StringName]:
	var kinds: Array[StringName] = []
	for icon in _pointing():
		kinds.append(icon._kind)
	return kinds


func _wish() -> Bubble:
	for bubble in _main._company.bubbles() + _main._story.bubbles():
		if not bubble.wish.is_empty():
			return bubble
	return null


func _look_everywhere(check: Callable) -> void:
	var half := _main.game.map.half_size - Vector2.ONE
	var steps := Vector2i(9, 6)
	for x in steps.x + 1:
		for y in steps.y + 1:
			var at := half * (2.0 * Vector2(x, y) / Vector2(steps) - Vector2.ONE)
			_look_from(at)
			check.call(at)


func test_bubble_stays_on_the_screen_on_every_map_and_screen() -> void:
	for size in SCREENS:
		for map in MAPS:
			_open(map, size)
			_main.game.chick.remember(&"saw_forest")
			_main.game.chick.things.assign([&"sickle", &"key", &"rod", &"fish", &"whistle"])
			var seen := [0, 0]
			_look_everywhere(_check_place.bind(map, seen))
			# Z části míst je zvíře vidět, z větší ne.
			assert_int(seen[0]).is_greater(3)
			assert_int(seen[1]).is_greater(20)


func _check_place(at: Vector2, map: StringName, seen: Array) -> void:
	var wish := _wish()
	assert_str(String(wish.wish)).is_equal(String(WANTED[map]))
	var note := "%s %s z %s" % [map, _screen, at]
	var body := _main._on_screen(wish.middle())
	var icons := _pointing()
	var away := ScreenEdge.hidden(body, _screen, _main._hud.taken())
	seen[0 if away <= 0.0 else 1] += 1
	if away < 1.0:
		return
	assert_int(icons.size()).override_failure_message(note + ": chybí šipka").is_equal(1)
	if icons.size() != 1:
		return
	var icon := icons[0]
	assert_str(String(icon._kind)).is_equal(String(WANTED[map]))
	assert_float(icon._size).is_greater(0.99)
	var inside := Rect2(Vector2.ZERO, _screen).grow(-44.9)
	assert_bool(inside.has_point(icon.position)).override_failure_message(note).is_true()
	for area in _main._hud.taken() + _main._controls.taken() + _main._walk_hint.taken():
		var covered := area.intersection(icon.area())
		var message := "%s: bublina na %s zakrývá %s" % [note, icon.position, area]
		var is_free := minf(covered.size.x, covered.size.y) < 1.5
		assert_bool(is_free).override_failure_message(message).is_true()
	# Kdo jde od kuřátka k bublině a dál po šipce, jde ke zvířeti.
	if body.distance_to(body.clamp(Vector2.ZERO, _screen)) > 40.0:
		var way := (Vector2(wish.stands.x, wish.stands.z) - at).normalized()
		var chick := _main._camera.unproject_position(_main._chick.position)
		var goal := icon.position + Vector2.from_angle(icon._way) * 150.0
		var message := "%s: bublina %s, šipka %.0f°" % [note, icon.position, rad_to_deg(icon._way)]
		var aim := chick.direction_to(goal).dot(way)
		assert_float(aim).override_failure_message(message).is_greater(0.7)


## Kdo je vidět, má bublinu nad sebou a žádnou šipku.
func test_no_arrow_to_somebody_who_can_be_seen() -> void:
	_open(&"meadow")
	_look_from(Vector2(4.0, 0.0))
	assert_array(_kinds()).is_empty()
	var shown: Array[StringName] = []
	for icon: HeadIcon in _main._animal_icons.get_children():
		if icon.visible:
			shown.append(icon._kind)
	assert_array(shown).is_equal([&"thirsty"])


## Louka metr po metru: z místa, odkud veverku zakrývá ukazatel nebo horní okraj, vede k ní šipka
## a špička bubliny míří k ní.
func test_squirrel_behind_the_gauges_has_an_arrow() -> void:
	for size in SCREENS:
		_open(&"meadow", size)
		var hidden := 0
		for x in range(-14, 15):
			for y in range(-1, 4):
				_look_from(Vector2(x, y))
				var body := _main._on_screen(_wish().middle())
				var is_inside := Rect2(Vector2.ZERO, _screen).has_point(body)
				var is_covered := body.y < 25.0 or (body.y < 61.0 and body.x > _screen.x - 300.0)
				if not (is_inside and is_covered):
					continue
				hidden += 1
				var icons := _pointing()
				assert_int(icons.size()).is_equal(1)
				assert_float(icons[0]._arrow).is_greater(0.45)
				var gap := icons[0].position.direction_to(body)
				assert_float(Vector2.from_angle(icons[0]._way).dot(gap)).is_greater(0.99)
				assert_float(icons[0]._way).is_between(-PI, 0.0)
		assert_int(hidden).is_greater(5)


## Bublina se šipkou sahá 72 bodů od středu, a tak daleko zůstane od všeho, čemu uhýbá.
func test_bubble_keeps_away_from_the_chick_and_its_bubble() -> void:
	_open(&"meadow")
	_look_from(FAR)
	var place := _pointing()[0].position
	assert_vector(_pointing()[0].area().size).is_equal(Vector2(144, 144))
	# Kamera ujede tak, že kuřátko i jeho bublina jsou právě tam, kde by byla bublina veverky.
	for part: StringName in [&"chick", &"icon"]:
		_look_from(FAR)
		_main.game.chick.wish = &"eye" if part == &"icon" else &""
		for _i in 20:
			var camera := _main._camera
			var head := _main._chick.position
			if part == &"icon":
				head += _main._chick.above_head()
			var gap := place - camera.unproject_position(head)
			var side := camera.global_basis.x
			var here := camera.unproject_position(head)
			var meter := camera.unproject_position(head + side).x - here.x
			camera.global_position += (camera.global_basis.y * gap.y - side * gap.x) / meter
		for _i in 3:
			_main._show_ui(1.0)
		var icon := _pointing()[0]
		var wall := _main._chick_area() if part == &"chick" else _main._chick_icon.area()
		assert_bool(_main._chick_icon.visible).is_equal(part == &"icon")
		var message := "%s: bublina %s, překážka %s" % [part, icon.position, wall]
		var is_free := not wall.grow(71.0).has_point(icon.position)
		assert_bool(is_free).override_failure_message(message).is_true()


## Nápověda po líhnutí leží na x 190 až 470 a y 430 až 690. Vlk je z těchhle míst vlevo dole.
func test_bubble_keeps_away_from_the_walk_hint() -> void:
	var hint := Rect2(190, 430, 280, 260)
	for size in SCREENS:
		_open(&"wolf_forest", size)
		var arrows := 0
		for x in range(0, 12):
			for y in range(-10, -3):
				_main.game.chick.deeds.erase(Progress.NOT_WALKED)
				_look_from(Vector2(x, y))
				_main.game.chick.remember(Progress.NOT_WALKED)
				_look_from(Vector2(x, y))
				_main._show_ui(1.0)
				for icon in _pointing():
					arrows += 1
					var both := hint.intersection(icon.area())
					var message := "z %s: %s" % [Vector2(x, y), icon.position]
					var is_free := minf(both.size.x, both.size.y) < 1.5
					assert_bool(is_free).override_failure_message(message).is_true()
		assert_int(arrows).is_greater(20)


## Totéž při skutečné chůzi od veverky pryč a zpátky: bublina je celou dobu vidět a nebliká.
func test_bubble_does_not_blink_on_the_way_from_the_squirrel_and_back() -> void:
	for map: StringName in [&"meadow", &"wolf_forest"]:
		_open(map)
		var from := Vector2(4.0, 0.0) if map == &"meadow" else Vector2(1.0, 3.0)
		_look_from(from)
		var arrows := 0
		var icon: HeadIcon
		for icon_now: HeadIcon in _main._animal_icons.get_children():
			if icon_now.visible:
				icon = icon_now
		var before := icon.position
		var had := 0.0
		var turns := 0
		for i in 240:
			var share := 1.0 - absf(1.0 - i / 120.0)
			var at := from.lerp(from + Vector2(-11, 3), share)
			_main.game.chick.position = at
			_main._chick.position = Vector3(at.x, 0, at.y)
			_main._camera.follow(at, TICK)
			_main._show_ui(TICK)
			assert_bool(icon.visible).is_true()
			assert_float(icon._size).is_greater(0.95)
			assert_float(icon.position.distance_to(before)).is_less(60.0)
			if (icon._arrow > 0.0) != (had > 0.0):
				turns += 1
			had = icon._arrow
			before = icon.position
			arrows += 1 if icon.is_pointing() else 0
		assert_int(arrows).is_greater(60)
		# Šipka se jednou objeví a jednou zmizí.
		assert_int(turns).is_equal(2)


## Bublina u rohu s tlačítky má víc možností, kam uhnout. Vybere si jednu a drží se jí.
func test_bubble_by_the_buttons_does_not_jump_to_and_fro() -> void:
	_open(&"meadow")
	var taken := _main._hud.taken() + _main._controls.taken()
	for i in 90:
		var way := Vector2.from_angle(TAU * i / 90.0)
		var before := Vector2.INF
		var jumps := 0
		for shake in 12:
			var body := Vector2(640, 360) + way.rotated(0.01 * (shake % 2)) * 2000.0
			var place := ScreenEdge.hold(body, 1000.0, Vector2(1280, 720))
			var free := HeadIcon.beside(place, taken, Vector2(1280, 720), 72.0, 76.0, before)
			if before.is_finite() and free.distance_to(before) > 60.0:
				jumps += 1
			before = free
		assert_int(jumps).override_failure_message("směr %d" % (i * 4)).is_less_equal(1)


## Kdo je za kamerou, má šipku dolů, i když ho Godot na obrazovku přepočítat neumí.
func test_arrow_leads_even_to_somebody_behind_the_camera() -> void:
	_open(&"meadow")
	_look_from(Vector2(0, -7))
	var place := Vector3(0, 0, 25)
	assert_bool(_main._camera.is_position_behind(place)).is_true()
	var bubbles: Array[Bubble] = [Bubble.new(&"fish", place).asks(&"fish", place)]
	_main._show_bubbles(bubbles, _main._hud.taken() + _main._controls.taken(), 1.0)
	var icon := _main._animal_icons.get_child(0) as HeadIcon
	assert_bool(icon.is_pointing()).is_true()
	assert_float(icon.position.y).is_greater(500.0)
	assert_float(Vector2.from_angle(icon._way).y).is_greater(0.9)


## Dvě zvířata stejným směrem: bližší zůstane na svém místě, druhé se odsune podél okraje.
func test_more_animals_at_once_do_not_cover_each_other() -> void:
	for size in SCREENS:
		_open(&"meadow", size)
		_look_from(Vector2(-6, 2))
		var near := Vector3(9, 0, 2)
		var far := Vector3(14, 0, 2.3)
		var third := Vector3(12, 0, 1.6)
		var taken := _main._hud.taken() + _main._controls.taken()
		var alone: Array[Bubble] = [Bubble.new(&"key", near).asks(&"key", near)]
		_main._show_bubbles(alone, taken, 1.0)
		var place := (_main._animal_icons.get_child(0) as HeadIcon).position
		var those: Array[Bubble] = [
			Bubble.new(&"fish", far).asks(&"fish", far),
			alone[0],
			Bubble.new(&"note", third).asks(&"note", third),
		]
		for _i in 3:
			_main._show_bubbles(those, taken, 1.0)
		var icons := _pointing()
		assert_int(icons.size()).is_equal(3)
		assert_vector(icons[1].position).is_equal_approx(place, Vector2.ONE)
		for a in 3:
			for b in a:
				var both := icons[a].area().intersection(icons[b].area())
				assert_float(minf(both.size.x, both.size.y)).is_less(1.5)


## Medvěd spí, hledá nebo honí a pavouk se zlobí. Nic nechtějí, nikdo na ně proto neukazuje.
func test_nobody_who_wants_nothing_gets_an_arrow() -> void:
	_open(&"bear_forest")
	var level := _main.game.level as BearLevel
	level.is_wolf_waiting = false
	level.trunk.remove()
	level.bear.phase = &"sleeping"
	_main.game.wolf.phase = &"away"
	level.hints.clear()
	for icon: StringName in [&"sleep", &"alert", &"eye"]:
		level.bear.character.wish = icon
		_look_from(Vector2(-19, 0))
		assert_array(_kinds()).is_empty()
	_open(&"web_meadow")
	var web := _main.game.level as WebLevel
	web.web_cuts = WebLevel.WEB_CUTS
	web.mouse.wish = &""
	web.repair.settle()
	web.spider.brain.start(Intent.new(&"glare", 10, 100.0))
	web.spider.brain.current.icon = &"alert"
	_main._show_world(TICK)
	_look_from(FAR)
	assert_array(_kinds()).is_empty()


## Když už zvíře nic nechce, šipka zmizí. Radost mimo obraz se neukazuje.
func test_arrow_ends_with_the_wish() -> void:
	_open(&"meadow")
	_look_from(FAR)
	assert_array(_kinds()).is_equal([&"thirsty"])
	var squirrel := _main.game.meadow.squirrel
	var joy := Intent.new(&"cheer", 20, 100.0)
	joy.icon = &"joy"
	squirrel.brain.start(joy)
	_look_from(FAR)
	assert_array(_kinds()).is_equal([&"thirsty"])
	# Veverka se raduje dál, ikonu tedy má. Bublina se přesto zmenší tam, kde byla.
	squirrel.wish = &""
	var icon := _pointing()[0]
	var place := icon.position
	var size := icon._size
	for _i in 30:
		_main._show_ui(TICK)
		if not icon.visible:
			break
		assert_vector(icon.position).is_equal(place)
		assert_float(icon._size).is_less(size)
		assert_str(String(icon._kind)).is_equal("thirsty")
		size = icon._size
	assert_bool(icon.visible).is_false()
	_main._show_ui(1.0)
	assert_bool(Rect2(Vector2.ZERO, _screen).has_point(icon.position)).is_false()
	assert_array(_kinds()).is_empty()


## Žába zve k písničce, myška mezitím na sebe neukazuje.
func test_only_the_frog_calls_by_the_lake() -> void:
	_open(&"web_meadow")
	_look_from(Vector2(5.0, 1.0))
	(_main.game.level as WebLevel).song.frog.wish = &"note"
	_look_from(Vector2(5.0, 6.0))
	assert_array(_kinds()).is_equal([&"note"])


## Žába zve do 9,5 metru a pustí až za 11. Kdo jde po hranici, nemá střídavě ji a myšku.
func test_mouse_and_frog_do_not_take_turns_on_the_border() -> void:
	_open(&"web_meadow")
	var song := (_main.game.level as WebLevel).song
	var chick := _main.game.chick
	for row: Array in [
		[9.6, ""], [9.4, "note"], [9.6, "note"], [10.9, "note"], [11.1, ""], [9.6, ""]
	]:
		var far: float = row[0]
		var wish: String = row[1]
		chick.position = song.frog.position + Vector2(-far, 0)
		song._melody.clear()
		song.tick(0.001, chick, true)
		assert_str(String(song.frog.wish)).override_failure_message(str(row)).is_equal(wish)
		# Pípat smí hned za hranicí.
		assert_bool(song.is_on()).is_equal(far < 9.5)


## Vlk, který drží medvěda, nic nechce. Ukazuje se na úl. S píšťalkou ale jde za kuřátkem.
func test_free_wolf_is_pointed_at_only_with_the_whistle() -> void:
	_open(&"meadow")
	_main.game.meadow.squirrel.wish = &""
	_main.game.meadow.water.cups = 99
	var wolf := _main.game.wolf
	wolf.character.position = Vector2(12, 4)
	for phase: StringName in [&"giving", &"holding", &"staying"]:
		wolf.phase = phase
		wolf.character.wish = &"whistle" if phase == &"giving" else &"hive"
		_main._company.refresh(TICK, _main._meadow)
		_main._show_ui(1.0)
		_look_from(FAR)
		var is_pointed := _kinds().has(wolf.character.wish)
		assert_bool(is_pointed).is_equal(phase == &"giving")


func test_nothing_points_while_the_game_leads_sleeps_or_is_dark() -> void:
	_open(&"meadow")
	var game := _main.game
	_look_from(FAR)
	assert_array(_kinds()).is_equal([&"thirsty"])
	_main._passage.shade = 0.5
	_check_quiet()
	_main._passage.shade = 0.0
	_check_back()
	# Porážka: kuřátko teprve pláče, tma ještě nezačala, a šipka už je pryč.
	game._defeat._left = Defeat.SECONDS
	assert_float(game.defeat_shade()).is_equal(0.0)
	_check_quiet()
	game._defeat._left = 0.1
	_check_quiet()
	game._defeat._left = 0.0
	_check_back()
	game.chick.brain.start(Intent.new(&"sleep", Intent.TOP_PRIORITY, 100.0))
	_check_quiet()
	game.chick.brain.stop()
	_check_back()
	var fishing := Intent.new(&"fish", 50, 100.0)
	fishing.is_tapped = true
	game.chick.brain.start(fishing)
	_check_quiet()
	game.chick.brain.stop()
	_check_back()


func test_nothing_points_while_the_family_meets() -> void:
	_open(&"bear_forest")
	_look_from(Vector2(-15, 1))
	assert_array(_kinds()).is_equal([&"wolf"])
	(_main.game.level as BearLevel).reunion.start(false)
	assert_bool(_main.game.level.is_leading).is_true()
	_check_quiet()


func _check_quiet() -> void:
	for _i in 15:
		_main._show_ui(TICK)
	assert_array(_kinds()).is_empty()
	var played := _main._sounds.played
	for _i in 12:
		_main._show_ui(1.0)
	assert_int(_main._sounds.played).is_equal(played)


func _check_back() -> void:
	for _i in 30:
		_main._show_ui(TICK)
	assert_array(_kinds()).is_equal([&"thirsty"])


func test_nothing_points_while_hatching() -> void:
	_open(&"meadow")
	_main.game.hatch()
	_main._show_map()
	_main._passage.shade = 0.0
	for _i in 200:
		_run(TICK)
		assert_array(_kinds()).is_empty()


## Dopis od mámy ve schránce je poslední krok příběhu, šipka k němu vede taky.
func test_arrow_leads_to_the_letter() -> void:
	_open(&"meadow")
	var level := _main.game.level as MeadowLevel
	level.water.cups = 99
	level.squirrel.wish = &""
	for deed: StringName in [&"mother_free", Finale.SEEN]:
		_main.game.chick.remember(deed)
	level.start_day()
	level.squirrel.wish = &""
	if not level.letter.is_waiting():
		fail("Dopis ve schránce není.")
		return
	_look_from(Vector2(12, 8))
	assert_array(_kinds()).is_equal([&"alert"])
