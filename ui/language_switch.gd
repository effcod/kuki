class_name LanguageSwitch
extends Control
## Vlaječky v pravém horním rohu úvodní obrazovky. Vybraná je větší, má zlatý rámeček a fajfku,
## druhá je menší a vybledlá.

signal picked(language: StringName)

## Kde je střed poslední vlaječky, měřeno od pravého horního rohu.
const CORNER := Vector2(84, 74)
const STEP := 112.0
const SIZE := 52.0
const OTHER_SIZE := 40.0
const FADED := Color(1, 1, 1, 0.6)
## Kolik místa kolem vlaječky patří prstu. Sousední se nepřekrývají a nesahají ani na křížek
## u políčka na jméno, druhé klepnutí na něj by jinak přepnulo jazyk.
const TOUCH := Vector2(STEP, 104)
## Vlaječka v obrázku, díl jeho poloviční šířky, stejně jako v tools/make_flags.py.
const FLAG := Vector2(0.86, 0.6)
const FRAME := 7.0
const GOLD := Color("ffd98a")
const CHECK_SIZE := 15.0
## Vybraná vlaječka povyskočí, a dokud je na řadě klávesnice, tepe jako jméno kuřátka.
const POP := 0.22
const POP_SECONDS := 0.3
const BEAT_SWING := 0.06

var languages: Array[StringName] = []
var chosen: StringName = &""
## Šipky teď vybírají vlaječku, ne kuřátko.
var is_focused: bool = false
var _seconds: float = POP_SECONDS


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)


func _process(delta: float) -> void:
	_seconds += delta
	queue_redraw()


func place(language: StringName) -> Vector2:
	var from_last := languages.size() - 1 - languages.find(language)
	return Vector2(size.x - CORNER.x - STEP * from_last, CORNER.y)


func area(language: StringName) -> Rect2:
	return Rect2(place(language) - TOUCH / 2.0, TOUCH)


## Klepnutí na vlaječku. Vrátí, jestli nějakou trefilo.
func tap(at: Vector2) -> bool:
	for language in languages:
		if area(language).has_point(at):
			pick(language)
			return true
	return false


## O kolik vlaječek vedle se má vybrat, za krajem už žádná není.
func step(by: int) -> void:
	pick(languages[clampi(languages.find(chosen) + by, 0, languages.size() - 1)])


## Mezerník jde dokola, je na to jen jedna klávesa.
func pick_next() -> void:
	pick(languages[(languages.find(chosen) + 1) % languages.size()])


func pick(language: StringName) -> void:
	if language == chosen:
		return
	chosen = language
	_seconds = 0.0
	picked.emit(language)


func _draw() -> void:
	for language in languages:
		var at := place(language)
		var icon := StringName("flag_" + language)
		if language != chosen:
			Icons.draw(self, icon, at, OTHER_SIZE, FADED)
			continue
		var grown := 1.0 + POP * maxf(0.0, 1.0 - _seconds / POP_SECONDS)
		if is_focused:
			grown += BEAT_SWING * (1.0 + sin(_seconds * 4.0))
		var half := FLAG * SIZE * grown
		if is_focused:
			var glow := Color(GOLD, 0.5 + 0.2 * sin(_seconds * 4.0))
			_draw_frame(Rect2(at - half, half * 2.0).grow(FRAME + 13.0), glow)
		_draw_frame(Rect2(at - half, half * 2.0).grow(FRAME + 3.0), Lettering.INK)
		_draw_frame(Rect2(at - half, half * 2.0).grow(FRAME), GOLD)
		Icons.draw(self, icon, at, SIZE * grown)
		var badge := at + half
		draw_circle(badge, CHECK_SIZE + 7.0, Lettering.INK, true, -1.0, true)
		draw_circle(badge, CHECK_SIZE + 4.0, GOLD, true, -1.0, true)
		Icons.draw(self, &"yes", badge, CHECK_SIZE)


func _draw_frame(frame: Rect2, color: Color) -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.set_corner_radius_all(16)
	draw_style_box(box, frame)
