class_name Cover
extends RefCounted
## Za čím není kuřátko vidět. Kamera se dívá šikmo shora, vysoká věc proto zakryje zem za sebou.
## Obrázky core/ nezná, čísla jsou z nich ale odměřená a hlídá je tests/thrown_test.gd.

## Jak široko na každou stranu od středu překážky a jak daleko za ním zakrývá.
## U zvířat i s bublinou nad hlavou.
const SIZES: Dictionary[StringName, Vector2] = {
	&"birch": Vector2(1.9, 5.3),
	&"oak": Vector2(2.1, 5.4),
	&"willow": Vector2(2.0, 5.3),
	&"spruce": Vector2(1.5, 5.2),
	&"dark_spruce": Vector2(1.7, 6.0),
	&"mother_tree": Vector2(3.4, 6.0),
	&"thicket": Vector2(1.8, 3.6),
	&"burrow": Vector2(1.8, 4.0),
	&"rod_bush": Vector2(1.5, 3.4),
	&"thorns": Vector2(1.3, 2.5),
	&"tall_grass": Vector2(1.3, 1.8),
	&"log": Vector2(1.0, 2.0),
	&"spider": Vector2(1.1, 2.9),
	&"wolf": Vector2(1.0, 2.9),
	&"bear": Vector2(1.2, 3.4),
}

const ANIMALS: Array[StringName] = [&"spider", &"wolf", &"bear"]

## Dál než takhle nezakrývá nic.
const FARTHEST := 7.0


static func is_tall(obstacle: ObstacleData) -> bool:
	return SIZES.has(obstacle.kind)


static func is_animal(obstacle: ObstacleData) -> bool:
	return ANIMALS.has(obstacle.kind)


## Stál by na místě point za některou z překážek?
static func hides(point: Vector2, obstacles: Array[ObstacleData]) -> bool:
	for obstacle in obstacles:
		var size: Vector2 = SIZES.get(obstacle.kind, Vector2.ZERO)
		var gap := obstacle.position - point
		# Větve sahají i kousek před kmen.
		if absf(gap.x) < size.x and gap.y > -obstacle.radius and gap.y < size.y:
			return true
	return false
