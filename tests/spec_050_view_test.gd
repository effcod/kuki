extends MainButtonSuite
## Zadání 050 ve skutečné scéně: co prst trefí, co se rozsvítí a bublina u okraje.

const SIZES: Array[Vector2i] = [Vector2i(1280, 720), Vector2i(1600, 720)]
## Kolikrát dítě ťukne na totéž místo a po kolika vteřinách.
const RHYTHMS: Array[Vector2] = [
	Vector2(2, 0.25), Vector2(3, 0.35), Vector2(2, 0.8), Vector2(6, 0.8)
]
const LONE_TAPS := 80
const SPREAD := 25.0
const WITH_BED: Array[Array] = [[&"meadow"], [&"web_meadow"], [&"bear_forest"]]

var _size: Vector2i


func before_test() -> void:
	_size = get_tree().root.size


func after_test() -> void:
	super()
	get_tree().root.size = _size


func _thing(what: StringName) -> TapGoal:
	for goal in _game.tap_things:
		if goal.what == what:
			return goal
	return null


## Prst se položí a hned zvedne, krátké ťuknutí jako od hráče.
func _tap_at(at: Vector2) -> void:
	_tap(at)
	_step()


## Kamera chvíli dojíždí za kuřátkem, které test přenesl.
func _stand(at: Vector2) -> void:
	_put(at)
	_step(2.0)


func _is_lit() -> bool:
	return _main._tap_glow.visible


func test_finger_hits_a_thing_and_it_lights_up() -> void:
	for size in SIZES:
		get_tree().root.size = size
		_open(&"meadow")
		_stand(Vector2(-2.0, 0.5))
		var at := TapFinder.center(_thing(&"stone"), _main._camera)
		_tap_at(at)
		assert_bool(_is_lit()).is_true()
		assert_bool(_main._tap_mark.visible).is_false()
		_step(4.0)
		assert_bool(_is_lit()).is_false()
		assert_int(_game.meadow.stone_quest.tries).is_equal(1)


## Dřívko je na obrazovce malé. Trefit jde v celém kruhu o průměru 100 bodů, dál už ne.
func test_small_thing_is_hit_even_beside() -> void:
	_open(&"meadow")
	_game.meadow.stick.is_free = true
	_game.meadow.stone_quest.tries = StoneQuest.NEEDED
	_game.meadow.stone.position = Vector2(-2.0, -8.0)
	_stand(Vector2(-2.0, 0.5))
	var middle := TapFinder.center(_thing(&"stick"), _main._camera)
	for i in 8:
		var way := Vector2.from_angle(TAU * i / 8.0)
		var hit := TapFinder.thing(_game.tap_things, middle + way * 49.0, _main._camera)
		assert_str(hit.what).is_equal("stick")
		var missed := TapFinder.thing(_game.tap_things, middle + way * 110.0, _main._camera)
		assert_bool(missed == null or missed.what != &"stick").is_true()


## Dvě věci těsně u sebe: přednost má to, s čím jde něco dělat, i když je prst blíž druhé věci.
func test_useful_thing_wins_and_then_the_closer_one() -> void:
	_open(&"meadow")
	_stand(Vector2.ZERO)
	var camera := _main._camera
	var near := TapGoal.new(Vector2(1.0, 1.0))
	var far := TapGoal.new(Vector2(1.3, 1.0))
	var things: Array[TapGoal] = [near, far]
	for goal in things:
		goal.what = &"thing"
		goal.stands = goal.place
		goal.wide = 0.2
		goal.tall = 0.4
	var finger := TapFinder.center(near, camera) + Vector2(8, 0)
	assert_object(TapFinder.thing(things, finger, camera)).is_same(near)
	far.is_useful = true
	assert_object(TapFinder.thing(things, finger, camera)).is_same(far)
	near.is_useful = true
	assert_object(TapFinder.thing(things, finger, camera)).is_same(near)


func test_water_and_soil_show_a_ring_under_the_finger() -> void:
	_open(&"meadow")
	_stand(Vector2(4.0, 4.5))
	var at := TapFinder.center(_thing(&"water"), _main._camera) + Vector2(30, -20)
	_tap_at(at)
	assert_bool(_is_lit()).is_false()
	var ring := _main._tap_mark
	assert_bool(ring.visible).is_true()
	assert_float(_main._camera.unproject_position(ring.global_position).distance_to(at)).is_less(
		6.0
	)
	_step(4.0)
	assert_bool(_chick().carrying == &"water").is_true()


## Kuřátko stojí hned u kamene. Ťuknutí na kámen strčí, ťuknutí na kuřátko ho pohladí.
func test_chick_beside_a_thing_is_still_petted() -> void:
	_open(&"meadow")
	_stand(_game.meadow.stone.position + Vector2(0, 1.1))
	_tap_at(TapFinder.center(_thing(&"stone"), _main._camera))
	assert_array(_seen).not_contains([&"petted"])
	_step(1.5)
	assert_int(_game.meadow.stone_quest.tries).is_equal(1)
	_tap_at(
		_main._camera.unproject_position(_main._chick.position + Vector3(0, Main.PET_HEIGHT, 0))
	)
	assert_array(_seen).contains([&"petted"])


## Dítě ťuká na totéž místo obrazovky. Kamera mezitím ujede, kuřátko má ale jít pořád za prvním.
func test_tapping_the_same_spot_again_keeps_the_thing() -> void:
	for size in SIZES:
		get_tree().root.size = size
		for rhythm: Vector2 in RHYTHMS:
			for start: Vector2 in [Vector2(-5.5, 0.5), Vector2(1.5, 0.0), Vector2(-3.5, 1.0)]:
				_open(&"meadow")
				_stand(start)
				var at := TapFinder.center(_thing(&"stone"), _main._camera)
				for i in int(rhythm.x):
					_tap_at(at + Vector2.from_angle(i * 2.0) * 15.0)
					_step(rhythm.y)
				_step(6.0)
				var note := "%s z %s: strčeno nebylo" % [rhythm, start]
				(
					assert_int(_game.meadow.stone_quest.tries)
					. override_failure_message(note)
					. is_greater(0)
				)


func test_tapping_the_same_ground_again_keeps_the_place() -> void:
	_open(&"meadow")
	_stand(Vector2(-3.0, 1.2))
	var at := _on_screen(Vector2(1.0, 1.6))
	var place := TapFinder.ground(at, _main._camera)
	for _i in 2:
		_tap_at(at)
		_step(0.6)
	_step(5.0)
	assert_float(_chick().position.distance_to(place)).is_less(0.3)
	# Kuřátko už tam je, další ťuknutí na totéž místo obrazovky ho proto pošle dál.
	_tap_at(at)
	assert_bool(_game.is_going).is_true()


## Kdo chce jinam, toho hra poslechne hned: o kus vedle, na jinou věc i po chvíli na totéž místo.
func test_new_target_is_obeyed_at_once() -> void:
	_open(&"meadow")
	_stand(Vector2(-4.5, 1.2))
	var stone := TapFinder.center(_thing(&"stone"), _main._camera)
	_tap_at(stone)
	_step(0.2)
	_tap_at(stone + Vector2(160, 160))
	assert_str(_game._tap_walk.goal.what).is_empty()
	_game.stand_still()
	_stand(Vector2(-4.5, 1.2))
	stone = TapFinder.center(_thing(&"stone"), _main._camera)
	# Nejdřív kousek vedle kamene na zem, potom na něj.
	var beside := stone + Vector2(0, 52)
	while not _main._under(beside).goal.what.is_empty():
		beside.y += 1.0
	_tap_at(beside)
	assert_str(_game._tap_walk.goal.what).is_empty()
	_step(0.2)
	_tap_at(beside - Vector2(0, 40))
	assert_str(String(_game._tap_walk.goal.what)).is_equal("stone")
	# Po vteřině klidu platí, co je pod prstem teď.
	_step(Main.AGAIN_WITHIN + 0.1)
	var far := stone + Vector2(0, 45)
	var now := _main._under(far).goal
	assert_bool(now.what == &"stone").is_false()
	_tap_at(far)
	assert_bool(_game._tap_walk.goal.what == now.what).is_true()


## Mezi dvěma ťuknutími na totéž místo se věc použila a zmizela. Druhé neplatí pro zem za ní.
func test_tap_on_a_thing_that_is_just_being_taken_does_nothing() -> void:
	_open(&"meadow")
	_game.meadow.stick.is_free = true
	_game.meadow.stone_quest.tries = StoneQuest.NEEDED
	_game.meadow.stone.position = Vector2(-2.0, -8.0)
	_stand(_game.meadow.stick.position + Vector2(0.9, 1.2))
	var at := TapFinder.center(_thing(&"stick"), _main._camera)
	_tap_at(at)
	for _i in 60:
		if _chick().carrying == &"stick":
			break
		_step()
	assert_bool(_chick().carrying == &"stick").is_true()
	_tap_at(at)
	assert_bool(_game.is_going).is_false()


func test_bubble_at_the_edge_leads_to_the_animal() -> void:
	for size in SIZES:
		get_tree().root.size = size
		_open(&"meadow")
		_chick().carrying = &"water"
		_stand(Vector2(-2.0, 0.6))
		var icon: HeadIcon
		for child: HeadIcon in _main._animal_icons.get_children():
			if child.is_pointing():
				icon = child
		assert_object(icon).is_not_null()
		_tap_at(icon.position)
		assert_bool(_game.is_going).is_true()
		_step(12.0)
		assert_int(_game.meadow.water.cups).is_equal(1)


## Tlačítko má přednost před věcí za ním a věc v řadě vlevo taky.
func test_button_over_a_thing_keeps_the_tap() -> void:
	_open(&"meadow")
	_chick().things = [&"whistle"]
	_stand(Vector2(-2.0, 0.5))
	for area: Rect2 in _main._hud.taken() + _controls().taken():
		_main._on_tapped(area.get_center())
		assert_bool(_game.is_going).is_false()


## Domeček chytá celý svůj obrázek od střechy po podlahu. Zvenku vede k posteli, zevnitř po podlaze
## a rampě co nejblíž k prstu, nikdy ne za něj.
func test_whole_picture_of_home_leads_inside() -> void:
	_open(&"meadow")
	for start: Vector2 in [_game.map.door + Vector2(0.4, 0.8), _game.map.home_route[-1]]:
		_stand(start)
		for at in _over(_thing(&"home")):
			_put(start)
			_main._on_tapped(at)
			_arrive()
			var note := "z %s ťuk na %s, stojí na %s" % [start, at, _chick().position]
			var gap := _chick().position.distance_to(_game.map.door)
			var is_home := _game.map.is_on_home(_chick().position) or gap < 0.3
			assert_bool(is_home).override_failure_message(note).is_true()
			assert_bool(_game.is_sleeping()).is_false()


## Vevnitř jde ťukáním dojít k rampě a zpátky. Spí se až ťuknutím na hnízdo od hnízda, na střechu
## a na stěnu ne.
func test_walking_and_sleeping_inside_home() -> void:
	_open(&"meadow")
	var map := _game.map
	_stand(map.home_route[-1])
	_main._on_tapped(_on_screen(map.home_route[2]))
	_arrive()
	assert_float(_chick().position.distance_to(map.home_route[2])).is_less(0.3)
	var bed := map.nest() + TapThings.NEST_AT_HOME.get_center()
	_main._on_tapped(_on_screen(bed))
	_step(4.0)
	for wall: Vector2 in [Vector2(500, 60), Vector2(250, 300), Vector2(690, 230)]:
		_main._on_tapped(wall)
		_step(4.0)
	assert_int(_game.clock.day).is_equal(1)
	_main._on_tapped(_on_screen(bed))
	_step(4.0)
	assert_int(_game.clock.day).is_equal(2)


## Skutečný prst v pravidelném rytmu, který míří na postel i na kuřátko před ní.
func test_drumming_on_a_bed_does_not_sleep(map: StringName, _test_parameters := WITH_BED) -> void:
	var bed := _open_with_bed(map)
	var aim := bed + Vector2(0.9, -0.6)
	var start := _free_by(bed + Vector2(0, 3.0))
	if map == &"meadow":
		aim = _game.map.nest() + TapThings.NEST_AT_HOME.get_center()
		start = _game.map.door + Vector2(0.4, 0.8)
	for every: float in [0.25, 0.8]:
		_stand(start)
		var left := 10.0
		while left > 0.0:
			_tap_at(_on_screen(aim))
			_step(every - TICK)
			left -= every
			assert_bool(_game.is_sleeping()).is_false()
		assert_float(_chick().position.distance_to(bed)).is_less(1.0)


func _on_screen(place: Vector2) -> Vector2:
	return _main._camera.unproject_position(Vector3(place.x, 0, place.y))


## Ťuknutí na obrázek velké věci neschová kuřátko za ni.
func test_big_thing_never_hides_the_chick() -> void:
	for map: StringName in [&"meadow", &"web_meadow", &"wolf_forest", &"bear_forest"]:
		_open(map)
		var tried: Array[StringName] = []
		for goal in _game.tap_things:
			var is_big := goal.top() >= TapThings.HIDES and goal.who == null
			if not is_big or tried.has(goal.what) or goal.what == &"home":
				continue
			tried.append(goal.what)
			var start := _free_by(goal.stands + Vector2(1.0, 2.6))
			_stand(start)
			for at in _over(goal):
				# Pavučinu, trávu i pírko už mohlo některé z ťuknutí odklidit.
				if _thing(goal.what) == null:
					break
				_put(start)
				_main._on_tapped(at)
				_arrive()
				# Kláda se po ťuknutí pohne a kuřátko stojí jinak i vůči ní.
				var now := _thing(goal.what)
				var away := _chick().position - (now if now else goal).stands
				var is_hidden := (
					absf(away.x) < goal.wide * 0.9 and away.y < -0.3 and away.y > -goal.top()
				)
				var note := "%s: ťuk na %s, stojí o %s vedle" % [goal.what, at, away]
				assert_bool(is_hidden).override_failure_message(note).is_false()


## Body rozložené po obrázku věci, které jsou na obrazovce vidět a nic nad nimi není.
func _over(goal: TapGoal) -> Array[Vector2]:
	var camera := _main._camera
	var foot := Vector3(goal.seen_at().x, 0, goal.seen_at().y)
	var points: Array[Vector2] = []
	for x: float in [-0.8, 0.0, 0.8]:
		for up: float in [0.1, 0.4, 0.7, 0.95]:
			var along := Picture.along() * (goal.lifted + goal.tall * up)
			var at := camera.unproject_position(foot + Vector3.RIGHT * goal.wide * x + along)
			var is_seen := get_tree().root.get_visible_rect().has_point(at)
			for area: Rect2 in _main._hud.taken() + _controls().taken():
				is_seen = is_seen and not area.has_point(at)
			var to_chick := _main._chick.position + Vector3(0, Main.PET_HEIGHT, 0)
			if (
				is_seen
				and camera.unproject_position(to_chick).distance_to(at) > Main.PET_TAP_DISTANCE
			):
				points.append(at)
	return points


func _free_by(place: Vector2) -> Vector2:
	var walkable := Walkable.new(_game.map)
	for i in 60:
		var there := place + Vector2.from_angle(i * 0.9) * i * 0.05
		var is_dry := _game.map.is_dry(there, 0.42)
		if is_dry and walkable.is_free(there, 0.42, _game.level.obstacles()):
			return there
	return place


## Kamera zůstane, kde je, ať další ťuknutí míří na stejný obrázek.
func _arrive() -> void:
	for _i in 600:
		_game.tick(TICK)
		if not _game.is_going and not _chick().brain.is_holding():
			return


## Skutečný prst, který míří na to, co je z postele vidět, a jako dětský se rozptýlí o 25 bodů.
## Kdo ťukne samostatně, má uspat. Kdo ťukne na kuřátko, ho jen pohladí.
func test_lone_finger_on_a_bed_sleeps_and_on_the_chick_pets(
	map: StringName, _test_parameters := WITH_BED
) -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = 1
	for size in SIZES:
		get_tree().root.size = size
		var bed := _open_with_bed(map)
		_stand(bed)
		var aims := _seen_parts_of_the_bed(map, bed)
		assert_int(aims.size()).is_greater(20)
		var slept := 0
		for _i in LONE_TAPS:
			var aim := aims[dice.randi_range(0, aims.size() - 1)]
			slept += int(_sleeps_after(bed, aim + Vector2(dice.randfn(), dice.randfn()) * SPREAD))
		var share := 100 * slept / LONE_TAPS
		var note := "%s %s: uspalo jen %d %% ťuknutí" % [map, size, share]
		assert_int(share).override_failure_message(note).is_greater_equal(80)
		_seen.clear()
		assert_bool(_sleeps_after(bed, _middle_of_the_chick())).is_false()
		assert_array(_seen).contains([&"petted"])


## Den, kdy se dá spát, a místo, odkud se spí.
func _open_with_bed(map: StringName) -> Vector2:
	_open(map)
	match map:
		&"web_meadow":
			var level := _game.level as WebLevel
			level.nest_shown = true
			level.key_given = true
			level.web_cuts = WebLevel.WEB_CUTS
			return level.nest
		&"bear_forest":
			(_game.level as BearLevel).bear.leave()
			return _game.map.places[&"burrow_1"]
	return _game.map.home_route[-1]


func _middle_of_the_chick() -> Vector2:
	return _main._camera.unproject_position(_main._chick.position + Vector3(0, Main.PET_HEIGHT, 0))


## Kuřátko u postele chvíli stojí, prst jednou ťukne. Potom se zase vzbudí, jako by nespalo.
func _sleeps_after(bed: Vector2, finger: Vector2) -> bool:
	_game._walk.put(bed)
	_step(Night.LONE_TAP + 0.2)
	_tap_at(finger)
	_step(0.3)
	var is_asleep := _game.is_sleeping()
	_chick().brain.stop()
	_game.clock.time = 0.3
	_game.stand_still()
	return is_asleep


## Body, kde je obrázek postele vidět a nezakrývá ho kuřátko ani ukazatele. V domečku stojí kuřátko
## vedle postele, patří mu proto i kousek kolem něj.
func _seen_parts_of_the_bed(map: StringName, bed: Vector2) -> Array[Vector2]:
	var parts: Array[Vector2] = []
	var picture := _picture_of_the_bed(map, bed)
	var view := get_tree().root.get_visible_rect()
	var around := Vector2.ONE * Main.PET_TAP_DISTANCE if map == &"meadow" else Main.PET_BODY
	for x in range(8, int(view.size.x), 16):
		for y in range(8, int(view.size.y), 16):
			var at := Vector2(x, y)
			var is_seen: bool = picture.call(at)
			if ((at - _middle_of_the_chick()) / around).length() < 1.0:
				is_seen = false
			for area: Rect2 in _main._hud.taken() + _controls().taken():
				is_seen = is_seen and not area.has_point(at)
			if is_seen:
				parts.append(at)
	return parts


## Funkce, která řekne, jestli je na daném bodě obrazovky postel. V domečku je součástí obrázku.
func _picture_of_the_bed(map: StringName, bed: Vector2) -> Callable:
	var camera := _main._camera
	if map == &"meadow":
		var nest := Rect2(TapThings.NEST_AT_HOME)
		nest.position += _game.map.nest()
		return func(at: Vector2) -> bool: return nest.has_point(TapFinder.ground(at, camera))
	var body: GeometryInstance3D = null
	var box := Rect2()
	var file := Thicket.PICTURE if map == &"bear_forest" else "scenery/grass_nest"
	for it: GeometryInstance3D in _main.find_children("*", "GeometryInstance3D", true, false):
		var there := Vector2(it.global_position.x, it.global_position.z)
		if there.distance_to(bed) > 1.5:
			continue
		if it is Thicket:
			var quad := (it as Thicket).mesh as QuadMesh
			body = it
			box = Rect2(Vector2(0, quad.center_offset.y) - quad.size / 2.0, quad.size)
		elif it is Sprite3D and (it as Sprite3D).texture == Picture.texture(file):
			var sprite := it as Sprite3D
			body = it
			box = Rect2(sprite.offset, sprite.texture.get_size())
			box = Rect2(box.position * sprite.pixel_size, box.size * sprite.pixel_size)
	var image := Image.load_from_file(ProjectSettings.globalize_path("res://assets/%s.png" % file))
	return func(at: Vector2) -> bool:
		var into := body.global_transform.affine_inverse()
		var from := into * camera.project_ray_origin(at)
		var way := into.basis * camera.project_ray_normal(at)
		var hit := from - way * (from.z / way.z)
		var share := (Vector2(hit.x, hit.y) - box.position) / box.size
		if not Rect2(0, 0, 1, 1).has_point(share):
			return false
		var pixel := Vector2(share.x, 1.0 - share.y) * Vector2(image.get_size())
		return image.get_pixelv(Vector2i(pixel)).a > 0.5
