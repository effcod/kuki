class_name OldPhotoView
extends Node3D
## Stín na staré fotografii v domečku a světlo na těch, které už kuřátko našlo, viz OldPhoto.
## Kdo se rozzáří, dvakrát z fotografie povyskočí.
## Večer při líhnutí ji celou zakrývá fotografie s vajíčkem, kterou věší HatchingView.

const LIGHTS := "scenery/photo_lights"
## Máma je na fotografii napůl za kuřátky. Vyskočí proto celá z vlastního obrázku a zpoza nich.
const MOTHER := 2
const WHOLE_MOTHER := "scenery/photo_mother"
const IN_FRONT := "scenery/photo_in_front"
## Jak hluboký stín je. Kdo je v něm, toho je pořád poznat.
const SHADE := 0.55
## Kdo je na které masce: červená je Juli, zelená Maja, modrá máma.
const ORDER: Dictionary[StringName, Array] = {
	&"red": [&"hero", &"friend", &"mother"], &"rainbow": [&"friend", &"hero", &"mother"]
}
## Kolik záře kolem postavy zůstane napořád a kdy po rozzáření ta silná pohasne.
const GLOWS := 0.3
const FADES := Vector2(5.0, 8.0)
## Odkdy a dokdy po rozzáření skáče a kolikrát.
const LEAPS := Vector2(0.45, 2.15)
const HOPS := 2.0
## Kde na fotografii v bodech kdo stojí a o kolik při skoku povyroste a poskočí, v pořadí masek.
const FEET: Array[Vector2] = [Vector2(29, 186), Vector2(63, 194), Vector2(178, 218)]
const GROWS: Array[float] = [0.3, 0.3, 0.14]
const HIGH: Array[float] = [22.0, 22.0, 16.0]
const SWINGS := 0.13
## Těsně za fotografií s vajíčkem, ale před domečkem.
const BEHIND := 0.01

var _photo: OldPhoto
var _order: Array
var _shade: Sprite3D
var _light: ShaderMaterial
## Postavy vystřižené z fotografie v pořadí masek. Vidět jsou, jen když skáčou.
var _figures: Array[Sprite3D] = []
var _rest: Transform3D


func build(photo: OldPhoto, hero: StringName, home: Vector2) -> void:
	_photo = photo
	_order = ORDER[hero]
	_shade = _hang(home, Vector3.ZERO)
	_shade.position -= Picture.toward() * BEHIND
	_light = _shade.material_override
	for i in _order.size():
		var cut := Vector3.ZERO
		cut[i] = 1.0
		var figure := _hang(home, cut)
		figure.sorting_offset += 0.1 * (i + 1)
		_figures.append(figure)
	var mother: ShaderMaterial = _figures[MOTHER].material_override
	mother.set_shader_parameter("has_whole", true)
	mother.set_shader_parameter("whole", Picture.texture(WHOLE_MOTHER))
	mother.set_shader_parameter("in_front", Picture.texture(IN_FRONT))
	_rest = _figures[0].transform


func _hang(home: Vector2, cut: Vector3) -> Sprite3D:
	var sprite := Meadow.hang_on_house(self, LIGHTS, home)
	sprite.sorting_offset = 0.5
	var house := Picture.texture("scenery/coop")
	var corner := Meadow.PHOTO_CORNER / house.get_size()
	var share := sprite.texture.get_size() / house.get_size()
	var paint := ShaderMaterial.new()
	paint.shader = load("res://world/photo_light.gdshader")
	paint.set_shader_parameter("masks", sprite.texture)
	paint.set_shader_parameter("house", house)
	paint.set_shader_parameter("on_house", Vector4(corner.x, corner.y, share.x, share.y))
	paint.set_shader_parameter("shade", SHADE)
	paint.set_shader_parameter("cut", cut)
	paint.set_shader_parameter("photo_size", sprite.texture.get_size() * sprite.pixel_size)
	sprite.material_override = paint
	return sprite


func refresh() -> void:
	var lit := Vector3.ZERO
	var glow := Vector3.ZERO
	var away := Vector3.ZERO
	for i in _order.size():
		var since := _since(i)
		lit[i] = smoothstep(0.0, 1.0, _light_of(i))
		glow[i] = maxf(GLOWS * lit[i], _shine(since))
		away[i] = _leap(i, since)
	_light.set_shader_parameter("away", away)
	for sprite: Sprite3D in [_shade] + _figures:
		var paint := sprite.material_override as ShaderMaterial
		paint.set_shader_parameter("lit", lit)
		paint.set_shader_parameter("glow", glow)


func _light_of(figure: int) -> float:
	var who: StringName = _order[figure]
	return _photo.light.get(who, 0.0)


func _since(figure: int) -> float:
	var who: StringName = _order[figure]
	return _photo.since.get(who, OldPhoto.LONG_AGO)


## Kdo se rozsvítil, chvíli kolem sebe září.
static func _shine(since: float) -> float:
	return smoothstep(0.0, OldPhoto.LIGHTS_IN, since) * (1.0 - smoothstep(FADES.x, FADES.y, since))


## Postava povyroste, poskočí a zhoupne se kolem svých nohou. Vrátí, jak moc je pryč ze svého místa.
func _leap(index: int, since: float) -> float:
	var figure := _figures[index]
	var share := inverse_lerp(LEAPS.x, LEAPS.y, since)
	figure.visible = share > 0.0 and share < 1.0
	if not figure.visible:
		return 0.0
	var strength := smoothstep(0.0, 0.2, share) * (1.0 - smoothstep(0.75, 1.0, share))
	var up := absf(sin(share * PI * HOPS)) * HIGH[index] * strength * figure.pixel_size
	var turn := sin(share * TAU * HOPS) * SWINGS * strength
	var high := figure.texture.get_size().y
	var feet := figure.offset + Vector2(FEET[index].x, high - FEET[index].y)
	var place := Vector3(feet.x, feet.y, 0) * figure.pixel_size
	var size := Basis.from_scale(Vector3.ONE * (1.0 + GROWS[index] * strength))
	var leap := Transform3D(Basis(Vector3.BACK, turn) * size, place + Vector3.UP * up)
	leap *= Transform3D(Basis.IDENTITY, -place)
	figure.transform = _rest * leap
	(figure.material_override as ShaderMaterial).set_shader_parameter("leap", leap)
	return smoothstep(0.0, 0.1, strength)
