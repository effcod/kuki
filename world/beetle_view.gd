class_name BeetleView
extends Node3D
## Jeden brouček z core/beetle.gd: pro každý druh tělo, ze kterých je vidět nejvýš jedno.

## Za jak dlouho vyleze ze země a zase do ní zaleze.
const APPEARS_FOR := 0.3
## Jak vysoko vyskočí, když před kuřátkem uskočí stranou.
const JUMPS_UP := 0.3

var _beetle: Beetle
var _bodies: Dictionary[StringName, BeetleBody] = {}
var _shown: BeetleBody
var _who: Character
var _share: float = 0.0


## Těla se postaví hned, při prvním objevení by se hra zasekla.
func build(beetle: Beetle) -> void:
	_beetle = beetle
	for kind in Beetle.KINDS:
		var body := BeetleBody.new()
		body.visible = false
		add_child(body)
		body.build(kind)
		_bodies[kind] = body


## V úvodu a v závěru (may_show) není vidět.
func refresh(delta: float, meadow: Meadow, may_show: bool) -> void:
	if _beetle.character != _who:
		_who = _beetle.character
		if _who:
			_hide_body()
			_shown = _bodies[_beetle.kind]
			_share = 0.0
	if _shown == null:
		return
	_share = move_toward(_share, 1.0 if _who else 0.0, delta / APPEARS_FOR)
	_shown.visible = may_show and _share > 0.0
	_shown.scale = Vector3.ONE * maxf(_share, 0.01)
	if _who:
		var jump := Vector3.UP * JUMPS_UP * _beetle.jump_height()
		_shown.refresh(_who, delta, meadow.stand_at(_who.position) + jump)


func _hide_body() -> void:
	if _shown:
		_shown.visible = false
