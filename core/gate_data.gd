class_name GateData
extends Resource
## Přechod do jiné mapy. Kdo k němu dojde, objeví se tam na místě arrives_at.
## Zabírá konec cesty v celé šířce: od reach před place ven až za okraj mapy.

## Kolik místa zabírá kmen stromu, který průchod zavírá, a jak daleko od něj se kdo zastaví.
## Větve sahají mnohem dál než kmen, ten, kdo by došel až k němu, by za nimi zmizel.
const TREE_RADIUS := 0.62
const CLOSED_RADIUS := 2.0
## Jak velkými kruhy se přechod zakrývá, když do něj někdo nesmí, viz circles().
const COVER := 0.5

@export var place: Vector2
## Kolik metrů před place přechod začíná a jak velký je trs, kterým zarostl.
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


## Kterým směrem přechod z mapy vede.
func out() -> Vector2:
	return Vector2(signf(place.x), 0.0)


## Jak daleko je bod od přechodu. Kdo v něm stojí, má nulu.
func distance(point: Vector2) -> float:
	var from := point - place
	var before := -from.dot(out()) - reach
	var aside := maxf(-from.y - Tuning.GATE_UP, from.y - Tuning.GATE_DOWN)
	return Vector2(maxf(0.0, before), maxf(0.0, aside)).length()


func has(point: Vector2) -> bool:
	return distance(point) <= 0.0


## Středy kruhů o poloměru COVER, které přechod celý zakryjí až po okraj mapy na edge. Překážky jsou
## jen kulaté. Přes kraj přesahují nejvýš o 0.15 m.
func circles(edge: float) -> PackedVector2Array:
	var centers := PackedVector2Array()
	# Kruh zakryje čtverec, kterému je opsaný.
	var side := COVER * sqrt(2.0)
	var rows := ceili((Tuning.GATE_UP + Tuning.GATE_DOWN) / side)
	var step := (Tuning.GATE_UP + Tuning.GATE_DOWN) / rows
	for column in ceili((edge - absf(place.x) + reach) / side):
		for row in rows:
			var down := (row + 0.5) * step - Tuning.GATE_UP
			var along := (column + 0.5) * side - reach
			centers.append(place + out() * along + Vector2(0.0, down))
	return centers
