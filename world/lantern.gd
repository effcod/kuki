class_name Lantern
extends Node3D
## Lucerna na větvi. Ve dne je zhasnutá, za šera se plynule rozsvítí a v noci svítí.

const PICTURE := "scenery/lantern"
const DARK := "scenery/lantern_dark"
const SINK := 0.05
## Kde má lucerna na obrázku plamen, v bodech, a jak široká je záře kolem něj v metrech.
const FLAME := Vector2(122, 71)
const GLOW_WIDTH := 2.6
const GLOW := Color(1.0, 0.42, 0.06, 0.55)
## Noční vrstva přebarví rozsvícené sklo do modra, teplé ho drží jen sytý plamen přes něj.
const FLAME_WIDTH := 0.46
const FLAME_COLOR := Color(1.0, 0.68, 0.14, 0.95)
## O kolik blíž ke kameře je záře než obrázek, aby ji neuřízla zem.
const GLOW_NEARER := 0.4
## Od téhle síly světla je kolem lucerny i kruh světla na zemi, v plné noci nejjasnější.
## Líhnutí a závěr na ni nedosáhnou, viz Main.HATCHING_LAMP.
const SHINES_ROUND_FROM := 0.5
const SHINES_TO := 2.7

var _lit: Sprite3D
var _glow: MeshInstance3D
var _flame: MeshInstance3D


func build(at: Vector2, width: float) -> void:
	Picture.stand(self, DARK, at, width, SINK)
	_lit = Picture.stand(self, PICTURE, at, width, SINK)
	# Rozsvícený obrázek se prolíná přes zhasnutý, musí proto umět být poloprůhledný.
	_lit.alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED
	_lit.position += Picture.toward() * 0.02
	_lit.sorting_offset = 1.0
	var pixels := _lit.texture.get_size()
	var from_foot := Vector2(FLAME.x - pixels.x / 2.0, pixels.y * (1.0 - SINK) - FLAME.y)
	from_foot *= width / pixels.x
	var flame := _lit.position + Picture.along() * from_foot.y + Vector3(from_foot.x, 0, 0)
	_flame = _light(FLAME_WIDTH, FLAME_COLOR, flame + Picture.toward() * 0.02)
	_flame.sorting_offset = 2.0
	_material_of(_flame).blend_mode = BaseMaterial3D.BLEND_MODE_MIX
	_glow = _light(GLOW_WIDTH, GLOW, flame + Picture.toward() * GLOW_NEARER)
	_glow.sorting_offset = 5.0
	shine(0.0)


## strength je síla světla od 0.0 do 1.0.
func shine(strength: float) -> void:
	_lit.visible = strength > 0.0
	_lit.modulate.a = strength
	for one: MeshInstance3D in [_flame, _glow]:
		one.visible = strength > 0.0
		_material_of(one).albedo_color.a = strength


## Jak silně právě svítí.
func light() -> float:
	return _lit.modulate.a if _lit.visible else 0.0


## Jak silný je kruh světla kolem lucerny, 0.0 až 1.0.
func light_around() -> float:
	return smoothstep(SHINES_ROUND_FROM, 1.0, light())


## Střed kruhu světla, mezi plamenem a zemí pod ním.
func middle() -> Vector3:
	return Vector3(_flame.position.x, _flame.position.y / 2.0, _lit.position.z)


func _light(size: float, color: Color, at: Vector3) -> MeshInstance3D:
	var dot := Picture.dot(self, size, color, true)
	dot.position = at
	dot.rotation.x = Picture.TILT
	# Kdo stojí před lucernou, toho záře nesmí přesvítit.
	_material_of(dot).no_depth_test = false
	return dot


func _material_of(dot: MeshInstance3D) -> StandardMaterial3D:
	return dot.mesh.surface_get_material(0)
