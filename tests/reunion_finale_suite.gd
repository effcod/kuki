class_name ReunionFinaleSuite
extends GdUnitTestSuite
## Společná příprava sad reunion_finale_*: od přivítání v lese až domů, ve skutečné scéně bez okna.

const CHICKS: Array[StringName] = [&"red", &"rainbow"]
const TICK := 0.05
## Kde nejde o plynulost, stačí delší snímek.
const LONG_TICK := 0.1
const BY_LOG := Vector2(12.6, -3.0)

var _main: Main


## Test odehraje celý závěr v jednom snímku. Bez čekání by se úklid sešel na konci sady.
func after_test() -> void:
	await get_tree().process_frame
	Main._paused.clear()
	Main.chosen = &"red"
	GameFixture.forget_save()


## Hra se vypne a zapne znovu, zůstane z ní jen to, co je na disku.
func _turn_on(id: StringName) -> void:
	if is_instance_valid(_main):
		_main.free()
	Main._paused.clear()
	Main.chosen = id
	Main.difficulty = GameFixture.difficulty_of(id)
	var scene: PackedScene = load("res://world/main.tscn")
	_main = auto_free(scene.instantiate())
	_main.save_path = GameFixture.save_path()
	_main.opens_with_hatching = false
	_main.opens_menu = false
	add_child(_main)
	GameFixture.keep_assets()
	_main.set_process(false)


## Medvěd je pryč, vlk i kuřátka jsou u klády a strčí do ní. day_time je denní doba.
func _open(id: StringName, day_time: float = 0.3) -> void:
	GameFixture.forget_save()
	_turn_on(id)
	var game := _main.game
	BearLevel.prepare(game.chick)
	game.chick.remember(FreeWolf.CALLED)
	game.chick.remember(FamilyFeather.FOUND)
	game.clock.time = day_time
	_visit_forest()
	var level := game.level as BearLevel
	level.hive.drop()
	level.bear.leave()
	game._appear_at(BY_LOG)
	_main._camera.jump_to(BY_LOG)
	game.wolf.phase = &"staying"
	game.wolf.stays_left = 20.0
	game.wolf.character.position = BY_LOG + Vector2(-1.8, 1.0)
	var is_on := func() -> bool:
		if game.context() == &"push":
			game.act()
		return level.reunion.is_on()
	_run_until(is_on, 20.0)


func _visit_forest() -> void:
	_main.game.visit(&"bear_forest")
	_main._show_map()


func _step(delta: float = TICK) -> void:
	_main._process(delta)


func _run_until(happens: Callable, limit: float) -> void:
	for _i in roundi(limit / LONG_TICK):
		if happens.call():
			return
		_step(LONG_TICK)
	fail("Do %s vteřin se to nestalo." % limit)


func _run_to_finale() -> void:
	_run_until(func() -> bool: return _main.game.finale != null, 40.0)


func _run_to_step(name: StringName) -> void:
	_run_until(func() -> bool: return _main.game.finale.has_reached(name), 90.0)


## Mámy, které jsou právě teď na obrazovce.
func _mothers() -> int:
	var seen := 0
	for body in _main.find_children("*", "MotherBody", true, false):
		var parent: Node = body
		while parent != _main and not parent.is_queued_for_deletion():
			parent = parent.get_parent()
		if parent == _main and (body as MotherBody).is_visible_in_tree():
			seen += 1
	return seen


## Závěr po přivítání jde přeskočit až za vteřinu (docs/specs/077-skip-the-reunion.md).
func _skip_finale() -> void:
	for _i in ceili(Tuning.SKIPS_AFTER / TICK) + 1:
		_step()
	_main._controls.skip_pressed.emit()
	_step()
	assert_object(_main.game.finale).is_null()
