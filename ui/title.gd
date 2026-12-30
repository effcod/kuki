class_name Title
extends Control
## Nadpis hry: písmena po jednom naskočí, pak se pohupují. Místo tečky nad i je vajíčko
## a občas se zavrtí, jako by chtělo ven. Obrázky vyrábí tools/make_title.py.

## Obrázek a místo jeho spodního okraje od středu nadpisu.
const LETTERS: Dictionary[String, Vector2] = {
	"title_k_big": Vector2(-200, 118),
	"title_u": Vector2(-48, 124),
	"title_k_small": Vector2(114, 118),
	"title_i": Vector2(232, 124),
	"title_egg": Vector2(238, -34),
}
const EGG := "title_egg"
const TILTS: Array[float] = [-0.08, 0.05, -0.04, 0.07, 0.12]
const LETTER_EVERY := 0.16
const POP_SECONDS := 0.55
const SWAY := 0.035
const EGG_EVERY := 6.0
const EGG_SECONDS := 1.1

var _time: float = 0.0
var _pictures: Dictionary[String, Texture2D] = {}


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	for picture in LETTERS:
		_pictures[picture] = load("res://assets/ui/%s.png" % picture)


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	var order := 0
	for picture in LETTERS:
		var age := _time - order * LETTER_EVERY
		var grown := _pop(age / POP_SECONDS)
		var turn := TILTS[order] + SWAY * sin(_time * 1.7 - order * 0.9)
		var at := LETTERS[picture] + Vector2(0, 4.0 * sin(_time * 1.7 - order * 0.7))
		if picture == EGG:
			var wobble := _egg_wobble()
			turn += 0.3 * wobble * sin(_time * 22.0)
			at.y -= 10.0 * wobble
		order += 1
		if grown <= 0.0:
			continue
		var image := _pictures[picture]
		draw_set_transform(at, turn, Vector2.ONE * grown)
		draw_texture(image, Vector2(-image.get_width() / 2.0, -image.get_height()))
	draw_set_transform(Vector2.ZERO)


## Vyroste z ničeho, trochu přeroste a vrátí se.
func _pop(t: float) -> float:
	if t <= 0.0:
		return 0.0
	var back := minf(t, 1.0) - 1.0
	return 1.0 + 2.7 * back * back * back + 1.7 * back * back


func _egg_wobble() -> float:
	var t := fmod(_time, EGG_EVERY) - (EGG_EVERY - EGG_SECONDS)
	return sin(PI * t / EGG_SECONDS) if t > 0.0 else 0.0
