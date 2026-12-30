class_name Sounds
extends Node
## Zvuky louky a hlas kuřátka. Co se děje, se jen dozvídá, nic neovlivňuje.

const FOLDER := "res://assets/sounds/"
const STEP_EVERY := 0.26
## Po špičkách jde pomaleji a skoro není slyšet.
const SNEAK_EVERY := 0.42
const SNEAK_QUIETER := 8.0
const PLAYERS := 8
const BIRDS_BY_DAY := -12.0
const BIRDS_AT_NIGHT := -40.0
const QUIET_NIGHT := 0.7
const MUSIC_BY_DAY := -20.0
const MUSIC_AT_NIGHT := -30.0
## Hudba honičky a závěru zní ve dne i v noci stejně.
const MUSIC_OF_STORY := -18.0
const MUSIC_FADE_OUT := 1.0
## Hudba podle nálady ve hře.
const MUSIC: Dictionary[StringName, String] = {
	&"calm": "music/meadow.mp3",
	&"danger": "music/chase_loop.ogg",
	&"finale": "music/family_loop.ogg",
}
## Za kolik vteřin nálada zesílí. Nebezpečí se musí ozvat hned.
const MUSIC_FADE_IN: Dictionary[StringName, float] = {&"calm": 4.0, &"danger": 0.5, &"finale": 2.0}
## Zvuky, které znějí dokola: soubor, hlasitost v decibelech a za kolik vteřin zesílí nebo ztichnou.
const LOOPS: Dictionary[StringName, Array] = {
	&"wind": ["home/wind.wav", -14.0, 1.5],
	&"snore": ["bear/snore_loop.wav", -10.0, 0.3],
	&"bees": ["forest/bees_loop.wav", -10.0, 0.5],
}

## Událost na louce: zvuk a hlasitost v decibelech.
const EVENTS: Dictionary[StringName, Array] = {
	&"acorn_fell": ["meadow/acorn_fell.ogg", -10.0],
	&"acorn_stored": ["music/acorn_stored.ogg", -12.0],
	&"place_shown": ["meadow/acorn_thrown.ogg", -8.0],
	&"worm_found": ["meadow/worm_found.ogg", -14.0],
	&"jumped": ["chick/alert.wav", -20.0],
	&"peeped": ["chick/first_peep.wav", -11.0],
	&"friend_answered": ["chick/happy.wav", -14.0],
	&"mouse_answered": ["animals/squeak.wav", -11.0],
	&"frog_answered": ["animals/frog.wav", -8.0],
	&"wolf_answered": ["wolf/bark_happy.wav", -10.0],
	&"mother_answered": ["hen/cluck_soft.wav", -11.0],
	&"took_off": ["chick/happy.wav", -14.0],
	&"splashed": ["meadow/worm_found.ogg", -6.0],
	&"stone_shaken": ["meadow/step_pushed.ogg", -6.0],
	&"stone_rolled": ["meadow/step_pushed.ogg", -2.0],
	&"rock_rolled": ["meadow/step_pushed.ogg", -2.0],
	&"rock_empty": ["meadow/step_pushed.ogg", -2.0],
	&"rainbow_worm_found": ["music/acorn_stored.ogg", -10.0],
	&"stick_taken": ["chick/happy.wav", -14.0],
	&"stick_given": ["meadow/acorn_fell.ogg", -8.0],
	&"board_placed": ["meadow/knock.wav", -10.0],
	&"stump_knocked": ["meadow/knock.wav", -4.0],
	&"stump_opened": ["meadow/acorn_thrown.ogg", -2.0],
	&"sickle_found": ["music/acorn_stored.ogg", -10.0],
	&"mouse_squeaks": ["animals/squeak.wav", -8.0],
	&"mouse_freed": ["music/acorn_stored.ogg", -10.0],
	&"web_cut": ["meadow/dig.ogg", -8.0],
	&"nest_shown": ["meadow/dig.ogg", -2.0],
	&"key_given": ["music/acorn_stored.ogg", -10.0],
	&"grass_cut": ["meadow/dig.ogg", -6.0],
	&"grass_opened": ["music/acorn_stored.ogg", -12.0],
	&"landed": ["meadow/step_1.ogg", -12.0],
	&"water_poured": ["meadow/worm_found.ogg", -14.0],
	&"squirrel_drinks": ["meadow/worm_found.ogg", -16.0],
	&"hungry": ["chick/hungry.wav", -12.0],
	&"thirst_gone": ["music/acorn_stored.ogg", -12.0],
	&"verse_done": ["music/acorn_stored.ogg", -14.0],
	&"song_done": ["music/acorn_stored.ogg", -8.0],
	&"egg_tapped": ["meadow/knock.wav", -12.0],
	&"egg_peeped": ["chick/in_egg.wav", -8.0],
	&"shell_cracked_1": ["home/crack_1.wav", -6.0],
	&"shell_cracked_2": ["home/crack_2.wav", -5.0],
	&"shell_cracked_3": ["home/crack_3.wav", -4.0],
	&"egg_opened": ["chick/in_egg.wav", -6.0],
	&"head_popped": ["chick/first_peep.wav", -9.0],
	&"shell_broke": ["home/crack_3.wav", -5.0],
	&"first_peep": ["chick/happy.wav", -14.0],
	&"called": ["chick/call.wav", -9.0],
	&"photo_seen": ["home/photo.wav", -10.0],
	&"owl_hooted": ["home/owl.wav", -5.0],
	&"sobbed_1": ["chick/sob_1.wav", -8.0],
	&"sobbed_2": ["chick/sob_2.wav", -9.0],
	&"sobbed_3": ["chick/sob_3.wav", -11.0],
	&"sobbed_4": ["chick/sob_1.wav", -14.0],
	&"sobbed_5": ["chick/sob_2.wav", -17.0],
	&"sobbed_6": ["chick/sob_3.wav", -21.0],
	&"photo_changed": ["home/mystery.wav", -9.0],
	&"photo_lit": ["chick/first_peep.wav", -12.0],
	&"heart_lost": ["music/heart_lost.wav", -10.0],
	&"thicket_rustled": ["forest/leaves_rustle.wav", -8.0],
	&"bush_rustled": ["forest/leaves_rustle.wav", -12.0],
	&"friend_came_out": ["forest/leaves_rustle.wav", -4.0],
	&"friend_met": ["chick/call.wav", -10.0],
	&"branch_cut": ["forest/leaves_rustle.wav", -6.0],
	&"rod_made": ["music/acorn_stored.ogg", -10.0],
	&"sickle_broke": ["forest/twig_snap.wav", -3.0],
	&"line_cast": ["forest/rod_cast.wav", -4.0],
	&"fish_bites": ["forest/float_plop.wav", -3.0],
	&"fish_tugged": ["meadow/worm_found.ogg", -5.0],
	&"fish_missed": ["meadow/acorn_fell.ogg", -14.0],
	&"fish_caught": ["forest/fish_out.wav", -3.0],
	&"leaves_rustled": ["forest/leaves_rustle.wav", -10.0],
	&"leaves_raked": ["forest/leaves_rustle.wav", -4.0],
	&"leaves_cleared": ["music/acorn_stored.ogg", -12.0],
	&"worm_peeked": ["meadow/acorn_fell.ogg", -14.0],
	&"wolf_whimpered": ["wolf/whimper.wav", -6.0],
	&"wolf_growled": ["wolf/growl.wav", -5.0],
	&"bitten": ["wolf/bite.wav", -3.0],
	&"fish_thrown": ["meadow/acorn_thrown.ogg", -8.0],
	&"wolf_eats": ["chick/eat.wav", -8.0],
	&"wolf_calmed": ["music/acorn_stored.ogg", -10.0],
	&"whistled": ["forest/whistle.wav", -9.0],
	&"key_turned": ["forest/lock_click.wav", -3.0],
	&"trap_opened": ["forest/trap_open.wav", -3.0],
	&"wolf_cheered": ["wolf/bark_happy.wav", -7.0],
	&"wolf_came": ["wolf/bark_happy.wav", -7.0],
	&"whistle_given": ["music/acorn_stored.ogg", -8.0],
	&"feather_found": ["home/photo.wav", -8.0],
	&"bear_stirred": ["bear/grumble.wav", -5.0],
	&"bear_roared": ["bear/roar.wav", -3.0],
	&"bear_stomped": ["bear/stomp.wav", -12.0],
	&"bear_swung": ["forest/rod_cast.wav", -6.0],
	&"bear_gave_up": ["forest/leaves_rustle.wav", -8.0],
	&"clawed": ["bear/stomp.wav", -3.0],
	&"mother_heard": ["hen/cluck_soft.wav", -10.0],
	&"mother_called": ["hen/cluck_soft.wav", -14.0],
	&"log_heaved": ["meadow/step_pushed.ogg", -3.0],
	&"bear_held": ["wolf/growl.wav", -3.0],
	&"wolf_defended": ["wolf/growl.wav", -9.0],
	&"hive_swayed": ["forest/leaves_rustle.wav", -8.0],
	&"hive_shaken": ["meadow/knock.wav", -6.0],
	&"hive_fell": ["forest/hive_fall.wav", -2.0],
	&"bear_stung": ["bear/grumble.wav", -2.0],
	&"bear_left": ["music/acorn_stored.ogg", -8.0],
	&"spider_woke": ["forest/leaves_rustle.wav", -12.0],
	&"spider_rushed": ["forest/leaves_rustle.wav", -4.0],
	&"spider_bit": ["wolf/bite.wav", -6.0],
	&"wolf_waits": ["wolf/bark_happy.wav", -7.0],
	&"log_gripped": ["wolf/bark_happy.wav", -7.0],
	&"log_dragged": ["forest/log_drag.wav", -3.0],
	&"log_moved": ["wolf/bark_happy.wav", -9.0],
	&"mother_peeked": ["hen/cluck_soft.wav", -6.0],
	&"mother_seen": ["chick/call.wav", -8.0],
	&"mother_ran": ["hen/cluck_happy.wav", -5.0],
	&"family_peeped": ["chick/first_peep.wav", -12.0],
	&"mother_cooed": ["hen/cluck_soft.wav", -10.0],
	&"friend_heart_came": ["home/photo.wav", -15.0],
	&"friend_loved": ["chick/happy.wav", -13.0],
	&"heart_came": ["home/photo.wav", -12.0],
	&"heart_gained": ["music/heart_gained.wav", -5.0],
	&"mother_happy": ["hen/cluck_happy.wav", -6.0],
	&"mother_greeted": ["hen/cluck_soft.wav", -9.0],
	&"wolf_sniffed": ["chick/alert.wav", -18.0],
	&"photo_flashed": ["home/camera_flash.wav", -3.0],
	&"photo_hung": ["meadow/knock.wav", -8.0],
	&"face_lit_1": ["home/tone_1.wav", -9.0],
	&"face_lit_2": ["home/tone_2.wav", -9.0],
	&"face_lit_3": ["home/tone_3.wav", -9.0],
	&"family_yawned": ["hen/cluck_soft.wav", -14.0],
	&"family_breathed": ["chick/sleepy.wav", -20.0],
	&"green_feather_found": ["home/photo.wav", -9.0],
	&"story_ended": ["music/acorn_stored.ogg", -12.0],
}
## Tóny žabí písničky: všechny z jednoho zakvákání, liší se výškou.
const TONES: Dictionary[StringName, float] = {
	&"tone_0": 0.6,
	&"tone_1": 0.675,
	&"tone_2": 0.75,
	&"tone_3": 0.9,
	&"tone_4": 1.0,
	&"tone_5": 1.2,
	&"tone_6": 1.35,
	&"tone_7": 1.5,
	&"tone_8": 1.8,
	&"tone_9": 2.0,
}
## Co kuřátko začalo dělat a co u toho pípne.
const VOICES: Dictionary[StringName, Array] = {
	&"point": ["chick/alert.wav", -12.0],
	&"eat": ["chick/eat.wav", -12.0],
	&"refuse": ["chick/sad.wav", -12.0],
	&"enjoy": ["chick/happy.wav", -12.0],
	&"dig": ["meadow/dig.ogg", -2.0],
	&"sleep": ["chick/sleepy.wav", -14.0],
	&"startle": ["chick/scared.wav", -10.0],
	&"drink": ["chick/eat.wav", -14.0],
}

## Kolik zvuků už zaznělo, kvůli kontrole vyexportované hry.
var played: int = 0
## Při líhnutí nehraje hudba ani ptáci, fouká jen vítr.
var is_lonely: bool = false
## Které smyčky mají znít a jak silně, od 0.0 do 1.0. Ostatní samy ztichnou.
var loops: Dictionary[StringName, float] = {}

var _players: Array[AudioStreamPlayer] = []
var _birds := AudioStreamPlayer.new()
var _mood: StringName = &""
## Přehrávače hudby a smyček podle jména a jak silně teď znějí, od 0.0 do 1.0.
var _music: Dictionary[StringName, AudioStreamPlayer] = {}
var _music_strength: Dictionary[StringName, float] = {}
var _loops: Dictionary[StringName, AudioStreamPlayer] = {}
var _loop_strength: Dictionary[StringName, float] = {}
var _next: int = 0
var _action: StringName = &"idle"
var _until_step: float = 0.0


func _ready() -> void:
	for _i in PLAYERS:
		var player := AudioStreamPlayer.new()
		add_child(player)
		_players.append(player)
	_birds.stream = _endless("meadow/birds.ogg")
	_birds.volume_db = BIRDS_BY_DAY
	add_child(_birds)
	_birds.play()
	for mood in MUSIC:
		_music[mood] = _silent_player(MUSIC[mood])
		_music_strength[mood] = 0.0
	for loop in LOOPS:
		var file: String = LOOPS[loop][0]
		_loops[loop] = _silent_player(file)
		_loop_strength[loop] = 0.0
	play_music(&"calm")


## Přejde na hudbu jiné nálady, ta předchozí mezitím ztichne. Smí se volat pořád dokola.
## Bez nálady je ticho.
func play_music(mood: StringName) -> void:
	if mood == _mood:
		return
	_mood = mood
	if not mood.is_empty() and not _music[mood].playing:
		_music[mood].play()


## Zazní jen to, co kuřátko může slyšet.
func react(event: WorldEvent, listener: Vector2) -> void:
	var is_heard := event.loudness <= 0.0 or listener.distance_to(event.position) <= event.loudness
	if is_heard and EVENTS.has(event.kind):
		_play_entry(EVENTS[event.kind])
	elif is_heard and TONES.has(event.kind):
		_play("animals/frog.wav", -5.0, TONES[event.kind])


func refresh(chick: Character, darkness: float, delta: float) -> void:
	_birds.volume_db = lerpf(BIRDS_BY_DAY, BIRDS_AT_NIGHT, smoothstep(0.0, QUIET_NIGHT, darkness))
	if is_lonely:
		_birds.volume_db = BIRDS_AT_NIGHT
	_blend_music(darkness, delta)
	_blend_loops(delta)
	var action := chick.action()
	if action != _action:
		_action = action
		if VOICES.has(action):
			_play_entry(VOICES[action])
		if action == &"sleep":
			_play("music/sleep.ogg", -16.0)
	_until_step -= delta
	if chick.walking and not chick.leap.is_airborne() and _until_step <= 0.0:
		_until_step = SNEAK_EVERY if chick.is_sneaking() else STEP_EVERY
		var volume := -20.0 - (SNEAK_QUIETER if chick.is_sneaking() else 0.0)
		_play("meadow/step_%d.ogg" % randi_range(1, 3), volume, randf_range(1.2, 1.5))


func _blend_music(darkness: float, delta: float) -> void:
	for mood in _music:
		var is_wanted := mood == _mood
		var strength := _music_strength[mood]
		if is_wanted:
			strength = minf(1.0, strength + delta / MUSIC_FADE_IN[mood])
		else:
			strength = maxf(0.0, strength - delta / MUSIC_FADE_OUT)
		_music_strength[mood] = 0.0 if is_lonely else strength
		var volume := MUSIC_OF_STORY
		if mood == &"calm":
			volume = lerpf(MUSIC_BY_DAY, MUSIC_AT_NIGHT, darkness)
		_music[mood].volume_db = linear_to_db(db_to_linear(volume) * _music_strength[mood])
		if not is_wanted and _music_strength[mood] <= 0.0 and _music[mood].playing:
			_music[mood].stop()


func _blend_loops(delta: float) -> void:
	for loop in _loops:
		var volume: float = LOOPS[loop][1]
		var fade: float = LOOPS[loop][2]
		var wanted: float = loops.get(loop, 0.0)
		if loop == &"wind" and is_lonely:
			wanted = 1.0
		var strength := move_toward(_loop_strength[loop], wanted, delta / fade)
		_loop_strength[loop] = strength
		_loops[loop].volume_db = linear_to_db(db_to_linear(volume) * strength)
		if _loops[loop].playing != (strength > 0.0):
			_loops[loop].playing = strength > 0.0


func _silent_player(file: String) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.stream = _endless(file)
	player.volume_db = -60.0
	add_child(player)
	return player


## Zvuk, který po konci začne znovu, ať je v kterémkoli ze tří formátů.
func _endless(file: String) -> AudioStream:
	var sound: AudioStream = load(FOLDER + file)
	if sound is AudioStreamWAV:
		var wav: AudioStreamWAV = sound.duplicate()
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_end = int(wav.get_length() * wav.mix_rate)
		return wav
	if sound is AudioStreamMP3:
		(sound as AudioStreamMP3).loop = true
	elif sound is AudioStreamOggVorbis:
		(sound as AudioStreamOggVorbis).loop = true
	return sound


func _play_entry(entry: Array) -> void:
	var file: String = entry[0]
	var volume: float = entry[1]
	_play(file, volume)


func _play(file: String, volume: float, pitch: float = 1.0) -> void:
	var player := _players[_next]
	_next = (_next + 1) % PLAYERS
	player.stream = load(FOLDER + file)
	player.volume_db = volume
	player.pitch_scale = pitch
	player.play()
	played += 1


func stop() -> void:
	for player: AudioStreamPlayer in _players + [_birds] + _music.values() + _loops.values():
		player.stop()
