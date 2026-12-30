class_name FinaleView
extends Node3D
## Obraz závěru hry: máma, fotka od cvaknutí až na zeď a záběry kamery. Kdo se kdy rozzáří na staré
## fotografii, ukazuje OldPhotoView.
## Děj řídí core/finale.gd, tady se podle něj jen všechno nastaví.

## Přední zábradlí a jeho levý horní roh na obrázku domečku, stejný jako v tools/make_finale.py.
const RAIL := "scenery/coop_rail"
const RAIL_CORNER := Vector2(480, 896)
## Záběry: na co se kamera dívá a z jaké části běžné vzdálenosti. Vyfocený kus je uprostřed.
const YARD := Vector4(-7.6, 1.0, -0.2, 0.72)
const FAMILY := Vector4(-7.55, 1.0, -0.1, 0.57)
const ROOM := Vector4(-9.7, 2.55, -4.0, 0.42)
const PHOTOS := Vector4(-9.35, 2.9, -4.4, 0.34)
const FACES := Vector4(-9.2, 3.0, -4.5, 0.25)
const BED := Vector4(-9.95, 2.3, -3.9, 0.42)
const BED_CLOSE := Vector4(-10.0, 2.3, -3.9, 0.36)
## Domeček je při titulcích vlevo, vpravo je místo na text.
const HOUSE := Vector4(-6.4, 1.6, -2.3, 1.1)
const SHOTS: Dictionary[StringName, Vector4] = {
	&"evening": YARD,
	&"gather": YARD,
	&"cuddle": FAMILY,
	&"nosy": FAMILY,
	&"flash": FAMILY,
	&"carry": ROOM,
	&"hang": PHOTOS,
	&"admire": PHOTOS,
	&"face_1": FACES,
	&"face_2": FACES,
	&"face_3": FACES,
	&"snuggle": BED,
	&"asleep": BED_CLOSE,
	&"owl": BED_CLOSE,
	&"titles": HOUSE,
}
## Jak rychle kamera k záběru jede. Na začátku kroků z CUTS je tam hned.
const SPEED := 1.0
const SPEEDS: Dictionary[StringName, float] = {
	&"cuddle": 1.6, &"nosy": 1.6, &"titles": 0.7, &"asleep": 0.5
}
const CUTS: Array[StringName] = [&"evening", &"flash", &"carry", &"snuggle"]
## Vyfocený čtverec: jeho strana jako díl výšky obrazovky.
const PHOTO_SIDE := 0.8
## Kdy v kroku flash zmizí blesk, kdy se objeví fotka a kdy odplave doprostřed.
const FLASH_FADES := Vector2(0.12, 0.9)
const PHOTO_COMES := Vector2(1.1, 1.5)
const PHOTO_SHRINKS := Vector2(1.5, 2.6)
## Jak vysoko kuřátko fotku nese, jak daleko před sebou a jak vysoko ji potom zvedne.
const HELD_HIGH := 1.65
const HELD_AHEAD := 0.35
const RAISED := 0.2
const FLIES := 0.6

var _finale: Finale
var _character: Character
var _chick: ChickBody
var _meadow: Meadow
var _mother := MotherBody.new()
var _photo := WallPhoto.new()
var _rail: Sprite3D
var _screen := FinaleScreen.new()
var _shown_step: StringName = &""


func build(
	finale: Finale, mother: Character, chick: ChickBody, meadow: Meadow, home: Vector2
) -> void:
	_finale = finale
	_chick = chick
	_meadow = meadow
	_character = mother
	add_child(_mother)
	add_child(_photo)
	_photo.build(chick.id, home)
	# Máma sedí uvnitř za zábradlím, tak se kreslí až přes ni.
	_rail = meadow.hang_photo(RAIL, RAIL_CORNER)
	_rail.no_depth_test = true
	_rail.render_priority = 10
	# Pod ukazateli a tlačítkem na přeskočení, ale nad barvou denní doby.
	var layer := CanvasLayer.new()
	layer.layer = 0
	add_child(layer)
	layer.add_child(_screen)
	_screen.photo = _photo.texture
	_screen.photo_side = PHOTO_SIDE
	_screen.heart = (chick.who.data as ChickData).heart


func close() -> void:
	_rail.queue_free()
	_meadow.sits_at = Vector2.INF
	queue_free()


func shot() -> Vector4:
	return SHOTS[_finale.step()]


## Jak rychle má kamera na záběr najet, 0.0 znamená střih.
func pace() -> float:
	var is_cut := _shown_step != _finale.step() and _finale.step() in CUTS
	return 0.0 if is_cut or _shown_step.is_empty() else SPEEDS.get(_finale.step(), SPEED)


## Volá se po pohybu kuřátek a po kameře. S delta 0.0 je obraz ztuhlý.
func refresh(delta: float) -> void:
	_shown_step = _finale.step()
	_rail.visible = _finale.is_inside()
	_mother.tucks_left = _finale.is_tucked()
	_mother.tucks_right = _finale.is_tucked()
	var at := _character.position
	_meadow.sits_at = at if _finale.is_inside() and _finale.is_tucked() else Vector2.INF
	var place := _meadow.on_floor(at) if _finale.is_inside() else Vector3(at.x, 0, at.y)
	_mother.refresh(_character, delta, place)
	_move_photo()
	_show_screen()


func _move_photo() -> void:
	_photo.visible = _finale.has_reached(&"carry")
	if not _photo.visible:
		return
	var ahead := _chick.crown().basis.z
	ahead.y = 0.0
	var held := _chick.position + ahead.normalized() * HELD_AHEAD + Vector3.UP * HELD_HIGH
	if _finale.step() == &"carry":
		_photo.fly(held, 0.0)
	elif _finale.step() == &"hang":
		var since := _finale.passed - Finale.LETS_GO
		held.y += RAISED * smoothstep(0.0, Finale.LETS_GO, _finale.passed)
		_photo.fly(held, smoothstep(0.0, FLIES, since))
		for knock in Finale.KNOCKS:
			if _finale.passed >= knock:
				_photo.swing(_finale.passed - knock)
	else:
		_photo.swing(9.0)


func _show_screen() -> void:
	var passed := _finale.passed
	var is_flash := _finale.step() == &"flash"
	_screen.flash = 1.0 - smoothstep(FLASH_FADES.x, FLASH_FADES.y, passed) if is_flash else 0.0
	_screen.photo_shown = smoothstep(PHOTO_COMES.x, PHOTO_COMES.y, passed) if is_flash else 0.0
	_screen.photo_shrunk = smoothstep(PHOTO_SHRINKS.x, PHOTO_SHRINKS.y, passed) if is_flash else 0.0
	_screen.titles = passed if _finale.step() == &"titles" else -1.0
