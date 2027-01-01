extends GdUnitTestSuite
## Odkud je slyšet, kdo volá, podle zadání docs/specs/044-who-needs-me.md.

const TICK := 1.0 / 30.0
const FAR := 60.0


func after_test() -> void:
	GameFixture.forget_everything()


func _open_sounds() -> Sounds:
	var sounds: Sounds = auto_free(Sounds.new())
	add_child(sounds)
	return sounds


## Přehrávač, který hrál jako poslední.
func _last(sounds: Sounds) -> AudioStreamPlayer:
	return sounds._players[posmod(sounds._next - 1, Sounds.PLAYERS)]


func _pan(player: AudioStreamPlayer) -> float:
	var bus := AudioServer.get_bus_index(player.bus)
	return (AudioServer.get_bus_effect(bus, 0) as AudioEffectPanner).pan


func test_voice_comes_from_the_side_where_the_animal_is() -> void:
	var sounds := _open_sounds()
	var sides: Dictionary[float, float] = {
		-20.0: -0.8, -8.0: -0.8, -4.0: -0.4, 0.0: 0.0, 2.0: 0.2, 8.0: 0.8, 20.0: 0.8
	}
	for kind in Sounds.CALLS:
		for x in sides:
			sounds.react(WorldEvent.new(kind, Vector2(3 + x, 5), FAR), Vector2(3, 0))
			assert_float(_pan(_last(sounds))).is_equal_approx(sides[x], 0.001)
			assert_bool(_last(sounds).playing).is_true()


func test_voice_gets_weaker_with_the_distance_but_never_silent() -> void:
	var sounds := _open_sounds()
	var weaker: Dictionary[float, float] = {
		0.0: 0.0, 2.0: 0.0, 7.0: 3.0, 12.0: 6.0, 22.0: 12.0, 40.0: 12.0
	}
	for kind in Sounds.CALLS:
		var volume: float = Sounds.EVENTS[kind][1]
		for y in weaker:
			sounds.react(WorldEvent.new(kind, Vector2(0, y), FAR), Vector2.ZERO)
			assert_float(_last(sounds).volume_db).is_equal_approx(volume - weaker[y], 0.001)
	# Do strany by jinak hlas zesílil o 2,1 decibelu.
	sounds.react(WorldEvent.new(&"mouse_squeaks", Vector2(12, 0), FAR), Vector2.ZERO)
	assert_float(_last(sounds).volume_db).is_equal_approx(-8.0 - 6.0 - 2.148, 0.01)


## Všechno ostatní zní přesně jako dřív, i z přehrávače, který předtím hrál ze strany.
func test_other_sounds_stay_in_the_middle_and_as_loud_as_before() -> void:
	var sounds := _open_sounds()
	for kind: StringName in Sounds.EVENTS.keys() + Sounds.TONES.keys():
		if Sounds.CALLS.has(kind):
			continue
		for i in Sounds.PLAYERS:
			sounds.react(WorldEvent.new(&"mouse_squeaks", Vector2(-9, 0), FAR), Vector2.ZERO)
		sounds.react(WorldEvent.new(kind, Vector2(9, 9), FAR), Vector2.ZERO)
		var volume: float = Sounds.EVENTS[kind][1] if Sounds.EVENTS.has(kind) else -5.0
		assert_float(_last(sounds).volume_db).is_equal(volume)
		assert_str(String(_last(sounds).bus)).is_equal("Master")
	for player: AudioStreamPlayer in (
		[sounds._birds] + sounds._music.values() + sounds._loops.values()
	):
		# Mají vlastní cestu kvůli hlasitosti (T86), ale do strany je na ní nic neposune.
		var bus := AudioServer.get_bus_index(player.bus)
		for i in AudioServer.get_bus_effect_count(bus):
			var effect := AudioServer.get_bus_effect(bus, i)
			assert_bool(effect is AudioEffectPanner).is_false()


func test_only_known_voices_call() -> void:
	for kind in Sounds.CALLS:
		assert_bool(Sounds.EVENTS.has(kind)).override_failure_message(kind).is_true()
	# Na nebezpečí a na tónech písničky záleží, ta zeslábnout nesmějí.
	for kind: StringName in [&"bear_roared", &"wolf_growled", &"bear_stirred", &"tone_0"]:
		assert_bool(Sounds.CALLS.has(kind)).is_false()


func test_new_screen_uses_the_same_ways_for_sound() -> void:
	_open_sounds()
	var count := AudioServer.bus_count
	_open_sounds()
	assert_int(AudioServer.bus_count).is_equal(count)


## Skutečný zvuk na výstupu, ne jen nastavení. Půl zvuku nestačí: na vytíženém počítači dohrává
## pozdě a jeho konec by se počítal k dalšímu.
func test_left_is_really_louder_when_the_animal_is_on_the_left() -> void:
	var capture := AudioEffectCapture.new()
	capture.buffer_length = 2.0
	AudioServer.add_bus_effect(0, capture)
	var sounds := _open_sounds()
	for x: float in [-6.0, 6.0]:
		capture.clear_buffer()
		sounds.react(WorldEvent.new(&"mouse_squeaks", Vector2(x, 0), FAR), Vector2.ZERO)
		var waits_to := Time.get_ticks_msec() + 20000
		while _last(sounds).playing and Time.get_ticks_msec() < waits_to:
			await get_tree().process_frame
		assert_bool(_last(sounds).playing).is_false()
		var heard := capture.get_buffer(capture.get_frames_available())
		# 12 decibelů je čtyřikrát silnější.
		assert_float(_times_louder(heard, x < 0.0)).is_equal_approx(4.0, 0.05)
	AudioServer.remove_bus_effect(0, AudioServer.get_bus_effect_count(0) - 1)


## Kolikrát je jedna strana silnější než druhá. Bere se prostřední hodnota ze všech vzorků: na
## začátku Godot stranu 12 milisekund přelaďuje z té, odkud cesta hrála minule.
func _times_louder(heard: PackedVector2Array, is_left: bool) -> float:
	var times: Array[float] = []
	for frame in heard:
		var sides := frame.abs() if is_left else Vector2(frame.y, frame.x).abs()
		# V tichu mezi písknutími je slyšet jen šum hudby.
		if maxf(sides.x, sides.y) > 0.01:
			times.append(sides.x / maxf(sides.y, 0.0001))
	assert_int(times.size()).is_greater(4000)
	times.sort()
	return times[times.size() / 2] if times else 0.0


func _open_meadow() -> Main:
	GameFixture.forget_everything()
	var main: Main = auto_free((load("res://world/main.tscn") as PackedScene).instantiate())
	main.save_path = SaveFile.NOWHERE
	main.opens_menu = false
	main.opens_with_hatching = false
	add_child(main)
	GameFixture.keep_assets()
	main.set_process(false)
	main._passage.shade = 0.0
	main._show_world(TICK)
	return main


## Kolikrát se za tu dobu z místa at ozve veverka. Den stojí, nic jiného nezní.
func _calls(main: Main, at: Vector2, seconds: float) -> int:
	main.game.chick.position = at
	var before := main._sounds.played
	for _i in roundi(seconds / TICK):
		main._show_ui(TICK)
	return main._sounds.played - before


## Veverka na sebe volá, dokud něco chce. Poprvé za 3 vteřiny, potom po 10, 20 a dál po 40,
## a jen do 16 metrů. S příchodem do doslechu a s novým přáním začne znovu.
func test_squirrel_calls_while_she_needs_something() -> void:
	var main := _open_meadow()
	var squirrel := main.game.meadow.squirrel
	var near := squirrel.position + Vector2(-15, 0)
	assert_int(_calls(main, near, 2.9)).is_equal(0)
	assert_int(_calls(main, near, 0.2)).is_equal(1)
	assert_float(_pan(_last(main._sounds))).is_equal_approx(0.8, 0.001)
	for silence: float in [10.0, 20.0, 40.0, 40.0]:
		assert_int(_calls(main, near, silence - 0.4)).is_equal(0)
		assert_int(_calls(main, near, 0.4)).is_equal(1)
	assert_int(_calls(main, squirrel.position + Vector2(-16.5, 0), 20.0)).is_equal(0)
	assert_int(_calls(main, near, 2.9)).is_equal(0)
	assert_int(_calls(main, near, 0.2)).is_equal(1)
	assert_int(_calls(main, near, 1.0)).is_equal(0)
	squirrel.wish = &"stick"
	assert_int(_calls(main, near, 2.9)).is_equal(0)
	assert_int(_calls(main, near, 0.2)).is_equal(1)
	squirrel.wish = &""
	assert_int(_calls(main, near, 60.0)).is_equal(0)
