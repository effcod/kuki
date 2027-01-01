class_name HeldThing
extends Node3D
## Věc, kterou kuřátko drží v křídle jen pro radost. Které křídlo to je a kde zrovna má konec, ví
## ChickBody.

## Obrázek, šířka v metrech a za které místo se drží, jako díl jeho šířky a výšky.
const LOOKS: Dictionary[StringName, Array] = {
	&"fish": ["scenery/fish.png", 0.85, Vector2(0.12, 0.5)],
	&"stick": ["scenery/stick.png", 1.0, Vector2(0.1, 0.72)],
	&"rod": ["scenery/rod.png", 1.6, Vector2(0.13, 0.8)],
}
## Všechno ostatní vypadá jako na ikoně. Ikony věcí mají násadu vlevo dole.
const ICON := "ui/%s.svg"
const ICON_WIDTH := 0.72
const ICON_GRIP := Vector2(0.2, 0.84)
## Jak rychle se věc objeví.
const GROWS := 7.0
const SWAYS := 0.07
## O kolik metrů je blíž ke kameře než konec křídla. Násadu by jinak zakrylo peří.
const IN_FRONT := 0.18

var thing: StringName = &""
var _sprite: Sprite3D
var _size: float = 0.0
var _seconds: float = 0.0


func _init() -> void:
	_sprite = Picture.carried(self, load("res://assets/" + ICON % &"key") as Texture2D, ICON_WIDTH)
	_sprite.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	_sprite.centered = false
	_sprite.rotation.x = Picture.TILT
	visible = false


## Ukáže věc v křídle s koncem na místě hand, prázdná znamená, že tam nic není. side je strana,
## na kterou věc z křídla míří.
func hold(wanted: StringName, hand: Vector3, side: float, delta: float) -> void:
	if wanted != thing:
		thing = wanted
		_size = 0.0
		if not thing.is_empty():
			_dress()
	visible = not thing.is_empty()
	if not visible:
		return
	_seconds += delta
	_size = minf(1.0, _size + delta * GROWS)
	global_position = hand + Picture.toward() * IN_FRONT
	scale = Vector3.ONE * _size
	_sprite.rotation.z = SWAYS * sin(_seconds * 3.0)
	_sprite.flip_h = side < 0.0
	var pixels := _sprite.texture.get_size()
	var grip := _grip()
	_sprite.offset.x = pixels.x * (grip.x - 1.0 if _sprite.flip_h else -grip.x)
	_sprite.offset.y = pixels.y * (grip.y - 1.0)


func _dress() -> void:
	var picture: String = LOOKS[thing][0] if LOOKS.has(thing) else ICON % thing
	var width: float = LOOKS[thing][1] if LOOKS.has(thing) else ICON_WIDTH
	_sprite.texture = load("res://assets/" + picture)
	_sprite.pixel_size = width / _sprite.texture.get_width()


func _grip() -> Vector2:
	return LOOKS[thing][2] if LOOKS.has(thing) else ICON_GRIP
