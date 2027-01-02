class_name Daylight
extends CanvasLayer
## Barva denní doby. Průhledná vrstva nad loukou, ukazatele a ikony zůstávají jasné.

const SUNSET := Color(1.0, 0.72, 0.55)
const MOONLIGHT := Color(0.48, 0.55, 0.86)
## Jak tmavé je samotné MOONLIGHT, od 0.0 do 1.0. Tak tmavo je v noci při líhnutí a v závěru, a to
## v dálce (x) i kolem kuřátka (y).
const MOON_DARKNESS := 0.443
const STORY_NIGHT := Vector2(MOON_DARKNESS, MOON_DARKNESS)
## Zlaté světlo, když máma vyběhne ze stromu.
const GOLDEN := Color(1.0, 0.93, 0.68)
## O kolik navíc všechno rozsvítí. Samotné obarvení by louku jen ztmavilo do hněda.
const GLEAM := Color(0.17, 0.10, 0.0)

var _shade := ColorRect.new()
var _gleam := ColorRect.new()
var _near := Color.WHITE
var _plain := CanvasItemMaterial.new()
## Tatáž barva se světlejším kruhem kolem kuřátka a teplým kolem lucerny. Používá se, jen když
## některý z nich je vidět, jinak by zdržovala.
var _with_lamp := ShaderMaterial.new()


func _ready() -> void:
	_plain.blend_mode = CanvasItemMaterial.BLEND_MODE_MUL
	_with_lamp.shader = load("res://world/lamp_light.gdshader")
	_shade.material = _plain
	_gleam.material = CanvasItemMaterial.new()
	(_gleam.material as CanvasItemMaterial).blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	for part: ColorRect in [_shade, _gleam]:
		part.set_anchors_preset(Control.PRESET_FULL_RECT)
		part.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(part)
	refresh(0.0)


## sunny je, jak silné je zlaté světlo, od 0.0 do 1.0. night je, jak tmavá je noc v dálce (x)
## a kolem kuřátka (y), na stejné stupnici jako v Tuning.
func refresh(darkness: float, sunny: float = 0.0, night: Vector2 = STORY_NIGHT) -> void:
	var shines := sunny * (1.0 - darkness)
	var gold := Color.WHITE.lerp(GOLDEN, shines)
	_shade.color = tint(darkness, night.x) * gold
	_near = tint(darkness, night.y) * gold
	_shade.visible = darkness > 0.0 or sunny > 0.0
	_gleam.color = Color.BLACK.lerp(GLEAM, shines)
	_gleam.visible = shines > 0.0


## O kolik je teď louka tmavší než ve dne, od 0.0 do 1.0.
func dims() -> float:
	return 1.0 - minf(_shade.color.r, minf(_shade.color.g, _shade.color.b))


## Kolem kuřátka je v noci světleji. at a radius jsou v bodech obrazovky.
func light_chick(at: Vector2, radius: float) -> void:
	_with_lamp.set_shader_parameter(&"chick", at)
	_with_lamp.set_shader_parameter(&"reach", radius)
	_with_lamp.set_shader_parameter(&"near", _near)


## Kolem lucerny je v noci teplé světlo. at a radius jsou v bodech obrazovky, strength 0.0 až 1.0.
func light_up(at: Vector2, radius: float, strength: float) -> void:
	var has_circle := strength > 0.0 or not _near.is_equal_approx(_shade.color)
	_shade.material = _plain
	if has_circle:
		_shade.material = _with_lamp
	_with_lamp.set_shader_parameter(&"lamp", at)
	_with_lamp.set_shader_parameter(&"radius", radius)
	_with_lamp.set_shader_parameter(&"strength", strength)


## Barva večera a noci. night je, jak tmavá je noc, když je darkness 1.0.
static func tint(darkness: float, night: float = MOON_DARKNESS) -> Color:
	var evening := Color.WHITE.lerp(SUNSET, smoothstep(0.0, 0.35, darkness))
	var moon := Color.WHITE.lerp(MOONLIGHT, minf(1.0, night / MOON_DARKNESS))
	if night > MOON_DARKNESS:
		# Modřejší už být nemá, šedý vlk by v tom celý zmodral. Jen se ztlumí.
		moon = moon.darkened(1.0 - (1.0 - night) / (1.0 - MOON_DARKNESS))
	return evening.lerp(moon, smoothstep(0.35, 1.0, darkness))
