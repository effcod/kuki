extends GdUnitTestSuite
## Pavučinu, myšku ani pavouka v ní nepřekrývají kytky (H355), ať vyrostou kdekoli.

const PLANTINGS := 12
## Odkud se na pavučinu hráč dívá, měřeno od ní.
const SIDES: Array[float] = [-4.0, -2.0, 0.0, 2.0, 4.0]
const DEPTHS: Array[float] = [1.4, 2.5, 4.0]
## Vlákna na obrázku tvoří zhruba kruh, kousek od jeho kraje už žádná nejsou.
const THREADS := WebStory.WEB_WIDTH * 0.46

var _map: MapData = load("res://content/maps/web_meadow/map.tres")


func _open(planting: int) -> Meadow:
	var meadow: Meadow = auto_free(Meadow.new())
	meadow.planting = planting
	meadow.build(_map)
	return meadow


## Kde na obrázku pavučiny, měřeno od jejího středu, se při pohledu z from objeví bod point.
func _on_web(from: Vector3, point: Vector3) -> Vector2:
	var web := _map.places[WebLevel.WEB] + Vector2(0, WebStory.WEB_FRONT)
	var middle := Vector3(web.x, Picture.LIFT, web.y)
	middle += Picture.along() * (WebStory.WEB_UP + WebStory.WEB_WIDTH * 0.45)
	var way := point - from
	var hit := from + way * ((middle - from).dot(Picture.toward()) / way.dot(Picture.toward()))
	return Vector2(hit.x - middle.x, (hit - middle).dot(Picture.along()))


func test_no_flower_shows_through_the_web_wherever_it_grows() -> void:
	var camera: FollowCamera = auto_free(FollowCamera.new())
	add_child(camera)
	camera.look_over(_map.half_size)
	for planting in PLANTINGS:
		# První je to, které má hra.
		var meadow := _open(11 + planting)
		var tried := 0
		for picture in meadow._plants.crowds:
			if not meadow._plants._blooms(picture):
				continue
			for plant in meadow._plants.crowds[picture]:
				tried += 1
				var foot := Vector3(plant.x, Picture.LIFT, plant.y)
				var height := meadow._plants._grass.height(picture, absf(plant.z))
				var head := foot + Picture.along() * height * 0.8
				var nearest := INF
				for side in SIDES:
					for depth in DEPTHS:
						camera.jump_to(_map.places[WebLevel.WEB] + Vector2(side, depth))
						nearest = minf(nearest, _on_web(camera.position, head).length())
						nearest = minf(nearest, _on_web(camera.position, foot).length())
				var message := "Rozmístění %d: %s na %s" % [11 + planting, picture, plant]
				assert_float(nearest).override_failure_message(message).is_greater(THREADS)
		assert_int(tried).is_greater(100)


## Místo kytek tam roste nízká tráva, louka za pavučinou proto není holá.
func test_grass_grows_behind_the_web_instead_of_flowers() -> void:
	var meadow := _open(11)
	var grass := 0
	for picture in Meadow.TUFTS:
		for tuft in meadow._plants.crowds[picture]:
			grass += int(
				WebStory.is_seen_through(_map.places[WebLevel.WEB], Vector2(tuft.x, tuft.y))
			)
	assert_int(grass).is_greater(50)


## Vlákna do hloubky nepíšou, zakrylo by je i to, co roste za nimi.
func test_web_is_drawn_after_all_plants() -> void:
	var meadow := _open(11)
	var level := WebLevel.new(_map, Character.new(GameFixture.chick(), Vector2.ZERO))
	var story: WebStory = auto_free(WebStory.new(level))
	# Ve hře ho má od začátku.
	story.chick = auto_free(ChickBody.new())
	add_child(story.chick)
	story.chick.build(&"red")
	add_child(story)
	var last := -INF
	for child in meadow.get_children():
		if child is MultiMeshInstance3D:
			last = maxf(last, (child as MultiMeshInstance3D).sorting_offset)
	assert_float(last).is_greater(0.0)
	assert_float(story._whole.sorting_offset).is_greater(last)
	assert_float(story._torn.sorting_offset).is_greater(last)
	# Kdo v ní visí, ten až po ní, ať je vidět i tam, kde se hloubka předem nekreslí (T26).
	story.refresh(0.0, GameFixture.TICK)
	assert_float(story._mouse._meshes[0].sorting_offset).is_greater(story._whole.sorting_offset)
	level.web_cuts = WebLevel.WEB_CUTS
	for phase: StringName in [&"coming", &"mending"]:
		level.repair.phase = phase
		level.repair._left = 1.0
		story.refresh(0.0, 1.0)
		var spider := story._spider._meshes[0].sorting_offset
		assert_float(spider).is_greater(story._torn.sorting_offset)
	level.repair.settle()
	story.refresh(0.0, 1.0)
	assert_float(story._mouse._meshes[0].sorting_offset).is_equal(0.0)
	assert_float(story._spider._meshes[0].sorting_offset).is_equal(0.0)
