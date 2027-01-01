class_name EndScreen
extends CanvasLayer
## Konec příběhu po vyzvednutí zeleného pírka: pokračování příště a dvě tlačítka přes ztlumenou
## louku. Hraje se dál, nebo se jde na úvodní obrazovku. Co se stane, rozhodne world/main.gd.

signal play_pressed
signal leave_pressed

const SHADE := Color(0.04, 0.05, 0.16, 0.66)
const CREAM := Color("fff3d6")
const GOLD := Color("ffd98a")
const APPEARS := 0.7
## Kdo zrovna něco mačká kvůli hře, nesmí obrazovku zavřít dřív, než ji uvidí.
const DEAF_FOR := 0.9
## Místa svisle jako díl výšky obrazovky.
const FEATHER_AT := 0.235
const FEATHER_HEIGHT := 0.34
const TITLE_AT := 0.535
const TITLE_SIZE := 74
const SUBTITLE_AT := 0.6
const SUBTITLE_SIZE := 34
const BUTTONS_AT := 0.765
const LABEL_DOWN := 112.0
const LABEL_SIZE := 34
const RADIUS := 70.0
## Jak daleko od středu obrazovky tlačítka jsou.
const APART := 150.0
const TITLE := "Pokračování příště"
## Tlačítka zleva: ikona a popisek.
const BUTTONS: Array[Array] = [[&"play", "Hrát dál"], [&"leave", "Konec"]]
const PLAY := 0
const LEAVE := 1

## Které tlačítko je zvolené, stiskne ho Enter nebo mezerník.
var chosen: int = PLAY
var _seconds: float = 0.0
var _canvas := Control.new()
var _feather: Texture2D = load("res://assets/scenery/feather_tail_big.png")


func _ready() -> void:
	layer = 2
	_canvas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.draw.connect(_draw_all)
	_canvas.modulate.a = 0.0
	add_child(_canvas)


func _process(delta: float) -> void:
	_seconds += delta
	_canvas.modulate.a = smoothstep(0.0, APPEARS, _seconds)
	_canvas.queue_redraw()


func button_place(index: int) -> Vector2:
	var side := -APART if index == PLAY else APART
	return Vector2(_canvas.size.x / 2.0 + side, _canvas.size.y * BUTTONS_AT)


## Stisky patří jen sem. Zvednutý prst se pustí dál, aby ho hra nepovažovala za pořád držený.
func _input(event: InputEvent) -> void:
	var touch := event as InputEventScreenTouch
	var key := event as InputEventKey
	if touch and touch.pressed:
		get_viewport().set_input_as_handled()
		for i in BUTTONS.size():
			if touch.position.distance_to(button_place(i)) <= RADIUS * 1.2:
				_press(i)
	elif key and key.pressed:
		get_viewport().set_input_as_handled()
		if not key.echo:
			_key_down(key.physical_keycode)


func _key_down(key: Key) -> void:
	match key:
		KEY_LEFT, KEY_A:
			chosen = PLAY
		KEY_RIGHT, KEY_D:
			chosen = LEAVE
		KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_E:
			_press(chosen)
		KEY_ESCAPE:
			_press(PLAY)


## Platí první stisk. Zavřená obrazovka zmizí až na konci snímku a do té doby stisky pořád chytá.
func _press(index: int) -> void:
	if _seconds < DEAF_FOR or is_queued_for_deletion():
		return
	if index == PLAY:
		play_pressed.emit()
	else:
		leave_pressed.emit()


func _draw_all() -> void:
	var area := _canvas.size
	var middle := area.x / 2.0
	_canvas.draw_rect(Rect2(Vector2.ZERO, area), SHADE)
	_draw_feather(Vector2(middle, area.y * FEATHER_AT), area.y * FEATHER_HEIGHT)
	var title := Vector2(middle, area.y * TITLE_AT)
	Lettering.write(_canvas, tr(TITLE), title, TITLE_SIZE, GOLD)
	# Česky je pod tím menší i anglicky, tak to chtěl zadavatel (H286).
	if not Texts.is_english():
		var below := Vector2(middle, area.y * SUBTITLE_AT)
		Lettering.write(_canvas, Texts.in_english(TITLE), below, SUBTITLE_SIZE, CREAM)
	for i in BUTTONS.size():
		_draw_button(i)


## Pírko se pomalu pohupuje, jako by zrovna přiletělo.
func _draw_feather(at: Vector2, height: float) -> void:
	for ring in 16:
		_canvas.draw_circle(at, height * (0.34 + 0.026 * ring), Color(1, 0.93, 0.66, 0.026))
	var area := Vector2(height * _feather.get_width() / _feather.get_height(), height)
	_canvas.draw_set_transform(at, 0.22 + 0.06 * sin(_seconds * 1.4))
	_canvas.draw_texture_rect(_feather, Rect2(-area / 2.0, area), false)
	_canvas.draw_set_transform(Vector2.ZERO)


func _draw_button(index: int) -> void:
	var at := button_place(index)
	var icon: StringName = BUTTONS[index][0]
	var label := tr(str(BUTTONS[index][1]))
	var is_chosen := index == chosen
	if is_chosen:
		_canvas.draw_circle(at, RADIUS + 10.0, Color(GOLD, 0.55 + 0.2 * sin(_seconds * 4.0)))
	Icons.draw(_canvas, &"button", at, RADIUS * 1.1)
	Icons.draw(_canvas, icon, at, RADIUS * 0.62)
	var under := at + Vector2(0, LABEL_DOWN)
	Lettering.write(_canvas, label, under, LABEL_SIZE, GOLD if is_chosen else CREAM)
