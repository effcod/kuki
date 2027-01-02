extends GdUnitTestSuite
## Vlastní tempo postavy (H33) je vidět na každém těle a násobí se jen jednou.

const TICK := 1.0 / 60.0
const WALK_SPEED := 1.4
const ACTIONS: Array[StringName] = [&"walk", &"idle", &"cheer", &"sleep"]

var _me: Character


func _bodies() -> Array[Body]:
	var chick := ChickBody.new()
	chick.build(&"red")
	var squirrel := SquirrelBody.new()
	squirrel.down = 1.0
	return [
		chick,
		squirrel,
		MouseBody.new(),
		SpiderBody.new(),
		FrogBody.new(),
		WolfBody.new(),
		BearBody.new(),
		MotherBody.new()
	]


func _put(body: Body) -> Body:
	auto_free(body)
	add_child(body)
	GameFixture.keep_assets("res://assets")
	return body


func _name_of(body: Body) -> String:
	var script: Script = body.get_script()
	return script.get_global_name()


func _start(tempo: float) -> void:
	_me = Character.new(GameFixture.chick(), Vector2.ZERO)
	_me.facing = Vector2(0.8, 0.6)
	_me.tempo = tempo


## Odehraje všechny činnosti a po každém snímku si zapíše, jak tělo vypadá.
func _play(body: Body, tempo: float, tick: float) -> Array[PackedFloat32Array]:
	_start(tempo)
	var looks: Array[PackedFloat32Array] = []
	for action in ACTIONS:
		_me.brain.current = null if action == &"idle" else Intent.new(action, 1, 99.0)
		for _i in 40:
			if action == &"walk":
				_me.position += _me.facing * WALK_SPEED * tick * tempo
			body.refresh(_me, tick, Vector3(_me.position.x, 0, _me.position.y))
			looks.append(_look(body))
	return looks


## Kde jsou všechny díly těla a jak jsou natočené kosti.
func _look(body: Body) -> PackedFloat32Array:
	var look := PackedFloat32Array()
	for node: Node3D in body.find_children("*", "Node3D", true, false):
		for part: Vector3 in [node.position, node.rotation, node.scale]:
			look.append_array([part.x, part.y, part.z])
		var skeleton := node as Skeleton3D
		if skeleton:
			for bone in skeleton.get_bone_count():
				var turn := skeleton.get_bone_pose_rotation(bone)
				look.append_array([turn.x, turn.y, turn.z, turn.w])
	return look


func _difference(first: Array[PackedFloat32Array], second: Array[PackedFloat32Array]) -> float:
	var most := 0.0
	for i in first.size():
		for j in first[i].size():
			most = maxf(most, absf(first[i][j] - second[i][j]))
	return most


func test_double_tempo_doubles_the_movement_of_every_body() -> void:
	var quick := _bodies()
	var usual := _bodies()
	var slow := _bodies()
	for i in quick.size():
		var name := _name_of(quick[i])
		var looks := _play(_put(quick[i]), 2.0, TICK)
		var same := _difference(looks, _play(_put(usual[i]), 1.0, 2.0 * TICK))
		assert_float(same).override_failure_message(name + " tempo nedodržel").is_less(0.001)
		var other := _difference(looks, _play(_put(slow[i]), 1.0, TICK))
		assert_float(other).override_failure_message(name + " se nehýbe").is_greater(0.01)


func test_mouse_falls_and_frog_puffs_twice_as_fast() -> void:
	for tempo: float in [1.0, 2.0]:
		_start(tempo)
		var mouse := _put(MouseBody.new()) as MouseBody
		mouse.is_caught = false
		var frog := _put(FrogBody.new()) as FrogBody
		frog.croak()
		for _i in 5:
			mouse.refresh(_me, 0.05, Vector3.ZERO)
			frog.refresh(_me, 0.05, Vector3.ZERO)
		var is_done := tempo > 1.0
		assert_float(mouse._up).is_equal_approx(0.0 if is_done else MouseBody.HANGS / 2.0, 0.001)
		assert_float(frog._puff).is_equal_approx(
			0.0 if is_done else 1.0 - 0.25 / FrogBody.PUFF_SECONDS, 0.001
		)


## Ve skutečné scéně tělu nikdo tempo nenásobí podruhé, ani mu ho nezapomene dát.
func test_every_body_in_the_game_gets_the_tempo_once() -> void:
	var main: Main = auto_free((load("res://world/main.tscn") as PackedScene).instantiate())
	main.save_path = SaveFile.NOWHERE
	main.opens_with_hatching = false
	add_child(main)
	main.set_process(false)
	var game := main.game
	game.chick.remember(&"trap_open")
	game.chick.remember(Friend.FREE)
	game.chick.remember(Finale.SEEN)
	var seen: Array[String] = []
	for map: StringName in [&"meadow", &"web_meadow", &"wolf_forest", &"bear_forest"]:
		game.visit(map)
		main._show_map()
		var animals: Array[Character] = [game.chick, game.friend.chick, game.wolf.character]
		if game.level is WebLevel:
			var web := game.level as WebLevel
			animals.append_array([web.mouse, web.spider, web.song.frog])
		elif game.level is ForestLevel:
			animals.append((game.level as ForestLevel).wolf.character)
		elif game.level is BearLevel:
			animals.append((game.level as BearLevel).bear.character)
		else:
			animals.append_array([game.meadow.squirrel, game.meadow.mother.character])
		for animal in animals:
			animal.tempo = 2.0
		main._show_world(0.05)
		var before: Dictionary[Body, float] = {}
		for body: Body in main.find_children("*", "Body", true, false):
			if not body.is_queued_for_deletion() and not _is_leaving(body):
				before[body] = body._since
		main._show_world(0.05)
		for body in before:
			var name := _name_of(body)
			seen.append(name)
			(
				assert_float(body._since - before[body])
				. override_failure_message("%s nemá dvojnásobné tempo" % name)
				. is_equal_approx(0.1, 0.0001)
			)
	assert_array(seen).contains(
		["ChickBody", "SquirrelBody", "MouseBody", "SpiderBody", "FrogBody", "WolfBody", "BearBody"]
	)
	assert_int(seen.count("MotherBody")).is_equal(1)
	assert_int(seen.count("ChickBody")).is_equal(8)
	# Volný vlk na louce v pelíšku a vlk v pasti.
	assert_int(seen.count("WolfBody")).is_equal(2)
	GameFixture.forget_save()


## Obraz předchozí mapy se uvolní až na konci snímku a volný vlk stojí, když je doma jinde.
func _is_leaving(body: Body) -> bool:
	var view := body.get_parent() as Node3D
	var is_old := view.is_queued_for_deletion() or view.get_parent().is_queued_for_deletion()
	return is_old or (view is FreeWolfView and not view.visible)
