class_name ReunionViewSuite
extends GdUnitTestSuite
## Společná příprava sad reunion_view_*: přivítání s mámou ve skutečné scéně bez okna.

const CHICKS: Array[StringName] = [&"red", &"rainbow"]
## Snímek pomalého telefonu, ať sada netrvá dlouho.
const TICK := 0.05
const BY_LOG := Vector2(12.6, -3.0)

var _main: Main
var _level: BearLevel
var _reunion: Reunion
var _story: BearStory


func after_test() -> void:
	await _next_frame()
	Main._paused.clear()
	Main.chosen = &"red"
	GameFixture.forget_save()


## Testy na snímky samy nečekají a Godotu se hromadí práce, která roste rychleji než jejich počet.
## Bez čekání mezi dlouhými pokusy by ji za celou sadou doháněl přes minutu.
func _next_frame() -> void:
	await get_tree().process_frame


func _open(id: StringName) -> void:
	if is_instance_valid(_main):
		_main.free()
	Main._paused.clear()
	GameFixture.forget_save()
	Main.chosen = id
	Main.difficulty = GameFixture.difficulty_of(id)
	_show_main()
	var chick := _main.game.chick
	BearLevel.prepare(chick)
	chick.remember(FreeWolf.CALLED)
	chick.remember(FamilyFeather.FOUND)
	_main.game.visit(&"bear_forest")
	_take_level()
	_level.hive.drop()
	_level.bear.leave()
	_main.game._appear_at(BY_LOG)
	_main._camera.jump_to(BY_LOG)
	_main.game.wolf.phase = &"staying"
	_main.game.wolf.stays_left = 20.0
	_main.game.wolf.character.position = BY_LOG + Vector2(-1.8, 1.0)


func _show_main() -> void:
	var scene: PackedScene = load("res://world/main.tscn")
	_main = auto_free(scene.instantiate())
	_main.save_path = SaveFile.NOWHERE
	_main.opens_with_hatching = false
	_main.opens_menu = false
	add_child(_main)
	GameFixture.keep_assets()
	_main.set_process(false)
	_take_level()


func _take_level() -> void:
	_main._show_map()
	_level = _main.game.level as BearLevel
	_story = _main._story as BearStory
	if _level:
		_reunion = _level.reunion


func _run(seconds: float) -> void:
	for _i in roundi(seconds / TICK):
		_main.game.tick(TICK, Vector2.ZERO)
		_main._show_world(TICK)
		_main._show_ui()


## Kuřátko se opře do klády a strká, dokud nepovolí. Kdo je jinde, objeví se u ní.
func _push_the_log() -> void:
	if _reunion.is_on() or _reunion.is_over():
		return
	if not _level.trunk.is_by(_main.game.chick):
		_main.game._appear_at(BY_LOG)
	for _i in 400:
		if _reunion.is_on():
			return
		_run(TICK)
		if _main.game.context() == &"push":
			_main.game.act()


func _run_to(step: StringName, passed: float = 0.0) -> void:
	_push_the_log()
	for _i in 900:
		if _reunion.has_reached(step) and (_reunion.step() != step or _reunion.passed >= passed):
			return
		_run(TICK)
	fail("Přivítání nedošlo ke kroku %s." % step)


func _run_to_end() -> void:
	_push_the_log()
	for _i in 900:
		if _reunion.is_over():
			return
		_run(TICK)
	fail("Přivítání neskončilo.")


func _mother() -> MotherBody:
	return _story._reunion._mother
