class_name AdviceViewSuite
extends GdUnitTestSuite
## Skutečná scéna bez okna, ve které se zkouší, co z rady hráč uvidí.

const TICK := GameFixture.TICK

var _main: Main
var _game: Game
var _view: AdviceView
var _clock: float = 0.0


func before_test() -> void:
	GameFixture.forget_save()
	_open(self)
	_game.clock.day_seconds = 1000000.0
	GameFixture.go_out(_game)


func _open(parent: Node) -> void:
	var scene: PackedScene = load("res://world/main.tscn")
	_main = auto_free(scene.instantiate())
	_main.save_path = SaveFile.NOWHERE
	_main.opens_with_hatching = false
	parent.add_child(_main)
	GameFixture.keep_assets()
	_main.set_process(false)
	_game = _main.game
	_view = _main._way_view


func after() -> void:
	GameFixture.forget_save()


func _run(seconds: float, wanted: Vector2 = Vector2.ZERO) -> void:
	for _i in roundi(seconds / TICK):
		_game.tick(TICK, wanted)
		_main._show_world(TICK)
		_main._show_ui()


func _wait_for_advice() -> void:
	for _i in roundi(35.0 / TICK):
		if _game.advice.step:
			return
		_run(TICK)
	assert_object(_game.advice.step).is_not_null()


func _ground(node: Node3D) -> Vector2:
	return Vector2(node.position.x, node.position.z)


## Stopy, které jsou vidět, od kuřátka k cíli.
func _prints() -> Array[Sprite3D]:
	var shown := _view._prints.filter(
		func(step: Sprite3D) -> bool: return step.visible and step.modulate.a > 0.3
	)
	var orders := _view._drawn
	shown.sort_custom(
		func(a: Sprite3D, b: Sprite3D) -> bool:
			return orders[_view._prints.find(a)] < orders[_view._prints.find(b)]
	)
	return shown


## Kam stopa míří. Prsty jsou na obrázku nahoře.
func _heading(step: Sprite3D) -> Vector2:
	return Vector2(step.basis.y.x, step.basis.y.z).normalized()


func _lead(from: Vector2, way: Vector2, is_here: bool = false) -> void:
	_view.lead(PackedVector2Array([from, from + way]), _main._meadow, is_here)
	for _i in roundi(1.0 / TICK):
		_view.refresh(TICK, false)


func _open_wide(width: int) -> void:
	var screen: SubViewport = auto_free(SubViewport.new())
	screen.size = Vector2i(width, 720)
	add_child(screen)
	_main.free()
	_open(screen)


func _play(seconds: float) -> void:
	for _i in roundi(seconds / TICK):
		_main._process(TICK)
