class_name MainButtonSuite
extends GdUnitTestSuite
## Společná příprava sad spec_042_*: hlavní tlačítko ve skutečné scéně, mezerníkem i prstem.
## Novou nabídku přidej do Offers (tests/offers.gd) a sem do _set_up().

const TICK := GameFixture.TICK
const CHICKS: Array[StringName] = [&"red", &"rainbow"]
## Místo mapy pro _open(): hra se načte z uloženého souboru.
const LOADED := &"loaded"
const MEADOW := Vector2(-4, 1.2)

var _main: Main
var _game: Game
var _seen: Array[StringName] = []


func after_test() -> void:
	for key: Key in [KEY_RIGHT, KEY_SHIFT, KEY_SPACE]:
		_key(key, false)
	WalkHint.uses_fingers = OS.has_feature("mobile")
	GameFixture.forget_everything()


func _open(map: StringName, id: StringName = &"red") -> void:
	if is_instance_valid(_main):
		_main.free()
	Main.chosen = id
	Main.difficulty = GameFixture.difficulty_of(id)
	Main._paused.clear()
	_main = auto_free((load("res://world/main.tscn") as PackedScene).instantiate())
	_main.save_path = GameFixture.save_path() if map == LOADED else SaveFile.NOWHERE
	_main.opens_with_hatching = false
	add_child(_main)
	GameFixture.keep_assets()
	# Čas posouvá test, na rychlosti počítače pak nezáleží.
	_main.set_process(false)
	_controls().set_process(false)
	_game = _main.game
	_game.clock.day_seconds = 100000.0
	if not map in [&"meadow", LOADED]:
		_game.visit(map)
		_main._show_map()
	_seen.clear()
	_game.happened.connect(func(event: WorldEvent) -> void: _seen.append(event.kind))
	_step()


func _step(seconds: float = TICK) -> void:
	for _i in ceili(seconds / TICK):
		_main._process(TICK)
		_controls()._process(TICK)


func _controls() -> Controls:
	return _main._controls


func _chick() -> Character:
	return _game.chick


func _doing() -> StringName:
	return _chick().brain.current.kind if _chick().brain.current else &""


func _put(at: Vector2, facing: Vector2 = Vector2.DOWN) -> void:
	_chick().position = at
	_chick().facing = facing


func _key(code: Key, is_down: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = is_down
	_send(event)


func _press(code: Key) -> void:
	_key(code, true)
	_key(code, false)


func _touch(at: Vector2, is_down: bool, finger: int = 1) -> void:
	var event := InputEventScreenTouch.new()
	event.position = _main.get_viewport().get_final_transform() * at
	event.pressed = is_down
	event.index = finger
	_send(event)


func _tap(at: Vector2) -> void:
	_touch(at, true)
	_touch(at, false)


func _send(event: InputEvent) -> void:
	Input.parse_input_event(event)
	Input.flush_buffered_events()


## Čtyři způsoby, jak zmáčknout hlavní tlačítko a skok.
func _press_main_by(way: String) -> void:
	match way:
		"mezerník":
			_press(KEY_SPACE)
		"velké tlačítko":
			_tap(_controls().main_center())
		"E":
			_press(KEY_E)
		"Shift":
			_press(KEY_SHIFT)
		"malé tlačítko":
			_tap(_controls().small_center())


## Jako by na malém tlačítku už chvíli bylo to, co tam patří. Jinak se při výměně čeká.
func _settle_small() -> void:
	_controls()._small = &""
	_controls()._small_size = 0.0
	_controls()._small_gone = INF
	_controls()._process(TICK)


## Připraví místo, u kterého se něco nabízí.
func _set_up(place: StringName) -> void:
	var map := _game.map
	var meadow := _game.meadow
	match place:
		&"nest":
			_put(map.home_route[-1])
		&"food_log":
			_put(map.food_logs[0] + Vector2(0, 0.95))
		&"rock":
			_put(_by_rock())
		&"rock_worm":
			_roll_a_rock()
		&"pond":
			_put(_by_water(map.bowl))
		&"bowl":
			_chick().carrying = &"water"
			_put(map.bowl + Vector2(0, 0.9))
		&"stone":
			_put(meadow.stone.position + Vector2(0, 1.15))
		&"stick":
			meadow.stick.is_free = true
			_put(meadow.stick.position + Vector2(0, 0.5))
		&"tree":
			meadow.water.cups = WaterQuest.NEEDED
			_chick().carrying = &"stick"
			_put(map.gift + Vector2(0, 0.6))
			_wait_for(&"give")
		&"stump", &"open_stump":
			meadow.stump.is_open = place == &"open_stump"
			_put(map.stump + Vector2(0, 1.3))
		&"grass":
			_chick().things = [&"sickle"]
			_put(map.gates[0].place + Vector2(-1.4, 0))
		&"mailbox":
			_chick().remember(Finale.SEEN)
			_put(meadow.letter.at + Vector2(0, 0.9))
		&"beetle":
			_let_out_a_beetle()
		&"web":
			_chick().things = [&"sickle"]
			_put(map.places[&"web"] + Vector2(0, 1.5))
		&"leaves":
			(_game.level as WebLevel).web_cuts = WebLevel.WEB_CUTS
			(_game.level as WebLevel).key_given = true
			_put(map.places[&"leaves"] + Vector2(0, 1.0), Vector2.UP)
		&"bed":
			(_game.level as WebLevel).nest_shown = true
			_put(map.places[&"bed"] + Vector2(0, 1.0))
		&"shelter":
			_put(map.places[&"burrow_1"] + Vector2(0, 0.5))
		&"bush":
			_chick().things = [&"sickle"]
			_put(map.places[&"bush"] + Vector2(0, 1.6))
		&"branch":
			_chick().remember(&"branch_cut")
			_put(map.places[&"branch"] + Vector2(0, 0.8))
		&"water", &"float":
			_chick().things = [&"rod"]
			_chick().remember(&"branch_cut")
			_put(Vector2(-4.6, 5.4))
			if place == &"float":
				_game.act()
				_wait_for(&"bite")
		&"hungry_wolf":
			_chick().things = [&"rod", &"fish"]
			_chick().remember(&"branch_cut")
			_put(map.places[&"wolf"] + Vector2(-2.6, 2.9))
		&"trap":
			_chick().things = [&"key"]
			_chick().remember(&"wolf_fed")
			_game.visit(&"wolf_forest")
			_put(map.places[&"wolf"] + Vector2(-1.6, 0.9))
		&"thicket":
			_chick().remember(&"trap_open")
			_put(map.places[&"thicket"] + Vector2(0, 1.5))
		&"empty_thicket":
			_chick().remember(&"trap_open")
			_chick().remember(Friend.FREE)
			_put(map.places[&"thicket"] + Vector2(0, 0.7))
		&"log", &"tried_log":
			_chick().things = [&"whistle"]
			if place != &"log":
				_chick().remember(FallenLog.TRIED)
			_put(map.places[&"log"] + Vector2(-0.2, 1.05))
		_:
			fail("Místo „%s“ neumím připravit." % place)
	# U hnízda se spánek nabídne, až když tam kuřátko chvíli stojí.
	_step(0.6 if place in [&"nest", &"bed", &"shelter", &"empty_thicket"] else TICK)
	# Kuřátko se smí nejdřív rozhlédnout, třeba po mámě v dutém stromě.
	for _i in 200:
		if not _chick().brain.is_holding() or place == &"float":
			return
		_step()


func _wait_for(offer: StringName, seconds: float = 30.0) -> void:
	for _i in ceili(seconds / TICK):
		if _game.context() == offer:
			return
		_step()


## Ostatní místa se zkouší bez něj, viz GameFixture.
func _let_out_a_beetle() -> void:
	var beetle := Beetle.new(_chick())
	beetle.enter(_game.level)
	_game.beetles.append(beetle)
	# Jinde vyleze hned u příchodu, doma je kuřátko v domečku.
	if _game.level is MeadowLevel:
		_put(MEADOW)
	_step()
	_put(beetle.character.position + Vector2(0, 0.9))


func _by_rock() -> Vector2:
	return _game.level.rocks.rocks[0].position + Vector2(0, _game.level.rocks.rocks[0].radius + 0.5)


func _roll_a_rock() -> void:
	var rocks := _game.level.rocks
	rocks.luck = func() -> float: return 0.0
	_put(_by_rock())
	while not rocks.is_rolled(0):
		var none: Array[ObstacleData] = []
		rocks.push(0, none, Vector2.INF)
	_put(rocks.rocks[0].worm)


func _by_water(from: Vector2) -> Vector2:
	var best := Vector2.INF
	for x in range(-60, 61):
		for y in range(-40, 41):
			var place := Vector2(x, y) * 0.2
			var gap := _game.map.water_distance(place)
			if gap > 0.45 and gap < 0.65 and place.distance_to(from) < best.distance_to(from):
				best = place
	return best


## Hráč drží směr dál a zmáčknutá činnost se do 1,2 vteřiny opravdu začne dělat. Jen před medvědem
## se stisk zahodí, tam má kuřátko utíkat (H271).
func _wait_until_done(icon: StringName, way: Vector2) -> String:
	for _i in ceili(Game.REMEMBERS_PRESS / TICK):
		var is_threatened := _game.level.is_alarmed or _game.is_defeated()
		if _game._actions._doing == icon or is_threatened:
			return ""
		_game.tick(TICK, way)
	return "%s se po stisku neudělalo na %s" % [icon, _chick().position]
