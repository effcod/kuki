class_name MapData
extends Resource
## Popis mapy bez obrazu. Uložený v content/maps/, každá mapa má svou složku.
## Co na mapě není, zůstane nevyplněné: místo je INF a seznam prázdný.

const GRASS := &"grass"
const PATH := &"path"
const STONE := &"stone"
const SOIL := &"soil"
const WATER := &"water"
## Od břehu do hloubky: nejdřív po kotníky, uprostřed kuřátku do půlky těla.
const SHALLOW := 0.12
const DEEP := 0.6
const SLOPE := 0.4
## Jak daleko od středu velkého leknínu se na něm dá stát.
const PAD_RADIUS := 0.8

## Poloměry oválné louky.
@export var half_size: Vector2 = Vector2(15, 11)
@export var obstacles: Array[ObstacleData] = []
## Kde všude může ležet kámen, který jde odvalit, a kolik jich tam v jedné hře leží.
## Vybírá je WormRocks.copy_of(). Uložená hra zná jejich pořadí, nová místa proto patří na konec.
@export var rocks: Array[RockData] = []
@export var rocks_lying: int = 4
@export var path: PackedVector2Array
@export var path_half_width: float = 0.7
## Kruhy kypré půdy: x, y a poloměr.
@export var soils: PackedVector3Array
## Středy spadlých kmenů a pařezů, ze kterých se dá vyhrabat žížalka, viz FoodSpot.
@export var food_logs: PackedVector2Array
## Přechody do jiných map.
@export var gates: Array[GateData] = []
## Lekníny na hladině: x, y a šířka.
@export var lilies: PackedVector3Array
## Velké lekníny, po kterých se dá přejít: x, y a výška tónu.
## Sloky písničky jsou jejich pořadová čísla.
@export var pads: PackedVector3Array
@export var songs: Array[PackedInt32Array] = []
## Lekníny, které zůstanou po písničce, v pořadí od vchodu. Každý další je na jeden skok.
## Která řada platí, ví FrogSong.crossing. V té rovné se sousední lekníny překrývají.
@export var crossing: PackedInt32Array
@export var straight_crossing: PackedInt32Array
## Voda s proudem vrátí kuřátko na břeh, ze kterého do ní spadlo, po písničce na ten bližší.
## Přebrodit nejde.
@export var has_current: bool = false
## Pojmenovaná místa a trasy, se kterými pracují úkoly téhle mapy.
@export var places: Dictionary[StringName, Vector2] = {}
@export var trails: Dictionary[StringName, PackedVector2Array] = {}
## Jaké stromy rostou za okrajem mapy, častější se opakují.
@export var forest: Array[StringName] = [&"oak", &"spruce", &"willow", &"birch"]
## Kde leží bílé pírko, viz WhiteFeather. INF znamená, že tu žádné není.
@export var white_feather: Vector2 = Vector2.INF
## Co kvete v záhoncích, vždy po dvou: hlavní květina a její doplněk.
@export var flowers: Array[StringName] = [
	&"daisy", &"clover", &"bluebell", &"fern", &"buttercup", &"daisy", &"poppy", &"leaves"
]
@export var edge_flowers: Array[StringName] = [&"poppy", &"bluebell", &"daisy", &"buttercup"]
## Co roste jednotlivě po celé louce mezi záhonky. Druhá a třetí rostlina i podél cesty.
@export var strays: Array[StringName] = [&"daisy", &"daisy", &"buttercup", &"leaves"]
## Trsy nízkých rostlin a spadaného listí na přesných místech, kde by jinak bylo prázdno.
@export var undergrowth: Dictionary[Vector2, StringName] = {}
## Přítmí pod stromy i ve dne: 0.0 nic, 1.0 nejtmavší. Na denní dobu a pravidla nemá vliv.
@export var gloom: float = 0.0
## Věci jen na podívání.
@export var scenery: Array[SceneryData] = []
## Místo, kde kuřátko začíná. Na louce je před domečkem.
@export var door: Vector2
## Přední roh domečku, tam stojí jeho obrázek. Když se domeček posune, musí se s ním posunout
## door, překážky house, home_*, místa room_* a záběry ve world/hatching_view.gd.
## Nový obrázek potřebuje i nová čísla v tools/make_house.py a z nich Meadow.PHOTO_CORNER.
@export var home: Vector2 = Vector2.INF
## Kudy se dá do domečku a kde je v něm podlaha: kruhy x, y a poloměr. Poslední je hnízdo.
@export var home_ramp: PackedVector3Array
@export var home_floor: PackedVector3Array
## Kudy kuřátko dojde samo: od dveří po rampě až před hnízdo.
@export var home_route: PackedVector2Array
@export var bowl: Vector2 = Vector2.INF
## Střední kámen, pod kterým je dřívko.
@export var stone: Vector2 = Vector2.INF
@export var stone_radius: float = 0.6
@export var tree: Vector2 = Vector2.INF
## Místo pod stromem, kam kuřátko položí dřívko.
@export var gift: Vector2 = Vector2.INF
## Dutý pařez, veverčina skrýš se srpem.
@export var stump: Vector2 = Vector2.INF
@export var stump_radius: float = 0.55
## Konec cesty u vysoké trávy, kudy se jde dál.
@export var exit: Vector2 = Vector2.INF


## Složka mapy v content/maps/.
func id() -> StringName:
	return StringName(resource_path.get_base_dir().get_file())


func has_home() -> bool:
	return not home_floor.is_empty()


## Střed hnízda v domečku.
func nest() -> Vector2:
	return Vector2(home_floor[-1].x, home_floor[-1].y)


func is_in_home(point: Vector2) -> bool:
	return _is_in_circles(point, home_floor)


## Rampa nebo podlaha domečku, tedy místa, kde stěny domečku neplatí.
func is_on_home(point: Vector2) -> bool:
	return is_in_home(point) or _is_in_circles(point, home_ramp)


func nearest_on_home(point: Vector2) -> Vector2:
	return _nearest_in(point, home_ramp + home_floor)


## Vzdálenost k nejbližšímu břehu, ve vodě záporná.
func water_distance(point: Vector2) -> float:
	var nearest := INF
	for obstacle in obstacles:
		if obstacle.kind == WATER:
			nearest = minf(nearest, point.distance_to(obstacle.position) - obstacle.radius)
	return nearest


## Suchá zem, na které se dá stát. Leknín se nepočítá.
func is_dry(point: Vector2, radius: float) -> bool:
	return water_distance(point) >= radius - 0.02


func water_depth(point: Vector2) -> float:
	var out := water_distance(point)
	return 0.0 if out >= 0.0 else minf(DEEP, SHALLOW - out * SLOPE)


func soil_at(point: Vector2) -> int:
	for i in soils.size():
		if point.distance_to(soil_center(i)) <= soils[i].z:
			return i
	return -1


## Nejbližší místo na kypré půdě, INF, když na mapě žádná není.
func nearest_soil(point: Vector2) -> Vector2:
	return _nearest_in(point, soils)


func soil_center(index: int) -> Vector2:
	return Vector2(soils[index].x, soils[index].y)


func ground_at(point: Vector2) -> StringName:
	for obstacle in obstacles:
		if point.distance_to(obstacle.position) <= obstacle.radius:
			if obstacle.kind == &"rock":
				return STONE
			if obstacle.kind == &"water":
				return WATER
	if soil_at(point) >= 0:
		return SOIL
	for i in path.size() - 1:
		var nearest := Geometry2D.get_closest_point_to_segment(point, path[i], path[i + 1])
		if nearest.distance_to(point) <= path_half_width:
			return PATH
	return GRASS


## Kolik místa v zelené trávě zbývá kolem hnědé půdy se středem v point. Záporné číslo znamená, že
## by zasahovala do překážky, do vody, do záhonu, do domečku nebo do přechodu na jinou mapu.
## Přes kraj cesty smí, kuřátko samo na cestě ale nestojí.
func grass_room(point: Vector2) -> float:
	var room := INF
	for i in path.size() - 1:
		var nearest := Geometry2D.get_closest_point_to_segment(point, path[i], path[i + 1])
		room = minf(room, nearest.distance_to(point) - path_half_width)
	for obstacle in obstacles:
		room = minf(room, _gap(point, obstacle.position, obstacle.radius))
	for circle: Vector3 in soils + home_ramp + home_floor:
		room = minf(room, _gap(point, Vector2(circle.x, circle.y), circle.z))
	for gate in gates:
		room = minf(room, _gap(point, gate.place, gate.reach))
	return room


static func _gap(point: Vector2, center: Vector2, radius: float) -> float:
	return point.distance_to(center) - radius - Tuning.DUG_RADIUS


## Středy keřů, které louku obklopují. Mezi sousedními nesmí být mezera.
func border_bushes(spacing: float = 0.9) -> PackedVector2Array:
	var bushes := PackedVector2Array()
	var ring := half_size + Vector2(0.55, 0.55)
	var last := Vector2.INF
	for i in 720:
		var angle := TAU * i / 720.0
		var point := Vector2(cos(angle) * ring.x, sin(angle) * ring.y)
		if not last.is_finite() or point.distance_to(last) >= spacing:
			bushes.append(point)
			last = point
	return bushes


static func _nearest_in(point: Vector2, circles: PackedVector3Array) -> Vector2:
	var best := Vector2.INF
	for circle in circles:
		# O chlup dovnitř, aby místo na okraji kvůli zaokrouhlení nevypadlo ven.
		var center := Vector2(circle.x, circle.y)
		var place := center + (point - center).limit_length(circle.z * 0.999)
		if place.distance_to(point) < best.distance_to(point):
			best = place
	return best


static func _is_in_circles(point: Vector2, circles: PackedVector3Array) -> bool:
	for circle in circles:
		if point.distance_to(Vector2(circle.x, circle.y)) <= circle.z:
			return true
	return false
