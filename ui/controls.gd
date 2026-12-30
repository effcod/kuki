class_name Controls
extends Control
## Dotyk i klávesnice. Tažení prstem kdekoli určuje směr, vpravo dole jsou tlačítka.
## Tlačítko činnosti se mění podle místa a jinde není vidět.

signal action_pressed
signal jump_pressed
signal pet_pressed
signal whistle_pressed
signal peep_pressed
signal menu_pressed
signal skip_pressed
signal tapped(at: Vector2)

const STICK_RADIUS := 90.0
const DEAD_ZONE := 14.0
const TAP_SECONDS := 0.25
## Když hra čeká na klepnutí, musí hráč za směrem táhnout dál. Dětský prst při klepání ujede.
const TAPPING_DEAD_ZONE := 45.0
const ACTION_RADIUS := 66.0
const JUMP_RADIUS := 60.0
const PET_RADIUS := 46.0
const WHISTLE_RADIUS := 46.0
const PEEP_RADIUS := 40.0
const SKIP_RADIUS := 34.0
const HINT_RADIUS := 60.0
const HINT_SECONDS := 1.1
const NO_FINGER := -1

var action_icon: StringName = &""
var jump_icon: StringName = &"jump"
## V úvodu hráč jen ťuká. Z tlačítek zůstane přeskočení, a když se dá kuřátko pohladit, i pohlazení.
var is_story: bool = false
var offers_pet: bool = false
## Kde v úvodu ťuká ukazováček, aby hráč ťukal taky. INF znamená, že nikde.
var tap_hint: Vector2 = Vector2.INF
## Tlačítko s píšťalkou je vidět, jen když ji kuřátko má.
var has_whistle: bool = false
## Dokud hráč novou píšťalku nezkusí, tlačítko pulzuje.
var hints_whistle: bool = false
## Pípnout jde skoro vždycky, tlačítko zmizí jen při honičce, chytání ryby a u zpívající žáby.
var offers_peep: bool = false
## Pod úlem je potřeba vyskočit, pulzuje proto skok.
var hints_jump: bool = false
## Hra čeká na rychlé klepnutí kamkoli. Platí pak už dotek každého prstu, ne až jeho zvednutí.
var wants_taps: bool = false:
	set(value):
		# Kdo při stisku tlačítka ještě drží směr, tím by hned odešel.
		if value and not wants_taps:
			_stick_finger = NO_FINGER
		wants_taps = value

var _stick_finger: int = NO_FINGER
var _stick_from: Vector2
var _stick_to: Vector2
var _held: float = 0.0
var _seconds: float = 0.0
## Dotek už se jako klepnutí ohlásil, zvednutí prstu ho nesmí ohlásit podruhé.
var _is_tap_told: bool = false
var _action_size: float = 0.0
var _shown_action: StringName = &""
var _pressed_glow: Dictionary[StringName, float] = {
	&"action": 0.0, &"jump": 0.0, &"pet": 0.0, &"whistle": 0.0, &"peep": 0.0
}


func direction() -> Vector2:
	var keys := _keys_direction()
	if keys != Vector2.ZERO:
		return keys
	var pull := _stick_to - _stick_from
	if not _is_pulled():
		return Vector2.ZERO
	return (pull / STICK_RADIUS).limit_length(1.0)


func _is_pulled() -> bool:
	var needed := TAPPING_DEAD_ZONE if wants_taps else DEAD_ZONE
	return _stick_finger != NO_FINGER and _stick_to.distance_to(_stick_from) >= needed


func jump_center() -> Vector2:
	return size - Vector2(100, 100)


func action_center() -> Vector2:
	return size - Vector2(115, 250)


func pet_center() -> Vector2:
	return size - Vector2(230, 80)


func whistle_center() -> Vector2:
	return size - Vector2(345, 80)


## Mezi pohlazením, skokem a činností, tam nic jiného není.
func peep_center() -> Vector2:
	return size - Vector2(236, 188)


func skip_center() -> Vector2:
	return Vector2(size.x - 58, 54)


## Kde na obrazovce tlačítka jsou. Bubliny a jmenovky postav se jim vyhnou.
func taken() -> Array[Rect2]:
	if is_story:
		var story: Array[Rect2] = [_area(skip_center(), SKIP_RADIUS)]
		if offers_pet:
			story.append(_area(pet_center(), PET_RADIUS))
		return story
	var areas: Array[Rect2] = [_area(jump_center(), JUMP_RADIUS), _area(pet_center(), PET_RADIUS)]
	if not action_icon.is_empty():
		areas.append(_area(action_center(), ACTION_RADIUS))
	if has_whistle:
		areas.append(_area(whistle_center(), WHISTLE_RADIUS))
	if offers_peep:
		areas.append(_area(peep_center(), PEEP_RADIUS))
	return areas


static func _area(center: Vector2, radius: float) -> Rect2:
	return Rect2(center, Vector2.ZERO).grow(radius)


func _process(delta: float) -> void:
	_held += delta
	_seconds += delta
	if not action_icon.is_empty():
		_shown_action = action_icon
	_action_size = move_toward(_action_size, 0.0 if action_icon.is_empty() else 1.0, delta * 6.0)
	for button in _pressed_glow:
		_pressed_glow[button] = move_toward(_pressed_glow[button], 0.0, delta * 5.0)
	queue_redraw()


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var touch: InputEventScreenTouch = event
		if touch.pressed:
			_finger_down(touch.index, touch.position)
		elif touch.index == _stick_finger:
			_finger_up(touch.position)
	elif event is InputEventScreenDrag:
		var drag: InputEventScreenDrag = event
		if drag.index == _stick_finger:
			_stick_to = drag.position
	elif event is InputEventKey:
		var key: InputEventKey = event
		if key.pressed and not key.echo:
			_key_down(key.physical_keycode)


## Když okno ztratí pozornost, konec dotyku už nemusí přijít.
func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_stick_finger = NO_FINGER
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
	if not action_icon.is_empty() and at.distance_to(action_center()) <= ACTION_RADIUS:
		_press_action()
	elif at.distance_to(jump_center()) <= JUMP_RADIUS:
		_press_jump()
	elif at.distance_to(pet_center()) <= PET_RADIUS:
		_press_pet()
	elif has_whistle and at.distance_to(whistle_center()) <= WHISTLE_RADIUS:
		_press_whistle()
	elif offers_peep and at.distance_to(peep_center()) <= PEEP_RADIUS:
		_press_peep()
	else:
		if _stick_finger == NO_FINGER:
			_stick_finger = finger
			_stick_from = at
			_stick_to = at
			_held = 0.0
			_is_tap_told = wants_taps
		if wants_taps:
			tapped.emit(at)


func _finger_up(at: Vector2) -> void:
	_stick_finger = NO_FINGER
	if not _is_tap_told and _held <= TAP_SECONDS and at.distance_to(_stick_from) < DEAD_ZONE:
		tapped.emit(at)


func _key_down(key: Key) -> void:
	if key == KEY_SPACE:
		_press_jump()
	elif key in [KEY_E, KEY_ENTER, KEY_KP_ENTER]:
		_press_action()
	elif key in [KEY_H, KEY_Q]:
		_press_pet()
	elif key == KEY_P and has_whistle:
		_press_whistle()
	elif key == KEY_C and offers_peep:
		_press_peep()
	elif key == KEY_ESCAPE:
		menu_pressed.emit()


func _press_action() -> void:
	_pressed_glow[&"action"] = 1.0
	action_pressed.emit()


func _press_jump() -> void:
	_pressed_glow[&"jump"] = 1.0
	jump_pressed.emit()


func _press_pet() -> void:
	_pressed_glow[&"pet"] = 1.0
	pet_pressed.emit()


func _press_whistle() -> void:
	_pressed_glow[&"whistle"] = 1.0
	whistle_pressed.emit()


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
	if _action_size > 0.0:
		var radius := ACTION_RADIUS * _action_size
		_draw_button(action_center(), radius, _shown_action, _pressed_glow[&"action"])
	var jump_beat := _beat() if hints_jump else 1.0
	_draw_button(jump_center(), JUMP_RADIUS * jump_beat, jump_icon, _pressed_glow[&"jump"])
	_draw_button(pet_center(), PET_RADIUS, &"pet", _pressed_glow[&"pet"])
	if has_whistle:
		var beat := _beat() if hints_whistle else 1.0
		var glow := _pressed_glow[&"whistle"]
		_draw_button(whistle_center(), WHISTLE_RADIUS * beat, &"whistle", glow)
	if offers_peep:
		_draw_button(peep_center(), PEEP_RADIUS, &"peep", _pressed_glow[&"peep"])
	if _is_pulled():
		var pull := (_stick_to - _stick_from).limit_length(STICK_RADIUS)
		draw_circle(_stick_from, STICK_RADIUS, Color(1.0, 0.95, 0.82, 0.2))
		Icons.draw(self, &"button", _stick_from + pull, 40.0, Color(1, 1, 1, 0.7))


## Jak je tlačítko, které hráč teď potřebuje, zrovna velké.
func _beat() -> float:
	return 1.0 + 0.12 * maxf(0.0, sin(_seconds * 6.0))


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


func _draw_button(at: Vector2, radius: float, icon: StringName, glow: float) -> void:
	var shown := radius * (1.0 - 0.1 * glow)
	Icons.draw(self, &"button", at, shown * 1.1, Color.WHITE.lerp(Color("ffd98a"), glow))
	Icons.draw(self, icon, at, shown * 0.58)
