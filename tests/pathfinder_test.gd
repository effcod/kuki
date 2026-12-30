extends GdUnitTestSuite
## Hledání cesty kolem překážek na všech mapách.

const RADIUS := 0.4
const STEP := 0.3


func _map(name: String) -> MapData:
	return load("res://content/maps/%s/map.tres" % name)


func _wall() -> Array[ObstacleData]:
	var wall: Array[ObstacleData] = []
	for i in range(-4, 5):
		wall.append(ObstacleData.create(&"rock", Vector2(0, i), 0.8))
	return wall


func _empty_map() -> MapData:
	var map := MapData.new()
	map.half_size = Vector2(12, 9)
	return map


## Jde po cestě jako postava ve hře a vrátí, kde skončila.
func _walk(map: MapData, from: Vector2, path: PackedVector2Array) -> Vector2:
	var walkable := Walkable.new(map, false)
	var at := from
	for point in path:
		for _i in 1000:
			if at.distance_to(point) < 0.01:
				break
			at = walkable.move(at, (point - at).limit_length(STEP), RADIUS)
	return at


func test_free_way_is_straight() -> void:
	var finder := Pathfinder.new(_empty_map(), RADIUS)
	var path := finder.path(Vector2(-5, 1), Vector2(6, -2))
	assert_array(path).is_equal(PackedVector2Array([Vector2(6, -2)]))


func test_path_goes_around_a_wall_and_not_through_it() -> void:
	var wall := _wall()
	var map := _empty_map()
	var finder := Pathfinder.new(map, RADIUS)
	var path := finder.path(Vector2(-3, 0), Vector2(3, 0), wall)
	assert_int(path.size()).is_greater(1)
	map.obstacles = wall
	assert_vector(_walk(map, Vector2(-3, 0), path)).is_equal_approx(
		Vector2(3, 0), Vector2(0.02, 0.02)
	)
	# Rovně by zeď nepustila.
	var straight := _walk(map, Vector2(-3, 0), PackedVector2Array([Vector2(3, 0)]))
	assert_float(straight.x).is_less(0.0)


func test_path_changes_with_the_obstacles() -> void:
	var finder := Pathfinder.new(_empty_map(), RADIUS)
	assert_int(finder.path(Vector2(-3, 0), Vector2(3, 0)).size()).is_equal(1)
	assert_int(finder.path(Vector2(-3, 0), Vector2(3, 0), _wall()).size()).is_greater(1)
	assert_int(finder.path(Vector2(-3, 0), Vector2(3, 0)).size()).is_equal(1)


func test_without_a_way_the_path_is_straight() -> void:
	var cage: Array[ObstacleData] = []
	for i in 24:
		var side := Vector2.from_angle(TAU * i / 24.0)
		cage.append(ObstacleData.create(&"rock", Vector2(5, 0) + side * 2.5, 0.5))
	var path := Pathfinder.new(_empty_map(), RADIUS).path(Vector2(-3, 0), Vector2(5, 0), cage)
	assert_array(path).is_equal(PackedVector2Array([Vector2(5, 0)]))


func test_target_inside_an_obstacle_or_outside_ends_beside_it() -> void:
	var map := _empty_map()
	map.obstacles = [ObstacleData.create(&"rock", Vector2(4, 0), 1.0)]
	var finder := Pathfinder.new(map, RADIUS)
	var beside := finder.path(Vector2(-3, 0), Vector2(4, 0))[-1]
	assert_float(beside.distance_to(Vector2(4, 0))).is_between(1.4, 2.0)
	var inside := finder.path(Vector2(-3, 0), Vector2(14, 0))[-1]
	assert_bool(Walkable.new(map).is_free(inside, RADIUS)).is_true()


## Na každé mapě dojde od dveří ke všem místům, ke kterým se dá dojít, a nikde neuvázne.
func test_path_leads_to_every_reachable_place_of_every_map() -> void:
	for folder in DirAccess.get_directories_at("res://content/maps"):
		var game := GameFixture.new_game()
		game.visit(folder)
		var map := game.map
		var cells := GameFixture.reachable(game, map.door, [])
		var finder := Pathfinder.new(map, RADIUS)
		var checked := 0
		var number := 0
		for cell: Vector2i in cells:
			number += 1
			var place := Vector2(cell) * GameFixture.CELL
			if number % 151 != 0 or map.is_on_home(place):
				continue
			checked += 1
			var end := _walk(map, map.door, finder.path(map.door, place))
			(
				assert_float(end.distance_to(place))
				. override_failure_message("%s: k %s došlo jen na %s" % [folder, place, end])
				. is_less(0.1)
			)
		assert_int(checked).is_greater(20)
	GameFixture.forget_save()
