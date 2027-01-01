class_name Meadow
extends Node3D
## Obraz jedné mapy podle jejího popisu: země, věci, domeček a co se na nich mění. O pravidlech hry
## nic neví. Rostliny a stíny sází MeadowPlants.
## Co se na mapě mění úkoly, patří do jejího příběhu, viz Story.

## Nízká tráva.
const TUFTS: Array[String] = ["plants/tuft", "plants/tuft_wide"]
## Věci, kterými se nedá projít: obrázek a šířka. Místo určuje mapa.
const THINGS: Dictionary[StringName, Array] = {
	&"mailbox": ["scenery/mailbox", 0.9],
	&"bowl": ["scenery/bowl", 1.25],
	&"oak": ["scenery/oak", 4.2],
	&"birch": ["scenery/birch", 3.8],
	&"spruce": ["scenery/spruce", 3.0],
	&"willow": ["scenery/willow", 4.0],
	&"bush": ["scenery/bush", 2.9],
}
## Větší věci složené z několika překážek vedle sebe: obrázek a šířka.
const WIDE_THINGS: Dictionary[StringName, Array] = {
	&"log": ["scenery/log", 3.2],
}
## Místo před kmenem nebo pařezem, kam z něj spadne kůra a žížalka.
const BEFORE_LOG := Vector2(0, 0.65)
## Jak dlouho je nalezená žížalka vidět.
const FOUND_SECONDS := 0.9
const WORM_SIZE := 0.8
const LANTERN_WIDTH := 1.6
## Na kolik kroků se kreslení rostlin rozdělí. Kolik druhů vyroste, se předem neví.
const CROWD_STEPS := 8
## Kolik překážek se projde v jednom kroku stavby.
const THINGS_AT_ONCE := 40
## Průchod do jiné mapy: jak daleko vede za okraj, kde začíná a jak široko je v něm posekáno.
const WAY_LENGTH := 14.0
const WAY_START := -1.8
const WAY_UP := 1.0
const WAY_DOWN := 2.2
const HOUSE_WIDTH := 8.0
## Jak daleko za předním rohem domečku ještě stojí jeho nohy.
const HOUSE_LEGS := 2.3
## Levý horní roh fotografie na obrázku domečku v bodech, vypisuje ho tools/make_house.py.
const PHOTO_CORNER := Vector2(910, 450)
const HOUSE_SINK := 0.03
const DRAW_GAP := 100.0
## Pořadí pro tenké a průsvitné věci. Nakreslí se až po všech rostlinách, kterých je do 50 druhů.
const AFTER_PLANTS := DRAW_GAP * 50.0
## A kdo v pavučině visí, ten až po ní.
const AFTER_WEB := AFTER_PLANTS + DRAW_GAP
## O kolik metrů na zemi za domečkem je vidět místo, které je na obrázku o metr výš.
const DEPTH_PER_HEIGHT := 1.394
## Kolik bodů cesty, záhonů a kruhů vody unese ground.gdshader. Pole v něm mají stejnou délku.
const MOST_PATH_POINTS := 16
const MOST_SOILS := 8
const MOST_WATERS := 16
## Předsunutí před obrázek domečku, aby ho kuřátko uvnitř neprotínalo.
const IN_FRONT := 0.55
## Kdo je v domečku nejvýš takhle daleko od sedící mámy, stojí na stejně vysokém místě jako ona.
const SITS_CLOSE := 1.6
## Kde za dubem s veverkou nebo s úlem není kuřátko vidět: polovina šířky a hloubka. Dub tam
## zprůsvitní.
const HIDDEN_BY_TREE := Vector2(2.3, 5.5)
const TREE_SEEN_THROUGH := 0.6
const TREE_FADES := 3.0

## Kde v domečku sedí máma s kuřátky pod křídly. INF znamená nikde.
var sits_at: Vector2 = Vector2.INF
## Motýlci a pyl. Čas jim dává hlavní scéna.
var wildlife: Wildlife
## Podle čeho se rostliny rozmístí. Testy zkoušejí i jiná rozmístění, než jaké má hra.
var planting: int = 11
## Hnědá půda, kterou kuřátko vyhrabalo v trávě, viz DugView.holes. Kreslí ji zem, proto na ní
## sedí barva trávy, stíny i noc, a rostliny na ní zmizí.
var holes := PackedVector4Array():
	set = _show_holes

var _map: MapData
## Společná s MeadowPlants, hlína se rozlétá podle toho, co z ní po sázení zbylo.
var _random := RandomNumberGenerator.new()
var _plants: MeadowPlants
var _home_glow: MeshInstance3D
var _home_light: StandardMaterial3D
## Co roste v zarostlém průchodu, než ho kuřátko poseká, a nízké strniště, které po tom zůstane.
var _uncut := Node3D.new()
var _mown := Node3D.new()
var _ground := ShaderMaterial.new()
var _is_way_open: bool = false
var _is_soil_covered: bool = false
var _tree: Sprite3D
## Všechno, co na vyhrabané půdě přestane růst.
var _growing: Array[ShaderMaterial] = []
## Lucerny na mapě, svítí jen za šera a v noci.
var _lanterns: Array[Lantern] = []


## Dokud nejsou v louce, neuvolní je s ní.
func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		for part: Node3D in [_uncut, _mown]:
			if part.get_parent() == null:
				part.free()


func build(map: MapData) -> void:
	for step in build_steps(map):
		step.call()


## Celá stavba rozdělená na krátké kroky, aby mezi nimi mohla hra kreslit. Volají se všechny
## a popořadě, berou ze společné náhody. Do posledního z nich se louka nesmí používat.
func build_steps(map: MapData) -> Array[Callable]:
	_map = WormRocks.map_without(map)
	_random.seed = planting
	_plants = MeadowPlants.new(map, _random)
	var steps: Array[Callable] = [_build_ground]
	steps.append_array(_plants.steps(self, _uncut, _mown))
	for step in CROWD_STEPS:
		steps.append(_show_crowds.bind(step))
	steps.append(_show_uncut)
	steps.append(_add_ways)
	steps.append(_find_growing)
	steps.append_array(in_parts(_place_things, _map.obstacles.size(), THINGS_AT_ONCE))
	steps.append(_place_wide_things)
	if _map.has_home():
		steps.append(_build_house)
	steps.append(_place_scenery)
	steps.append(_show_shadows)
	steps.append(_add_wildlife)
	return steps


## Rozdělí count opakování do kroků po nejvýš most. Práce dostane, od kterého do kterého má jít.
static func in_parts(work: Callable, count: int, most: int) -> Array[Callable]:
	var parts: Array[Callable] = []
	for from in range(0, count, most):
		parts.append(work.bind(from, mini(from + most, count)))
	return parts


## Kde ve 3D stojí postava. Domeček je obrázek, jeho podlaha proto leží v rovině obrázku.
func stand_at(point: Vector2) -> Vector3:
	if point.distance_to(sits_at) < SITS_CLOSE:
		return on_floor(sits_at) + Vector3(point.x - sits_at.x, 0, point.y - sits_at.y)
	return on_floor(point) if _map.is_on_home(point) else Vector3(point.x, 0, point.y)


## Suchá zem. Leknín se nepočítá.
func is_dry(point: Vector2) -> bool:
	return _map.is_dry(point, 0.0)


## Místo na podlaze domečku, i kousek vedle té, po které chodí kuřátko.
func on_floor(point: Vector2) -> Vector3:
	var up := maxf(0.0, (_map.home.y - point.y) / DEPTH_PER_HEIGHT)
	return Vector3(point.x, 0, _map.home.y) + Picture.along() * up + Picture.toward() * IN_FRONT


## Kde rostou květiny, zarostlý průchod se nepočítá.
func flowers() -> PackedVector2Array:
	return _plants.flowers()


## Lucerna, kolem které je právě kruh světla, nebo null.
func shining_lantern() -> Lantern:
	for lantern in _lanterns:
		if lantern.light_around() > 0.0:
			return lantern
	return null


func nest() -> Vector2:
	return _map.nest()


## Jiná fotografie rodiny na stěně domečku, přesně přes tu namalovanou. S jiným rohem corner jiný
## kus domečku.
func hang_photo(picture: String, corner: Vector2 = PHOTO_CORNER) -> Sprite3D:
	return hang_on_house(self, picture, _map.home, corner)


static func hang_on_house(
	parent: Node3D, picture: String, home: Vector2, corner: Vector2 = PHOTO_CORNER
) -> Sprite3D:
	var house := Picture.texture("scenery/coop").get_size()
	var photo := Picture.stand(parent, picture, home, 1.0, 0.0)
	var pixels := photo.texture.get_size()
	photo.pixel_size = HOUSE_WIDTH / house.x
	photo.offset = Vector2(
		corner.x - house.x / 2.0, house.y * (1.0 - HOUSE_SINK) - corner.y - pixels.y
	)
	photo.position += Picture.toward() * 0.02
	photo.sorting_offset = 1.0
	return photo


## Zobrazí, co se na mapě mění: posekanou trávu, odkrytou hlínu a světlo v domečku i v lucerně.
func refresh(grass_left: float, darkness: float, is_soil_covered: bool = false) -> void:
	if _is_soil_covered != is_soil_covered:
		_is_soil_covered = is_soil_covered
		_show_soils()
	var gate_grass := _plants.gate_grass
	for i in gate_grass.size():
		gate_grass[i].visible = i < roundi(grass_left * gate_grass.size())
	if _is_way_open != (grass_left <= 0.0):
		_open_ways(grass_left <= 0.0)
	if _home_glow:
		_home_glow.visible = darkness > 0.0
		_home_light.albedo_color = Color(1.0, 1.0, 1.0, darkness)
	for lantern in _lanterns:
		lantern.shine(darkness)


func _show_holes(now: PackedVector4Array) -> void:
	if now == holes:
		return
	holes = now.duplicate()
	var all := now.duplicate()
	all.resize(DugView.MOST)
	for paint: ShaderMaterial in [_ground] + _growing:
		paint.set_shader_parameter("holes", all)
		paint.set_shader_parameter("hole_count", now.size())


## Dub s veverkou i ten s úlem jsou velké a kuřátko za nimi zmizí celé. Dokud tam je, je přes ně
## vidět.
func show_behind_tree(at: Vector2, delta: float) -> void:
	if _tree == null:
		return
	var away := Vector2(_tree.position.x, _tree.position.z) - at
	var is_behind := absf(away.x) < HIDDEN_BY_TREE.x and away.y > 0.0
	is_behind = is_behind and away.y < HIDDEN_BY_TREE.y
	var wanted := TREE_SEEN_THROUGH if is_behind else 1.0
	_tree.modulate.a = move_toward(_tree.modulate.a, wanted, TREE_FADES * delta)
	# Průsvitný obrázek nesmí psát do hloubky, jinak by kuřátko za ním zůstalo schované.
	var is_whole := _tree.modulate.a >= 1.0
	_tree.alpha_cut = (
		SpriteBase3D.ALPHA_CUT_OPAQUE_PREPASS if is_whole else SpriteBase3D.ALPHA_CUT_DISABLED
	)
	# A kreslí se až po rostlinách za ním, jinak by mu tráva přemalovala korunu.
	_tree.sorting_offset = 0.0 if is_whole else DRAW_GAP * (_plants.crowds.size() + 1)


## Žížalka vykoukne, když ji kuřátko najde u kmene nebo v záhonu.
func show_worm(at: Vector2, is_rainbow: bool) -> void:
	# Hned před kmenem, v záhonu vedle kuřátka, aby byla vidět, ale pořád v hlíně.
	var place := at + BEFORE_LOG
	var soil := _map.soil_at(at)
	if soil >= 0:
		place = at + Vector2(0.75, 0.3)
		var center := _map.soil_center(soil)
		if center.x < at.x:
			place.x = at.x - 0.75
		place = center + (place - center).limit_length(_map.soils[soil].z * 0.9)
	_peek(place, is_rainbow, FOUND_SECONDS)


## Žížalka sama vykoukne z hlíny, chvíli se rozhlíží a schová se.
func peek_worm(at: Vector2) -> void:
	_peek(at + Vector2(0, 0.2), false, WormBody.PEEK_SECONDS)


func _peek(at: Vector2, is_rainbow: bool, seconds: float) -> void:
	var worm := WormBody.new(at, WORM_SIZE)
	worm.is_rainbow = is_rainbow
	add_child(worm)
	var tween := worm.create_tween()
	tween.tween_method(worm.peek_once, 0.0, 1.0, seconds)
	tween.tween_callback(worm.queue_free)


## Zlomený srp: čepel i rukojeť odskočí každá jinam a zmizí v trávě.
func drop_sickle(at: Vector2) -> void:
	var image: Texture2D = load("res://assets/ui/sickle.svg")
	var size := image.get_size()
	for i in 2:
		var part := Picture.carried(self, image, 0.95)
		part.region_enabled = true
		part.region_rect = Rect2(0, size.y * 0.58 * i, size.x, size.y * (0.58 if i == 0 else 0.42))
		part.no_depth_test = true
		var side := 1.0 - 2.0 * i
		var from := Vector3(at.x, 1.75 - 0.4 * i, at.y + 0.3)
		Picture.fly(part, from, from + Vector3(1.25 * side, -1.5, 0.35), 0.7, 0.8)
		var tween := part.create_tween()
		tween.tween_interval(1.5)
		tween.tween_property(part, "modulate:a", 0.0, 0.5)
		tween.tween_callback(part.queue_free)


## Hlína nebo tráva odletující při hrabání.
func scatter_dirt(at: Vector2, color: Color) -> void:
	for _i in 9:
		var crumb := Picture.dot(self, _random.randf_range(0.07, 0.14), color)
		var from := Vector3(at.x, 0.1, at.y)
		var away := Vector3(_random.randf_range(-0.7, 0.7), 0.0, _random.randf_range(-0.7, 0.7))
		Picture.fly(crumb, from, from + away, 0.5, 0.45)
		crumb.create_tween().tween_callback(crumb.queue_free).set_delay(1.2)


func _build_ground() -> void:
	var material := _ground
	material.shader = load("res://world/ground.gdshader")
	var waters := waters_of(_map)
	material.set_shader_parameter("grass", Picture.texture("ground/grass"))
	material.set_shader_parameter("earth", Picture.texture("ground/soil"))
	material.set_shader_parameter("noises", Picture.texture("ground/noise"))
	material.set_shader_parameter("half_size", _map.half_size)
	material.set_shader_parameter("path_half_width", _map.path_half_width)
	_show_soils()
	material.set_shader_parameter("water_count", _fitting(waters.size(), MOST_WATERS))
	# Pole v shaderu mají pevnou délku, zbytek se doplní nulami.
	var soils := _map.soils.duplicate()
	soils.resize(MOST_SOILS)
	waters.resize(MOST_WATERS)
	material.set_shader_parameter("soils", soils)
	material.set_shader_parameter("waters", waters)
	var mesh := PlaneMesh.new()
	mesh.size = _map.half_size * 2.0 + Vector2(50, 38)
	mesh.material = material
	var ground := MeshInstance3D.new()
	ground.mesh = mesh
	add_child(ground)


func _show_soils() -> void:
	var count := 0 if _is_soil_covered else _fitting(_map.soils.size(), MOST_SOILS)
	_ground.set_shader_parameter("soil_count", count)


func _show_crowds(step: int) -> void:
	var pictures := _plants.crowds.keys()
	var share := pictures.size() / float(CROWD_STEPS)
	for i in range(int(share * step), int(share * (step + 1))):
		var picture: String = pictures[i]
		var is_tree := picture.begins_with("scenery/")
		var crowd := Picture.crowd(
			self, picture, _plants.crowds[picture], 0.04 if is_tree else 0.15
		)
		# Pevné pořadí kreslení: stromy první, rostliny poslední. Jinak by se s pohybem kamery
		# měnilo a měkké okraje trávy by před domečkem a kameny blikaly.
		crowd.sorting_offset = DRAW_GAP * (i + 1) * (-1.0 if is_tree else 1.0)


func _show_uncut() -> void:
	for picture in _plants.uncut_crowds:
		var sink := 0.04 if picture.begins_with("scenery/") else 0.15
		Picture.crowd(_uncut, picture, _plants.uncut_crowds[picture], sink)


func _add_ways() -> void:
	add_child(_uncut)
	add_child(_mown)
	_open_ways(false)


## Rostliny, na kterých holes něco mění. Stromy ne, pod těmi se hrabat nedá.
func _find_growing() -> void:
	for crowd: MultiMeshInstance3D in find_children("*", "MultiMeshInstance3D", true, false):
		var paint := crowd.multimesh.mesh.surface_get_material(0) as ShaderMaterial
		if paint and paint.get_shader_parameter("yields") == 1.0 and not _growing.has(paint):
			_growing.append(paint)


## Cestička vede průchodem dál za okraj mapy. V zarostlém až potom, co ho kuřátko poseká.
func _open_ways(is_open: bool) -> void:
	_is_way_open = is_open
	_uncut.visible = not is_open
	_mown.visible = is_open
	var path := path_of(_map, is_open)
	_ground.set_shader_parameter("path_count", _fitting(path.size(), MOST_PATH_POINTS))
	path.resize(MOST_PATH_POINTS)
	_ground.set_shader_parameter("path_points", path)


## Cestička i s pokračováním za otevřenými přechody.
static func path_of(map: MapData, is_open: bool) -> PackedVector2Array:
	var path := map.path.duplicate()
	for gate in map.gates:
		if path.is_empty() or (gate.is_closed_at_first() and not is_open):
			continue
		var beyond := gate.place + out_of(gate) * WAY_LENGTH
		if gate.place.distance_to(path[0]) < gate.place.distance_to(path[path.size() - 1]):
			path.insert(0, beyond)
		else:
			path.append(beyond)
	return path


## Voda na mapě jako kruhy: x, y a poloměr.
static func waters_of(map: MapData) -> PackedVector3Array:
	var waters := PackedVector3Array()
	for obstacle in map.obstacles:
		if obstacle.kind == MapData.WATER:
			waters.append(Vector3(obstacle.position.x, obstacle.position.y, obstacle.radius))
	return waters


## Co se do shaderu nevejde, se nenakreslí. Bez oříznutí by rozbilo celou zem.
static func _fitting(count: int, most: int) -> int:
	if count > most:
		push_error("Zem unese nejvýš %d míst, mapa jich má %d." % [most, count])
	return mini(count, most)


## Kterým směrem průchod z mapy vede.
static func out_of(gate: GateData) -> Vector2:
	return Vector2(signf(gate.place.x), 0.0)


## Stromy, kameny a další věci, kterými se nedá projít.
func _place_things(from: int, to: int) -> void:
	for obstacle: ObstacleData in _map.obstacles.slice(from, to):
		var at := obstacle.position + Vector2(0, obstacle.radius * 0.7)
		if obstacle.kind == &"tree":
			_plants.shade(2.0, obstacle.position + Vector2(0, 0.4))
			at = obstacle.position + Vector2(0, 0.75)
			_tree = Picture.stand(self, "scenery/hollow_tree", at, 5.6, 0.05)
			Picture.cast_from(_tree)
		elif obstacle is RockData:
			# Ten jde odvalit, kreslí ho RockView.
			continue
		elif obstacle.kind == &"rock":
			var picture := "scenery/rock" if obstacle.radius > 0.6 else "scenery/pebble"
			_plants.shade(obstacle.radius * 1.3, obstacle.position + Vector2(0, 0.2))
			Picture.cast_from(Picture.stand(self, picture, at, obstacle.radius * 2.5, 0.08))
		elif obstacle.kind == &"lantern":
			_plants.shade(LANTERN_WIDTH * 0.55, obstacle.position + Vector2(0, 0.1))
			var lantern := Lantern.new()
			add_child(lantern)
			lantern.build(at, LANTERN_WIDTH)
			_lanterns.append(lantern)
		elif THINGS.has(obstacle.kind):
			var thing: String = THINGS[obstacle.kind][0]
			var width: float = THINGS[obstacle.kind][1]
			_plants.shade(minf(width * 0.55, 1.6), obstacle.position + Vector2(0, 0.1))
			var picture := Picture.stand(self, thing, at, width, 0.05)
			Picture.cast_from(picture)
			if obstacle.position == _map.places.get(&"hive_tree", Vector2.INF):
				_tree = picture


func _place_wide_things() -> void:
	var wide: Dictionary[StringName, Array] = {}
	for obstacle in _map.obstacles:
		if WIDE_THINGS.has(obstacle.kind):
			if not wide.has(obstacle.kind):
				wide[obstacle.kind] = []
			wide[obstacle.kind].append(obstacle.position)
	for kind in wide:
		_place_wide(kind, wide[kind])


func _place_wide(kind: StringName, places: Array) -> void:
	var middle := Vector2.ZERO
	for place: Vector2 in places:
		middle += place / places.size()
	var picture: String = WIDE_THINGS[kind][0]
	var width: float = WIDE_THINGS[kind][1]
	Picture.cast_from(Picture.stand(self, picture, middle + Vector2(0, 0.4), width, 0.05))
	_plants.shade(width * 0.5, middle)


func _build_house() -> void:
	# Tma pod podlahou, bez ní by domeček na svých nohách visel ve vzduchu.
	var back := _map.home.y - HOUSE_LEGS
	for obstacle in _map.obstacles:
		if obstacle.kind == &"house" and obstacle.radius < 1.2 and obstacle.position.y > back:
			for _i in 2:
				_plants.shade(obstacle.radius * 1.7, obstacle.position)
	Picture.cast_from(Picture.stand(self, "scenery/coop", _map.home, HOUSE_WIDTH, HOUSE_SINK))
	# Večer se v domečku rozsvítí, aby bylo jasné, kam jít spát.
	_home_glow = Picture.dot(self, 6.8, Color(1.0, 0.72, 0.3, 0.75), true)
	_home_glow.sorting_offset = 5.0
	_home_light = _home_glow.mesh.surface_get_material(0)
	_home_glow.rotation.x = Picture.TILT
	_home_glow.position = Vector3(_map.home.x + 0.6, 2.3, _map.home.y - 1.2)


## Ozdoby, které určuje mapa.
func _place_scenery() -> void:
	for thing in _map.scenery:
		var standing := Picture.stand(self, thing.picture, thing.position, thing.width)
		Picture.lift(standing, thing.lift)
		if Picture.casts(thing.picture):
			Picture.cast_from(standing)


func _show_shadows() -> void:
	Picture.shadows(self, _plants.shadows)


func _add_wildlife() -> void:
	wildlife = Wildlife.new(_map.half_size)
	add_child(wildlife)
