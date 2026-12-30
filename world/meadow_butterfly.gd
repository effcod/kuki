class_name MeadowButterfly
extends Node3D
## Motýl, který občas vyletí z květin, když kolem nich kuřátko běží. Je jen na okrasu.
## Na úvodní obrazovce létá jiný, viz Butterfly.

## Jak blízko u květiny musí kuřátko být a jak dlouho je mezi motýly klid.
const REACH := 0.7
const FIRST_AFTER := 3.0
const RESTS := Vector2(12.0, 22.0)
const FLIES := 5.0
## Kam doletí: do strany a nahoru.
const FAR := 5.0
const HIGH := 2.6
const FROM_FLOWER := 0.35
const PIXEL := 0.0036
const FLAPS := 15.0
## Za šera už motýli spí.
const SLEEPS_FROM := 0.25

## Kde na louce rostou květiny. Nastavuje hlavní scéna.
var flowers := PackedVector2Array()

var _wings: Array[Sprite3D] = []
var _wait: float = FIRST_AFTER
var _flown: float = 0.0
var _from: Vector2
var _way: Vector2


func _ready() -> void:
	visible = false
	rotation.x = Picture.TILT
	for side: float in [-1.0, 1.0]:
		var wing := _part("animals/butterfly_wing", Vector2(0, -68))
		wing.scale.x = side
		_wings.append(wing)
	_part("animals/butterfly_body", Vector2(-30, -46)).position.z = 0.01


func refresh(delta: float, chick: Character, darkness: float) -> void:
	if visible:
		_fly(delta)
		return
	_wait -= delta
	if _wait > 0.0 or not chick.walking or darkness > SLEEPS_FROM:
		return
	for flower in flowers:
		if flower.distance_to(chick.position) <= REACH:
			_start(flower, chick.facing)
			return


## Vyletí před kuřátkem na tu stranu, kam jde, aby ho hráč viděl.
func _start(flower: Vector2, facing: Vector2) -> void:
	_from = flower
	_way = Vector2(1.0 if facing.x >= 0.0 else -1.0, randf_range(-0.5, 0.1))
	_flown = 0.0
	visible = true
	_fly(0.0)


func _fly(delta: float) -> void:
	_flown += delta
	var share := _flown / FLIES
	if share >= 1.0:
		visible = false
		_wait = randf_range(RESTS.x, RESTS.y)
		return
	var at := _from + _way * FAR * share * share
	var up := FROM_FLOWER + HIGH * share + 0.22 * sin(_flown * 4.3)
	position = Vector3(at.x + 0.35 * sin(_flown * 2.6), 0, at.y) + Picture.along() * up
	rotation.z = 0.35 * cos(_flown * 2.6) * -signf(_way.x)
	# Na konci je tak daleko, že není vidět.
	scale = Vector3.ONE * (1.0 - smoothstep(0.85, 1.0, share)) + Vector3.ONE * 0.001
	var open := 0.6 + 0.4 * sin(_flown * FLAPS)
	for wing in _wings:
		wing.scale.x = signf(wing.scale.x) * open


func _part(picture: String, corner: Vector2) -> Sprite3D:
	var sprite := Sprite3D.new()
	sprite.texture = Picture.texture(picture)
	sprite.pixel_size = PIXEL
	sprite.centered = false
	sprite.offset = corner
	sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_OPAQUE_PREPASS
	sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	add_child(sprite)
	return sprite
