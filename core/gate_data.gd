class_name GateData
extends Resource
## Přechod do jiné mapy. Kdo k němu dojde, objeví se tam na místě arrives_at.

## Kolik místa zabírá kmen stromu, který průchod zavírá, a jak daleko od něj se kdo zastaví.
## Větve sahají mnohem dál než kmen, ten, kdo by došel až k němu, by za nimi zmizel.
const TREE_RADIUS := 0.62
const CLOSED_RADIUS := 2.0

@export var place: Vector2
@export var reach: float = 0.8
## Složka v content/maps/, kam přechod vede.
@export var leads_to: StringName
@export var arrives_at: Vector2
## Zarostlý vysokou trávou: projít jde, až když ji kuřátko poseká srpem.
@export var is_overgrown: bool = false
## Stromy, které průchod zavírají, než ho otevře příběh mapy.
@export var trees: PackedVector2Array


func is_closed_at_first() -> bool:
	return is_overgrown or not trees.is_empty()
