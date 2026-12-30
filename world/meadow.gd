class_name Meadow
extends Node3D
## Obraz jedné mapy podle jejího popisu. O pravidlech hry nic neví.
## Co se na mapě mění úkoly, patří do jejího příběhu, viz Story.

const PATCH_AREA := 13.75
const TUFTS: Array[String] = ["plants/tuft", "plants/tuft_wide"]
const TREES_PER_METER := 5.0
## Co v záhoncích roste, ale nekvete.
const GREENS: Array[StringName] = [&"fern", &"leaves"]
## O kolik je širší trs trávy, který roste místo květiny.
const TUFT_FOR_FLOWER := 1.5
## Kolem čeho roste nízká tráva.
const RINGED: Array[StringName] = [
	&"rock", &"tree", &"mailbox", &"lantern", &"bowl", &"stump", &"nest", &"thorns"
]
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
## Trsy vysoké trávy v jednom kruhu překážky: místo vůči středu.
const CLUMP: Array[Vector2] = [
	Vector2(-0.45, -0.5),
	Vector2(0.5, -0.4),
	Vector2(0.0, 0.05),
	Vector2(-0.5, 0.5),
	Vector2(0.45, 0.6)
]
const CLUMP_WIDTH := 2.5
const LANTERN_WIDTH := 1.6
## Kolik kusů má trs podrostu a jak jsou široké. Co tu není, je jako květina v záhonku.
const UNDERGROWTH: Dictionary[StringName, Vector3] = {
	&"fern": Vector3(3, 0.7, 0.95),
	&"mushrooms": Vector3(2, 0.7, 0.95),
	&"leaf": Vector3(6, 0.26, 0.38),
}
## Nízké trsy podél cesty na metr, a jaký díl z nich kvete.
const HEM_TUFTS := 5.0
const HEM_FLOWERS := 0.14
## Kolik jednotlivých rostlin se na metru čtverečním zkusí zasadit, některé se nevejdou.
const STRAYS := 2.2
## Kolem míst úkolů a věcí, na které hráč kouká, zůstává volno: poloměr v metrech. Volno je posunuté
## k hráči, protože co roste před věcí, to ji zakrývá.
const CLEAR := 1.4
## Podle začátku jména místa, třeba burrow_1. Dírou v křoví je vidět i to, co roste za ním.
const CLEAR_MORE: Dictionary[StringName, float] = {
	&"web": 2.7, &"den": 2.0, &"leaves": 2.0, &"thicket": 3.0, &"burrow": 3.0, &"tree": 3.0
}
const CLEAR_IN_FRONT := 0.4
## Kolik místa zůstane kolem kamene, který jde odvalit.
const ROCK_ROOM := 0.6
const GATE_TUFTS := 9
## Průchod do jiné mapy: jak daleko vede za okraj, kde začíná a jak široko je v něm posekáno.
const WAY_LENGTH := 14.0
const WAY_START := -1.8
const WAY_UP := 1.0
const WAY_DOWN := 2.2
const MOWN_TUFTS := 110
const HEM_EVERY := 0.2
const HOUSE_WIDTH := 8.0
const HOUSE_GAP := 0.18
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
## Kolik místa kolem vlčího pelíšku zůstane bez rostlin.
const BED_HEM := 0.75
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
## Kde za dubem s veverkou není kuřátko vidět: polovina šířky a hloubka. Dub tam zprůsvitní.
const HIDDEN_BY_TREE := Vector2(2.3, 5.5)
const TREE_SEEN_THROUGH := 0.6
const TREE_FADES := 3.0

## Kde v domečku sedí máma s kuřátky pod křídly. INF znamená nikde.
var sits_at: Vector2 = Vector2.INF
## Motýlci a pyl. Čas jim dává hlavní scéna.
var wildlife: Wildlife
## Podle čeho se rostliny rozmístí. Testy zkoušejí i jiná rozmístění, než jaké má hra.
var planting: int = 11

var _map: MapData
var _random := RandomNumberGenerator.new()
var _home_glow: MeshInstance3D
var _home_light: StandardMaterial3D
## Rostliny a stromy rozdělené podle obrázku, viz Picture.crowd.
var _crowds: Dictionary[String, PackedVector3Array] = {}
var _shadows := PackedVector3Array()
## Tráva v zarostlém přechodu, s každým seknutím jí ubude.
var _gate_grass: Array[Sprite3D] = []
## Co roste v zarostlém průchodu, než ho kuřátko poseká, a nízké strniště, které po tom zůstane.
var _uncut := Node3D.new()
var _mown := Node3D.new()
var _uncut_crowds: Dictionary[String, PackedVector3Array] = {}
var _ratios: Dictionary[String, float] = {}
var _ground := ShaderMaterial.new()
var _is_way_open: bool = false
## Kde má vlk pelíšek a kuřátka travnatý domeček, INF na mapě bez něj.
var _bed: Vector2
var _nest: Vector2
## Kde stojí pavučina, INF na mapě bez ní.
var _web: Vector2
## Dub, pod který padají žaludy, INF na mapě bez něj.
var _acorn_oak: Vector2
var _is_soil_covered: bool = false
var _tree: Sprite3D
## Místa, kde nemá růst nic navíc: x, y a poloměr.
var _clear := PackedVector3Array()
## Lucerny na mapě, svítí jen za šera a v noci.
var _lanterns: Array[Lantern] = []


func build(map: MapData) -> void:
	_map = WormRocks.map_without(map)
	_bed = map.places.get(WolfBed.PLACE, Vector2.INF)
	_nest = map.places.get(WebLevel.BED, Vector2.INF)
	_web = map.places.get(WebLevel.WEB, Vector2.INF)
	_acorn_oak = MouseAcorns.oak_of(map)
	_random.seed = planting
	_build_ground()
	_plant_patches()
	_plant_around_things()
	if _map.stone.is_finite():
		_plant_ring(_map.stone, _map.stone_radius + 0.15, 9)
	_plant_shores()
	_plant_edge()
	_plant_forest()
	_plant_dark_forest()
	_plant_tall_grass()
	_plant_mown_ways()
	_plant_undergrowth()
	_plant_corners()
	_find_clear_places()
	_plant_path_hem()
	_plant_strays()
	_plant_feet()
	_make_room_for_rocks(map)
	var order := 0.0
	for picture in _crowds:
		var sink := 0.04 if picture.begins_with("scenery/") else 0.15
		var crowd := Picture.crowd(self, picture, _crowds[picture], sink)
		# Pevné pořadí kreslení: stromy první, rostliny poslední. Jinak by se s pohybem kamery
		# měnilo a měkké okraje trávy by před domečkem a kameny blikaly.
		order += DRAW_GAP
		crowd.sorting_offset = -order if picture.begins_with("scenery/") else order
	for picture in _uncut_crowds:
		var sink := 0.04 if picture.begins_with("scenery/") else 0.15
		Picture.crowd(_uncut, picture, _uncut_crowds[picture], sink)
	add_child(_uncut)
	add_child(_mown)
	_open_ways(false)
	_place_things()
	if _map.has_home():
		_build_house()
	for thing in _map.scenery:
		var standing := Picture.stand(self, thing.picture, thing.position, thing.width)
		Picture.lift(standing, thing.lift)
		if Picture.casts(thing.picture):
			Picture.cast_from(standing)
	Picture.shadows(self, _shadows)
	wildlife = Wildlife.new(_map.half_size)
	add_child(wildlife)


## Kde ve 3D stojí postava. Domeček je obrázek, jeho podlaha proto leží v rovině obrázku.
func stand_at(point: Vector2) -> Vector3:
	if point.distance_to(sits_at) < SITS_CLOSE:
		return on_floor(sits_at) + Vector3(point.x - sits_at.x, 0, point.y - sits_at.y)
	return on_floor(point) if _map.is_on_home(point) else Vector3(point.x, 0, point.y)


## Místo na podlaze domečku, i kousek vedle té, po které chodí kuřátko.
func on_floor(point: Vector2) -> Vector3:
	var up := maxf(0.0, (_map.home.y - point.y) / DEPTH_PER_HEIGHT)
	return Vector3(point.x, 0, _map.home.y) + Picture.along() * up + Picture.toward() * IN_FRONT


## Kde rostou květiny, zarostlý průchod se nepočítá.
func flowers() -> PackedVector2Array:
	var places := PackedVector2Array()
	for flower: StringName in _map.flowers + _map.edge_flowers:
		for place: Vector3 in _crowds.get("plants/" + flower, PackedVector3Array()):
			if flower not in GREENS and not places.has(Vector2(place.x, place.y)):
				places.append(Vector2(place.x, place.y))
	return places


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
	for i in _gate_grass.size():
		_gate_grass[i].visible = i < roundi(grass_left * _gate_grass.size())
	if _is_way_open != (grass_left <= 0.0):
		_open_ways(grass_left <= 0.0)
	if _home_glow:
		_home_glow.visible = darkness > 0.0
		_home_light.albedo_color = Color(1.0, 1.0, 1.0, darkness)
	for lantern in _lanterns:
		lantern.shine(darkness)


## Dub s veverkou je velký a kuřátko za ním zmizí celé. Dokud tam je, je přes něj vidět.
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
	_tree.sorting_offset = 0.0 if is_whole else DRAW_GAP * (_crowds.size() + 1)


## Žížalka vykoukne, když ji kuřátko najde.
func show_worm(at: Vector2) -> void:
	# Vedle kuřátka, aby byla vidět, ale pořád v hlíně.
	var place := at + Vector2(0.75, 0.3)
	var soil := _map.soil_at(at)
	if soil >= 0:
		var center := _map.soil_center(soil)
		if center.x < at.x:
			place.x = at.x - 0.75
		place = center + (place - center).limit_length(_map.soils[soil].z * 0.9)
	var worm := Picture.stand(self, "animals/worm", place, 0.75, 0.1)
	var tween := worm.create_tween()
	tween.tween_property(worm, "scale", Vector3.ONE, 0.15).from(Vector3(1, 0.1, 1))
	tween.tween_property(worm, "scale", Vector3(0.8, 0.05, 1), 0.25).set_delay(0.5)
	tween.tween_callback(worm.queue_free)


## Žížalka sama vykoukne z hlíny, chvíli se rozhlíží a schová se.
func peek_worm(at: Vector2) -> void:
	var worm := Picture.stand(self, "animals/worm", at + Vector2(0, 0.2), 0.75, 0.1)
	var tween := worm.create_tween()
	tween.tween_property(worm, "scale", Vector3.ONE, 0.3).from(Vector3(1, 0.05, 1))
	var sway := func(t: float) -> void: worm.rotation.z = 0.14 * sin(t * 3.0 * TAU)
	tween.tween_method(sway, 0.0, 1.0, 2.0)
	tween.tween_property(worm, "scale", Vector3(0.8, 0.05, 1), 0.25)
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
		var beyond := gate.place + _out_of(gate) * WAY_LENGTH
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
static func _out_of(gate: GateData) -> Vector2:
	return Vector2(signf(gate.place.x), 0.0)


## Průchod, který by rostlina zakryla, jinak null.
## Obrázky stojí, vyšší proto zakryje cestu i z dálky.
func _way_hidden_by(picture: String, at: Vector2, width: float) -> GateData:
	for gate in _map.gates:
		var along := (at - gate.place).dot(_out_of(gate))
		var down := at.y - gate.place.y
		var up := WAY_UP + 0.3 * sin(at.x * 2.1)
		if along < WAY_START or along > WAY_LENGTH or down < -up:
			continue
		var reach := _height(picture, width) * DEPTH_PER_HEIGHT + _map.path_half_width
		if down < maxf(WAY_DOWN, reach):
			return gate
	return null


## Výška obrázku, který je široký width metrů.
## Poměr stran si pamatuje, načítat obrázek pokaždé je pomalé.
func _height(picture: String, width: float) -> float:
	if not _ratios.has(picture):
		var size := Picture.texture(picture).get_size()
		_ratios[picture] = size.y / size.x
	return width * _ratios[picture]


## Posekaná tráva: po obou stranách cestičky zůstane nízké strniště.
func _plant_mown_ways() -> void:
	# Vlastní náhoda, aby se kvůli strništi neposunuly ostatní rostliny.
	var random := RandomNumberGenerator.new()
	random.seed = 5
	for gate in _map.gates:
		var places := PackedVector3Array()
		for _i in MOWN_TUFTS:
			var along := random.randf_range(WAY_START, WAY_LENGTH * 0.6)
			var down := random.randf_range(-WAY_UP - 0.6, WAY_DOWN + 1.0)
			var width := random.randf_range(0.42, 0.68)
			if absf(down) > _map.path_half_width + 0.15:
				var at := gate.place + _out_of(gate) * along
				places.append(Vector3(at.x, at.y + down, width))
		# Hustší lem vzadu zakryje paty vysoké trávy, která za průchodem zůstala stát.
		for i in int((WAY_LENGTH - WAY_START) / HEM_EVERY):
			var at := gate.place + _out_of(gate) * (WAY_START + i * HEM_EVERY)
			var up := WAY_UP + 0.3 * sin(at.x * 2.1) + random.randf_range(-0.2, 0.1)
			places.append(Vector3(at.x, at.y - up, random.randf_range(0.75, 1.1)))
		var parent: Node3D = _mown if gate.is_closed_at_first() else self
		Picture.crowd(parent, "plants/tuft", places, 0.15).sorting_offset = DRAW_GAP


## Záhonky: uprostřed hustě květiny jednoho druhu, mezi nimi a kolem nich nízká tráva.
func _plant_patches() -> void:
	# Na větší mapě je záhonků víc, aby louka nebyla prázdnější.
	var count := roundi(_map.half_size.x * _map.half_size.y / PATCH_AREA)
	for i in count:
		var out := Vector2.from_angle(TAU * i / count + _random.randf_range(-0.2, 0.2))
		var center := out * _random.randf_range(0.5, 0.86) * _map.half_size
		var kind := i * 2 % _map.flowers.size()
		for j in 34:
			var away := Vector2.from_angle(_random.randf() * TAU) * sqrt(_random.randf())
			var place := center + away * Vector2(1.5, 0.95)
			if not _is_free_grass(place, 0.3):
				continue
			var share := 1.0 - 0.35 * away.length()
			if j % 5 < 2 or away.length() > 0.85:
				_plant(_any(TUFTS), place, _random.randf_range(0.7, 1.0))
			else:
				var flower := _map.flowers[kind if j % 5 < 4 else kind + 1]
				_plant("plants/" + flower, place, _random.randf_range(0.5, 0.66) * share)


## Malé trsy na místech, která určuje mapa. Jsou nízké a dá se přes ně chodit.
func _plant_undergrowth() -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 7
	for center in _map.undergrowth:
		var kind := _map.undergrowth[center]
		var size: Vector3 = UNDERGROWTH.get(kind, Vector3(7, 0.46, 0.62))
		for i in int(size.x):
			var away := Vector2.from_angle(TAU * i / size.x + random.randf_range(-0.5, 0.5))
			away *= Vector2(0.95, 0.6) * random.randf_range(0.25, 1.0)
			if _is_free_grass(center + away, 0.15):
				var folder := "scenery/" if kind == &"leaf" else "plants/"
				_plant(folder + kind, center + away, random.randf_range(size.y, size.z))


## Nízká tráva obrůstá kameny, stromy a stěny domečku, aby nic neleželo na louce samo.
func _plant_around_things() -> void:
	for obstacle in _map.obstacles:
		if obstacle.kind in RINGED:
			_plant_ring(obstacle.position, obstacle.radius + 0.12, int(5 + obstacle.radius * 7.0))
	for i in _map.soils.size():
		_plant_ring(_map.soil_center(i), _map.soils[i].z + 0.35, 13)
	for obstacle in _map.obstacles:
		if obstacle.kind != &"house":
			continue
		for i in 24:
			var out := Vector2.from_angle(TAU * i / 24.0)
			var place := obstacle.position + out * (obstacle.radius + 0.15)
			# Ve stejné rovině jako obrázek domečku by se s ním tráva přela, co je vpředu.
			if absf(place.y - _map.home.y) < HOUSE_GAP:
				place.y = _map.home.y + HOUSE_GAP
			if out.y > 0.2 and _is_free_grass(place, 0.1) and not _map.is_on_home(place):
				_plant(_any(TUFTS), place, _random.randf_range(0.9, 1.3))


## Trsy rostou po skupinkách s mezerami, pravidelný věneček by vypadal uměle.
func _plant_ring(center: Vector2, radius: float, count: int) -> void:
	var turn := _random.randf() * TAU
	for i in count:
		var angle := turn + TAU * (i + _random.randf_range(-0.4, 0.4)) / count
		if sin(angle * 3.0 + turn) < -0.35:
			continue
		var place := center + Vector2.from_angle(angle) * (radius + _random.randf_range(-0.1, 0.2))
		if _map.ground_at(place) == MapData.GRASS and not _map.is_on_home(place):
			_plant(_any(TUFTS), place, _random.randf_range(0.6, 0.95))


## Kde kámen náhodně leží nebo se může skutálet, tam nic neroste, jen kolem něj nízká tráva.
func _make_room_for_rocks(map: MapData) -> void:
	var taken := PackedVector3Array()
	var lying: Array[RockData] = []
	for thing in map.obstacles:
		if WormRocks.is_scattered(map, thing):
			var rock := thing as RockData
			lying.append(rock)
			taken.append(_circle(rock.position, rock.radius + ROCK_ROOM))
			for place in rock.rolls_to:
				taken.append(_circle(place, rock.radius))
	if lying.is_empty():
		return
	for picture in _crowds:
		var kept := PackedVector3Array()
		for plant in _crowds[picture]:
			if not _is_in(taken, Vector2(plant.x, plant.y - CLEAR_IN_FRONT)):
				kept.append(plant)
		_crowds[picture] = kept
	for rock in lying:
		_plant_ring(rock.position, rock.radius + 0.12, int(5 + rock.radius * 7.0))


func _find_clear_places() -> void:
	for place in _map.places:
		var radius: float = CLEAR_MORE.get(StringName(place.get_slice("_", 0)), CLEAR)
		_clear.append(_circle(_map.places[place], radius))
	for place: Vector2 in [_map.bowl, _map.gift, _map.stone, _map.stump, _map.exit]:
		if place.is_finite():
			_clear.append(_circle(place, CLEAR))
	for thing in _map.scenery:
		_clear.append(_circle(thing.position, thing.width * 0.5 + 0.3))
	for obstacle in _map.obstacles:
		if obstacle.kind in RINGED:
			_clear.append(_circle(obstacle.position, obstacle.radius + 0.6))
		if obstacle is RockData:
			for place: Vector2 in (obstacle as RockData).rolls_to:
				_clear.append(_circle(place, obstacle.radius + 0.3))


func _circle(center: Vector2, radius: float) -> Vector3:
	return Vector3(center.x, center.y, radius)


## Zakrývala by rostlina na tomhle místě něco důležitého?
func _is_kept_clear(place: Vector2) -> bool:
	return _is_in(_clear, place - Vector2(0, CLEAR_IN_FRONT))


static func _is_in(circles: PackedVector3Array, place: Vector2) -> bool:
	for circle in circles:
		if place.distance_to(Vector2(circle.x, circle.y)) < circle.z:
			return true
	return false


## Trsy a kvítky podél cesty, aby hlína nekončila ostrým okrajem.
func _plant_path_hem() -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 21
	var path := _map.path
	for i in path.size() - 1:
		var way := path[i + 1] - path[i]
		var out := way.normalized().orthogonal()
		for _k in int(way.length() * HEM_TUFTS):
			var side := 1.0 if random.randf() < 0.5 else -1.0
			var far := _map.path_half_width + random.randf_range(0.02, 0.45)
			var place := path[i] + way * random.randf() + out * side * far
			if _map.ground_at(place) != MapData.GRASS or _map.is_on_home(place):
				continue
			if place.distance_to(_map.door) < 1.4 or _is_near_obstacle(place, 0.05):
				continue
			if _is_on_tracks(place):
				continue
			if random.randf() >= HEM_FLOWERS:
				_plant(TUFTS[random.randi() % 2], place, random.randf_range(0.4, 0.75))
			elif not _is_kept_clear(place):
				_plant("plants/" + _map.strays[1 + random.randi() % 2], place, 0.42)


## Jednotlivé kytky a trsy po celé louce, aby mezi záhonky nebylo prázdno.
func _plant_strays() -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 33
	var kinds: Array[StringName] = [&"tuft", &"tuft", &"tuft_wide", &"tuft"]
	kinds.append_array(_map.strays)
	for _i in int(_map.half_size.x * _map.half_size.y * STRAYS):
		var out := Vector2.from_angle(random.randf() * TAU) * sqrt(random.randf())
		var place := out * _map.half_size
		var kind := kinds[random.randi() % kinds.size()]
		var width := random.randf_range(0.38, 0.62)
		if not _is_free_grass(place, 0.25) or _is_kept_clear(place) or _is_by_soil(place, 0.45):
			continue
		_plant("plants/" + kind, place, width * (1.3 if kind.begins_with("tuft") else 1.0))


## Trs před stopami na cestě by je zakryl.
func _is_on_tracks(place: Vector2) -> bool:
	for thing in _map.scenery:
		var away := (place - thing.position).abs()
		if thing.picture in Picture.LYING and away.x < thing.width * 0.6 and away.y < 0.9:
			return true
	return false


func _is_by_soil(place: Vector2, gap: float) -> bool:
	for soil in _map.soils:
		if place.distance_to(Vector2(soil.x, soil.y)) < soil.z + gap:
			return true
	return false


## Tráva přímo před patou stromů a kamenů zakryje rovně useknutý spodek obrázku.
func _plant_feet() -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 8
	for obstacle in _map.obstacles:
		var wide := 0.0
		var front := obstacle.radius * 0.7
		if obstacle.kind == &"tree":
			wide = 2.3
			front = 0.75
		elif obstacle.kind == &"rock" and obstacle is not RockData:
			wide = obstacle.radius * 1.05
		elif obstacle.kind == &"lantern":
			wide = LANTERN_WIDTH * 0.12
		elif THINGS.has(obstacle.kind) and obstacle.kind != &"bowl":
			var width: float = THINGS[obstacle.kind][1]
			wide = width * (0.4 if obstacle.kind == &"bush" else 0.12)
		if wide <= 0.0:
			continue
		var count := maxi(3, int(wide * 6.0))
		for i in count:
			var x := lerpf(-wide, wide, (i + random.randf_range(0.2, 0.8)) / count)
			var place := obstacle.position + Vector2(x, front + random.randf_range(0.03, 0.14))
			if _map.ground_at(place) == MapData.GRASS:
				_plant(TUFTS[random.randi() % 2], place, random.randf_range(0.5, 0.85))


func _is_free_grass(place: Vector2, gap: float) -> bool:
	var is_by_ramp := place.distance_to(_map.door) < 1.6
	var is_inside := (place / _map.half_size).length() < 0.97 and not is_by_ramp
	return (
		is_inside and _map.ground_at(place) == MapData.GRASS and not _is_near_obstacle(place, gap)
	)


## Vzadu u rybníka roste rákos, kolem dokola tráva a na hladině plavou lekníny.
func _plant_shores() -> void:
	for obstacle in _map.obstacles:
		if obstacle.kind != &"water":
			continue
		var count := int(obstacle.radius * 11.0)
		for i in count:
			var side := Vector2.from_angle(TAU * i / count + _random.randf_range(-0.08, 0.08))
			var place := (
				obstacle.position + side * (obstacle.radius + _random.randf_range(0.1, 0.4))
			)
			if _map.ground_at(place) != MapData.GRASS or _is_near_obstacle(place, 0.05):
				continue
			var wave := sin(place.x * 1.7 + place.y * 2.3)
			if side.y < -0.1 and wave > 0.1:
				_plant("plants/reeds", place, _random.randf_range(0.85, 1.15))
			elif side.y < 0.5 and wave > -0.5:
				_plant("plants/meadow_grass", place, _random.randf_range(0.7, 1.0))
			if wave > -0.75:
				_plant(_any(TUFTS), place + Vector2(0, 0.08), _random.randf_range(0.8, 1.2))
	for lily in _map.lilies:
		_plant("plants/lily", Vector2(lily.x, lily.y), lily.z)


## Vysoká tráva, která louku ohraničuje. Květiny z ní vykukují po skupinkách.
func _plant_edge() -> void:
	var bushes := _map.border_bushes(0.6)
	var rows := _edge_rows()
	for i in bushes.size():
		# Kde okraj protíná jezero, je místo trávy voda.
		if _map.water_distance(bushes[i]) < 0.3:
			continue
		for row in rows:
			var nudge := Vector2(_random.randf_range(-0.2, 0.2), _random.randf_range(-0.15, 0.15))
			var place := bushes[i] * (1.0 + 0.045 * row) + nudge
			_plant("plants/meadow_grass", place, _random.randf_range(1.3, 1.7) + 0.2 * row)
		if i % 10 < 5:
			var flower := _map.edge_flowers[int(i / 10.0) % _map.edge_flowers.size()]
			var place := bushes[i] * _random.randf_range(0.965, 1.0)
			_plant("plants/" + flower, place, _random.randf_range(0.6, 0.85))
		_plant(_any(TUFTS), bushes[i] * 0.965, _random.randf_range(0.9, 1.3))


## Na větší mapě vidí kamera dál do rohů, pás trávy je proto širší.
func _edge_rows() -> int:
	return maxi(4, ceili(_map.half_size.x / 3.75))


## Vpředu pokračuje tráva z okraje až tam, kam kamera dohlédne, jinak by v dolních rozích
## obrazovky byla holá zem. Sází se poslední, aby se náhodou neposunuly ostatní rostliny.
func _plant_corners() -> void:
	var rows := _edge_rows()
	for bush in _map.border_bushes(0.6):
		if bush.y < 0.0:
			continue
		# Kde okraj protíná jezero, chybí celý pás a na souši za vodou se musí dosázet.
		var row := 0 if _map.water_distance(bush) < 0.3 else rows
		while FollowCamera.reaches(bush * (1.0 + 0.045 * (row - 2)), _map.half_size):
			var nudge := Vector2(_random.randf_range(-0.2, 0.2), _random.randf_range(-0.15, 0.15))
			var place := bush * (1.0 + 0.045 * row) + nudge
			if _map.water_distance(place) > 0.5:
				var width := _random.randf_range(1.3, 1.7) + 0.2 * mini(row, rows - 1)
				_plant("plants/meadow_grass", place, width)
			row += 1


## Stromy rostou jen vzadu a po stranách, aby nezakryly kuřátko.
func _plant_forest() -> void:
	for _i in roundi((_map.half_size.x + _map.half_size.y) * TREES_PER_METER):
		var out := Vector2.from_angle(_random.randf() * TAU)
		var place := out * (_map.half_size + Vector2.ONE * _random.randf_range(1.6, 9.0))
		if place.y > 3.0 and absf(place.x) < _map.half_size.x + 2.5:
			continue
		if _map.water_distance(place) < 0.5:
			continue
		var kind := _map.forest[_random.randi() % _map.forest.size()]
		var width := _random.randf_range(3.4, 4.6) * (0.75 if kind == &"spruce" else 1.0)
		if _way_hidden_by("scenery/" + kind, place, width) == null:
			_shade(width * 0.4, place)
		_plant("scenery/" + kind, place, width)


## Tmavý les, kterým se neprojde. Stromů je moc, proto se kreslí najednou.
func _plant_dark_forest() -> void:
	for obstacle in _map.obstacles:
		if obstacle.kind == &"dark_spruce":
			_shade(2.2, obstacle.position)
			_plant("scenery/spruce_dark", obstacle.position, _random.randf_range(2.8, 3.4))
	for gate in _map.gates:
		if not gate.trees.is_empty():
			_plant_gate_trees(gate)


## Stromy, které průchod zavírají. Zmizí najednou, i se stíny.
func _plant_gate_trees(gate: GateData) -> void:
	var trees := PackedVector3Array()
	var shadows := PackedVector3Array()
	for at in gate.trees:
		var width := _random.randf_range(2.8, 3.4)
		trees.append(Vector3(at.x, at.y, width if _random.randf() < 0.5 else -width))
		shadows.append(Vector3(at.x, at.y, 2.2))
	Picture.shadows(_uncut, shadows)
	Picture.crowd(_uncut, "scenery/spruce_dark", trees, 0.04).sorting_offset = -DRAW_GAP


## Husté neprůchozí trsy. V zarostlém přechodu jsou zvlášť, protože půjdou posekat.
func _plant_tall_grass() -> void:
	for obstacle in _map.obstacles:
		if obstacle.kind == &"tall_grass":
			for nudge in CLUMP:
				var width := CLUMP_WIDTH * _random.randf_range(0.9, 1.15)
				_plant("plants/tall_grass", obstacle.position + nudge * obstacle.radius, width)
	for gate in _map.gates:
		if not gate.is_overgrown:
			continue
		for i in GATE_TUFTS:
			var side := (i * 4 % GATE_TUFTS) / float(GATE_TUFTS - 1) * 2.0 - 1.0
			var at := gate.place + Vector2((i % 3 - 1) * 0.45, side * gate.reach * 1.5)
			_gate_grass.append(Picture.stand(self, "plants/tall_grass", at, CLUMP_WIDTH, 0.1))


## Stromy, kameny a další věci, kterými se nedá projít.
func _place_things() -> void:
	var wide: Dictionary[StringName, Array] = {}
	for obstacle in _map.obstacles:
		var at := obstacle.position + Vector2(0, obstacle.radius * 0.7)
		if WIDE_THINGS.has(obstacle.kind):
			if not wide.has(obstacle.kind):
				wide[obstacle.kind] = []
			wide[obstacle.kind].append(obstacle.position)
		elif obstacle.kind == &"tree":
			_shade(2.0, obstacle.position + Vector2(0, 0.4))
			at = obstacle.position + Vector2(0, 0.75)
			_tree = Picture.stand(self, "scenery/hollow_tree", at, 5.6, 0.05)
			Picture.cast_from(_tree)
		elif obstacle is RockData:
			# Ten jde odvalit, kreslí ho RockView.
			continue
		elif obstacle.kind == &"rock":
			var picture := "scenery/rock" if obstacle.radius > 0.6 else "scenery/pebble"
			_shade(obstacle.radius * 1.3, obstacle.position + Vector2(0, 0.2))
			Picture.cast_from(Picture.stand(self, picture, at, obstacle.radius * 2.5, 0.08))
		elif obstacle.kind == &"lantern":
			_shade(LANTERN_WIDTH * 0.55, obstacle.position + Vector2(0, 0.1))
			var lantern := Lantern.new()
			add_child(lantern)
			lantern.build(at, LANTERN_WIDTH)
			_lanterns.append(lantern)
		elif THINGS.has(obstacle.kind):
			var thing: String = THINGS[obstacle.kind][0]
			var width: float = THINGS[obstacle.kind][1]
			_shade(minf(width * 0.55, 1.6), obstacle.position + Vector2(0, 0.1))
			Picture.cast_from(Picture.stand(self, thing, at, width, 0.05))
	for kind in wide:
		_place_wide(kind, wide[kind])


func _place_wide(kind: StringName, places: Array) -> void:
	var middle := Vector2.ZERO
	for place: Vector2 in places:
		middle += place / places.size()
	var picture: String = WIDE_THINGS[kind][0]
	var width: float = WIDE_THINGS[kind][1]
	Picture.cast_from(Picture.stand(self, picture, middle + Vector2(0, 0.4), width, 0.05))
	_shade(width * 0.5, middle)


func _shade(radius: float, at: Vector2) -> void:
	_shadows.append(Vector3(at.x, at.y, radius))


func _plant(picture: String, at: Vector2, width: float) -> void:
	var place := Vector3(at.x, at.y, width if _random.randf() < 0.5 else -width)
	# Vysoká tráva je překážka, ta musí zůstat vidět všude.
	var is_wall := picture == "plants/tall_grass"
	# V pelíšku nic neroste. Až po náhodě, aby se kvůli němu neposunuly ostatní rostliny.
	if at.distance_to(_bed) < WolfBed.RADIUS + BED_HEM or NestView.covers(_nest, at):
		return
	if not is_wall and (NestView.is_beside(_nest, at) or MouseAcorns.is_among(_acorn_oak, at)):
		return
	# Květy by se s tenkou pavučinou pletly, místo nich tam roste jen nízká tráva.
	if WebStory.is_seen_through(_web, at) and _blooms(picture):
		picture = TUFTS[0 if place.z > 0.0 else 1]
		place.z *= TUFT_FOR_FLOWER
	var crowds := _crowds
	var gate := null if is_wall else _way_hidden_by(picture, at, width)
	if gate != null:
		var is_tree := picture.begins_with("scenery/")
		if not gate.is_closed_at_first() or (gate.is_overgrown and is_tree):
			return
		crowds = _uncut_crowds
	var places: PackedVector3Array = crowds.get(picture, PackedVector3Array())
	places.append(place)
	crowds[picture] = places


## Rostlina s květy, ať roste v záhonku, na okraji, nebo v podrostu.
func _blooms(picture: String) -> bool:
	var plant := StringName(picture.trim_prefix("plants/"))
	return plant not in GREENS and (plant in _map.flowers or plant in _map.edge_flowers)


func _any(names: Array[String]) -> String:
	return names[_random.randi() % names.size()]


func _is_near_obstacle(place: Vector2, gap: float) -> bool:
	if place.distance_to(_map.stone) < _map.stone_radius + gap:
		return true
	for obstacle in _map.obstacles:
		var size := obstacle.radius
		if obstacle.kind == &"dark_spruce":
			# Kytky rostou až ke kmeni, i když se kuřátko zastaví dál, u větví.
			size = minf(size, GateData.TREE_RADIUS)
		if place.distance_to(obstacle.position) < size + gap:
			return true
	for gate in _map.gates:
		for tree in gate.trees:
			if place.distance_to(tree) < GateData.TREE_RADIUS + gap:
				return true
	return false


func _build_house() -> void:
	# Tma pod podlahou, bez ní by domeček na svých nohách visel ve vzduchu.
	var back := _map.home.y - HOUSE_LEGS
	for obstacle in _map.obstacles:
		if obstacle.kind == &"house" and obstacle.radius < 1.2 and obstacle.position.y > back:
			for _i in 2:
				_shade(obstacle.radius * 1.7, obstacle.position)
	Picture.cast_from(Picture.stand(self, "scenery/coop", _map.home, HOUSE_WIDTH, HOUSE_SINK))
	# Večer se v domečku rozsvítí, aby bylo jasné, kam jít spát.
	_home_glow = Picture.dot(self, 6.8, Color(1.0, 0.72, 0.3, 0.75), true)
	_home_glow.sorting_offset = 5.0
	_home_light = _home_glow.mesh.surface_get_material(0)
	_home_glow.rotation.x = Picture.TILT
	_home_glow.position = Vector3(_map.home.x + 0.6, 2.3, _map.home.y - 1.2)
