extends GdUnitTestSuite
## Co hráč musí vidět, to nic nezakryje: kuřátko tmavé smrky ani čekající vlk, ukazatele bubliny.
## Nálezy z průchodu hrou až na konec levelu 3.

const CHICKS: Array[StringName] = [&"red", &"rainbow"]
const SPRUCE := "scenery/spruce_dark"
## Nejširší smrk, který průchod zavírá.
const WIDEST := 3.4
## Obrys postavy na obrázku: polovina šířky a výška v metrech.
const CHICK_SHAPE := Vector2(0.45, 1.4)
const WOLF_SHAPE := Vector2(1.2, 1.9)
const STEP := 0.5
const SCREENS: Array[Vector2] = [Vector2(1280, 720), Vector2(1600, 720)]

var _main: Main
var _spruce: Image


func before_test() -> void:
	GameFixture.forget_save()


func after_test() -> void:
	Main.chosen = &"red"


func after() -> void:
	GameFixture.forget_save()


func _open(id: StringName) -> void:
	Main.chosen = id
	Main.difficulty = GameFixture.difficulty_of(id)
	var scene: PackedScene = load("res://world/main.tscn")
	_main = auto_free(scene.instantiate())
	_main.save_path = SaveFile.NOWHERE
	_main.opens_with_hatching = false
	add_child(_main)
	GameFixture.keep_assets()
	_main.set_process(false)
	_main.game.clock.day_seconds = 100000.0


func _show_map(map: StringName, at: Vector2) -> void:
	_main.game.visit(map)
	_main.game._appear_at(at)
	_main._show_map()


func _step(way: Vector2 = Vector2.ZERO) -> void:
	_main.game.tick(GameFixture.TICK, way)
	_main._show_world(GameFixture.TICK)


## Stromy, které postavu můžou zakrýt: x, y a šířka, záporná je zrcadlově.
func _spruces(with_gate: bool) -> PackedVector3Array:
	var trees: PackedVector3Array = _main._meadow._plants.crowds[SPRUCE]
	for gate in _main.game.map.gates:
		for tree in gate.trees if with_gate else PackedVector2Array():
			trees.append(Vector3(tree.x, tree.y, WIDEST))
	return trees


## Jaký díl postavy je na místě at vidět. Od kamery se vedou paprsky k jejímu obrysu a hledá se,
## kde protnou obrázky stromů.
func _seen_share(at: Vector2, shape: Vector2, trees: PackedVector3Array) -> float:
	if _spruce == null:
		_spruce = Picture.texture(SPRUCE).get_image()
		if _spruce.is_compressed():
			_spruce.decompress()
	var camera := _main._camera
	camera.jump_to(at)
	var from := camera.position
	var up := Vector3(0, cos(Picture.TILT), sin(Picture.TILT))
	var normal := Vector3(0, -sin(Picture.TILT), cos(Picture.TILT))
	var ratio := float(_spruce.get_height()) / _spruce.get_width()
	var seen := 0
	for i in 5:
		for j in 6:
			var aside := shape.x * (i / 2.0 - 1.0) * (0.7 if j in [0, 5] else 1.0)
			var to := Vector3(at.x + aside, 0.05, at.y) + up * shape.y * j / 5.0
			var is_hidden := false
			for tree in trees:
				if tree.y <= at.y or absf(tree.x - at.x) > 4.0 or tree.y > at.y + 8.0:
					continue
				var foot := Vector3(tree.x, Picture.LIFT, tree.y)
				var way := (to - from).normalized()
				var hit := from + way * ((foot - from).dot(normal) / way.dot(normal))
				var x := (hit.x - tree.x) / tree.z + 0.5
				var y := (hit - foot).dot(up) / (absf(tree.z) * ratio) + 0.04
				if x > 0.0 and x < 1.0 and y > 0.0 and y < 1.0:
					var pixel := Vector2i(Vector2(x, 1.0 - y) * Vector2(_spruce.get_size()))
					is_hidden = is_hidden or _spruce.get_pixelv(pixel).a > 0.5
			seen += int(not is_hidden)
	return seen / 30.0


func test_everybody_is_seen_in_front_of_the_closed_passage() -> void:
	_open(&"red")
	_show_map(&"wolf_forest", Vector2(11, 0.3))
	var trees := _spruces(true)
	var walls := _main.game.level.obstacles()
	var walkable := Walkable.new(_main.game.map)
	var tried := 0
	for x in range(20, 40):
		for y in range(-5, 24):
			var place := Vector2(x, y) * STEP
			# Druhé kuřátko je nejmenší, dostane se nejblíž.
			if walkable.is_free(place, 0.38, walls):
				tried += 1
				var share := _seen_share(place, CHICK_SHAPE, trees)
				assert_float(share).override_failure_message("Kuřátko na %s" % place).is_greater(
					0.9
				)
			if walkable.is_free(place, FreeWolf.RADIUS, walls):
				var share := _seen_share(place, WOLF_SHAPE, trees)
				assert_float(share).override_failure_message("Vlk na %s" % place).is_greater(0.75)
	assert_int(tried).is_greater(100)
	# Širší zábrana u smrku nesmí posunout kytky, ty rostou až ke kmeni.
	var grass := _main._meadow._plants._grass
	assert_bool(grass.is_near_obstacle(Vector2(15.78, -4.0), 0.05)).is_false()
	# Kdo jde po stopách dál, zastaví se před větvemi, ale tak, aby na ně viděl.
	for y: float in [-1.0, 0.3, 2.0]:
		_main.game._appear_at(Vector2(11, y))
		GameFixture.run(_main.game, 3.0, Vector2.RIGHT)
		assert_float(_main.game.chick.position.x).is_between(12.7, 13.8)


func test_no_dark_spruce_hides_the_whole_chick() -> void:
	_open(&"red")
	BearLevel.prepare(_main.game.chick)
	for map: StringName in [&"wolf_forest", &"bear_forest"]:
		_show_map(map, _main.game.map.door)
		_main.game._appear_at(_main.game.map.door)
		var trees := _spruces(false)
		var from := _main.game.map.door
		var cells := GameFixture.reachable(_main.game, from, _main.game.level.obstacles())
		var tried := 0
		for cell: Vector2i in cells:
			var place := Vector2(cell) * GameFixture.CELL
			var is_near := false
			for tree in trees:
				is_near = is_near or (absf(tree.x - place.x) < 1.2 and tree.y > place.y - 0.1)
			if not is_near:
				continue
			tried += 1
			var share := _seen_share(place, CHICK_SHAPE, trees)
			assert_float(share).override_failure_message("%s %s" % [map, place]).is_greater(0.1)
		assert_int(tried).is_greater(5)


## Ani když má kuřátko hlad nebo je večer.
func test_bitten_chick_cries_and_no_bubble_covers_the_wolf() -> void:
	for id in CHICKS:
		for last: bool in [false, true]:
			_open(id)
			_show_map(&"wolf_forest", Vector2(2.4, 1.2))
			var chick := _main.game.chick
			# Jednou by svítila žížalka, podruhé měsíček: o jídlo si unavené kuřátko už řeklo.
			chick.energy.value = 0.15 if last else 0.2
			chick.hunger.level = 1 if last else 0
			_main.game.clock.time = DayClock.DUSK + 0.02
			chick.hearts.value = 1 if last else 3
			_step()
			# Leknutí z prvního pohledu na vlka už přešlo.
			chick.brain.stop()
			_main._show_ui()
			var kind := String(_main._chick_icon._kind)
			assert_str(kind).is_equal("sleep" if last else "worm")
			_main.game._announce(WorldEvent.new(&"bitten", Vector2(3.2, -1.5)))
			var tears := 0
			for i in 42:
				_step()
				# Bublina si pamatuje poslední ikonu, i když už zmizela.
				_main._chick_icon._kind = &""
				_main._show_ui()
				assert_str(String(chick.action())).is_equal("cry")
				assert_vector(chick.facing).is_equal(Vector2.DOWN)
				var blink: float = _main._chick._material.get_shader_parameter("blink")
				assert_float(blink).is_equal(1.0)
				assert_str(String(chick.icon())).is_empty()
				assert_str(String(_main._chick_icon._kind)).is_empty()
			_main._chick._weep_once()
			for child in _main._chick.get_children():
				tears += int(child is Sprite3D and (child as Sprite3D).top_level)
			assert_int(tears).is_equal(2)
			_main.free()


## Kdo po pláči hned vyskočí, už ve skoku nepláče.
func test_chick_stops_crying_when_the_player_jumps() -> void:
	var game := GameFixture.new_game()
	game.visit(&"wolf_forest")
	game._announce(WorldEvent.new(&"bitten", game.chick.position + Vector2.RIGHT))
	assert_str(String(game.chick.action())).is_equal("cry")
	GameFixture.run(game, 1.3)
	game.jump()
	assert_str(String(game.chick.action())).is_equal("jump")


func _wolf_covers(chick: Vector3) -> bool:
	var wolf := _main._company._wolf
	if wolf._body.position.z <= chick.z:
		return false
	var camera := _main._camera
	var body := camera.unproject_position(wolf._body.position + Vector3(0, 0.9, 0))
	var head := camera.unproject_position(chick + Vector3(0, 0.7, 0))
	return absf(body.x - head.x) < 105.0 and absf(body.y - head.y) < 110.0


func test_wolf_waits_beside_the_door_and_not_in_it() -> void:
	for id in CHICKS:
		_open(id)
		_main.game.chick.deeds = [&"mouse_free", &"branch_cut", &"trap_open", Friend.FREE]
		_show_map(&"meadow", GameFixture.nest(_main.game) + Vector2(0.8, 0.6))
		_main.game.whistle()
		for _i in 240:
			_step()
		assert_str(String(_main.game.wolf.phase)).is_equal("staying")
		# Tak blízko, aby od dveří uměl podat i píšťalku.
		var gap := _main.game.wolf.character.position.distance_to(_main.game.map.door)
		assert_float(gap).is_between(1.7, FreeWolf.GIVE_REACH)
		for _i in 90:
			_step(Vector2(0.55, 0.85))
			var is_out := not _main.game.map.is_on_home(_main.game.chick.position)
			assert_bool(_wolf_covers(_main._chick.position)).is_false()
			if is_out and _main.game.chick.position.distance_to(_main.game.map.door) < 0.4:
				break
		assert_bool(_main.game.map.is_on_home(_main.game.chick.position)).is_false()
		_main.free()


## Vlk ve vodě uhne, už když kuřátko skáče k němu.
func test_wolf_makes_way_for_a_chick_hopping_to_him() -> void:
	var game := GameFixture.new_game()
	game.clock.day_seconds = 100000.0
	game.chick.deeds = [&"mouse_free", &"branch_cut", &"trap_open", Friend.FREE]
	game.visit(&"web_meadow")
	game.level.song.finish()
	game._appear_at(Vector2(12.44, -1.58))
	game.whistle()
	GameFixture.run(game, 6.0)
	assert_str(String(game.wolf.phase)).is_equal("staying")
	for pad: int in [8, 15, 10]:
		game.chick.look_at(Vector2(game.map.pads[pad].x, game.map.pads[pad].y))
		game.jump()
		var covered := 0.0
		for _i in 60:
			game.tick(GameFixture.TICK)
			var away := game.wolf.character.position - game.chick.position
			if absf(away.x) < 1.0 and away.y > -0.3 and away.y < 2.6:
				covered += GameFixture.TICK
		assert_float(covered).is_less(0.4)


## Ztracené srdíčko má tmavý obrys i světlý lem, na každém pozadí je proto vidět aspoň jedno.
func test_empty_heart_has_a_light_hem_and_a_dark_line() -> void:
	var image := Image.new()
	image.load_svg_from_string(FileAccess.get_file_as_string(Icons.FOLDER % &"heart_empty"))
	var middle := image.get_height() * 2 / 5
	var lights := 0
	var darks := 0
	for x in image.get_width() / 2:
		var color := image.get_pixel(x, middle)
		if color.a > 0.9:
			lights += int(color.get_luminance() > 0.8)
			darks += int(color.get_luminance() < 0.3)
	assert_int(lights).is_greater(3)
	assert_int(darks).is_greater(3)


func _taken_on(screen: Vector2) -> Array[Rect2]:
	var hud: Hud = auto_free(Hud.new())
	hud.size = screen
	hud.shows_hearts = true
	hud.most_hearts = 3
	hud.things = [&"sickle", &"key", &"whistle"]
	var controls: Controls = auto_free(Controls.new())
	controls.size = screen
	controls.action_icon = &"dig"
	return hud.taken() + controls.taken()


func test_bubbles_keep_clear_of_the_hud_and_the_buttons() -> void:
	for screen in SCREENS:
		var taken := _taken_on(screen)
		# Místa, která musí zůstat volná: energie, srdíčka, věci, den a čtyři tlačítka.
		for busy: Vector2 in [
			Vector2(56, 43),
			Vector2(330, 43),
			Vector2(468, 43),
			Vector2(56, 212),
			Vector2(screen.x - 290, 43),
			Vector2(screen.x - 60, 43),
			screen - Vector2(100, 100),
			screen - Vector2(100, 230),
			screen - Vector2(230, 80)
		]:
			var place := HeadIcon.beside(busy, taken, screen)
			var message := "%s na %s skončí na %s" % [busy, screen, place]
			var is_far := absf(place.x - busy.x) > 45.0 or absf(place.y - busy.y) > 45.0
			assert_bool(is_far).override_failure_message(message).is_true()
			for area in taken:
				var bubble := Rect2(place, Vector2.ZERO).grow(43.0)
				assert_bool(area.intersects(bubble)).override_failure_message(message).is_false()
			assert_bool(Rect2(Vector2.ZERO, screen).has_point(place)).is_true()
		# Nahoře uhne jen dolů, dál tak ukazuje směr ke zvířeti. Vlevo jsou pod energií věci.
		for x: float in [150.0, 300.0, 470.0, screen.x - 200.0]:
			var place := HeadIcon.beside(Vector2(x, HeadIcon.TOP), taken, screen)
			assert_float(place.x).is_equal(x)
			assert_float(place.y).is_between(120.0, 210.0)
		# Kde nic není, tam zůstane.
		var free := Vector2(screen.x / 2.0, HeadIcon.TOP)
		assert_vector(HeadIcon.beside(free, taken, screen)).is_equal(free)


func test_animal_under_the_hearts_shows_its_bubble_below_them() -> void:
	_open(&"red")
	_main.game.chick.remember(&"saw_forest")
	_main._show_ui()
	var from := _main._camera.position
	var way := _main._camera.project_ray_normal(Vector2(420, 20))
	var bubbles: Array[Bubble] = [Bubble.new(&"water", from + way * 10.0)]
	_main._show_bubbles(bubbles, _main._hud.taken() + _main._controls.taken())
	var icon := _main._animal_icons.get_child(0) as HeadIcon
	assert_float(icon.position.x).is_equal_approx(420.0, 1.0)
	assert_float(icon.position.y).is_greater(120.0)
