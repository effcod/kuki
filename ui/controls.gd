class_name Controls
extends Control
## Dotyk i klávesnice. Tažení prstem kdekoli určuje směr, vpravo dole jsou tlačítka.
## Velké tlačítko a mezerník udělají to, co ukazuje ikona: činnost, když ji místo nabízí, jinak
## skok. Malé tlačítko nad ním má to druhé: vedle činnosti skok, vedle skoku hrabání v trávě
## nebo na břehu chytání ryb hlavou. Na Shiftu je skok pořád a na E všechno kromě něj. Vlevo jsou
## věci u kuřátka, viz ThingColumn.

signal action_pressed
## Malé tlačítko s hrabáním v trávě.
signal dig_pressed
## Malé tlačítko s rybou.
signal dunk_pressed
signal jump_pressed
signal pet_pressed
signal whistle_pressed
signal thing_pressed(thing: StringName)
signal peep_pressed
signal menu_pressed
signal skip_pressed
## Prst, který může být ťuknutí, se položil. Tapped() potom hlásí stejné místo.
signal aimed(at: Vector2)
signal tapped(at: Vector2)

const STICK_RADIUS := 90.0
const DEAD_ZONE := 14.0
## Co je ještě ťuknutí: jak daleko smí prst ujet a kolik vteřin přitom na obrazovce být. Kdo jen
## přitiskne prst a čeká, joystick nechce. Krátké tažení s kuřátkem skoro nehne.
const TAPS: Array[Vector2] = [Vector2(DEAD_ZONE, 1.5), Vector2(30.0, 0.45), Vector2(45.0, 0.3)]
## Tak daleko dětský prst při ťuknutí ujede. Když hra čeká na klepnutí, musí hráč za směrem táhnout
## aspoň tak daleko.
const TAPPING_DEAD_ZONE := 45.0
const MAIN_RADIUS := 74.0
const SMALL_RADIUS := 44.0
const PET_RADIUS := 46.0
const PEEP_RADIUS := 40.0
const SKIP_RADIUS := 34.0
const HINT_RADIUS := 60.0
const HINT_SECONDS := 1.1
const DIGITS := 9
const NO_FINGER := -1
const JUMPS: Array[StringName] = [&"jump", &"fly"]
## Co dělá malé tlačítko.
const DIG := &"dig"
const JUMP := &"jump"
const DUNK := &"fish"
## Kdo na malé tlačítko už mířil, když se na něm vyměnilo hrabání za skok nebo naopak, nesmí
## zmáčknout to druhé. Nová věc proto funguje až za tuhle chvíli po tom, co zmizela stará.
const SWAP_SECONDS := 0.35
const SMALL_SPEED := 6.0
## Velké tlačítko poskočí, když se na něm objeví nebo z něj zmizí činnost. Nová ikona je na něm
## hned celá, ať je vidět, co stisk udělá.
const POP_SECONDS := 0.3
const POP_GROWS := 0.13
const POP_ICON := 0.3
## Let trvá někdy jen 0,8 s. Mávnutí proto pulzuje rychleji a víc než ostatní, ať si ho dítě všimne.
const FLAP_BEATS := 12.0
const FLAP_GROWS := 0.2
const SPENT := Color(0.62, 0.64, 0.7, 0.75)

## Co místo nabízí, prázdné znamená, že velké tlačítko skáče.
var action_icon: StringName = &""
var jump_icon: StringName = &"jump"
## Kuřátko stojí v zelené trávě a může v ní hrabat.
var offers_dig: bool = false
## Kuřátko stojí na břehu a může potopit hlavu pro rybu.
var offers_dunk: bool = false
## Děj vede hra a hráč jen ťuká nebo se dívá. Z tlačítek zůstane přeskočení, a když se dá při
## líhnutí kuřátko pohladit, i pohlazení.
var is_story: bool = false
var offers_pet: bool = false
## Kde v úvodu ťuká ukazováček, aby hráč ťukal taky. INF znamená, že nikde.
var tap_hint: Vector2 = Vector2.INF
## Věci u kuřátka shora dolů.
var things: Array[StringName] = []
## Kde která z nich zrovna je. Řadu kreslí Hud, nastavuje ji GameView.
var column := ThingColumn.new()
## Dokud hráč novou píšťalku nezkusí nebo když je potřeba, píšťalka pulzuje.
var hints_whistle: bool = false
## Pípnout jde skoro vždycky, tlačítko zmizí jen při honičce, chytání ryby a u zpívající žáby.
var offers_peep: bool = false
## Pod úlem je potřeba vyskočit, pulzuje proto skok.
var hints_jump: bool = false
## Kuřátko letí a může mávnout, jen to hráč ještě nikdy nezkusil.
var hints_flap: bool = false
## Kuřátko letí a všechna mávnutí už má za sebou, další stisk nic neudělá.
var is_flap_spent: bool = false
## Kuřátko právě poradilo činnost, která je na velkém tlačítku.
var hints_action: bool = false
## Hladové kuřátko si má vyhrabat žížalku v trávě.
var hints_dig: bool = false
## Hra čeká na rychlé klepnutí kamkoli. Platí pak už dotek každého prstu, ne až jeho zvednutí.
var wants_taps: bool = false:
	set(value):
		# Kdo při stisku tlačítka ještě drží směr, tím by hned odešel.
		if value and not wants_taps:
			_stick_finger = NO_FINGER
			_tap_finger = NO_FINGER
			_let_thing_go()
		wants_taps = value

## Věc, na které je zrovna prst.
var touched: StringName = &""

var _stick_finger: int = NO_FINGER
var _stick_from: Vector2
var _stick_to: Vector2
## Kam nejdál prst zatím ujel.
var _strayed: float = 0.0
## Druhý prst jen ťuká, joystickem není. Kdo drží telefon s palcem na obrazovce, má ťukat taky.
var _tap_finger: int = NO_FINGER
var _tap_from: Vector2
var _tap_strayed: float = 0.0
var _tap_held: float = 0.0
var _thing_finger: int = NO_FINGER
var _thing_from: Vector2
var _held: float = 0.0
var _seconds: float = 0.0
## Dotek už se jako klepnutí ohlásil, zvednutí prstu ho nesmí ohlásit podruhé.
var _is_tap_told: bool = false
## Jak velké je velké a malé tlačítko, od 0.0 do 1.0.
var _main_size: float = 1.0
var _small_size: float = 0.0
## Co je na malém tlačítku vidět, i když zrovna mizí, a jak dlouho už to vidět není.
var _small: StringName = &""
var _small_gone: float = INF
var _shown_main: StringName = &""
var _pop_left: float = 0.0
var _pressed_glow: Dictionary[StringName, float] = {
	&"main": 0.0, &"small": 0.0, &"pet": 0.0, &"peep": 0.0
}


func direction() -> Vector2:
	var keys := _keys_direction()
	if keys != Vector2.ZERO:
		return keys
	var pull := _stick_to - _stick_from
	if not _is_pulled():
		return Vector2.ZERO
	return (pull / STICK_RADIUS).limit_length(1.0)


## Dotek, který právě trvá, už neplatí jako klepnutí. Táhnout s ním jde dál.
func forget_tap() -> void:
	_is_tap_told = true
	_tap_finger = NO_FINGER
	touched = &""


func _is_pulled() -> bool:
	var needed := TAPPING_DEAD_ZONE if wants_taps else DEAD_ZONE
	return _stick_finger != NO_FINGER and _stick_to.distance_to(_stick_from) >= needed


## Co je na velkém tlačítku. Prázdné znamená, že teď vidět není: kuřátko chytá ryby a čeká
## na záběr (H132).
func main_icon() -> StringName:
	if not action_icon.is_empty():
		return action_icon
	return &"" if wants_taps else jump_icon


func main_center() -> Vector2:
	return size - Vector2(100, 100)


func small_center() -> Vector2:
	return size - Vector2(100, 230)


func pet_center() -> Vector2:
	return size - Vector2(230, 80)


## Nad pohlazením, vedle obou tlačítek skoku.
func peep_center() -> Vector2:
	return size - Vector2(236, 188)


func skip_center() -> Vector2:
	return Vector2(size.x - 58, 54)


## Co má být na malém tlačítku: skok, hrabání v trávě, ryba, nebo nic.
func small_action() -> StringName:
	if wants_taps:
		return &""
	if not action_icon.is_empty():
		return JUMP
	if offers_dig:
		return DIG
	return DUNK if offers_dunk else &""


## Kde na obrazovce tlačítka jsou. Bubliny a jmenovky postav se jim vyhnou. Malé tlačítko má místo
## pořád, bubliny by jinak s každou nabídkou uskočily.
func taken() -> Array[Rect2]:
	if is_story:
		var story: Array[Rect2] = [_area(skip_center(), SKIP_RADIUS)]
		if offers_pet:
			story.append(_area(pet_center(), PET_RADIUS))
		return story
	var areas: Array[Rect2] = [
		_area(main_center(), MAIN_RADIUS),
		_area(small_center(), SMALL_RADIUS),
		_area(pet_center(), PET_RADIUS),
	]
	if offers_peep:
		areas.append(_area(peep_center(), PEEP_RADIUS))
	return areas


static func _area(center: Vector2, radius: float) -> Rect2:
	return Rect2(center, Vector2.ZERO).grow(radius)


func _process(delta: float) -> void:
	_held += delta
	_tap_held += delta
	_seconds += delta
	_pop_left = maxf(0.0, _pop_left - delta)
	var icon := main_icon()
	if not icon.is_empty() and icon != _shown_main:
		# Mezi skokem a letem ne, to by poskočilo při každém rozběhu.
		var is_only_jump := icon in JUMPS and _shown_main in JUMPS
		if not is_only_jump and not _shown_main.is_empty():
			_pop_left = POP_SECONDS
		_shown_main = icon
	_main_size = move_toward(_main_size, 0.0 if icon.is_empty() else 1.0, delta * 6.0)
	_tick_small(delta)
	for button in _pressed_glow:
		_pressed_glow[button] = move_toward(_pressed_glow[button], 0.0, delta * 5.0)
	queue_redraw()


## Stará věc z malého tlačítka nejdřív zmizí, teprve potom naroste nová.
func _tick_small(delta: float) -> void:
	var wanted := small_action()
	if _small_size <= 0.0:
		_small_gone += delta
		if not wanted.is_empty() and (wanted == _small or _small_gone >= SWAP_SECONDS):
			_small = wanted
	var is_shown := not wanted.is_empty() and wanted == _small
	_small_size = move_toward(_small_size, 1.0 if is_shown else 0.0, delta * SMALL_SPEED)
	if _small_size > 0.0:
		_small_gone = 0.0


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var touch: InputEventScreenTouch = event
		if touch.pressed:
			_finger_down(touch.index, touch.position)
		elif touch.canceled:
			_finger_lost(touch.index)
		elif touch.index == _thing_finger:
			_press_thing(touched)
			_let_thing_go()
		elif touch.index == _stick_finger:
			_finger_up(touch.position)
		elif touch.index == _tap_finger:
			_tap_finger = NO_FINGER
			_tap_strayed = maxf(_tap_strayed, touch.position.distance_to(_tap_from))
			# Joystick, který kuřátko vede, má přednost.
			if not _is_pulled() and _is_tap(_tap_held, _tap_strayed):
				tapped.emit(_tap_from)
	elif event is InputEventScreenDrag:
		var drag: InputEventScreenDrag = event
		if drag.index == _thing_finger:
			_pull_from_thing(drag.position)
		elif drag.index == _stick_finger:
			_stick_to = drag.position
			_strayed = maxf(_strayed, _stick_to.distance_to(_stick_from))
		elif drag.index == _tap_finger:
			_tap_strayed = maxf(_tap_strayed, drag.position.distance_to(_tap_from))
	elif event is InputEventKey:
		var key: InputEventKey = event
		if key.pressed and not key.echo:
			_key_down(key.physical_keycode)


## Když okno ztratí pozornost, konec dotyku už nemusí přijít.
func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_stick_finger = NO_FINGER
		_tap_finger = NO_FINGER
		_let_thing_go()
	elif what == NOTIFICATION_WM_GO_BACK_REQUEST:
		menu_pressed.emit()


func _finger_down(finger: int, at: Vector2) -> void:
	if is_story:
		if at.distance_to(skip_center()) <= SKIP_RADIUS * 1.4:
			skip_pressed.emit()
		elif offers_pet and at.distance_to(pet_center()) <= PET_RADIUS:
			_press_pet()
		else:
			tapped.emit(at)
		return
	if not main_icon().is_empty() and at.distance_to(main_center()) <= MAIN_RADIUS:
		_press_main()
	elif _is_small_there() and at.distance_to(small_center()) <= SMALL_RADIUS:
		_press_small()
	elif at.distance_to(pet_center()) <= PET_RADIUS:
		_press_pet()
	elif offers_peep and at.distance_to(peep_center()) <= PEEP_RADIUS:
		_press_peep()
	elif not wants_taps and not column.thing_at(at).is_empty():
		if _thing_finger == NO_FINGER:
			_thing_finger = finger
			_thing_from = at
			touched = column.thing_at(at)
	else:
		if _stick_finger == NO_FINGER:
			_stick_finger = finger
			_stick_from = at
			_stick_to = at
			_strayed = 0.0
			_held = 0.0
			_is_tap_told = wants_taps
		elif _tap_finger == NO_FINGER and not wants_taps:
			_tap_finger = finger
			_tap_from = at
			_tap_strayed = 0.0
			_tap_held = 0.0
		if wants_taps:
			tapped.emit(at)
		elif finger == _stick_finger or finger == _tap_finger:
			aimed.emit(at)


func _finger_up(at: Vector2) -> void:
	_stick_finger = NO_FINGER
	var strayed := maxf(_strayed, at.distance_to(_stick_from))
	if not _is_tap_told and _is_tap(_held, strayed):
		# Hráč mířil tam, kam prst položil, ne kam ujel.
		tapped.emit(_stick_from)


static func _is_tap(held: float, strayed: float) -> bool:
	return TAPS.any(func(most: Vector2) -> bool: return strayed < most.x and held <= most.y)


## Dotek zrušil telefon, třeba gestem zpět. Hráč nic nezmáčkl.
func _finger_lost(finger: int) -> void:
	if finger == _stick_finger:
		_stick_finger = NO_FINGER
	elif finger == _tap_finger:
		_tap_finger = NO_FINGER
	elif finger == _thing_finger:
		_let_thing_go()


## Dětský prst při klepnutí ujede. Kdo ale z věci opravdu táhne, chce jít, vlevo má palec často.
func _pull_from_thing(to: Vector2) -> void:
	if to.distance_to(_thing_from) < TAPPING_DEAD_ZONE:
		return
	if _stick_finger == NO_FINGER:
		_stick_finger = _thing_finger
		_stick_from = _thing_from
		_stick_to = to
		_is_tap_told = true
	_let_thing_go()


func _let_thing_go() -> void:
	_thing_finger = NO_FINGER
	touched = &""


func _key_down(key: Key) -> void:
	if key == KEY_SPACE:
		_press_main()
	elif key == KEY_SHIFT:
		_press_jump()
	elif key in [KEY_E, KEY_ENTER, KEY_KP_ENTER]:
		_press_action()
	elif key in [KEY_H, KEY_Q]:
		_press_pet()
	elif key == KEY_P and things.has(&"whistle"):
		whistle_pressed.emit()
	elif key == KEY_C and offers_peep:
		_press_peep()
	elif key == KEY_N and is_story:
		skip_pressed.emit()
	elif key == KEY_ESCAPE:
		menu_pressed.emit()
	else:
		for first: Key in [KEY_1, KEY_KP_1]:
			if key >= first and key < first + mini(DIGITS, things.size()):
				_press_thing(things[key - first])


func _press_main() -> void:
	if action_icon.is_empty():
		_press_jump()
	else:
		_press_action()


## Klávesa udělá, co místo nabízí, v trávě hrabe a na břehu chytá ryby hlavou.
func _press_action() -> void:
	if not action_icon.is_empty():
		_pressed_glow[&"main"] = 1.0
	elif offers_dig or offers_dunk:
		_pressed_glow[&"small"] = 1.0
	action_pressed.emit()


## Platí, co je na tlačítku vidět. Mezi výměnou nedělá nic.
func _press_small() -> void:
	var does := _small if _small_size > 0.0 else small_action()
	if does != _small and _small_gone < SWAP_SECONDS:
		return
	if does == JUMP:
		_press_jump()
	elif does == DIG:
		_pressed_glow[&"small"] = 1.0
		dig_pressed.emit()
	elif does == DUNK:
		_pressed_glow[&"small"] = 1.0
		dunk_pressed.emit()


func _press_jump() -> void:
	if not is_flap_spent:
		_pressed_glow[&"small" if small_action() == JUMP else &"main"] = 1.0
	jump_pressed.emit()


## Dokud to, co na malém tlačítku bylo, mizí, pořád platí, prst na to už mířil.
func _is_small_there() -> bool:
	return not small_action().is_empty() or _small_size > 0.0


func _press_pet() -> void:
	_pressed_glow[&"pet"] = 1.0
	pet_pressed.emit()


## Když hra čeká na klepnutí kamkoli, věci se neberou.
func _press_thing(thing: StringName) -> void:
	if things.has(thing) and not (is_story or wants_taps):
		thing_pressed.emit(thing)


func _press_peep() -> void:
	_pressed_glow[&"peep"] = 1.0
	peep_pressed.emit()


func _keys_direction() -> Vector2:
	var result := Vector2.ZERO
	if _is_down(KEY_LEFT, KEY_A):
		result.x -= 1.0
	if _is_down(KEY_RIGHT, KEY_D):
		result.x += 1.0
	if _is_down(KEY_UP, KEY_W):
		result.y -= 1.0
	if _is_down(KEY_DOWN, KEY_S):
		result.y += 1.0
	return result.normalized()


func _is_down(first: Key, second: Key) -> bool:
	return Input.is_physical_key_pressed(first) or Input.is_physical_key_pressed(second)


func _draw() -> void:
	if is_story:
		_draw_button(skip_center(), SKIP_RADIUS, &"skip", 0.0)
		if offers_pet:
			var beat := 1.0 + 0.08 * sin(_held * 6.0)
			_draw_button(pet_center(), PET_RADIUS * beat, &"pet", _pressed_glow[&"pet"])
		if tap_hint.is_finite():
			_draw_tap_hint()
		return
	_draw_main()
	_draw_small()
	_draw_button(pet_center(), PET_RADIUS, &"pet", _pressed_glow[&"pet"])
	if offers_peep:
		_draw_button(peep_center(), PEEP_RADIUS, &"peep", _pressed_glow[&"peep"])
	if _is_pulled():
		var pull := (_stick_to - _stick_from).limit_length(STICK_RADIUS)
		draw_circle(_stick_from, STICK_RADIUS, Color(1.0, 0.95, 0.82, 0.2))
		Icons.draw(self, &"button", _stick_from + pull, 40.0, Color(1, 1, 1, 0.7))


## Pulzuje velké tlačítko? Jen když je na něm to, co hráč teď potřebuje.
func is_main_hinted() -> bool:
	if action_icon.is_empty():
		return hints_jump and not is_flap_spent
	return hints_action or (hints_whistle and action_icon == &"whistle")


## Pulzuje píšťalka mezi věcmi? Když ji nabízí velké tlačítko, pulzuje jen to.
func is_whistle_hinted() -> bool:
	return hints_whistle and action_icon != &"whistle"


func _draw_main() -> void:
	if _main_size <= 0.0:
		return
	var pop := sin(PI * _pop_left / POP_SECONDS)
	var grows := maxf(_beat() if is_main_hinted() else 1.0, 1.0 + POP_GROWS * pop)
	var tint := Color.WHITE
	if action_icon.is_empty():
		grows = maxf(grows, _flap_beat() if hints_flap else 1.0)
		tint = SPENT if is_flap_spent else tint
	var radius := MAIN_RADIUS * _main_size * grows
	var icon_grows := 1.0 + pop * POP_ICON
	_draw_button(main_center(), radius, _shown_main, _pressed_glow[&"main"], icon_grows, tint)


func _draw_small() -> void:
	if _small_size <= 0.0:
		return
	var icon := _small
	var grows := _beat() if hints_dig else 1.0
	var tint := Color.WHITE
	if _small == JUMP:
		icon = jump_icon
		grows = _flap_beat() if hints_flap else 1.0
		tint = SPENT if is_flap_spent else tint
	var radius := SMALL_RADIUS * _small_size * grows
	_draw_button(small_center(), radius, icon, _pressed_glow[&"small"], 1.0, tint)


## Jak je tlačítko, které hráč teď potřebuje, zrovna velké.
func _beat() -> float:
	return 1.0 + 0.12 * maxf(0.0, sin(_seconds * 6.0))


func _flap_beat() -> float:
	return 1.0 + FLAP_GROWS * maxf(0.0, sin(_seconds * FLAP_BEATS))


## Ukazováček se napřáhne a ťukne, při ťuknutí se kolem špičky rozběhne kruh.
func _draw_tap_hint() -> void:
	var beat := fmod(_held, HINT_SECONDS) / HINT_SECONDS
	var away := 1.0 - pow(sin(beat * PI), 6.0)
	var tip := tap_hint + Vector2(26, 26) * away
	if beat > 0.5:
		var ring := (beat - 0.5) * 2.0
		var color := Color(1.0, 0.97, 0.85, 1.0 - ring)
		draw_arc(tap_hint, 14.0 + 44.0 * ring, 0.0, TAU, 40, color, 6.0, true)
	Icons.draw(self, &"tap", tip + Vector2(0.4, 0.4) * HINT_RADIUS, HINT_RADIUS)


func _draw_button(
	at: Vector2,
	radius: float,
	icon: StringName,
	glow: float,
	icon_grows: float = 1.0,
	tint: Color = Color.WHITE
) -> void:
	var shown := radius * (1.0 - 0.1 * glow)
	Icons.draw(self, &"button", at, shown * 1.1, tint * Color.WHITE.lerp(Color("ffd98a"), glow))
	Icons.draw(self, icon, at, shown * 0.58 * icon_grows, tint)
