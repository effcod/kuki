extends GdUnitTestSuite
## Společná příprava sad finale_*: závěr hry ve skutečné scéně bez okna.

## Dvojnásobný krok hry, závěr je dlouhý a obraz se kontroluje jen občas.
const STEP := 2.0 / 30.0
const CHICKS: Array[StringName] = [&"red", &"rainbow"]

var _main: Main
## Vteřina závěru od chvíle, kdy se obraz u domečku rozední.
var _time: float


func before_test() -> void:
	GameFixture.forget_save()


## Test odehraje celý závěr v jednom snímku. Bez čekání by se úklid po všech testech sešel
## na konci sady a trval minuty.
func after_test() -> void:
	await get_tree().process_frame
	Main._paused.clear()
	Main.chosen = &"red"
	GameFixture.forget_save()


func _open(id: StringName = &"red") -> void:
	Main.chosen = id
	Main.difficulty = GameFixture.difficulty_of(id)
	var scene: PackedScene = load("res://world/main.tscn")
	_main = auto_free(scene.instantiate())
	_main.save_path = GameFixture.save_path()
	_main.opens_menu = false
	_main.opens_with_hatching = false
	add_child(_main)
	GameFixture.keep_assets()
	_main.set_process(false)


func _step() -> void:
	_main.game.tick(STEP)
	_main._show_world(STEP)


func _begin(id: StringName = &"red") -> void:
	GameFixture.forget_save()
	_open(id)
	Finale.prepare(_main.game.chick)
	_main.game.visit(&"meadow")
	_main._show_map()
	_step()
	while not _main.game.finale.is_at_home():
		_step()
	_time = 0.0


func _play_to(second: float) -> void:
	while _main.game.finale and _time < second:
		_step()
		_time += STEP
	if _main._finale:
		_main._finale._screen._process(0.0)
	_main._show_ui()


## Ráno po závěru. Přeskočením, je to rychlejší a vyjde to stejně (spec_024).
func _finish(id: StringName = &"red") -> void:
	_begin(id)
	_main._controls.skip_pressed.emit()
	_step()
	_step()
	_main._show_ui()


func _view() -> FinaleView:
	return _main._finale


func _home() -> FamilyHome:
	return (_main._story as MeadowStory)._family
