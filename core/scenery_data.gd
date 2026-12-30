class_name SceneryData
extends Resource
## Věc na mapě, která se jen ukazuje a nic nedělá: co to je, kde stojí a jak je široká.

@export var picture: String
@export var position: Vector2
@export var width: float = 1.0
## Jak vysoko nad zemí visí.
@export var lift: float = 0.0
