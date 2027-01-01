class_name Lettering
extends RefCounted
## Baculaté písmo pro všechny nápisy ve hře. Text dostává už přeložený přes tr().

const INK := Color("4a2a14")
const WEIGHT := 800

static var _font: FontVariation


static func font() -> Font:
	if _font == null:
		_font = FontVariation.new()
		_font.base_font = load("res://assets/fonts/baloo2.ttf")
		var weight := TextServerManager.get_primary_interface().name_to_tag("weight")
		_font.variation_opentype = {weight: WEIGHT}
	return _font


static func width(text: String, font_size: int) -> float:
	return font().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x


## Velikost písma, se kterou se text vejde do dané šířky.
static func fitting(text: String, font_size: int, most: float) -> int:
	return mini(font_size, floori(font_size * most / maxf(1.0, width(text, font_size))))


## Nápis vodorovně na střed, at je na lince písma. Tmavý obrys drží čitelnost na trávě i květinách.
static func write(
	canvas: CanvasItem, text: String, at: Vector2, font_size: int, color: Color
) -> void:
	Texts.check(text)
	write_as_is(canvas, text, at, font_size, color)


## Jen pro jméno kuřátka. Mohl ho napsat hráč, proto se nepřekládá a překlad se nehlídá.
static func write_as_is(
	canvas: CanvasItem, text: String, at: Vector2, font_size: int, color: Color
) -> void:
	var left := HORIZONTAL_ALIGNMENT_LEFT
	var from := at - Vector2(width(text, font_size) / 2.0, 0)
	var under := from + Vector2(0, 4)
	var thick := int(font_size / 4.0)
	canvas.draw_string_outline(font(), under, text, left, -1, font_size, thick, INK)
	canvas.draw_string(font(), from, text, left, -1, font_size, color)
