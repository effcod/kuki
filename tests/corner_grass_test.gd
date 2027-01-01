extends GdUnitTestSuite
## Tráva z okraje mapy sahá vpředu až do dolních rohů obrazovky (H263).

const MAPS: Array[StringName] = [&"meadow", &"web_meadow", &"wolf_forest", &"bear_forest"]


func test_grass_reaches_the_bottom_corners_of_the_screen() -> void:
	for id in MAPS:
		var map: MapData = load("res://content/maps/%s/map.tres" % id)
		var meadow: Meadow = auto_free(Meadow.new())
		meadow.build(map)
		var grass: PackedVector3Array = meadow._plants.crowds["plants/meadow_grass"]
		var limit := map.half_size - FollowCamera.EDGE
		for side: float in [-1.0, 1.0]:
			# Dolní roh obrazovky 16 : 9 a 20 : 9, když kuřátko stojí v rohu louky.
			for corner: Vector2 in [Vector2(5.6, 3.8), Vector2(7.0, 3.8), Vector2(9.1, 0.0)]:
				var place := (limit + corner) * Vector2(side, 1.0)
				if map.water_distance(place) < 0.8:
					continue
				var nearest := INF
				for tuft in grass:
					nearest = minf(nearest, place.distance_to(Vector2(tuft.x, tuft.y)))
				var message := "%s %s %s" % [id, place, nearest]
				assert_float(nearest).override_failure_message(message).is_less(0.9)


func test_camera_never_sees_farther_than_the_grass_is_planted() -> void:
	var half := Vector2(15, 11)
	assert_bool(FollowCamera.reaches(Vector2(16.4, 11.2), half)).is_true()
	assert_bool(FollowCamera.reaches(Vector2(-16.4, 11.2), half)).is_true()
	assert_bool(FollowCamera.reaches(Vector2(17.0, 11.2), half)).is_false()
	assert_bool(FollowCamera.reaches(Vector2(0.0, 11.6), half)).is_false()
