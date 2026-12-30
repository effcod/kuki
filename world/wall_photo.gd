class_name WallPhoto
extends Sprite3D
## Nová rodinná fotka: v domečku visí vedle té staré, předtím ji kuřátko nese v zobáčku.
## Obrázky vyrábí tools/make_family_photo.sh přímo ze hry, pro každé hrané kuřátko jeden.

const PICTURE := "scenery/photo_family_%s"
## Místo na obrázku domečku v bodech: levý horní roh, šířka a o kolik se stěna doprava sklání.
const CORNER := Vector2(776, 458)
const WIDTH := 105.0
const SLOPE := 0.2
## Před obrázkem domečku, ale za kuřátky.
const IN_FRONT := 0.03
const FLIES_UP := 0.25

var _on_wall: Transform3D


func build(hero: StringName, home: Vector2) -> void:
	texture = Picture.texture(PICTURE % hero)
	shaded = false
	alpha_cut = SpriteBase3D.ALPHA_CUT_OPAQUE_PREPASS
	texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	sorting_offset = 2.0
	var house := Picture.texture("scenery/coop").get_size()
	var meters := Meadow.HOUSE_WIDTH / house.x
	pixel_size = WIDTH * meters / texture.get_width()
	var right := Vector3.RIGHT
	var up := Vector3(0, cos(Picture.TILT), sin(Picture.TILT))
	var toward := right.cross(up)
	var height := WIDTH * texture.get_height() / texture.get_width()
	var center := CORNER + Vector2(WIDTH, height + WIDTH * SLOPE) / 2.0
	var place := Vector3(home.x, Picture.LIFT, home.y) + toward * IN_FRONT
	place += right * (center.x - house.x / 2.0) * meters
	place += up * (house.y * (1.0 - Meadow.HOUSE_SINK) - center.y) * meters
	_on_wall = Transform3D(Basis(right - up * SLOPE, up, toward), place)
	transform = _on_wall


## Cesta ze zobáčku na zeď: 0.0 ji kuřátko drží na místě held, 1.0 už visí.
func fly(held: Vector3, share: float) -> void:
	var in_beak := Transform3D(Basis(Vector3.RIGHT, Picture.TILT), held)
	transform = in_beak.interpolate_with(_on_wall, share) if share < 1.0 else _on_wall
	position.y += FLIES_UP * 4.0 * share * (1.0 - share)


## Po přiklepnutí se na chvíli zhoupne. t je v sekundách.
func swing(t: float) -> void:
	var turn := 0.09 * sin(t * 17.0) * exp(-t * 5.0)
	transform = _on_wall * Transform3D(Basis(Vector3.BACK, turn), Vector3.ZERO)
