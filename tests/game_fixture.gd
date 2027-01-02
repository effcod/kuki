class_name GameFixture
extends RefCounted
## Společná příprava hry pro testy a jednoduché hledání cesty.

const CELL := 0.25
const TICK := 1.0 / 30.0
## Strana čtverce, pro který hledání cesty počítá jen s překážkami v okolí.
const BLOCK := 2.0

## Kameny leží v testech pořád stejně. Jiná rozložení zkouší scattered_rocks_test.gd.
const ROCKS_SEED := 1

## Obrázky, modely a zvuky, které už nějaká sada načetla. Každý test by je jinak četl znovu.
static var _assets: Array[Resource] = []


## Úvodní obrazovka v testech nikdy nečte ani nepřepisuje hráčovy soubory.
static func _static_init() -> void:
	Passage.is_instant = true
	speak(Texts.CZECH)
	Game.rocks_dice = func() -> int: return ROCKS_SEED
	# Kuřátko by na náhodného broučka šláplo a mělo jinou energii. Zkouší je spec_067_test.gd.
	Game.beetles_on_map = 0
	# Duhová žížalka dá víc energie a den ji nebere. Zkouší ji spec_063_test.gd.
	FoodSpot.rainbow_dice = func() -> float: return 1.0
	WormRocks.returns_dice = func() -> float: return 1.0
	Main.folder = "user://test_%d" % OS.get_process_id()
	DirAccess.make_dir_absolute(Main.folder)


## Každý proces má svůj soubor, aby sady testů mohly běžet zároveň.
static func save_path() -> String:
	return "user://test_save_%d.json" % OS.get_process_id()


static func new_game() -> Game:
	forget_save()
	return load_game()


static func load_game() -> Game:
	return open(chick())


## Hra za dané kuřátko. Testy zkouší za Juli těžší a za Maju lehčí hru, aby prošly obě.
## Že na kuřátku nezáleží, hlídá difficulty_test.gd.
static func open(data: CharacterData, path: String = save_path()) -> Game:
	return Game.new(data, SaveFile.new(path), difficulty_of(data.id))


static func difficulty_of(id: StringName) -> StringName:
	return DifficultyData.HARD if id == &"red" else DifficultyData.EASY


static func _rules_of(id: StringName) -> DifficultyData:
	return DifficultyData.open(difficulty_of(id))


static func forget_save() -> void:
	var file := SaveFile.new(save_path())
	file.erase()
	DirAccess.remove_absolute(file._erased())


## Zapomene všechno, co si hra pamatuje mezi spuštěními i mezi obrazovkami.
static func forget_everything() -> void:
	forget_save()
	Main._paused.clear()
	Main._nicknames.clear()
	Main.chosen = &"red"
	Main.difficulty = DifficultyData.EASY
	speak(Texts.CZECH)
	for file in DirAccess.get_files_at(Main.folder):
		DirAccess.remove_absolute(Main.folder.path_join(file))


## Hra jako na zařízení s tímhle jazykem, na kterém si hráč ještě žádný nevybral. Na jazyku
## počítače, kde testy běží, tak nezáleží.
static func speak(device: String) -> void:
	Language.device = device
	Language._chosen = &""
	TranslationServer.set_locale(Language.for_device(device))


## Podrží v paměti, co z assets/ používá právě otevřená scéna. Další se pak otevře hned.
static func keep_assets(folder: String = "res://assets") -> void:
	for file in ResourceLoader.list_directory(folder):
		var path := folder.path_join(file)
		if file.ends_with("/"):
			keep_assets(path.trim_suffix("/"))
		elif ResourceLoader.has_cached(path):
			var asset := ResourceLoader.get_cached_ref(path)
			if not _assets.has(asset):
				_assets.append(asset)


static func nest(game: Game) -> Vector2:
	var circle := game.map.home_floor[-1]
	return Vector2(circle.x, circle.y)


## Postaví kuřátko k hnízdu a chvíli tam počká. Spánek se nabídne, až když klidně stojí (H442).
static func stand_by_nest(game: Game) -> void:
	game.chick.position = nest(game)
	run(game, Night.STANDS + 0.1)


static func chick() -> CharacterData:
	return load("res://content/chicks/rainbow/chick.tres")


## Postaví kuřátko před domeček. Po probuzení doma se spánek nabídne, až když vyjde (H136).
static func go_out(game: Game) -> void:
	game.chick.position = game.map.door
	game.tick(TICK)


## Dá kuřátku srp, proseká trávu na konci louky a přejde do levelu 2.
static func go_to_second_map(game: Game) -> void:
	game.meadow.stump.sickle_taken = true
	game.chick.things.append(&"sickle")
	game.meadow.cuts = Level.CUTS_NEEDED
	game.chick.position = game.map.gates[0].place
	game.tick(TICK)


## Všechna místa, kam se dá z daného místa dojít (políčka sítě a odkud se na ně přišlo).
static func reachable(game: Game, from: Vector2, blocked: Array[ObstacleData]) -> Dictionary:
	var radius := game.chick.data.radius
	var nearby: Dictionary[Vector2i, Walkable] = {}
	var size := game.map.half_size * 2.0 / CELL
	var start := Vector2i((from / CELL).round())
	var came_from: Dictionary[Vector2i, Vector2i] = {start: start}
	var queue: Array[Vector2i] = [start]
	var index := 0
	while index < queue.size():
		assert(index < size.x * size.y, "Okraj mapy pouští ven")
		var cell := queue[index]
		index += 1
		for side: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			var next := cell + side
			if came_from.has(next):
				continue
			var place := Vector2(next) * CELL
			var block := Vector2i((place / BLOCK).floor())
			if not nearby.has(block):
				nearby[block] = _walkable_near(game.map, block, radius, blocked)
			if nearby[block].is_free(place, radius):
				came_from[next] = cell
				queue.append(next)
	return came_from


## Stejná pravidla pohybu, jen bez překážek, které do čtverce nedosáhnou. Hledání je pak rychlé.
static func _walkable_near(
	map: MapData, block: Vector2i, radius: float, blocked: Array[ObstacleData]
) -> Walkable:
	var near: MapData = map.duplicate()
	near.obstacles = []
	var square := Rect2(Vector2(block) * BLOCK, Vector2.ONE * BLOCK)
	for obstacle: ObstacleData in map.obstacles + blocked:
		if square.grow(obstacle.radius + radius).has_point(obstacle.position):
			near.obstacles.append(obstacle)
	return Walkable.new(near)


## Dojde s kuřátkem k cíli jako hráč: jen přáním směru. Vrátí, jestli došlo.
static func walk_to(game: Game, target: Vector2, near: float = 0.3) -> bool:
	var cells: Dictionary[Vector2i, Vector2i] = reachable(
		game, game.chick.position, [game.meadow.stone]
	)
	var goal := Vector2i.ZERO
	var best := INF
	for cell: Vector2i in cells:
		var distance := (Vector2(cell) * CELL).distance_to(target)
		if distance < best:
			best = distance
			goal = cell
	var route: Array[Vector2] = []
	while cells[goal] != goal:
		route.push_front(Vector2(goal) * CELL)
		goal = cells[goal]
	for point in route:
		for _i in 200:
			if game.chick.position.distance_to(point) < 0.1:
				break
			var gap := point - game.chick.position
			game.tick(TICK, gap.normalized() * minf(1.0, gap.length() * 8.0))
	return game.chick.position.distance_to(target) <= maxf(near, best + 0.15)


## Dlouhá náhodná chůze po mapě. Vrátí, co je na ní špatně, prázdné znamená nic.
## Každá mapa má na ni vlastní sadu walk_*_test.gd, aby mohly běžet zároveň.
static func random_walk(game: Game) -> String:
	var walkable := Walkable.new(game.map)
	var random := RandomNumberGenerator.new()
	random.seed = 7
	var radius := game.chick.data.radius
	var position := game.map.door
	for _leg in 400:
		var direction := Vector2.from_angle(random.randf() * TAU)
		for _i in 40:
			position = walkable.move(position, direction * 0.1, radius)
			if not walkable.is_free(position, radius):
				return "Vešlo do překážky nebo ven z mapy na %s" % position
		var can_leave := false
		for i in 16:
			var side := Vector2.from_angle(TAU * i / 16.0) * 0.1
			can_leave = can_leave or walkable.move(position, side, radius) != position
		if not can_leave:
			return "Zaseklo se na %s" % position
	return ""


## Stojí druhé kuřátko tam, kde smí? Ve vzduchu smí být i nad vodou a s hráčem se v rybníku brodí,
## v překážce ani v proudu nestojí nikdy.
static func is_friend_well_placed(game: Game) -> bool:
	var friend := game.friend.chick
	var flies := friend.leap.is_airborne() or game.level.song.holds(friend.position)
	flies = flies or (game.friend._wades and not game.map.has_current)
	var walls := game.level.obstacles()
	return Walkable.new(game.map).is_free(friend.position, 0.38, walls, flies)


## Kuřátko usne samo, kde zrovna stojí: je noc a je unavené.
static func fall_asleep(game: Game) -> void:
	game.clock.time = maxf(game.clock.time, DayClock.NIGHT)
	game.chick.energy.value = 0.1
	for _i in ceili(10.0 / TICK):
		game.tick(TICK)
		if game.is_sleeping():
			return


static func run(game: Game, seconds: float, wanted: Vector2 = Vector2.ZERO) -> void:
	for _i in roundi(seconds / TICK):
		game.tick(TICK, wanted)
