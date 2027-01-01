class_name NameField
extends Control
## Políčko na nové jméno. Je úplně nahoře, aby ho na telefonu nezakryla klávesnice.
## Enter, fajfka nebo klepnutí vedle jméno potvrdí, Esc a křížek nechají staré.

signal confirmed(text: String)

const FIELD_SIZE := Vector2(560, 84)
const TOP := 30.0
const FONT_SIZE := 46
const BUTTON_RADIUS := 42.0
const BUTTON_STEP := 100.0
const SHADE := Color(0.05, 0.12, 0.05, 0.55)
const PAPER := Color("fffaf0")
const SELECTED := Color("ffd98a")
const PALE := Color(0.29, 0.165, 0.08, 0.4)

var _line := LineEdit.new()


func _ready() -> void:
	visible = false
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var box := StyleBoxFlat.new()
	box.bg_color = PAPER
	box.border_color = Lettering.INK
	box.set_border_width_all(5)
	box.set_corner_radius_all(int(FIELD_SIZE.y / 2.0))
	_line.add_theme_stylebox_override("normal", box)
	_line.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	_line.add_theme_font_override("font", Lettering.font())
	_line.add_theme_font_size_override("font_size", FONT_SIZE)
	_line.add_theme_color_override("font_color", Lettering.INK)
	_line.add_theme_color_override("font_placeholder_color", PALE)
	_line.add_theme_color_override("font_selected_color", Lettering.INK)
	_line.add_theme_color_override("selection_color", SELECTED)
	_line.add_theme_color_override("caret_color", Lettering.INK)
	_line.add_theme_constant_override("caret_width", 4)
	_line.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_line.context_menu_enabled = false
	# Jméno se nepřekládá, ani když je stejné jako nějaký text ve hře.
	_line.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_line.emoji_menu_enabled = false
	_line.text_submitted.connect(func(_text: String) -> void: confirm())
	add_child(_line)
	resized.connect(_place)
	_place()


## Začne psaní. Původní jméno je vidět, když je políčko prázdné.
func open(text: String, original: String, longest: int) -> void:
	visible = true
	_line.max_length = longest
	_line.placeholder_text = original
	_line.text = text
	_write()
	_line.select_all()


func confirm() -> void:
	var text := _line.text
	cancel()
	confirmed.emit(text)


## Zavře políčko beze změny a s ním i klávesnici telefonu.
func cancel() -> void:
	_line.release_focus()
	visible = false


func yes_center() -> Vector2:
	return field_area().get_center() + Vector2(FIELD_SIZE.x / 2.0 + BUTTON_STEP * 0.6, 0)


func no_center() -> Vector2:
	return yes_center() + Vector2(BUTTON_STEP, 0)


func field_area() -> Rect2:
	var wide := FIELD_SIZE.x + BUTTON_STEP * 2.0
	return Rect2(Vector2((size.x - wide) / 2.0, TOP), FIELD_SIZE)


## Dokud se píše, nesmí dotek ani Esc projít na úvodní obrazovku. Písmena dostane políčko.
func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventScreenTouch:
		var touch: InputEventScreenTouch = event
		get_viewport().set_input_as_handled()
		if touch.pressed:
			_tap(touch.position)
	elif event is InputEventKey:
		var key: InputEventKey = event
		if key.pressed and KEY_ESCAPE in [key.keycode, key.physical_keycode]:
			get_viewport().set_input_as_handled()
			cancel()


func _tap(at: Vector2) -> void:
	if at.distance_to(no_center()) <= BUTTON_RADIUS:
		cancel()
	elif field_area().has_point(at):
		_write()
	else:
		confirm()


func _write() -> void:
	_line.grab_focus()
	_line.edit()


func _place() -> void:
	_line.position = field_area().position
	_line.size = FIELD_SIZE
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), SHADE)
	for button: Array in [[yes_center(), &"yes"], [no_center(), &"no"]]:
		var at: Vector2 = button[0]
		var icon: StringName = button[1]
		Icons.draw(self, &"button", at, BUTTON_RADIUS * 1.1)
		Icons.draw(self, icon, at, BUTTON_RADIUS * 0.55)
