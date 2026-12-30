extends GdUnitTestSuite
## Dutina, ze které vyjde máma, má čistou hranu: bez mechu a bez louky prosvítající za ní (H284).

## Pod tímhle řádkem se kmen i tma ztrácejí v trávě.
const GROUND := 700
const MIDDLE := 380
const RIM := 14
## O kolik bodů sahá tma za hranu, aby bylo tmavo i při pohledu zešikma.
const BEHIND := 40


## Levý a pravý okraj dutiny na řádku obrázku.
func _edges(tree: Image, row: int) -> Vector2i:
	var edges := Vector2i(MIDDLE, MIDDLE)
	while tree.get_pixel(edges.x, row).a < 0.5:
		edges.x -= 1
	while tree.get_pixel(edges.y, row).a < 0.5:
		edges.y += 1
	return edges


func test_the_hollow_has_a_clean_edge_and_dark_far_behind_it() -> void:
	var tree := Picture.texture("scenery/mother_tree").get_image()
	var dark := Picture.texture("scenery/mother_tree_dark").get_image()
	var green := 0
	var thin := 0
	for row in range(540, GROUND, 4):
		var edges := _edges(tree, row)
		assert_int(edges.y - edges.x).is_greater(60)
		for away in RIM:
			for color: Color in [
				tree.get_pixel(edges.x - away, row), tree.get_pixel(edges.y + away, row)
			]:
				green += int(color.g > color.r)
		thin += int(dark.get_pixel(edges.x - BEHIND, row).a < 0.9)
		thin += int(dark.get_pixel(edges.y + BEHIND, row).a < 0.9)
	assert_int(green).is_equal(0)
	assert_int(thin).is_equal(0)
