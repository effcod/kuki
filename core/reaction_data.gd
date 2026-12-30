class_name ReactionData
extends Resource
## Jedno pravidlo mozku: když postava vnímá událost, udělá tohle.

@export var event: StringName
@export var intent: StringName
## Vyšší číslo přebije nižší. Strach přebije hlad, hlad přebije zvědavost.
@export var priority: int = 10
@export var seconds: float = 1.5
@export var hold_seconds: float = 0.4
@export var icon: StringName
