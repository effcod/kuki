class_name FoodFixture
extends RefCounted
## Jídlo pro testy: trs s jistou žížalkou a mapa, na které žádná není.


## Trs, ve kterém hned první hrábnutí najde žížalku. Vrátí, kde je.
static func tuft(game: Game, index: int = 0) -> Vector2:
	game.level.food.luck = func() -> float: return 0.0
	game.level.food.spots[index].digs = 1
	return game.level.food.spots[index].position


## Na mapě není co jíst a nedoroste to, dokud se na ní neuvidí ráno.
static func eat_everything(game: Game) -> void:
	game.level.worms.fill(0)
	for spot in game.level.food.spots:
		spot.is_eaten = true
		spot._until_grown = INF
