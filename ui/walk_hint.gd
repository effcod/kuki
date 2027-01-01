class_name WalkHint
extends Control
## Ukáže, čím se chodí: prst, který táhne po obrazovce, nebo šipky na klávesnici. Dotyk nechytá,
## tažení proto smí začít i na něm. Kdy má být vidět, řekne GameView.

## Kde nápověda je, počítáno od levého dolního rohu. Nic jiného tam není ani se všemi věcmi.
const PLACE := Rect2(190, -290, 280, 260)
const APPEARS := 3.0
const FINGER_SIZE := 60.0
## Špička prstu na obrázku drag, od jeho středu.
const FINGER_TIP := Vector2(-0.4, -0.4)
## Odkud prst táhne, od středu nápovědy.
const DRAG_FROM := Vector2(-45, -25)
## Jedno tažení: prst se položí, táhne, chvíli drží a zvedne se.
const DRAG_SECONDS := 2.4
const LIES_DOWN := 0.15
const DRAGS := Vector2(0.25, 0.6)
const LIFTS := Vector2(0.78, 0.9)
const LIFTED := Vector2(18, 18)
const KEY_SIZE := 30.0
const KEY_STEP := 68.0
const KEY_SECONDS := 0.7
const KEYS: Dictionary[StringName, Vector2] = {
	&"press_right": Vector2(1, 0.5),
	&"press_down": Vector2(0, 0.5),
	&"press_left": Vector2(-1, 0.5),
	&"press_up": Vector2(0, -0.5),
}
## Tlačítka telefonu, i když je systém hlásí jako klávesy.
const PHONE_KEYS: Array[Key] = [KEY_BACK, KEY_MENU, KEY_VOLUMEUP, KEY_VOLUMEDOWN, KEY_VOLUMEMUTE]

## Podle čeho hráč hraje: platí to, čeho se dotkl naposledy. Než se dotkne čehokoli, rozhoduje
## zařízení. Myš se nepočítá, na počítači se s ní jen kliká a chodí se šipkami. Odchod na úvodní
## obrazovku volbu nezruší, proto je společná.
static var uses_fingers: bool = OS.has_feature("mobile")

var is_wanted: bool = false

var _shown: float = 0.0
var _time: float = 0.0


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		# Hra si z myši dělá dotyk, takový se pozná podle čísla zařízení.
		if event.device != InputEvent.DEVICE_ID_EMULATION:
			_switch(true)
	elif event is InputEventKey:
		var key: InputEventKey = event
		if key.pressed and not PHONE_KEYS.has(key.keycode):
			_switch(false)


func _switch(to_fingers: bool) -> void:
	if uses_fingers != to_fingers:
		uses_fingers = to_fingers
		_time = 0.0


func _process(delta: float) -> void:
	_shown = move_toward(_shown, 1.0 if is_wanted else 0.0, delta * APPEARS)
	_time = _time + delta if _shown > 0.0 else 0.0
	visible = _shown > 0.0
	modulate.a = _shown
	queue_redraw()


## Bubliny a jmenovky postav se nápovědě vyhnou.
func taken() -> Array[Rect2]:
	var areas: Array[Rect2] = []
	if is_wanted:
		areas.append(area())
	return areas


func area() -> Rect2:
	return Rect2(PLACE.position + Vector2(0, size.y), PLACE.size)


func _draw() -> void:
	if uses_fingers:
		_draw_finger()
	else:
		_draw_keys()


## Stejný kruh a páčka, jaké hráč uvidí, až potáhne sám.
func _draw_finger() -> void:
	var share := fmod(_time, DRAG_SECONDS) / DRAG_SECONDS
	var from := area().get_center() + DRAG_FROM
	var knob := from + Vector2(Controls.STICK_RADIUS * smoothstep(DRAGS.x, DRAGS.y, share), 0)
	var lies := smoothstep(0.0, LIES_DOWN, share) * (1.0 - smoothstep(LIFTS.x, LIFTS.y, share))
	draw_circle(from, Controls.STICK_RADIUS, Color(1.0, 0.95, 0.82, 0.4 * lies))
	Icons.draw(self, &"button", knob, 40.0, Color(1, 1, 1, 0.8 * lies))
	var tip := knob + LIFTED * (1.0 - lies)
	var fades := 1.0 - smoothstep(LIFTS.y, 1.0, share)
	var tint := Color(1, 1, 1, minf(1.0, share / LIES_DOWN) * fades)
	Icons.draw(self, &"drag", tip - FINGER_TIP * FINGER_SIZE, FINGER_SIZE, tint)


## Klávesy se mačkají jedna po druhé, ta stisknutá se zmenší a zežloutne.
func _draw_keys() -> void:
	var pressed := floori(_time / KEY_SECONDS) % KEYS.size()
	var push := sin(fmod(_time, KEY_SECONDS) / KEY_SECONDS * PI)
	for i in KEYS.size():
		var icon: StringName = KEYS.keys()[i]
		var glow := push if i == pressed else 0.0
		var at := area().get_center() + KEYS[icon] * KEY_STEP + Vector2(0, 4.0 * glow)
		var tint := Color.WHITE.lerp(Color("ffd98a"), glow)
		Icons.draw(self, icon, at, KEY_SIZE * (1.0 - 0.12 * glow), tint)
