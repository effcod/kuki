class_name Body
extends Node3D
## Tělo postavy: převádí to, co postava dělá, na pohyb. Vlastní vzhled dodají potomci.

const BLEND_SPEED := 14.0
const SIDE_THRESHOLD := 0.15

## Všechna těla jsou v téhle skupině, hlavní scéna podle ní najde zvířata pro jmenovku.
const GROUP := &"bodies"

## Odpověď na pípnutí: postava dvakrát poskočí a vedle hlavy jí vyletí nota.
const REPLY_SECONDS := 0.7
const REPLY_HOP := 0.14
const NOTE := "res://assets/ui/tune.svg"
const NOTE_WIDTH := 0.5
const NOTE_FLIES := 0.9

## Koho tělo předvádí. Prázdné, dokud ho nikdo neukázal.
var who: Character
## Kam se malovaná postava dívá: 1.0 doprava, -1.0 doleva.
var side: float = 1.0

## Čas od začátku současné činnosti.
var _since: float = 0.0
## Čas od minulého snímku v tempu postavy.
var _delta: float = 0.0
var _action: StringName = &""
var _facing: Vector2 = Vector2.DOWN
var _height: float = 0.0
var _carrying: StringName = &""
## Jak dlouho ještě odpovídá.
var _reply_left: float = 0.0


func _enter_tree() -> void:
	add_to_group(GROUP)


## Místo pro bublinu nad hlavou.
func above_head() -> Vector3:
	return Vector3.ZERO


## delta je čas světa, tempem postavy se násobí jen tady.
## place je místo ve 3D, protože podlaha domečku není ve výšce louky.
func refresh(character: Character, delta: float, place: Vector3) -> void:
	who = character
	_delta = delta * character.tempo
	var action := _action_of(character)
	if action != _action:
		_action = action
		_since = 0.0
	_since += _delta
	position = place
	_facing = _facing_of(character)
	_height = character.leap.height
	_carrying = character.carrying
	if absf(_facing.x) > SIDE_THRESHOLD:
		side = signf(_facing.x)
	_reply_left = maxf(0.0, _reply_left - _delta)
	_animate(minf(1.0, _delta * BLEND_SPEED))
	position.y += _hops_by() * absf(sin(TAU * _reply_left / REPLY_SECONDS))


## Postava dá najevo, že píp slyšela. Co zrovna dělá, tím nepřeruší.
func reply() -> void:
	_reply_left = REPLY_SECONDS


## Vedle hlavy vyletí nota, aby bylo vidět i bez zvuku, že se postava ozvala.
func sing() -> void:
	var note := Picture.carried(self, load(NOTE) as Texture2D, NOTE_WIDTH)
	note.no_depth_test = true
	note.render_priority = 10
	var from := above_head() * 0.75 + Vector3(0.6 * side, 0, 0)
	Picture.fly(note, from, from + Picture.along() * 0.7, 0.0, NOTE_FLIES)
	var tween := note.create_tween()
	tween.tween_property(note, "modulate:a", 0.0, NOTE_FLIES / 3.0).set_delay(
		NOTE_FLIES * 2.0 / 3.0
	)
	tween.tween_callback(note.queue_free)


## Jak vysoko při odpovědi poskakuje.
func _hops_by() -> float:
	return REPLY_HOP


## Co a kam otočené má tělo předvádět. Kdo se zrovna schovává, může jinak než postava v core/.
func _action_of(character: Character) -> StringName:
	return character.action()


func _facing_of(character: Character) -> Vector2:
	return character.facing


## Potomek nastaví vzhled podle _action, _since a side. blend je podíl přiblížení k nové póze.
func _animate(_blend: float) -> void:
	pass
