extends GdUnitTestSuite
## Obrázky stojí na louce zakloněné a rovnoběžné. Dva přes sebe ve stejné rovině by se prolínaly
## v čárkách (H748), kámen proto v rovině ničeho, co překrývá, nesmí ležet, ani když se odvalí.

const MAPS: Array[StringName] = [&"meadow", &"web_meadow", &"wolf_forest", &"bear_forest"]
## Blíž u sebe roviny být nesmí, v metrech na louce.
const LEAST := 0.05
## Kolika směry se zkouší strčit do kamene s dřívkem.
const SIDES := 180

var _main: Main


## Obrázek na louce: kde stojí jeho rovina a jaký obdélník v ní zabírá.
class Standing:
	var what: String
	var plane: float
	var area: Rect2

	static func of(sprite: Sprite3D) -> Standing:
		var it := Standing.new()
		var at := sprite.global_position
		var lift := (at.y - Picture.LIFT) / Picture.along().y
		it.what = sprite.texture.resource_path.get_file()
		it.plane = at.z - lift * Picture.along().z
		var corner := sprite.offset * sprite.pixel_size + Vector2(at.x, lift)
		it.area = Rect2(corner, sprite.texture.get_size() * sprite.pixel_size)
		return it

	## Strom z lesa kolem mapy, viz Picture.crowd(). Šířka je v place.z.
	static func tree(picture: String, place: Vector3) -> Standing:
		var it := Standing.new()
		var image := Picture.texture(picture).get_size()
		var size := Vector2(1.0, image.y / image.x) * absf(place.z)
		it.what = picture.get_file()
		it.plane = place.y
		it.area = Rect2(Vector2(place.x - size.x / 2.0, -0.04 * size.y), size)
		return it

	func moved(by: Vector2) -> Standing:
		var it := Standing.new()
		it.what = what
		it.plane = plane + by.y
		it.area = Rect2(area.position + Vector2(by.x, 0.0), area.size)
		return it

	func flickers_with(other: Standing) -> bool:
		return absf(plane - other.plane) < LEAST and area.intersects(other.area)


func after() -> void:
	GameFixture.forget_save()


func _open(map: StringName) -> void:
	_main = auto_free((load("res://world/main.tscn") as PackedScene).instantiate())
	_main.arguments = PackedStringArray(["--map=" + map])
	_main.save_path = SaveFile.NOWHERE
	_main.opens_menu = false
	add_child(_main)
	_main.set_process(false)
	GameFixture.keep_assets()


## Všechno, co na mapě stojí, i co se ukáže až později, kromě kamenů. Trávu a květiny kámen
## zakrývá taky, ale jsou drobné a prolínání na nich není poznat.
func _things() -> Array[Standing]:
	var things: Array[Standing] = []
	var story := _main._story
	for root: Node in [_main._meadow, _main._story]:
		for sprite: Sprite3D in root.find_children("*", "Sprite3D", true, false):
			var is_rock := story._rocks.is_ancestor_of(sprite)
			if story is MeadowStory:
				is_rock = is_rock or (story as MeadowStory)._stone.is_ancestor_of(sprite)
			if not is_rock and is_equal_approx(sprite.global_rotation.x, Picture.TILT):
				things.append(Standing.of(sprite))
	var plants := _main._meadow._plants
	for crowds: Dictionary[String, PackedVector3Array] in [plants.crowds, plants.uncut_crowds]:
		for picture in crowds:
			if Picture.casts(picture):
				for place in crowds[picture]:
					things.append(Standing.tree(picture, place))
	return things


## Kámen na všech místech, kde může ležet.
func _everywhere(rock: RockData) -> Array[Standing]:
	var here := Standing.of(RockView.stand(_pivot(), rock))
	var all: Array[Standing] = [here.moved(rock.position)]
	for to in rock.rolls_to:
		all.append(here.moved(to))
	return all


func _pivot() -> Node3D:
	var stone: Node3D = auto_free(Node3D.new())
	add_child(stone)
	return stone


func _check(rock: Standing, others: Array[Standing], message: String) -> void:
	for other in others:
		if rock.flickers_with(other):
			var where := [message, rock.plane, other.what, other.plane]
			fail("%s: kámen v rovině %.2f a %s v %.2f" % where)


## Zkouší se i místa, na kterých v téhle hře žádný kámen zrovna neleží.
func test_no_rock_shares_a_plane_with_what_it_covers() -> void:
	for map in MAPS:
		_open(map)
		var things := _things()
		assert_int(things.size()).is_greater(20)
		var level := _main.game.level
		var rocks: Array[RockData] = []
		rocks.assign(level.rocks.rocks if level.map.rocks.is_empty() else level.map.rocks)
		for rock in rocks:
			for place in _everywhere(rock):
				_check(place, things, map)
		_check_each_other(rocks, map)


## Dva kameny, které na mapě můžou ležet zároveň.
func _check_each_other(rocks: Array[RockData], map: StringName) -> void:
	var places: Array[Array] = []
	for rock in rocks:
		places.append(_everywhere(rock))
	for i in rocks.size():
		for j in i:
			if map != &"meadow" and not rocks[i].leaves_room_for(rocks[j], WormRocks.ROOM):
				continue
			for mine: Standing in places[i]:
				_check(mine, places[j], map)


## Ten se valí kterýmkoli směrem a o odvalené kameny se zastaví.
func test_the_stone_with_the_stick_shares_no_plane_either() -> void:
	_open(&"meadow")
	var meadow := _main.game.meadow
	var start := meadow.map.stone
	var things := _things()
	var picture := Standing.of(MeadowStory.stand_stone(_pivot()))
	_check(picture.moved(start), things, "na začátku")
	for i in meadow.rocks.rocks.size():
		var rock := meadow.rocks.rocks[i]
		var all := _everywhere(rock)
		for way in all.size():
			meadow.rocks._place(i, rock.position if way == 0 else rock.rolls_to[way - 1])
			for side in SIDES:
				meadow.stone.position = start
				meadow._roll_stone(Vector2.from_angle(TAU * side / SIDES))
				var at := meadow.stone.position
				var near := things.duplicate()
				near.append(all[way])
				_check(picture.moved(at), near, "s dřívkem na %s" % at)
