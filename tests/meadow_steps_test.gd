extends GdUnitTestSuite
## Louka postavená po krocích je do poslední rostliny taková, jakou ji hráči znají.

const MAPS: Array[StringName] = [&"meadow", &"web_meadow", &"wolf_forest", &"bear_forest"]
## Otisk louky: co na ní stojí, kde roste každá rostlina a leží stín, a kde skončila náhoda.
## Čísla jsou z verze 0.3.0. Schválná změna mapy nebo sázení je změní, nová vypíše neúspěšný test.
const PRINTS: Dictionary[StringName, Array] = {
	&"meadow": [3714766828, 1506378495, 3542999184121562421],
	&"web_meadow": [1835743507, 1454930220, 8770542643955217714],
	&"wolf_forest": [2050735692, 533731283, -6449311975234326125],
	&"bear_forest": [2023469509, 3631404142, -6157768739372556033],
}


## Mapa jako ve hře, i s kameny, které v každé hře leží jinde.
func _map(id: StringName) -> MapData:
	return WormRocks.copy_of(load("res://content/maps/%s/map.tres" % id) as MapData, 3)


func _meadow() -> Meadow:
	var meadow: Meadow = auto_free(Meadow.new())
	add_child(meadow)
	return meadow


## Co na louce stojí, v pořadí, v jakém to vzniklo.
func _things(node: Node) -> Array[String]:
	var things: Array[String] = []
	for child in node.get_children():
		var thing := child.get_class()
		if child is Node3D:
			thing += var_to_str((child as Node3D).transform)
		if child is GeometryInstance3D:
			thing += " %s" % (child as GeometryInstance3D).sorting_offset
		if child is MultiMeshInstance3D:
			thing += " %d" % (child as MultiMeshInstance3D).multimesh.instance_count
		if child is Sprite3D:
			thing += (child as Sprite3D).texture.resource_path
		things.append(thing)
		things.append_array(_things(child))
	return things


## Kde která rostlina a stín je a jak je široký, na centimetry.
func _places(plants: MeadowPlants) -> Array[String]:
	var places: Array[String] = []
	for crowds: Dictionary[String, PackedVector3Array] in [plants.crowds, plants.uncut_crowds]:
		for picture in crowds:
			places.append(picture)
			for at in crowds[picture]:
				places.append("%.2f %.2f %.2f" % [at.x, at.y, at.z])
	for at in plants.shadows:
		places.append("%.2f %.2f %.2f" % [at.x, at.y, at.z])
	return places


## Mezi kroky hra kreslí a bere si vlastní náhodu, na louce to nesmí být znát.
func test_meadow_built_in_steps_is_the_one_players_know() -> void:
	for id in MAPS:
		var meadow := _meadow()
		var steps := meadow.build_steps(_map(id))
		assert_int(steps.size()).is_greater(30)
		for i in steps.size():
			steps[i].call()
			randf()
			if i % 10 == 0:
				await await_idle_frame()
		var print_of: Array[int] = [
			"\n".join(_things(meadow)).hash(),
			"\n".join(_places(meadow._plants)).hash(),
			meadow._random.state
		]
		assert_array(print_of).override_failure_message("%s: %s" % [id, print_of]).is_equal(
			PRINTS[id]
		)


func test_build_does_all_the_steps() -> void:
	var meadow := _meadow()
	meadow.build(_map(&"meadow"))
	assert_int("\n".join(_things(meadow)).hash()).is_equal(PRINTS[&"meadow"][0])


## Nic se nestaví dřív, než přijde řada na první krok.
func test_nothing_is_built_before_the_first_step() -> void:
	var meadow := _meadow()
	meadow.build_steps(_map(&"meadow"))
	assert_int(meadow.get_child_count()).is_equal(0)
	assert_bool(meadow._plants.crowds.is_empty()).is_true()


## Hráč může odejít uprostřed stavby. Co ještě není ve stromu, musí zmizet s loukou.
func test_meadow_thrown_away_half_built_leaves_nothing_behind() -> void:
	for id in MAPS:
		var count := _meadow().build_steps(_map(id)).size()
		for done: int in [0, 1, 20, count - 8, count]:
			var meadow := Meadow.new()
			add_child(meadow)
			var steps := meadow.build_steps(_map(id))
			for i in done:
				steps[i].call()
			var uncut := meadow._uncut
			var mown := meadow._mown
			meadow.free()
			var message := "%s po %d krocích" % [id, done]
			assert_bool(is_instance_valid(uncut)).override_failure_message(message).is_false()
			assert_bool(is_instance_valid(mown)).override_failure_message(message).is_false()
