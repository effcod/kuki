class_name Choose
extends Node3D
## Výběr kuřátka na začátku. Vybírá se klepnutím, na klávesnici šipkami a mezerníkem.
## Klepnutím na jméno se dá kuřátko přejmenovat. Pod jménem je vidět, kdo má rozehranou hru
## a jak těžkou. Kdo ji nemá, toho se hra nejdřív zeptá na náročnost.

const GAME := "res://world/main.tscn"
const PLACES: Dictionary[StringName, Vector3] = {
	&"red": Vector3(-1.9, 0, 0), &"rainbow": Vector3(1.9, 0, 0)
}
const NAMES: Dictionary[StringName, String] = {&"red": "Juli", &"rainbow": "Maja"}
const COLORS: Dictionary[StringName, Color] = {&"red": Color("ff8a6b"), &"rainbow": Color("ffe45c")}
## Jak často kuřátko zamává. Obě se střídají.
const WAVE_SECONDS := 5.0
## Kde na louce kuřátka stojí: na cestičce před domečkem.
const SPOT := Vector2(-7.3, -0.95)
## Kde by bylo kuřátko, před kterým se rozhrnuje tráva. Tady nikdo nechodí, je proto daleko.
const NOWHERE := Vector3(1000, 0, 1000)
const TAP_DISTANCE := 190.0
const TITLE_TOP := 141.0
const TITLE_SIZE := 0.66
const NAME_SIZE := 50
## Kde je jméno pod nohama kuřátka a jak nejvýš smí být široké.
const NAME_DOWN := 72.0
const NAME_WIDTH := 360.0
const NAME_TOUCH := Vector2(140, 72)
const PENCIL_SIZE := 17.0
const PENCIL_GAP := 32.0
## Jméno, které vybere mezerník, je větší a tepe.
const BEAT := 1.2
const BEAT_SWING := 0.06
## O kolik se smí prst vedle tužky splést.
const FINGER := 24.0
## Rozehraná hra pod jménem: tlačítko hrát, obrázek náročnosti a stranou menší tlačítko, kterým
## se začne znovu od vajíčka.
const GAME_DOWN := 160.0
const PLAY_ASIDE := -86.0
const PLAY_SIZE := 38.0
const DIFFICULTY_SIZE := 27.0
## Světlý podklad pod hrát a náročností, zelený kopeček by se jinak ztratil v trávě.
const PLATE_SIZE := 36.0
const PLATE_EDGE := 3.0
const AGAIN_ASIDE := 96.0
const AGAIN_SIZE := 32.0
const DIFFICULTIES: Array[Array] = [[&"easy", "Lehčí"], [&"hard", "Těžší"]]
const SURE: Array[Array] = [[&"no", "Ne"], [&"erase", "Ano"]]
const YES := 1
const CONFIRMS: Array[Key] = [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER, KEY_E]
const ERASES := "Uložená hra se smaže."
const LOST := "Uloženou hru nejde přečíst. Nová ji nesmaže, odloží ji vedle."
## Vybrané kuřátko se otřepe a pak se raduje, druhé na něj mávne. Potom se setmí a začne hra.
const JOY_SECONDS := 1.0
const SHAKE_SECONDS := 0.35
const FADE_SECONDS := 0.3
const JOY_PRIORITY := 100
## Kdo při odchodu ze hry zmáčkne Esc nebo zpět dvakrát, nesmí tím druhým zavřít celou aplikaci.
const STAYS_OPEN_FOR := 0.5

## Které kuřátko si hráč vybral, prázdné znamená, že ještě žádné.
var chosen: StringName = &""
## Test si otevření hry vypne a jen se zeptá, kdo je vybraný.
var opens_game: bool = true
## Jestli hráč hru zavřel. Test ji nechá běžet, jen se zeptá.
var is_closed: bool = false

## Kuřátko, které vybere mezerník.
var _focused: StringName = Main.chosen
var _characters: Dictionary[StringName, Character] = {}
var _bodies: Dictionary[StringName, ChickBody] = {}
var _camera: Camera3D
var _meadow: Meadow
var _overlay: Control
var _title: Title
var _butterfly: Butterfly
var _time: float = 0.0
## Jak dlouho je obrazovka vidět.
var _shown_for: float = 0.0
var _shade: ColorRect
var _field: NameField
var _panel: ChoicePanel
var _flags: LanguageSwitch
## Na co se panel ptá: jak těžká hra bude, nebo jestli začít znovu.
var _asks_again: bool = false
## Náročnost rozehrané hry každého kuřátka, prázdná znamená, že žádnou nemá.
var _games: Dictionary[StringName, StringName] = {}
## Mezerník by zvolenému kuřátku začal hru znovu, místo aby se hrálo dál.
var _is_on_again: bool = false
## Komu hráč právě píše jméno.
var _renamed: StringName = &""
var _voice: AudioStreamPlayer
## Jak dlouho se ještě vybrané kuřátko raduje.
var _joy_left: float = 0.0


func _ready() -> void:
	Language.start()
	if OS.get_cmdline_user_args().has("--smoke-test"):
		get_tree().change_scene_to_file.call_deferred(GAME)
		return
	Ahead.start()
	_build_meadow()
	for chick in PLACES:
		_characters[chick] = Character.new(load(Main.CHICK % chick) as CharacterData, Vector2.ZERO)
		var body := ChickBody.new()
		add_child(body)
		body.build(chick)
		# Obě se dívají k sobě, doprostřed obrazovky.
		body.side = -signf(PLACES[chick].x)
		_bodies[chick] = body
		_games[chick] = Main.difficulty_of(chick)
	_camera = Camera3D.new()
	_camera.fov = 30.0
	_camera.position = Vector3(0, 5.4, 7.4)
	add_child(_camera)
	_camera.look_at(Vector3(0, 0.8, -0.2))
	var layer := CanvasLayer.new()
	add_child(layer)
	_overlay = Control.new()
	_title = Title.new()
	_butterfly = Butterfly.new()
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.draw.connect(_draw_overlay)
	for part: Control in [_butterfly, _overlay]:
		part.set_anchors_preset(Control.PRESET_FULL_RECT)
		layer.add_child(part)
	_title.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_title.position.y = TITLE_TOP
	_title.scale = Vector2.ONE * TITLE_SIZE
	_overlay.add_child(_title)
	_shade = ColorRect.new()
	_shade.color = Color(Hud.TRAVEL_SHADE, 0.0)
	_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_flags = LanguageSwitch.new()
	_flags.languages = Language.ALL
	_flags.chosen = Language.current()
	_flags.picked.connect(Language.choose)
	layer.add_child(_flags)
	_field = NameField.new()
	_field.confirmed.connect(_rename)
	layer.add_child(_field)
	_panel = ChoicePanel.new()
	_panel.picked.connect(_answer)
	layer.add_child(_panel)
	layer.add_child(_shade)
	_voice = AudioStreamPlayer.new()
	add_child(_voice)


func _process(delta: float) -> void:
	if _characters.is_empty():
		return
	_time += delta
	# Stavba louky se do prvního snímku nepočítá, hráč ještě nic neviděl.
	_shown_for += minf(delta, Main.LONGEST_FRAME)
	var wait := 0.0
	if _joy_left > 0.0:
		_finish_joy(delta)
		# Se spuštěnou hrou obrazovka ze scény hned zmizí, dál už není co ukazovat.
		if not is_inside_tree():
			return
	for chick in _characters:
		var character := _characters[chick]
		if character.brain.current == null and fmod(_time + wait, WAVE_SECONDS) < delta:
			character.brain.notice(WorldEvent.new(&"petted", Vector2.ZERO))
		character.brain.tick(delta)
		if chick == chosen and character.brain.current == null:
			character.brain.start(Intent.new(&"enjoy", JOY_PRIORITY, JOY_SECONDS))
		_bodies[chick].refresh(character, delta, PLACES[chick])
		wait += WAVE_SECONDS / PLACES.size()
	_meadow.wildlife.refresh(delta, SPOT, 0.0)
	# Pod otázkou by nadpis, jména a vlaječky překážely.
	_overlay.visible = not _panel.visible
	_flags.visible = not _panel.visible and not _field.visible
	_overlay.queue_redraw()


func _input(event: InputEvent) -> void:
	# Písmena a Enter patří políčku, dotek a Esc už si vzalo samo. Panel si bere všechno.
	if _field == null or _field.visible or _panel.visible:
		return
	if event is InputEventScreenTouch:
		var touch: InputEventScreenTouch = event
		if touch.pressed:
			_tap(touch.position)
	elif event is InputEventKey:
		var key: InputEventKey = event
		if key.pressed and not key.echo and key.physical_keycode in CONFIRMS:
			if _flags.is_focused:
				_flags.pick_next()
			elif _is_on_again:
				ask_again(_focused)
			else:
				pick(_focused)
		elif key.pressed and not key.echo and key.physical_keycode == KEY_ESCAPE:
			close()
		elif key.pressed and _flags.is_focused:
			_key_on_flags(key.physical_keycode)
		elif key.pressed and key.physical_keycode in [KEY_LEFT, KEY_A]:
			_focus(&"red")
		elif key.pressed and key.physical_keycode in [KEY_RIGHT, KEY_D]:
			_focus(&"rainbow")
		elif key.pressed and key.physical_keycode in [KEY_DOWN, KEY_S]:
			_is_on_again = has_game(_focused)
		elif key.pressed and key.physical_keycode in [KEY_UP, KEY_W]:
			# Nahoru se jde od tlačítka zpátky ke jménu a od jména k vlaječkám, pokaždé novým stiskem.
			_flags.is_focused = chosen.is_empty() and not _is_on_again and not key.echo
			_is_on_again = false


func _key_on_flags(key: Key) -> void:
	match key:
		KEY_LEFT, KEY_A:
			_flags.step(-1)
		KEY_RIGHT, KEY_D:
			_flags.step(1)
		KEY_DOWN, KEY_S:
			_flags.is_focused = false


func _focus(chick: StringName) -> void:
	_focused = chick
	_flags.is_focused = false
	_is_on_again = false


func has_game(chick: StringName) -> bool:
	return not _games[chick].is_empty()


## Rozehraná hra pokračuje hned a se svou náročností. Před novou se hra zeptá, jak má být těžká.
func pick(chick: StringName) -> void:
	if not chosen.is_empty():
		return
	_focus(chick)
	if has_game(chick):
		choose(chick)
		return
	_asks_again = false
	_panel.open(name_of(chick), COLORS[chick], DIFFICULTIES)
	var note := tr(LOST) if Main.is_lost(chick) else ""
	_panel.ask(tr("Jak těžká hra to má být?"), note)


## Než se postup vymaže, musí to hráč potvrdit. Předem je zvolené, že ne.
func ask_again(chick: StringName) -> void:
	if not chosen.is_empty() or not has_game(chick):
		return
	_focus(chick)
	_asks_again = true
	_panel.open(name_of(chick), COLORS[chick], SURE)
	_panel.ask(tr("Začít znovu od vajíčka?"), tr(ERASES))


func _answer(index: int) -> void:
	if not _asks_again:
		Main.difficulty = DIFFICULTIES[index][0]
		choose(_focused)
	elif index == YES:
		Main.start_over(_focused)
		_games[_focused] = Main.difficulty_of(_focused)
		_characters[_focused].brain.notice(WorldEvent.new(&"petted", Vector2.ZERO))


## Platí první výběr. Než se kuřátko doraduje, další klepnutí už nic nezmění.
func choose(chick: StringName) -> void:
	if not chosen.is_empty():
		return
	chosen = chick
	_focus(chick)
	_joy_left = JOY_SECONDS
	var toward := Vector2(PLACES[chick].x, absf(PLACES[chick].x))
	for other in _characters:
		var kind := &"shake_off" if other == chick else &"point"
		var seconds := SHAKE_SECONDS if other == chick else JOY_SECONDS * 2.0
		if other != chick:
			_characters[other].look_at(toward)
		_characters[other].brain.start(Intent.new(kind, JOY_PRIORITY, seconds))
	var file: String = Sounds.VOICES[&"enjoy"][0]
	_voice.stream = load(Sounds.FOLDER + file)
	_voice.volume_db = Sounds.VOICES[&"enjoy"][1]
	_voice.play()


func _finish_joy(delta: float) -> void:
	_joy_left -= delta
	_shade.color.a = 1.0 - clampf(_joy_left / FADE_SECONDS, 0.0, 1.0)
	if _joy_left <= 0.0:
		_open_game()


func _open_game() -> void:
	if opens_game:
		Main.chosen = chosen
		get_tree().change_scene_to_file(GAME)


## Jméno od hráče, nebo původní.
func name_of(chick: StringName) -> String:
	var own := Main.nickname(chick)
	return NAMES[chick] if own.is_empty() else own


## Místo na obrazovce, kterým se kuřátko přejmenuje: jméno i s tužkou, když jsou největší.
func name_area(chick: StringName) -> Rect2:
	var pencil := _pencil_place(name_of(chick)) * (BEAT + BEAT_SWING)
	var wide := 2.0 * (pencil.x + PENCIL_SIZE * (BEAT + BEAT_SWING))
	var area := Vector2(maxf(NAME_TOUCH.x, wide), NAME_TOUCH.y)
	return Rect2(_name_center(chick) + Vector2(0, pencil.y) - area / 2.0, area)


## Kde je tužka a jak je velká, přesně jak je zrovna nakreslená.
func pencil_circle(chick: StringName) -> Vector3:
	var beat := _beat(chick)
	var at := _name_center(chick) + _pencil_place(name_of(chick)) * beat
	return Vector3(at.x, at.y, PENCIL_SIZE * beat)


func _is_on_name(chick: StringName, at: Vector2) -> bool:
	var pencil := pencil_circle(chick)
	var gap := at.distance_to(Vector2(pencil.x, pencil.y)) - pencil.z
	return name_area(chick).has_point(at) or gap <= FINGER


func _name_center(chick: StringName) -> Vector2:
	return _feet_of(chick) + Vector2(0, NAME_DOWN)


## Tužka vedle jména, měřeno od středu linky písma.
func _pencil_place(text: String) -> Vector2:
	var letters := _name_size(text)
	return Vector2(Lettering.width(text, letters) / 2.0 + PENCIL_GAP, -letters * 0.3)


## Střed řádku s rozehranou hrou.
func game_center(chick: StringName) -> Vector2:
	return _feet_of(chick) + Vector2(0, GAME_DOWN)


## Kde je tlačítko, kterým se začne znovu.
func again_center(chick: StringName) -> Vector2:
	return game_center(chick) + Vector2(AGAIN_ASIDE, 0)


## Zvětšení jména. Kreslení i klepání z něj musí vycházet stejně.
func _beat(chick: StringName) -> float:
	var is_next := chick == _focused and not _flags.is_focused
	return BEAT + BEAT_SWING * sin(_time * 4.0) if is_next else 1.0


func _name_size(text: String) -> int:
	# Největší jméno i s tužkou se musí vejít vedle druhého a nesmí přes kraj obrazovky.
	var left := _feet_of(&"red").x
	var room := minf(_feet_of(&"rainbow").x - left, 2.0 * left) / (BEAT + BEAT_SWING)
	return Lettering.fitting(
		text, NAME_SIZE, minf(NAME_WIDTH, room - 2.0 * (PENCIL_GAP + PENCIL_SIZE))
	)


func _open_field(chick: StringName) -> void:
	_renamed = chick
	_focus(chick)
	_field.open(name_of(chick), NAMES[chick], Character.LONGEST_NAME)


## Prázdné jméno vrátí původní.
func _rename(text: String) -> void:
	Main.rename(_renamed, "" if text == NAMES[_renamed] else text)


## Zavře celou hru, ne ale hned po otevření obrazovky. Držené Esc z louky sem dorazí jen jako
## opakování, to se nepočítá.
func close() -> void:
	if _shown_for < STAYS_OPEN_FOR:
		return
	is_closed = true
	if opens_game:
		get_tree().quit()


## Kde je kuřátko na obrazovce.
func center_of(chick: StringName) -> Vector2:
	return _camera.unproject_position(PLACES[chick] + Vector3(0, 0.7, 0))


## Na širokém telefonu i na vysokém tabletu je kuřátko jinak velké, jméno se proto drží jeho nohou.
func _feet_of(chick: StringName) -> Vector2:
	return _camera.unproject_position(PLACES[chick])


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if _field and _field.visible:
			_field.cancel()
		elif _panel and _panel.visible:
			_panel.cancel()
		else:
			close()


func _tap(at: Vector2) -> void:
	if not chosen.is_empty() or _flags.tap(at):
		return
	for chick in PLACES:
		if _is_on_name(chick, at):
			_open_field(chick)
			return
	for chick in PLACES:
		if has_game(chick) and at.distance_to(again_center(chick)) <= AGAIN_SIZE + FINGER / 2.0:
			ask_again(chick)
			return
	for chick in PLACES:
		var is_on_game := has_game(chick) and _play_area(chick).has_point(at)
		if is_on_game or at.distance_to(center_of(chick)) < TAP_DISTANCE:
			pick(chick)
			return


## Tlačítko hrát i s obrázkem náročnosti. K tlačítku od začátku nesahá.
func _play_area(chick: StringName) -> Rect2:
	var from := game_center(chick) + Vector2(PLAY_ASIDE - PLAY_SIZE, -PLAY_SIZE)
	return Rect2(from, Vector2(PLATE_SIZE + PLAY_SIZE - PLAY_ASIDE, 2.0 * PLAY_SIZE)).grow(8.0)


## Jména kuřátek s tužkou. Tepe jméno toho, které vybere mezerník.
func _draw_overlay() -> void:
	for chick in PLACES:
		var text := name_of(chick)
		_overlay.draw_set_transform(_name_center(chick), 0.0, Vector2.ONE * _beat(chick))
		Lettering.write_as_is(_overlay, text, Vector2.ZERO, _name_size(text), COLORS[chick])
		if chosen.is_empty():
			Icons.draw(_overlay, &"pencil", _pencil_place(text), PENCIL_SIZE)
	_overlay.draw_set_transform(Vector2.ZERO)
	for chick in PLACES:
		if chosen.is_empty() and has_game(chick):
			_draw_game(chick)


func _draw_game(chick: StringName) -> void:
	var at := game_center(chick)
	var play := at + Vector2(PLAY_ASIDE, 0)
	for plate: Array in [[Lettering.INK, PLATE_SIZE + PLATE_EDGE], [ChoicePanel.CREAM, PLATE_SIZE]]:
		var color: Color = plate[0]
		var thick: float = plate[1]
		_overlay.draw_line(play, at, color, 2.0 * thick)
		_overlay.draw_circle(at, thick, color, true, -1.0, true)
	Icons.draw(_overlay, &"button", play, PLAY_SIZE * 1.1)
	Icons.draw(_overlay, &"play", play + Vector2(3, 0), PLAY_SIZE * 0.5)
	Icons.draw(_overlay, _games[chick], at, DIFFICULTY_SIZE)
	var again := again_center(chick)
	if _is_on_again and chick == _focused:
		var glow := Color(ChoicePanel.GOLD, 0.6 + 0.2 * sin(_time * 4.0))
		_overlay.draw_circle(again, AGAIN_SIZE + 8.0, glow)
	Icons.draw(_overlay, &"button", again, AGAIN_SIZE * 1.1)
	Icons.draw(_overlay, &"again", again, AGAIN_SIZE * 0.62)


## Skutečná louka ze hry, posunutá tak, aby kuřátka stála na cestičce před domečkem.
func _build_meadow() -> void:
	_meadow = Meadow.new()
	add_child(_meadow)
	_meadow.build(load(Levels.FOLDER % Levels.FIRST) as MapData)
	_meadow.refresh(1.0, 0.0)
	_meadow.position = -Vector3(SPOT.x, 0, SPOT.y)
	# Po návratu ze hry by tráva zůstala rozhrnutá tam, kde kuřátko naposledy stálo.
	Picture.part_grass(NOWHERE)
