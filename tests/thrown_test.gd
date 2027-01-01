extends GdUnitTestSuite
## Kam zásah kuřátko odhodí: musí tam být vidět, ať ho kousne vlk, sekne medvěd nebo kousne pavouk.
## Co ho zakrývá, se pozná z opravdových obrázků na mapě, ne z čísel v Cover.

const CHICKS: Array[StringName] = [&"red", &"rainbow"]
## Obrys kuřátka: polovina šířky a výška v metrech.
const SHAPE := Vector2(0.4, 1.3)
const ROWS := 6
const COLUMNS := 5
## Jaký díl kuřátka musí být vidět. Kus mu může zakrýt i rákosí, které Cover nezná.
const ENOUGH := 0.4
## Průhlednost obrázků stačí znát zhruba.
const GRID := Vector2i(64, 64)

var _main: Main
var _masks: Dictionary[Texture2D, Image] = {}
## Obrázky na mapě podle sloupce, do kterého zasahují: průhlednost, místo na zemi, šířka, výška
## a kolik z ní je pod zemí.
var _pictures: Dictionary[int, Array] = {}
var _wrong: Array[String] = []
## Kolikrát kuřátko nemělo kam letět dost daleko.
var _short: int = 0
## Kolikrát už za stromem celé stálo a nemělo odtamtud kudy odletět.
var _stuck: int = 0


func before_test() -> void:
	GameFixture.forget_save()


func after_test() -> void:
	Main.chosen = &"red"


func after() -> void:
	GameFixture.forget_save()


func _open(id: StringName, map: StringName) -> void:
	Main.chosen = id
	Main.difficulty = GameFixture.difficulty_of(id)
	var scene: PackedScene = load("res://world/main.tscn")
	_main = auto_free(scene.instantiate())
	_main.save_path = SaveFile.NOWHERE
	_main.opens_with_hatching = false
	add_child(_main)
	GameFixture.keep_assets()
	_main.set_process(false)
	var game := _main.game
	game.clock.day_seconds = 100000.0
	if map == &"bear_forest":
		BearLevel.prepare(game.chick)
	game.visit(map)
	if game.level is WebLevel:
		var web := game.level as WebLevel
		web.web_cuts = WebLevel.WEB_CUTS
		web.repair.settle()
		web.key_given = true
	_main._show_map()
	_main._show_world(GameFixture.TICK)
	_pictures.clear()
	_wrong.clear()
	_short = 0
	_stuck = 0
	_collect(_main._story)
	for child in _main._meadow.get_children():
		_collect(child)
	var crowds: Array = [_main._meadow._plants.crowds]
	if _main._meadow._uncut.visible:
		crowds.append(_main._meadow._plants.uncut_crowds)
	for crowd: Dictionary in crowds:
		for picture: String in crowd:
			var texture := Picture.texture(picture)
			var ratio := texture.get_size().y / texture.get_size().x
			for at: Vector3 in crowd[picture]:
				_add(texture, Vector2(at.x, at.y), at.z, absf(at.z) * ratio, 0.05)


## Všechno, co na mapě stojí čelem ke kameře. Zvířata se hýbou, ta se zkoušejí zvlášť.
func _collect(node: Node) -> void:
	if node is Body or (node is Node3D and not (node as Node3D).visible):
		return
	if node is Sprite3D and is_equal_approx((node as Sprite3D).global_rotation.x, Picture.TILT):
		var sprite := node as Sprite3D
		var size := sprite.texture.get_size() * sprite.pixel_size
		var at := sprite.global_position
		var sink := -sprite.offset.y / sprite.texture.get_size().y
		_add(sprite.texture, Vector2(at.x, at.z), size.x, size.y, sink)
	elif node is Thicket:
		var bush := node as Thicket
		var size := (bush.mesh as QuadMesh).size
		var at := Vector2(bush.position.x, bush.position.z)
		_add(Picture.texture(Thicket.PICTURE), at, size.x, size.y, Thicket.SINK)
	for child in node.get_children():
		_collect(child)


func _add(texture: Texture2D, at: Vector2, width: float, height: float, sink: float) -> void:
	if not _masks.has(texture):
		# Kopie, zmenšuje se. Bez obrazovky by se změnil obrázek, který si textura drží.
		var image: Image = texture.get_image().duplicate()
		if image.is_compressed():
			image.decompress()
		image.resize(GRID.x, GRID.y)
		_masks[texture] = image
	var picture := {image = _masks[texture], at = at, width = width, height = height, sink = sink}
	var half := absf(width) / 2.0 + SHAPE.x * 2.0
	for column in range(floori(at.x - half), floori(at.x + half) + 1):
		if not _pictures.has(column):
			_pictures[column] = []
		_pictures[column].append(picture)


## Jaký díl kuřátka na místě at je vidět. Od kamery vedou paprsky k jeho obrysu.
func _seen_share(at: Vector2) -> float:
	var column_pictures: Array = _pictures.get(floori(at.x), [])
	var near := column_pictures.filter(
		func(picture: Dictionary) -> bool:
			return picture.at.y > at.y and picture.at.y - at.y < picture.height * 2.0
	)
	_main._camera.jump_to(at)
	var from := _main._camera.position
	var up := Picture.along()
	var normal := Picture.toward()
	var seen := 0
	for column in COLUMNS:
		for row in ROWS:
			var aside := SHAPE.x * (column / 2.0 - 1.0) * (0.7 if row in [0, ROWS - 1] else 1.0)
			var to := Vector3(at.x + aside, 0.05, at.y) + up * SHAPE.y * row / (ROWS - 1.0)
			var way := to - from
			var is_seen := true
			for picture: Dictionary in near:
				var stands: Vector2 = picture.at
				var image: Image = picture.image
				var foot := Vector3(stands.x, Picture.LIFT, stands.y)
				var hit := from + way * ((foot - from).dot(normal) / way.dot(normal))
				var x: float = (hit.x - foot.x) / picture.width + 0.5
				var y: float = 1.0 - (hit - foot).dot(up) / picture.height - picture.sink
				if x > 0.0 and x < 1.0 and y > 0.0 and y < 1.0:
					var pixel := Vector2i(Vector2(x, y) * Vector2(GRID))
					if image.get_pixelv(pixel).a > 0.5:
						is_seen = false
						break
			seen += int(is_seen)
	return seen / float(COLUMNS * ROWS)


## Volná místa kolem středu, kde kuřátko může stát, když ho něco zasáhne.
func _places(center: Vector2, reach: float, step: float) -> Array[Vector2]:
	var places: Array[Vector2] = []
	var game := _main.game
	var walkable := Walkable.new(game.map)
	var count := ceili(reach / step)
	for x in range(-count, count + 1):
		for y in range(-count, count + 1):
			var place := center + Vector2(x, y) * step
			if place.distance_to(center) > reach or not game.map.is_dry(place, 0.4):
				continue
			if walkable.is_free(place, game.chick.data.radius, game.level.obstacles()):
				places.append(place)
	return places


## Zásah od začátku do dopadu. Vrátí, kam kuřátko letí.
func _hit(kind: StringName, from: Vector2, danger: Vector2) -> Vector2:
	var game := _main.game
	game.chick.position = from
	game.chick.hearts.refill()
	game.chick.brain.stop()
	game.chick.leap.land()
	game._defeat._left = 0.0
	game._announce(WorldEvent.new(kind, danger))
	return game._walk.hop


func _check(kind: StringName, from: Vector2, danger: Vector2, distance: float) -> void:
	var game := _main.game
	var walls := game.level.obstacles()
	var to := Walkable.new(game.map).thrown(from, danger, distance, game.chick.data.radius, walls)
	var share := _seen_share(to) if to.is_finite() else 0.0
	_short += int(to.distance_to(danger) < distance - Walkable.THROW_SPARE - 0.01)
	if share < ENOUGH and _seen_share(from) < 0.01:
		_stuck += 1
	elif share < ENOUGH:
		var where := [kind, from, danger, to, share]
		_wrong.append("%s z %s od %s dopadne na %s, vidět je %.2f" % where)


func test_chick_bitten_by_the_spider_is_seen() -> void:
	_open(&"red", &"web_meadow")
	var web := _main.game.level as WebLevel
	var home := _main.game.map.places[&"den"]
	var tried := 0
	for from in _places(home, SpiderDen.CHASES_TO, 0.5):
		# Pavouk může stát, odkud ke kuřátku dosáhl.
		for i in 4:
			var at := from + Vector2.from_angle(TAU * i / 4.0) * SpiderDen.BITES_FROM
			if at.distance_to(home) > SpiderDen.CHASES_TO:
				continue
			web.spider.position = at
			web.den.obstacle.position = at
			tried += 1
			_check(&"spider_bit", from, home, SpiderDen.THROWS)
	assert_int(tried).is_greater(200)
	assert_array(_wrong).is_empty()
	assert_int(_short).is_equal(0)
	assert_int(_stuck).is_less(5)


func test_chick_bitten_by_the_wolf_is_seen() -> void:
	for id in CHICKS:
		_open(id, &"wolf_forest")
		var wolf := _main.game.map.places[&"wolf"]
		var reach := TrappedWolf.REACHES * _main.game.chick.rules.wolf_range
		var tried := 0
		for from in _places(wolf, reach, 0.25):
			tried += 1
			_check(&"bitten", from, wolf, _main.game.level.hits[&"bitten"])
		assert_int(tried).is_greater(50)
		assert_array(_wrong).is_empty()
		assert_int(_short + _stuck).is_equal(0)
		_main.free()


func test_chick_clawed_by_the_bear_is_seen() -> void:
	_open(&"red", &"bear_forest")
	var level := _main.game.level as BearLevel
	var bear := level.bear
	var home := _main.game.map.places[&"bear"]
	var reach := bear.data.gives_up_from + 3.0
	var walls := Walkable.new(_main.game.map, false)
	var tried := 0
	for from in _places(home, reach, 1.1):
		_main.game.chick.position = from
		if bear.is_chick_safe():
			continue
		for i in 4:
			var at := from + Vector2.from_angle(TAU * i / 4.0) * bear.data.swipes_from
			if not walls.is_free(at, bear.data.radius):
				continue
			bear.character.position = at
			bear.character.facing = at.direction_to(from)
			bear.phase = &"swiping"
			_main.game.chick.position = from
			level.hits[&"clawed"] = bear.distance() + bear.data.throws
			tried += 1
			_check(&"clawed", from, at, level.hits[&"clawed"])
	assert_int(tried).is_greater(300)
	assert_array(_wrong).is_empty()
	# Mezi trním a medvědem je místa málo, tam doletí jen, kam to jde.
	assert_int(_short).is_less(tried / 50)
	assert_int(_stuck).is_equal(0)


## Z nálezu: poslední kousnutí pod břízou odneslo Juli za ni.
func test_third_bite_under_the_birch_does_not_hide_the_chick() -> void:
	_open(&"red", &"web_meadow")
	var web := _main.game.level as WebLevel
	web.spider.position = Vector2(7.29, -5.25)
	web.den.obstacle.position = web.spider.position
	var to := _hit(&"spider_bit", Vector2(8.01, -6.29), _main.game.map.places[&"den"])
	assert_bool(Cover.hides(to, _main.game.map.obstacles)).is_false()
	assert_float(_seen_share(to)).is_greater_equal(ENOUGH)
