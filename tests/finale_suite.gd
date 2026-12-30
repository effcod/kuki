extends GdUnitTestSuite
## Společná příprava sad spec_024_*: závěr za kterékoli kuřátko, jeho časová osa a co je slyšet.
## Příběh mámy (023) ještě není, skutky se proto nastaví předem.

const TICK := 1.0 / 30.0
const CHICKS: Array[StringName] = [&"red", &"rainbow"]
## Skutky, se kterými máma podle 023 skončí doma.
const BEFORE: Array[StringName] = [
	&"mouse_free", &"branch_cut", &"saw_forest", &"wolf_fed", &"trap_open", &"wolf_free"
]
const BED := Vector2(-10.2, 0.3)

var _game: Game
var _heard: Dictionary[StringName, Array] = {}
## Vteřiny od chvíle, kdy se obraz u domečku rozední.
var _time: float


func before_test() -> void:
	GameFixture.forget_save()


func after() -> void:
	GameFixture.forget_save()


func _load(id: StringName = &"red") -> void:
	var data: CharacterData = load("res://content/chicks/%s/chick.tres" % id)
	_game = Game.new(data, SaveFile.new(GameFixture.save_path()))
	_heard.clear()
	_game.happened.connect(_hear)


func _hear(event: WorldEvent) -> void:
	var times: Array = _heard.get_or_add(event.kind, [])
	times.append(_time)


## Vlk je volný a v pelíšku, máma ještě ne.
func _start(id: StringName = &"red") -> void:
	GameFixture.forget_save()
	_load(id)
	_game.chick.deeds.assign(BEFORE)
	_game.chick.things.assign([&"whistle"])
	_game.visit(&"meadow")
	# Přivítání skončí až odpoledne, ráno po závěru je tedy opravdu nové.
	_game.clock.time = 0.6
	_game.tick(TICK)


## Přivítání skončilo, první snímek závěru.
func _free_mother(id: StringName = &"red") -> void:
	_start(id)
	_game.chick.remember(&"mother_free")
	_game.tick(TICK)


## Dohraje závěr do dané vteřiny jeho časové osy, bez hráče.
func _play_to(second: float) -> void:
	while _game.finale and not _game.finale.is_at_home():
		_game.tick(TICK)
		_time = 0.0
	while _game.finale and _time < second:
		_game.tick(TICK)
		_time += TICK


func _finish(id: StringName = &"red") -> void:
	_free_mother(id)
	_play_to(100.0)


func _action(who: Character) -> String:
	return String(who.action())


func _heard_at(kind: StringName) -> float:
	assert_array(_heard.keys()).override_failure_message("Není slyšet %s" % kind).contains([kind])
	return _heard[kind][0] if _heard.has(kind) else INF
