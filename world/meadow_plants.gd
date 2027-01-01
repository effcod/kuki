class_name MeadowPlants
extends RefCounted
## Sází na louku rostliny, stromy a měkké stíny pod věcmi. Kde smí něco růst, říká FreeGrass.
## Louka je při každém spuštění stejná: každá rostlina si v _plant() bere ze společné náhody. Nová
## výsadba proto patří až za ty dnešní, těsně před _make_room_for_things(): změní pak jen trávu
## kolem rozházených kamenů a trsů, jinak všechno, co se sází po ní.
## Sází se po krocích, viz Meadow.build_steps().

## Kolik záhonků, keřů okraje, stromů a jednotlivých rostlin se zkusí v jednom kroku stavby.
const PATCHES_AT_ONCE := 4
const BUSHES_AT_ONCE := 25
const TREES_AT_ONCE := 64
const STRAYS_AT_ONCE := 150
const PATCH_AREA := 13.75
const TREES_PER_METER := 5.0
## Co v záhoncích roste, ale nekvete.
const GREENS: Array[StringName] = [&"fern", &"leaves"]
## O kolik je širší trs trávy, který roste místo květiny.
const TUFT_FOR_FLOWER := 1.5
## Trsy vysoké trávy v jednom kruhu překážky: místo vůči středu.
const CLUMP: Array[Vector2] = [
	Vector2(-0.45, -0.5),
	Vector2(0.5, -0.4),
	Vector2(0.0, 0.05),
	Vector2(-0.5, 0.5),
	Vector2(0.45, 0.6)
]
const CLUMP_WIDTH := 2.5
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
## Kolik místa zůstane kolem kamene, který jde odvalit.
const ROCK_ROOM := 0.6
## A kolem trsu se žížalkou, ať je na něj vidět. Měří se od jeho středu.
const FOOD_ROOM := 0.9
const GATE_TUFTS := 9
const MOWN_TUFTS := 110
const HEM_EVERY := 0.2
const HOUSE_GAP := 0.18
## Kolik místa kolem vlčího pelíšku zůstane bez rostlin.
const BED_HEM := 0.75

## Rostliny a stromy rozdělené podle obrázku, viz Picture.crowd.
var crowds: Dictionary[String, PackedVector3Array] = {}
## Totéž pro zarostlý průchod, než ho kuřátko poseká.
var uncut_crowds: Dictionary[String, PackedVector3Array] = {}
## Měkké stíny na zemi: x, y a poloměr. Louka k nim přidá i ty pod věcmi, viz shade().
var shadows := PackedVector3Array()
## Tráva v zarostlém přechodu, s každým seknutím jí ubude.
var gate_grass: Array[Sprite3D] = []

## Mapa bez kamenů, které leží v každé hře jinde. Ty jsou jen v _whole_map.
var _map: MapData
var _whole_map: MapData
var _random: RandomNumberGenerator
var _stray_random := RandomNumberGenerator.new()
var _grass: FreeGrass
## Kde má vlk pelíšek a kuřátka travnatý domeček, INF na mapě bez něj.
var _bed: Vector2
var _nest: Vector2
## Kde stojí pavučina, INF na mapě bez ní.
var _web: Vector2
## Dub, pod který padají žaludy, INF na mapě bez něj.
var _acorn_oak: Vector2
## Kudy vede okraj louky.
var _bushes: PackedVector2Array


func _init(map: MapData, random: RandomNumberGenerator) -> void:
	_whole_map = map
	_map = WormRocks.map_without(map)
	_random = random
	_stray_random.seed = 33
	_grass = FreeGrass.new(_map)
	_bed = map.places.get(WolfBed.PLACE, Vector2.INF)
	_nest = map.places.get(WebLevel.BED, Vector2.INF)
	_web = map.places.get(WebLevel.WEB, Vector2.INF)
	_acorn_oak = MouseAcorns.oak_of(map)
	_bushes = _map.border_bushes(0.6)


## Kroky, které zasadí celou mapu, když se zavolají popořadě.
## Do uncut patří, co ze zarostlého průchodu zmizí, do mown, co po tom zůstane.
func steps(meadow: Node3D, uncut: Node3D, mown: Node3D) -> Array[Callable]:
	var trees := roundi((_map.half_size.x + _map.half_size.y) * TREES_PER_METER)
	var strays := int(_map.half_size.x * _map.half_size.y * STRAYS)
	var all := Meadow.in_parts(_plant_patches, _patch_count(), PATCHES_AT_ONCE)
	all.append(_plant_around_things)
	if _map.stone.is_finite():
		all.append(_plant_ring.bind(_map.stone, _map.stone_radius + 0.15, 9))
	all.append(_plant_shores)
	all.append_array(Meadow.in_parts(_plant_edge, _bushes.size(), BUSHES_AT_ONCE))
	all.append_array(Meadow.in_parts(_plant_forest, trees, TREES_AT_ONCE))
	all.append(_plant_dark_forest.bind(uncut))
	all.append(_plant_tall_grass.bind(meadow))
	all.append(_plant_mown_ways.bind(meadow, mown))
	all.append(_plant_undergrowth)
	all.append_array(Meadow.in_parts(_plant_corners, _bushes.size(), BUSHES_AT_ONCE))
	all.append(_plant_path_hem)
	all.append_array(Meadow.in_parts(_plant_strays, strays, STRAYS_AT_ONCE))
	all.append(_plant_feet)
	all.append(_make_room_for_things)
	return all


## Kde rostou květiny, zarostlý průchod se nepočítá.
func flowers() -> PackedVector2Array:
	var places := PackedVector2Array()
	for flower: StringName in _map.flowers + _map.edge_flowers:
		for place: Vector3 in crowds.get("plants/" + flower, PackedVector3Array()):
			if flower not in GREENS and not places.has(Vector2(place.x, place.y)):
				places.append(Vector2(place.x, place.y))
	return places


func shade(radius: float, at: Vector2) -> void:
	shadows.append(Vector3(at.x, at.y, radius))


## Záhonky: uprostřed hustě květiny jednoho druhu, mezi nimi a kolem nich nízká tráva.
func _plant_patches(from: int, to: int) -> void:
	var count := _patch_count()
	for i in range(from, to):
		var out := Vector2.from_angle(TAU * i / count + _random.randf_range(-0.2, 0.2))
		var center := out * _random.randf_range(0.5, 0.86) * _map.half_size
		var kind := i * 2 % _map.flowers.size()
		for j in 34:
			var away := Vector2.from_angle(_random.randf() * TAU) * sqrt(_random.randf())
			var place := center + away * Vector2(1.5, 0.95)
			if not _grass.is_free(place, 0.3):
				continue
			var share := 1.0 - 0.35 * away.length()
			if j % 5 < 2 or away.length() > 0.85:
				_plant(_any(Meadow.TUFTS), place, _random.randf_range(0.7, 1.0))
			else:
				var flower := _map.flowers[kind if j % 5 < 4 else kind + 1]
				_plant("plants/" + flower, place, _random.randf_range(0.5, 0.66) * share)


## Na větší mapě je záhonků víc, aby louka nebyla prázdnější.
func _patch_count() -> int:
	return roundi(_map.half_size.x * _map.half_size.y / PATCH_AREA)


## Nízká tráva obrůstá kameny, stromy a stěny domečku, aby nic neleželo na louce samo.
func _plant_around_things() -> void:
	for obstacle in _map.obstacles:
		if obstacle.kind in FreeGrass.RINGED:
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
			if out.y > 0.2 and _grass.is_free(place, 0.1) and not _map.is_on_home(place):
				_plant(_any(Meadow.TUFTS), place, _random.randf_range(0.9, 1.3))


## Trsy rostou po skupinkách s mezerami, pravidelný věneček by vypadal uměle.
func _plant_ring(center: Vector2, radius: float, count: int) -> void:
	var turn := _random.randf() * TAU
	for i in count:
		var angle := turn + TAU * (i + _random.randf_range(-0.4, 0.4)) / count
		if sin(angle * 3.0 + turn) < -0.35:
			continue
		var place := center + Vector2.from_angle(angle) * (radius + _random.randf_range(-0.1, 0.2))
		if _map.ground_at(place) == MapData.GRASS and not _map.is_on_home(place):
			_plant(_any(Meadow.TUFTS), place, _random.randf_range(0.6, 0.95))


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
			if _map.ground_at(place) != MapData.GRASS or _grass.is_near_obstacle(place, 0.05):
				continue
			var wave := sin(place.x * 1.7 + place.y * 2.3)
			if side.y < -0.1 and wave > 0.1:
				_plant("plants/reeds", place, _random.randf_range(0.85, 1.15))
			elif side.y < 0.5 and wave > -0.5:
				_plant("plants/meadow_grass", place, _random.randf_range(0.7, 1.0))
			if wave > -0.75:
				_plant(_any(Meadow.TUFTS), place + Vector2(0, 0.08), _random.randf_range(0.8, 1.2))
	for lily in _map.lilies:
		_plant("plants/lily", Vector2(lily.x, lily.y), lily.z)


## Vysoká tráva, která louku ohraničuje. Květiny z ní vykukují po skupinkách.
func _plant_edge(from: int, to: int) -> void:
	var rows := _edge_rows()
	for i in range(from, to):
		# Kde okraj protíná jezero, je místo trávy voda.
		if _map.water_distance(_bushes[i]) < 0.3:
			continue
		for row in rows:
			var nudge := Vector2(_random.randf_range(-0.2, 0.2), _random.randf_range(-0.15, 0.15))
			var place := _bushes[i] * (1.0 + 0.045 * row) + nudge
			_plant("plants/meadow_grass", place, _random.randf_range(1.3, 1.7) + 0.2 * row)
		if i % 10 < 5:
			var flower := _map.edge_flowers[int(i / 10.0) % _map.edge_flowers.size()]
			var place := _bushes[i] * _random.randf_range(0.965, 1.0)
			_plant("plants/" + flower, place, _random.randf_range(0.6, 0.85))
		_plant(_any(Meadow.TUFTS), _bushes[i] * 0.965, _random.randf_range(0.9, 1.3))


## Stromy rostou jen vzadu a po stranách, aby nezakryly kuřátko.
func _plant_forest(from: int, to: int) -> void:
	for _i in range(from, to):
		var out := Vector2.from_angle(_random.randf() * TAU)
		var place := out * (_map.half_size + Vector2.ONE * _random.randf_range(1.6, 9.0))
		if place.y > 3.0 and absf(place.x) < _map.half_size.x + 2.5:
			continue
		if _map.water_distance(place) < 0.5:
			continue
		var kind := _map.forest[_random.randi() % _map.forest.size()]
		var width := _random.randf_range(3.4, 4.6) * (0.75 if kind == &"spruce" else 1.0)
		if _grass.way_hidden_by("scenery/" + kind, place, width) == null:
			shade(width * 0.4, place)
		_plant("scenery/" + kind, place, width)


## Tmavý les, kterým se neprojde. Stromů je moc, proto se kreslí najednou.
func _plant_dark_forest(uncut: Node3D) -> void:
	for obstacle in _map.obstacles:
		if obstacle.kind == &"dark_spruce":
			shade(2.2, obstacle.position)
			_plant("scenery/spruce_dark", obstacle.position, _random.randf_range(2.8, 3.4))
	for gate in _map.gates:
		if not gate.trees.is_empty():
			_plant_gate_trees(gate, uncut)


## Stromy, které průchod zavírají. Zmizí najednou, i se stíny.
func _plant_gate_trees(gate: GateData, uncut: Node3D) -> void:
	var trees := PackedVector3Array()
	var under := PackedVector3Array()
	for at in gate.trees:
		var width := _random.randf_range(2.8, 3.4)
		trees.append(Vector3(at.x, at.y, width if _random.randf() < 0.5 else -width))
		under.append(Vector3(at.x, at.y, 2.2))
	Picture.shadows(uncut, under)
	Picture.crowd(uncut, "scenery/spruce_dark", trees, 0.04).sorting_offset = -Meadow.DRAW_GAP


## Husté neprůchozí trsy. V zarostlém přechodu jsou zvlášť, protože půjdou posekat.
func _plant_tall_grass(meadow: Node3D) -> void:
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
			gate_grass.append(Picture.stand(meadow, "plants/tall_grass", at, CLUMP_WIDTH, 0.1))


## Posekaná tráva: po obou stranách cestičky zůstane nízké strniště.
func _plant_mown_ways(meadow: Node3D, mown: Node3D) -> void:
	# Vlastní náhoda, aby se kvůli strništi neposunuly ostatní rostliny.
	var random := RandomNumberGenerator.new()
	random.seed = 5
	for gate in _map.gates:
		var places := PackedVector3Array()
		for _i in MOWN_TUFTS:
			var along := random.randf_range(Meadow.WAY_START, Meadow.WAY_LENGTH * 0.6)
			var down := random.randf_range(-Meadow.WAY_UP - 0.6, Meadow.WAY_DOWN + 1.0)
			var width := random.randf_range(0.42, 0.68)
			if absf(down) > _map.path_half_width + 0.15:
				var at := gate.place + Meadow.out_of(gate) * along
				places.append(Vector3(at.x, at.y + down, width))
		# Hustší lem vzadu zakryje paty vysoké trávy, která za průchodem zůstala stát.
		for i in int((Meadow.WAY_LENGTH - Meadow.WAY_START) / HEM_EVERY):
			var at := gate.place + Meadow.out_of(gate) * (Meadow.WAY_START + i * HEM_EVERY)
			var up := Meadow.WAY_UP + 0.3 * sin(at.x * 2.1) + random.randf_range(-0.2, 0.1)
			places.append(Vector3(at.x, at.y - up, random.randf_range(0.75, 1.1)))
		var parent: Node3D = mown if gate.is_closed_at_first() else meadow
		Picture.crowd(parent, "plants/tuft", places, 0.15).sorting_offset = Meadow.DRAW_GAP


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
			if _grass.is_free(center + away, 0.15):
				var folder := "scenery/" if kind == &"leaf" else "plants/"
				_plant(folder + kind, center + away, random.randf_range(size.y, size.z))


## Vpředu pokračuje tráva z okraje až tam, kam kamera dohlédne, jinak by v dolních rozích
## obrazovky byla holá zem. Sází se poslední, aby se náhodou neposunuly ostatní rostliny.
func _plant_corners(from: int, to: int) -> void:
	var rows := _edge_rows()
	for bush in _bushes.slice(from, to):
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


## Na větší mapě vidí kamera dál do rohů, pás trávy je proto širší.
func _edge_rows() -> int:
	return maxi(4, ceili(_map.half_size.x / 3.75))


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
			if place.distance_to(_map.door) < 1.4 or _grass.is_near_obstacle(place, 0.05):
				continue
			if _grass.is_on_tracks(place):
				continue
			if random.randf() >= HEM_FLOWERS:
				_plant(Meadow.TUFTS[random.randi() % 2], place, random.randf_range(0.4, 0.75))
			elif not _grass.is_kept_clear(place):
				_plant("plants/" + _map.strays[1 + random.randi() % 2], place, 0.42)


## Jednotlivé kytky a trsy po celé louce, aby mezi záhonky nebylo prázdno.
func _plant_strays(from: int, to: int) -> void:
	var random := _stray_random
	var kinds: Array[StringName] = [&"tuft", &"tuft", &"tuft_wide", &"tuft"]
	kinds.append_array(_map.strays)
	for _i in range(from, to):
		var out := Vector2.from_angle(random.randf() * TAU) * sqrt(random.randf())
		var place := out * _map.half_size
		var kind := kinds[random.randi() % kinds.size()]
		var width := random.randf_range(0.38, 0.62)
		if (
			not _grass.is_free(place, 0.25)
			or _grass.is_kept_clear(place)
			or _grass.is_by_soil(place, 0.45)
		):
			continue
		_plant("plants/" + kind, place, width * (1.3 if kind.begins_with("tuft") else 1.0))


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
			wide = Meadow.LANTERN_WIDTH * 0.12
		elif Meadow.THINGS.has(obstacle.kind) and obstacle.kind != &"bowl":
			var width: float = Meadow.THINGS[obstacle.kind][1]
			wide = width * (0.4 if obstacle.kind == &"bush" else 0.12)
		if wide <= 0.0:
			continue
		var count := maxi(3, int(wide * 6.0))
		for i in count:
			var x := lerpf(-wide, wide, (i + random.randf_range(0.2, 0.8)) / count)
			var place := obstacle.position + Vector2(x, front + random.randf_range(0.03, 0.14))
			if _map.ground_at(place) == MapData.GRASS:
				_plant(Meadow.TUFTS[random.randi() % 2], place, random.randf_range(0.5, 0.85))


## Kde kámen náhodně leží nebo se může skutálet, tam nic neroste, jen kolem něj nízká tráva.
## Před trsem se žížalkou nesmí růst nic, co by ho zakrylo.
func _make_room_for_things() -> void:
	var taken := PackedVector3Array()
	var lying: Array[RockData] = []
	for thing in _whole_map.obstacles:
		if WormRocks.is_scattered(_whole_map, thing):
			var rock := thing as RockData
			lying.append(rock)
			taken.append(FreeGrass.circle(rock.position, rock.radius + ROCK_ROOM))
			for place in rock.rolls_to:
				taken.append(FreeGrass.circle(place, rock.radius))
	for tuft in _map.tufts:
		taken.append(FreeGrass.circle(tuft, FOOD_ROOM))
	if taken.is_empty():
		return
	for picture in crowds:
		var kept := PackedVector3Array()
		for plant in crowds[picture]:
			if not FreeGrass.is_in(taken, Vector2(plant.x, plant.y - FreeGrass.CLEAR_IN_FRONT)):
				kept.append(plant)
		crowds[picture] = kept
	for rock in lying:
		_plant_ring(rock.position, rock.radius + 0.12, int(5 + rock.radius * 7.0))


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
		picture = Meadow.TUFTS[0 if place.z > 0.0 else 1]
		place.z *= TUFT_FOR_FLOWER
	var planted := crowds
	var gate := null if is_wall else _grass.way_hidden_by(picture, at, width)
	if gate != null:
		var is_tree := picture.begins_with("scenery/")
		if not gate.is_closed_at_first() or (gate.is_overgrown and is_tree):
			return
		planted = uncut_crowds
	var places: PackedVector3Array = planted.get(picture, PackedVector3Array())
	places.append(place)
	planted[picture] = places


## Rostlina s květy, ať roste v záhonku, na okraji, nebo v podrostu.
func _blooms(picture: String) -> bool:
	var plant := StringName(picture.trim_prefix("plants/"))
	return plant not in GREENS and (plant in _map.flowers or plant in _map.edge_flowers)


func _any(names: Array[String]) -> String:
	return names[_random.randi() % names.size()]
