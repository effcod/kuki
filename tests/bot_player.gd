class_name BotPlayer
extends RefCounted
## Hráč bez okna. Hru ovládá jen tím, čím ji ovládá dítě: směrem a tlačítky přes Game. Stav hry
## jen čte. Čas posouvá sám po krocích, takže na nic nečeká a projde hru mnohem rychleji.
## Co má v příběhu dělat, ví StoryBot.

const TICK := 1.0 / 30.0
## Kuřátko má poloměr 0,4. Kousek navíc, aby se cestou o nic neotíralo.
const ROOM := 0.41
## Kdo se tak dlouho nehne z místa, zkusí uhnout stranou.
const STUCK_AFTER := 2.0
const SEARCH := 0.2

## Seřazená místa kolem bodu, od nejbližšího. Společná, řadí se jednou.
static var _around: Array[Vector2] = []

var game: Game
## Kolik herních vteřin bot hraje, i přes načtení hry.
var seconds: float = 0.0
## Po kolika herních vteřinách to vzdá.
var limit: float = 7200.0
## Co je špatně. Prázdné znamená, že se hraje dál.
var trouble: String = ""
## Kolikrát se která událost stala.
var seen: Dictionary[StringName, int] = {}
## Zavolá se po každém kroku hry a při každé události.
var after_tick := Callable()
var on_event := Callable()
## Zavolá se po založení i načtení hry, dřív než se v ní něco pohne.
var on_open := Callable()
## Čemu se nevyhýbá, protože se chce nechat chytit.
var is_reckless: bool = false
var _dice: SameDice
var _data: CharacterData
var _path: String
var _difficulty: StringName
var _finder: Pathfinder
var _finder_map: MapData


## Nová hra, nebo pokračování té, která na cestě path leží.
func open(chick: StringName, difficulty: StringName, path: String) -> void:
	_data = load("res://content/chicks/%s/chick.tres" % chick)
	_difficulty = difficulty
	_path = path
	# Pár hodů jde přes společnou náhodu Godotu.
	seed(SameDice.SEED)
	_open()
	if game.is_new and game.hatching == null:
		game.hatch()


## Hráč hru zavře a spustí znovu: z paměti nezůstane nic, jen uložený soubor.
func restart() -> void:
	_open()


## Objeví se rovnou na jiné mapě.
func visit(map: StringName) -> void:
	game.visit(map)
	_dice.settle()


func _open() -> void:
	game = Game.new(_data, SaveFile.new(_path), _difficulty)
	_finder_map = null
	game.happened.connect(_hear)
	_dice = SameDice.new(game)
	if on_open.is_valid():
		on_open.call()


# --- čím hráč hru ovládá, SceneBot to dělá klávesami a prstem


func _advance(way: Vector2) -> void:
	game.tick(TICK, way)


## Co se teď hráči nabízí.
func offered() -> StringName:
	return game.context()


## Je na malém tlačítku hrabání v trávě?
func _can_dig() -> bool:
	return game.nearby == ChickActions.GRASS


## Je na malém tlačítku ryba?
func _can_dunk() -> bool:
	return game.nearby == HeadDunk.KIND


## Zmáčkne tlačítko: act, dig, dunk, jump, pet nebo whistle.
func press(button: StringName) -> void:
	if button == &"dig":
		game.act(ChickActions.GRASS)
	elif button == &"dunk":
		game.act(HeadDunk.KIND)
	else:
		game.call(button)


# ---


func _hear(event: WorldEvent) -> void:
	seen[event.kind] = seen.get(event.kind, 0) + 1
	if on_event.is_valid():
		on_event.call(event)


func has_seen(kind: StringName) -> bool:
	return seen.has(kind)


func at() -> Vector2:
	return game.chick.position


func where() -> StringName:
	return game.map.id()


func place(name: StringName) -> Vector2:
	return game.map.places[name]


func is_ok() -> bool:
	return trouble.is_empty()


func give_up(why: String) -> void:
	if is_ok():
		var chick := game.chick
		trouble = (
			"%s (%s %s, den %d %.2f, energie %.2f, srdíčka %d, %.0f s)"
			% [
				why,
				where(),
				chick.position,
				game.clock.day,
				game.clock.time,
				chick.energy.value,
				chick.hearts.value,
				seconds
			]
		)


## Jeden krok hry. Všechno ostatní z něj skládá.
func step(way: Vector2 = Vector2.ZERO) -> void:
	_advance(way)
	seconds += TICK
	var missing := Offers.missing(where(), offered())
	if not missing.is_empty():
		give_up(missing)
	if seconds > limit:
		give_up("Vypršel čas")
	if after_tick.is_valid():
		after_tick.call()


func wait(how_long: float) -> void:
	for _i in roundi(how_long / TICK):
		if is_ok():
			step()


## Stojí, dokud se nestane, na co čeká. Vrátí, jestli se dočkal.
func wait_for(test: Callable, patience: float) -> bool:
	for _i in roundi(patience / TICK):
		if test.call():
			return true
		if not is_ok():
			return false
		step()
	return test.call()


## Řídí teď kuřátko hráč? Ne při dějích, ve spánku ani bez srdíček.
func is_free() -> bool:
	var is_led := game.hatching != null or game.finale != null or game.level.is_leading
	return is_ok() and not is_led and not game.is_defeated() and not game.is_sleeping()


func is_busy() -> bool:
	return game.chick.brain.is_holding()


## Cesta k místu. Kruh, kterému se má vyhnout, dá _avoided().
func _way_to(to: Vector2) -> Vector2:
	if _finder_map != game.map:
		_finder_map = game.map
		_finder = Pathfinder.new(game.map, ROOM)
	var walls := game.level.obstacles()
	var foe := _avoided()
	if foe != null and not is_reckless:
		var limit_there := foe.radius + ROOM
		if minf(at().distance_to(foe.position), to.distance_to(foe.position)) > limit_there:
			walls.append(foe)
	for point in _finder.path(at(), to, walls):
		if at().distance_to(point) > 0.18:
			return point
	return to


## Kam opatrný hráč nechodí. Přepíše to ten, kdo zná příběh.
func _avoided() -> ObstacleData:
	return null


## Má teď hráč radši stát?
func _should_freeze() -> bool:
	return false


## Nechá cesty, protože se něco stalo?
func _should_drop_everything() -> bool:
	return false


## Dojde na místo. Vrátí, jestli došel; když ne, zkusí to příští rozhodnutí znovu.
func walk_to(to: Vector2, near: float = 0.25, patience: float = 90.0, flees: bool = false) -> bool:
	var level := game.level
	var end := seconds + patience
	var until_look := 0.0
	var next := to
	var mark := at()
	var stood := 0.0
	var side := 1.0
	while seconds < end and is_free() and game.level == level:
		if at().distance_to(to) <= near:
			return true
		if _should_drop_everything() and not flees:
			return false
		if _should_freeze() and not flees:
			step()
			continue
		until_look -= TICK
		if until_look <= 0.0 or at().distance_to(next) <= 0.18:
			until_look = 0.5
			next = _way_to(to)
		step(at().direction_to(next))
		stood = 0.0 if at().distance_to(mark) > 0.15 or is_busy() else stood + TICK
		if stood == 0.0:
			mark = at()
		if stood > STUCK_AFTER:
			for _i in 20:
				step(at().direction_to(next).orthogonal() * side)
			side = -side
			stood = 0.0
	return at().distance_to(to) <= near


## Nejbližší volné suché místo k bodu, které vyhoví podmínce. INF, když žádné není.
func spot(from: Vector2, test: Callable, reach: float = 6.0) -> Vector2:
	if _around.is_empty():
		for x in range(-70, 71):
			for y in range(-70, 71):
				_around.append(Vector2(x, y) * SEARCH)
		_around.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.length() < b.length())
	var walkable := Walkable.new(game.map)
	var walls := game.level.obstacles()
	for away in _around:
		if away.length() > reach:
			break
		var there := from + away
		if not test.call(there) or not game.map.is_dry(there, ROOM + 0.01):
			continue
		if walkable.is_free(there, ROOM + 0.01, walls) and not game.map.is_on_home(there):
			return there
	return Vector2.INF


## Místo do dálky reach od bodu.
func spot_by(to: Vector2, reach: float) -> Vector2:
	return spot(to, func(there: Vector2) -> bool: return there.distance_to(to) <= reach, reach)


## Počká, až to místo nabídne, zmáčkne tlačítko a nechá činnost doběhnout.
func act(want: StringName, patience: float = 2.0) -> bool:
	var is_ready := func() -> bool: return offered() == want and not is_busy()
	if not wait_for(is_ready, patience):
		return false
	press(&"act")
	wait_for(func() -> bool: return not is_free() or not is_busy(), 8.0)
	return true
