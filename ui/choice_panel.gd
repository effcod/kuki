class_name ChoicePanel
extends Control
## Otázka na úvodní obrazovce s velkými obrázkovými tlačítky: jak těžká hra bude, nebo jestli
## opravdu začít od vajíčka. Esc nebo klepnutí vedle ji zavře a nic se nestane.

signal picked(index: int)

const SHADE := Color(0.05, 0.12, 0.05, 0.62)
const CREAM := Color("fff3d6")
const GOLD := Color("ffd98a")
## Kdo klepne dvakrát za sebou, nesmí odpovědět na otázku, kterou ještě neviděl. Druhé klepnutí
## nesmí ani propadnout zavřeným panelem na kuřátko pod ním.
const DEAF_FOR := 0.45
## Místa svisle jako díl výšky obrazovky.
const NAME_AT := 0.2
const HEADING_AT := 0.31
const BELOW_AT := 0.37
const BUTTONS_AT := 0.585
const NOTE_AT := 0.93
const NAME_SIZE := 56
const HEADING_SIZE := 46
const BELOW_SIZE := 28
const LABEL_SIZE := 40
const RADIUS := 92.0
const LABEL_DOWN := 146.0
const APART := 160.0
## Kolik místa zůstane nápisu z každé strany.
const EDGE := 40.0

## Které tlačítko stiskne mezerník.
var focused: int = 0
var _name: String = ""
var _name_color: Color = CREAM
var _heading: String = ""
var _below: String = ""
var _note: String = ""
## Tlačítka zleva: ikona a popisek.
var _buttons: Array[Array] = []
## Jak dlouho je panel otevřený nebo zavřený.
var _seconds: float = DEAF_FOR


func _ready() -> void:
	visible = false
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _process(delta: float) -> void:
	_seconds += delta
	queue_redraw()


## Komu otázka patří, je napsané nahoře jeho jménem a barvou.
func open(who: String, color: Color, buttons: Array[Array]) -> void:
	_name = who
	_name_color = color
	_buttons = buttons
	_note = ""
	focused = 0
	_seconds = 0.0
	visible = true


## Otázka česky, pod ní menším anglicky a úplně dole případná poznámka pro dospělého.
func ask(heading: String, below: String, note: String = "") -> void:
	_heading = heading
	_below = below
	_note = note


func cancel() -> void:
	visible = false
	_seconds = 0.0


func button_place(index: int) -> Vector2:
	var from_middle := index - (_buttons.size() - 1) / 2.0
	return Vector2(size.x / 2.0 + from_middle * 2.0 * APART, size.y * BUTTONS_AT)


## Dokud je otázka vidět a chvilku po ní nic dalšího na úvodní obrazovku neprojde.
func _input(event: InputEvent) -> void:
	if not visible and _seconds >= DEAF_FOR:
		return
	var touch := event as InputEventScreenTouch
	var key := event as InputEventKey
	if touch:
		get_viewport().set_input_as_handled()
		if touch.pressed and visible:
			_tap(touch.position)
	elif key and key.pressed:
		get_viewport().set_input_as_handled()
		if not key.echo and visible:
			_key_down(key.physical_keycode)


func _tap(at: Vector2) -> void:
	if _seconds < DEAF_FOR:
		return
	for i in _buttons.size():
		if at.distance_to(button_place(i)) <= RADIUS * 1.2:
			_pick(i)
			return
	cancel()


func _key_down(key: Key) -> void:
	match key:
		KEY_LEFT, KEY_A:
			focused = maxi(0, focused - 1)
		KEY_RIGHT, KEY_D:
			focused = mini(_buttons.size() - 1, focused + 1)
		KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_E:
			_pick(focused)
		KEY_ESCAPE:
			cancel()


func _pick(index: int) -> void:
	if _seconds < DEAF_FOR:
		return
	cancel()
	picked.emit(index)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), SHADE)
	_write(_name, NAME_AT, NAME_SIZE, _name_color)
	_write(_heading, HEADING_AT, HEADING_SIZE, GOLD)
	_write(_below, BELOW_AT, BELOW_SIZE, CREAM)
	_write(_note, NOTE_AT, BELOW_SIZE, CREAM)
	for i in _buttons.size():
		var at := button_place(i)
		var icon: StringName = _buttons[i][0]
		var label: String = _buttons[i][1]
		if i == focused:
			draw_circle(at, RADIUS + 12.0, Color(GOLD, 0.55 + 0.2 * sin(_seconds * 4.0)))
		Icons.draw(self, &"button", at, RADIUS * 1.1)
		Icons.draw(self, icon, at, RADIUS * 0.7)
		var under := at + Vector2(0, LABEL_DOWN)
		Lettering.write(self, label, under, LABEL_SIZE, GOLD if i == focused else CREAM)


func _write(text: String, at: float, font_size: int, color: Color) -> void:
	if not text.is_empty():
		var fitting := Lettering.fitting(text, font_size, size.x - 2.0 * EDGE)
		Lettering.write(self, text, Vector2(size.x / 2.0, size.y * at), fitting, color)
