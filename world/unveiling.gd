class_name Unveiling
extends RefCounted
## Nové věci se ve tmě nakreslí poprvé po dávkách, ne všechny v jednom snímku. Při úplně prvním
## kreslení si karta každou připravuje a hra by na několik vteřin zamrzla.

## Každá dávka je dvakrát větší. I velká mapa je tak hotová za šest až sedm snímků.
var _batch: int = 1
var _hidden: Array[Node3D] = []


func _init(things: Array[Node]) -> void:
	for thing in things:
		var solid := thing as Node3D
		if solid and solid.visible:
			solid.hide()
			_hidden.append(solid)


## Ukáže další dávku. Vrátí, jestli byla poslední.
func next() -> bool:
	for thing: Node3D in _hidden.slice(0, _batch):
		thing.show()
	_hidden = _hidden.slice(_batch)
	_batch *= 2
	return _hidden.is_empty()
