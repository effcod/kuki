class_name FoodFixture
extends RefCounted
## Jídlo pro testy: tráva, ve které se dá hrabat, půda s jistou žížalkou a mapa bez jídla.

## Na každé mapě místo v trávě, kde nic jiného není a kolem je dost místa.
const GRASS: Dictionary[StringName, Vector2] = {
	&"meadow": Vector2(-4.6, 3.4),
	&"web_meadow": Vector2(-14, 1.2),
	&"wolf_forest": Vector2(-16.2, 2.1),
	&"bear_forest": Vector2(-18, 3),
}


static func grass(game: Game) -> Vector2:
	return GRASS[game.map.id()]


## Hnědá půda, ve které další hrábnutí najde žížalku. Vrátí, kde je.
static func worm(game: Game, at: Vector2 = grass(game)) -> Vector2:
	game.level.dug.luck = func() -> float: return 0.0
	game.level.dug.spots.assign([DugSpot.new(at)])
	return at


## Kmeny a záhony jsou vyjedené a nedoroste to, dokud se na mapě neuvidí ráno. Hrabat se dá dál
## v trávě.
static func eat_everything(game: Game) -> void:
	game.level.worms.fill(0)
	for spot in game.level.food.spots:
		spot.is_eaten = true
		spot._until_grown = INF


## Ani v trávě: celá mapa je jako cesta.
static func no_food(game: Game) -> void:
	eat_everything(game)
	game.map.path_half_width = 1000.0


## Záhon se spoustou žížalek, na něm má hrabání velké tlačítko.
static func garden(game: Game, at: Vector2, radius: float = 0.9) -> void:
	game.map.soils = PackedVector3Array([Vector3(at.x, at.y, radius)])
	game.level.worms.assign([99])
