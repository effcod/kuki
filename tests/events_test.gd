extends GdUnitTestSuite
## Na nic, co se ve hře stane nebo stojí v cestě, se nesmí zapomenout: událost někdo ukáže,
## zahraje nebo na ni postava zareaguje a každá překážka je na mapě vidět.

const MAIN := preload("res://world/main.tscn")
## Události, které záměrně nemají nic z toho, a proč.
const SILENT: Dictionary[StringName, String] = {
	FallenLog.BUDGED: "strčení už ukázala a přehrála událost log_slid",
	&"web_mended": "celou pavučinu kreslí world/web_story.gd podle stavu opravy",
	&"comforted": "kuřátko se raduje samo, viz Hatching.pet()",
	Level.LEFT: "vzkaz jen pro mapu, ze které kuřátko odešlo, viz Level.perceive()",
	&"family_met": "konec přivítání, hra se jen uloží, viz Reunion.DONE",
}
## Překážky, které na louce nemají vlastní obrázek, a kdo je kreslí.
const PART_OF_THE_MAP: Dictionary[StringName, String] = {
	&"water": "zem, viz ground.gdshader",
	&"house": "jeden obrázek domečku přes všechny jeho stěny",
}
## Několik překážek vedle sebe pod jedním širokým obrázkem.
const WIDE: Array[StringName] = [
	&"log", &"thicket", &"web", &"wolf", &"bear", &"burrow", &"mother_tree", &"nest"
]
## Křoví na schování má překážky do oblouku. O kolik metrů dál za obrázkem než jinde smí být.
const ARCHED: Dictionary[StringName, float] = {&"burrow": 0.3}
## Místa, na kterých nic nestojí nebo se tam něco objeví až během hry.
const EMPTY_PLACES: Array[StringName] = [
	&"room_nest",
	&"room_left",
	&"room_right",
	&"room_photo",
	&"room_door",
	&"bed",
	&"branch",
	&"den",
	&"hideout",
	&"pond",
	&"forest",
	&"wolf_bed",
	&"bear_exit",
	&"wolf_from",
	&"family",
	&"mother",
	&"room_mother",
	&"room_photo_new",
	&"room_photo_old",
	&"room_family"
]
const PLACE_RADIUS := 0.7
## O kolik smí obrázek stát před překážkou nebo za ní.
const GAP := 0.1

var _heard: Array[StringName] = []


func after() -> void:
	GameFixture.forget_save()


func test_every_event_is_shown_played_or_noticed() -> void:
	var known: Array[StringName] = []
	known.append_array(Sounds.EVENTS.keys() + Sounds.TONES.keys())
	for file in _files("res://world", ".gd"):
		for body in _found("(?ms)^func \\w+\\(event: WorldEvent.*?(?=^\\S|\\z)", _text(file)):
			known.append_array(_names(body))
	for file in _files("res://content", ".tres"):
		var data := load(file) as CharacterData
		if data:
			for reaction in data.reactions:
				known.append(reaction.event)
	var silent: Array[StringName] = []
	for kind in _sent():
		if not known.has(kind) and not silent.has(kind):
			silent.append(kind)
	assert_array(silent).contains_exactly_in_any_order(SILENT.keys())


## Neznámý druh překážky by nikdo nenakreslil a na louce by stála neviditelná zeď.
func test_everything_that_stands_on_a_map_can_be_seen() -> void:
	Main.chosen = &"red"
	var main: Main = auto_free(MAIN.instantiate())
	main.save_path = SaveFile.NOWHERE
	main.opens_with_hatching = false
	add_child(main)
	main.set_process(false)
	for folder in DirAccess.get_directories_at("res://content/maps"):
		main.game.visit(folder)
		main._show_map()
		main._show_world(GameFixture.TICK)
		var map := main.game.map
		var pictures := _pictures(main)
		for thing: ObstacleData in map.obstacles + main.game.level.obstacles():
			if not PART_OF_THE_MAP.has(thing.kind):
				var gap: float = GAP + ARCHED.get(thing.kind, 0.0)
				var is_seen := _is_seen(
					pictures, thing.position, thing.radius, WIDE.has(thing.kind), gap
				)
				_check(is_seen, "%s: %s na %s" % [folder, thing.kind, thing.position])
		for place in map.places:
			if not EMPTY_PLACES.has(place):
				var is_seen := _is_seen(pictures, map.places[place], PLACE_RADIUS, false)
				_check(is_seen, "%s: místo %s" % [folder, place])


func _check(is_seen: bool, what: String) -> void:
	assert_bool(is_seen).override_failure_message("Není vidět: " + what).is_true()


## Obrázek stojí v překážce, široký ji aspoň zakrývá.
func _is_seen(
	pictures: PackedVector3Array, at: Vector2, radius: float, is_wide: bool, gap: float = GAP
) -> bool:
	for picture in pictures:
		var reach := maxf(radius, picture.z) if is_wide else radius
		if absf(picture.x - at.x) <= reach and absf(picture.y - at.y) <= radius + gap:
			return true
	return false


## Co je na mapě vidět: x, y a polovina šířky. Nízká tráva a květiny se nepočítají.
## Zvednutý obrázek, třeba úl na větvi, se počítá tam, kde by stál na zemi.
func _pictures(main: Main) -> PackedVector3Array:
	var pictures := PackedVector3Array()
	for root: Node in [main._meadow, main._story]:
		for kind: String in ["Sprite3D", "MeshInstance3D"]:
			for node: VisualInstance3D in root.find_children("*", kind, true, false):
				if node.is_visible_in_tree():
					var width := (node.global_transform * node.get_aabb()).size.x
					var foot := node.global_position
					var paint := (node as GeometryInstance3D).material_override as ShaderMaterial
					# Vnitřek ze dvou dílů stojí pod předním dílem, hloubku má ale na své rovině.
					if paint and paint.get_shader_parameter("plane_faces") != null:
						foot = paint.get_shader_parameter("plane_at")
					if node is Sprite3D:
						foot -= Picture.along() * (foot.y / Picture.along().y)
					pictures.append(Vector3(foot.x, foot.z, width / 2.0))
	for crowd: String in ["plants/tall_grass", "scenery/spruce_dark"]:
		for place: Vector3 in main._meadow._plants.crowds.get(crowd, PackedVector3Array()):
			pictures.append(Vector3(place.x, place.y, absf(place.z) / 2.0))
	pictures.append_array(_gate_trees(main))
	return pictures


## Stromy, které zavírají průchod. Bez okna se místa z hromadného kreslení přečíst nedají,
## ověří se proto, že se jich na mapě kreslí stejně, kolik jich průchod má.
func _gate_trees(main: Main) -> PackedVector3Array:
	var trees := PackedVector3Array()
	if not main._meadow._uncut.is_visible_in_tree():
		return trees
	for gate in main.game.map.gates:
		for crowd: MultiMeshInstance3D in main._meadow._uncut.get_children():
			var multi := crowd.multimesh
			if multi.mesh is QuadMesh and multi.instance_count == gate.trees.size():
				for tree in gate.trees:
					trees.append(Vector3(tree.x, tree.y, GateData.TREE_RADIUS))
				break
	return trees


## Jména všech událostí, které core/ vysílá, přečtená z kódu. Kde jméno u WorldEvent.new není,
## hledá se v proměnné nebo konstantě. Co se nenajde ani tam, musí znát _composed().
func _sent() -> Array[StringName]:
	var sent: Array[StringName] = []
	var composed := _composed()
	for file in _files("res://core", ".gd"):
		var text := _text(file)
		for what in _found("WorldEvent\\.new\\(\\s*(.+?),", text):
			var sources: Array[String] = [what]
			if what.is_valid_ascii_identifier():
				sources = _found("(?:var|const) %s(?:: StringName)? :?= (.+)" % what, text)
			var names: Array[StringName] = []
			for source in sources:
				names.append_array(_names(source))
			if names.is_empty():
				var others: Array = composed.get("%s: %s" % [file.get_file(), what], [])
				names.append_array(others)
			(
				assert_array(names)
				. override_failure_message(
					"%s: nevím, jaké události vysílá WorldEvent.new(%s, …)" % [file, what]
				)
				. is_not_empty()
			)
			sent.append_array(names)
	return sent


## Události, jejichž jméno vzniká až za běhu, podle souboru a výrazu, který ho předává.
func _composed() -> Dictionary[String, Array]:
	var fishing: Array[StringName] = []
	for line in _found("return &.+", _text("res://core/fishing.gd")):
		fishing.append_array(_names(line))
	var tones: Array[StringName] = []
	for file in _files("res://content/maps", ".tres"):
		for pad in (load(file) as MapData).pads:
			tones.append(StringName("tone_%d" % int(pad.z)))
	return {
		"meadow_level.gd: FamilyFeather.FOUND": [FamilyFeather.FOUND],
		"meadow_level.gd: FamilyFeather.SUNG": [FamilyFeather.SUNG],
		"forest_level.gd: what": fishing,
		'frog_song.gd: StringName("tone_%d" % int(_map.pads[pad].z))': tones,
		"hatching.gd: kind": _first_evening(),
		"game.gd: Level.LEFT": [Level.LEFT],
		"bear_level.gd: how":
		[FallenLog.BUDGED, FallenLog.CREAKED, FallenLog.CRACKED, FallenLog.RELEASED],
		"reunion.gd: kind":
		Reunion.MOMENTS.map(func(moment: Array) -> StringName: return moment[2]),
		"finale.gd: kind": _last_evening(),
	}


## Celé líhnutí přehrané až do rána, jednou s pláčem a jednou s pohlazením.
func _first_evening() -> Array[StringName]:
	_heard.clear()
	for is_petted: bool in [false, true]:
		var game := GameFixture.new_game()
		game.hatch()
		game.happened.connect(func(event: WorldEvent) -> void: _heard.append(event.kind))
		while game.hatching:
			game.tick(GameFixture.TICK)
			if is_petted:
				game.pet()
	return _heard.duplicate()


## Celý závěr až do rána.
func _last_evening() -> Array[StringName]:
	_heard.clear()
	var game := GameFixture.new_game()
	Finale.prepare(game.chick)
	game.happened.connect(func(event: WorldEvent) -> void: _heard.append(event.kind))
	game.tick(GameFixture.TICK)
	while game.finale:
		game.tick(GameFixture.TICK)
	return _heard.duplicate()


func _files(folder: String, ending: String) -> Array[String]:
	var files: Array[String] = []
	for file in ResourceLoader.list_directory(folder):
		if file.ends_with("/"):
			files.append_array(_files(folder.path_join(file.trim_suffix("/")), ending))
		elif file.ends_with(ending):
			files.append(folder.path_join(file))
	return files


func _text(file: String) -> String:
	return FileAccess.get_file_as_string(file)


func _names(code: String) -> Array[StringName]:
	var names: Array[StringName] = []
	for found in _found('&"(\\w+)"', code):
		names.append(StringName(found))
	return names


## Co vzoru odpovídá, nebo jen jeho část v závorce, když nějakou má.
func _found(pattern: String, text: String) -> Array[String]:
	var found: Array[String] = []
	for part in RegEx.create_from_string(pattern).search_all(text):
		found.append(part.get_string(part.get_group_count()))
	return found
