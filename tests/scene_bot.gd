class_name SceneBot
extends StoryBot
## Projde příběh ve skutečné scéně: hraje jen klávesami, nebo jen prstem. Hlavní tlačítko mačká
## podle toho, co je na něm nakreslené. Medvědím lesem jde bez vlka, dokud mu někdo nevypne
## goes_quietly. Každou novou věc si vezme do křídla, jakmile to jde.

enum Plays { KEYS, TOUCH }

const ARROWS: Dictionary[Key, Vector2] = {
	KEY_LEFT: Vector2.LEFT, KEY_RIGHT: Vector2.RIGHT, KEY_UP: Vector2.UP, KEY_DOWN: Vector2.DOWN
}
const SCENE: PackedScene = preload("res://world/main.tscn")
## Kde levý palec drží směr a jak daleko ho táhne.
const THUMB := Vector2(330, 480)
const PULL := 88.0

var plays := Plays.KEYS
var main: Main
## Ikony, které na hlavním tlačítku byly, když ho hráč zmáčkl.
var pressed: Dictionary[StringName, int] = {}
## Věci, které si vzal do křídla, a kolik jich měl nejvýš najednou.
var taken: Array[StringName] = []
var most_things: int = 0
var _parent: Node
var _held: Dictionary[Key, bool] = {}
var _finger := Vector2.INF


func _init(parent: Node, how: Plays) -> void:
	_parent = parent
	plays = how
	goes_quietly = true


func controls() -> Controls:
	return main._controls


## Zavře scénu a pustí všechny klávesy i prst.
func close() -> void:
	_steer(Vector2.ZERO)
	if is_instance_valid(main):
		main.free()


func _open() -> void:
	if main:
		close()
	Main._paused.clear()
	Main.chosen = _data.id
	Main.difficulty = _difficulty
	main = SCENE.instantiate()
	main.save_path = _path
	main.opens_menu = false
	_parent.add_child(main)
	GameFixture.keep_assets()
	# Čas posouvá bot, na rychlosti počítače pak nezáleží.
	main.set_process(false)
	controls().set_process(false)
	main._hud.set_process(false)
	game = main.game
	_finder_map = null
	game.happened.connect(_hear)
	_dice = SameDice.new(game)


func _advance(way: Vector2) -> void:
	_steer(way)
	main._process(TICK)
	controls()._process(TICK)
	# Hráč klepe na věci tam, kde je vidí, řada se proto musí hýbat s hrou.
	main._hud._process(TICK)
	_take_new_things()


## Klepne na věc v řadě, nebo zmáčkne její číslici, a ověří, že ji kuřátko drží.
func _take_new_things() -> void:
	var things := controls().things
	most_things = maxi(most_things, things.size())
	for i in things.size():
		var thing := things[i]
		var is_told := main._passage.is_dark or controls().is_story or controls().wants_taps
		if taken.has(thing) or is_told or not game._may_use_things():
			continue
		# Co teprve přilétá, na to si hráč počká.
		if main._hud.column.is_flying(thing):
			continue
		if plays == Plays.KEYS:
			_key(KEY_1 + i as Key, true)
			_key(KEY_1 + i as Key, false)
		else:
			var at := main._hud.column._places[thing]
			_touch(at, true, 2)
			_touch(at, false, 2)
		if game.chick.in_wing != thing:
			give_up("Věc „%s“ se klepnutím do křídla nevzala" % thing)
		taken.append(thing)


func offered() -> StringName:
	return controls().action_icon


func _can_dig() -> bool:
	return controls()._small == Controls.DIG and controls()._small_size >= 1.0


func _can_dunk() -> bool:
	return controls()._small == Controls.DUNK and controls()._small_size >= 1.0


func press(button: StringName) -> void:
	match button:
		&"dig":
			_press_small(ChickActions.GRASS)
		&"dunk":
			_press_small(HeadDunk.KIND)
		&"act", &"jump":
			_press_what(button)
		&"pet":
			_pet()
		&"whistle":
			_whistle()


## Tlačítko musí dělat, co je na něm nakreslené. Při líhnutí se ťuká kamkoli.
func _press_what(button: StringName) -> void:
	var icon := controls().main_icon()
	var is_jump := icon in [&"jump", &"fly"]
	if is_jump != (button == &"jump") and game.hatching == null:
		give_up("Na hlavním tlačítku je „%s“, hráč čekal „%s“" % [icon, button])
	_press_main()


## Pohladit jde jen klepnutím na kuřátko. Klávesnice hraje bez něj.
func _pet() -> void:
	if plays == Plays.TOUCH:
		var at := main._camera.unproject_position(main._chick.position + Vector3(0, 0.6, 0))
		_touch(at, true, 1)
		_touch(at, false, 1)


## Píšťalka je jen v řadě věcí a na klávese P.
func _whistle() -> void:
	if plays == Plays.KEYS:
		_key(KEY_P, true)
		_key(KEY_P, false)
	elif main._hud.column._places.has(ChickActions.WHISTLE):
		var at := main._hud.column._places[ChickActions.WHISTLE]
		_touch(at, true, 2)
		_touch(at, false, 2)


func _may_pet() -> bool:
	return plays == Plays.TOUCH and super()


func _press_main() -> void:
	if game.hatching == null:
		var icon := controls().main_icon()
		pressed[icon] = pressed.get(icon, 0) + 1
	if plays == Plays.KEYS:
		_key(KEY_SPACE, true)
		_key(KEY_SPACE, false)
	else:
		_touch(controls().main_center(), true, 1)
		_touch(controls().main_center(), false, 1)


## Hrabání v trávě a chytání hlavou mají malé tlačítko a klávesu E.
func _press_small(what: StringName) -> void:
	pressed[what] = pressed.get(what, 0) + 1
	if plays == Plays.KEYS:
		_key(KEY_E, true)
		_key(KEY_E, false)
	else:
		_touch(controls().small_center(), true, 1)
		_touch(controls().small_center(), false, 1)


func _steer(way: Vector2) -> void:
	if plays == Plays.KEYS:
		_steer_by_keys(way)
	else:
		_steer_by_thumb(way)


## Šipkami se dá jít jen do osmi stran.
func _steer_by_keys(way: Vector2) -> void:
	var side := Vector2.ZERO
	if way.length() >= 0.1:
		side = Vector2.from_angle(snappedf(way.angle(), PI / 4.0)).snapped(Vector2.ONE * 0.1)
	for key in ARROWS:
		var is_wanted := side.dot(ARROWS[key]) > 0.1
		if is_wanted != _held.get(key, false):
			_held[key] = is_wanted
			_key(key, is_wanted)


func _steer_by_thumb(way: Vector2) -> void:
	if way.length() < 0.1:
		if _finger.is_finite():
			_touch(_finger, false)
			_finger = Vector2.INF
		return
	# Ve tmě a při klepání hra prst pustí, hráč ho položí znovu.
	if _finger.is_finite() and controls()._stick_finger == Controls.NO_FINGER:
		_touch(_finger, false)
		_finger = Vector2.INF
	if not _finger.is_finite():
		_touch(THUMB, true)
	var to := THUMB + way.limit_length(1.0) * PULL
	if to != _finger:
		_finger = to
		var event := InputEventScreenDrag.new()
		event.position = main.get_viewport().get_final_transform() * to
		_send(event)


func _key(code: Key, is_down: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = is_down
	_send(event)


func _touch(at: Vector2, is_down: bool, finger: int = 0) -> void:
	var event := InputEventScreenTouch.new()
	event.position = main.get_viewport().get_final_transform() * at
	event.pressed = is_down
	event.index = finger
	_send(event)


## Skutečná událost okna, projde celou hrou jako od hráče.
func _send(event: InputEvent) -> void:
	Input.parse_input_event(event)
	Input.flush_buffered_events()
