class_name ObstacleData
extends Resource
## Kulatá překážka na mapě. Větší tvary (rybník) se skládají z několika kruhů.

@export var kind: StringName
@export var position: Vector2
@export var radius: float = 1.0


static func create(what: StringName, at: Vector2, size: float) -> ObstacleData:
	var obstacle := ObstacleData.new()
	obstacle.kind = what
	obstacle.position = at
	obstacle.radius = size
	return obstacle
