extends GdUnitTestSuite
## Nový vzhled krajiny: co přibylo na louku, nesmí zakrýt nic, co hráč hledá (H360 až H366).

const MAPS: Array[StringName] = [&"meadow", &"web_meadow", &"wolf_forest", &"bear_forest"]
const TICK := 0.05
## Odkud kolem domečku nebo pelíšku se kamera dívá, od jeho předního rohu.
const EYES: Array[Vector2] = [
	Vector2(-5, 0), Vector2(0, 0), Vector2(5, 0), Vector2(-4, -4), Vector2(0, -4), Vector2(4, -4)
]

var _main: Main


func before_test() -> void:
	GameFixture.forget_save()


func after() -> void:
	GameFixture.forget_save()


func _open() -> void:
	var scene: PackedScene = load("res://world/main.tscn")
	_main = auto_free(scene.instantiate())
	_main.save_path = GameFixture.save_path()
	_main.opens_with_hatching = false
	add_child(_main)
	GameFixture.keep_assets()
	_main.set_process(false)


func _step() -> void:
	_main.game.tick(GameFixture.TICK, Vector2.ZERO)
	_main._show_world(GameFixture.TICK)


## Jen rostliny, které přidala jedna z nových výsadeb, ať má v louce kroků, kolik chce.
func _planted(map: MapData, plant: StringName) -> Dictionary[String, PackedVector3Array]:
	var plants := MeadowPlants.new(map, RandomNumberGenerator.new())
	plants._bed = Vector2.INF
	plants._nest = Vector2.INF
	for step in plants.steps(null, null, null):
		if step.get_method() == plant:
			step.call()
	return plants.crowds


func test_strays_leave_quests_and_paths_free() -> void:
	for id in MAPS:
		var map: MapData = load("res://content/maps/%s/map.tres" % id)
		var crowds := _planted(map, &"_plant_strays")
		var count := 0
		for picture in crowds:
			for plant in crowds[picture]:
				var at := Vector2(plant.x, plant.y)
				var message := "%s %s %s" % [id, picture, at]
				count += 1
				assert_str(map.ground_at(at)).override_failure_message(message).is_equal("grass")
				for place in map.places:
					var far := at.distance_to(map.places[place])
					var least := 2.2 if place == &"web" else 0.9
					assert_float(far).override_failure_message(message).is_greater(least)
				for thing in map.scenery:
					var far := at.distance_to(thing.position)
					assert_float(far).override_failure_message(message).is_greater(0.3)
		assert_int(count).is_greater(80)


## Vnitřek domečku, pelíšku a dutiny má na obraze hloubku země za ním. Každá rostlina, která tam
## zasahuje obrázkem, by se proto kreslila přes něj. Vysoká tráva je překážka, ta zůstává.
func test_nothing_grows_through_places_to_lie_in() -> void:
	var bed := WolfBedView.CORNER
	_check_nothing_covers(
		&"web_meadow", &"bed", "grass_nest", "grass_nest_front", NestView.CORNER, NestView.WIDTH
	)
	_check_nothing_covers(
		&"meadow", WolfBed.PLACE, "wolf_bed", "wolf_bed_front", bed, WolfBedView.WIDTH
	)


func test_nothing_grows_through_the_hollow_tree() -> void:
	# Co roste až za zadní stěnou dutiny, to stěna zakryje.
	var wall := -BearStory.BACK.z
	var tree := BearStory.TREE.trim_prefix("scenery/")
	var dark := BearStory.DARK.trim_prefix("scenery/")
	_check_nothing_covers(&"bear_forest", &"tree", dark, tree, 0.0, BearStory.TREE_WIDTH, wall)


## Louka tak, jak ji hráč opravdu vidí: všechny výsadby najednou.
func _check_nothing_covers(
	id: StringName,
	place: StringName,
	picture: String,
	front: String,
	corner: float,
	width: float,
	reach := 99.0
) -> void:
	var map: MapData = load("res://content/maps/%s/map.tres" % id)
	var meadow: Meadow = auto_free(Meadow.new())
	meadow.build(map)
	var at := map.places[place] + Vector2(0, corner)
	var lair := _only_inside(_image("scenery/" + picture), _image("scenery/" + front))
	for crowds: Dictionary[String, PackedVector3Array] in [
		meadow._plants.crowds, meadow._plants.uncut_crowds
	]:
		for plant in crowds:
			if plant == "plants/tall_grass":
				continue
			var image := _image(plant)
			for one in crowds[plant]:
				if one.y > at.y or one.y < at.y - reach:
					continue
				var message := "%s %s: %s %s" % [id, place, plant, one]
				for eye in EYES:
					var covered := _covered(lair, at, width, image, one, eye)
					assert_int(covered).override_failure_message(message).is_equal(0)


## Bez obrazovky vrací Godot obrázek, který si textura drží, a testy do něj kreslí. Proto kopie.
func _image(picture: String) -> Image:
	var image: Image = Picture.texture(picture).get_image().duplicate()
	if image.is_compressed():
		image.decompress()
	return image


## Co zakrývá přední díl, tam rostlina vidět není, ten má hloubku tam, kde stojí.
func _only_inside(whole: Image, front: Image) -> Image:
	for y in whole.get_height():
		for x in whole.get_width():
			if front.get_pixel(x, y).a > 0.5:
				whole.set_pixel(x, y, Color.TRANSPARENT)
	return whole


## Kolik bodů obrázku lair (po 5 cm) překryje rostlina, která roste vedle něj nebo za ním, když je
## kamera nad místem eye od něj. Obě roviny jsou rovnoběžné, rostlina se proto jen posune a zmenší.
func _covered(
	lair: Image, at: Vector2, width: float, plant: Image, one: Vector3, eye: Vector2
) -> int:
	var ground := Vector3(at.x, Picture.LIFT, at.y)
	var camera := Vector3(at.x + eye.x, 0, at.y + eye.y) + FollowCamera.OFFSET
	var foot := Vector3(one.x, Picture.LIFT, one.y)
	var toward := Picture.toward()
	var share := (camera - ground).dot(toward) / (camera - foot).dot(toward)
	var seen := camera + (foot - camera) * share - ground
	var wide := absf(one.z) * share
	var high := wide * plant.get_height() / plant.get_width()
	var left := seen.x - wide * 0.5 + width * 0.5
	# Pata rostliny je kousek pod zemí.
	var low := seen.dot(Picture.along()) - 0.15 * high
	var scale := lair.get_width() / width
	var count := 0
	for column in int(wide / 0.05):
		for row in int(high / 0.05):
			var x := (column + 0.5) * 0.05
			var y := (row + 0.5) * 0.05
			var spot := Vector2i(
				floori((left + x) * scale), lair.get_height() - 1 - floori((low + y) * scale)
			)
			if not Rect2i(Vector2i.ZERO, lair.get_size()).has_point(spot):
				continue
			var leaf := Vector2(x / wide, 1.0 - y / high) * Vector2(plant.get_size())
			if lair.get_pixelv(spot).a > 0.5 and plant.get_pixelv(Vector2i(leaf)).a > 0.5:
				count += 1
	return count


func test_path_hem_does_not_cover_tracks() -> void:
	for id: StringName in [&"wolf_forest", &"bear_forest"]:
		var map: MapData = load("res://content/maps/%s/map.tres" % id)
		var crowds := _planted(map, &"_plant_path_hem")
		assert_bool(crowds.is_empty()).is_false()
		for picture in crowds:
			for plant in crowds[picture]:
				for thing in map.scenery:
					if thing.picture == "scenery/bear_prints":
						var away := (Vector2(plant.x, plant.y) - thing.position).abs()
						assert_bool(away.x < thing.width * 0.5 and away.y < 0.8).is_false()


func test_chick_casts_shadow_only_on_the_meadow() -> void:
	_open()
	_main.game.chick.position = Vector2(-2, 1.5)
	_step()
	assert_object(_main._chick._material.next_pass).is_not_null()
	_main.game.chick.position = _main.game.map.nest()
	_step()
	assert_object(_main._chick._material.next_pass).is_null()
	_main.game.chick.position = Vector2(8.6, 4.6)
	for _i in 20:
		_step()
	assert_object(_main._chick._material.next_pass).is_null()


func test_shadow_hides_with_its_thing() -> void:
	_open()
	_step()
	var props := (_main._story as MeadowStory).props
	var shadow: MeshInstance3D = props._opened.get_child(0)
	assert_bool(shadow.is_visible_in_tree()).is_false()
	assert_bool((props._closed.get_child(0) as MeshInstance3D).is_visible_in_tree()).is_true()


func test_small_butterflies_make_room_and_sleep_at_night() -> void:
	var life: Wildlife = auto_free(Wildlife.new(Vector2(15, 11)))
	add_child(life)
	life.refresh(TICK, Vector2(100, 100), 0.0)
	var first := life._butterflies[0]
	var chick := Vector2(first.position.x, first.position.z) + Vector2(0.1, 0)
	var nearest := INF
	for i in 100:
		life.refresh(TICK, chick, 0.0)
		if i > 60:
			for one in life._butterflies:
				nearest = minf(nearest, chick.distance_to(Vector2(one.position.x, one.position.z)))
	assert_float(nearest).is_greater(1.2)
	assert_bool(first.visible).is_true()
	for _i in 50:
		life.refresh(TICK, chick, 1.0)
	assert_bool(first.visible).is_false()


## Rostliny se kreslí až po motýlcích. Nepřekryjí je, jen když motýlci píšou do hloubky.
func test_plants_behind_do_not_paint_over_small_butterflies() -> void:
	var life: Wildlife = auto_free(Wildlife.new(Vector2(15, 11)))
	assert_array(life._wings).is_not_empty()
	for wing in life._wings:
		assert_int(wing.alpha_cut).is_equal(SpriteBase3D.ALPHA_CUT_OPAQUE_PREPASS)


## Jetel měl dřív vršek useknutý rovně, nahoře se žádný list nesmí dotýkat okraje v celé šířce.
func test_clover_is_whole() -> void:
	var clover := _image("plants/clover")
	var solid := 0
	for x in clover.get_width():
		solid += int(clover.get_pixel(x, 0).a > 0.5)
	assert_int(solid).is_less(clover.get_width() / 10)


func test_butterflies_do_not_start_in_the_dark() -> void:
	var life: Wildlife = auto_free(Wildlife.new(Vector2(15, 11)))
	add_child(life)
	life.refresh(TICK, Vector2.ZERO, 1.0)
	assert_bool(life._butterflies[0].visible).is_false()


## Rozsvícená lucerna se prolíná přes zhasnutou, musí být obě stejně velké.
func test_both_lanterns_have_the_same_size() -> void:
	var lit := Picture.texture(Lantern.PICTURE).get_size()
	assert_vector(lit).is_equal(Picture.texture(Lantern.DARK).get_size())
