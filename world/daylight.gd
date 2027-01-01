class_name Daylight
extends CanvasLayer
## Barva denní doby. Průhledná vrstva nad loukou, ukazatele a ikony zůstávají jasné.

const SUNSET := Color(1.0, 0.72, 0.55)
const MOONLIGHT := Color(0.48, 0.55, 0.86)
## Přítmí hustého lesa. V noci se ztratí, aby nebyla tmavší než jinde.
const GLOOM := Color(0.60, 0.70, 0.74)
## Do čeho se přítmí rozjasní, když v lese přestane být nebezpečno.
const SUNNY := Color(1.0, 0.95, 0.82)

var _shade := ColorRect.new()
var _plain := CanvasItemMaterial.new()
## Tatáž barva s kruhem světla. Používá se, jen když lucerna svítí, jinak by zdržovala.
var _with_lamp := ShaderMaterial.new()


func _ready() -> void:
	_plain.blend_mode = CanvasItemMaterial.BLEND_MODE_MUL
	_with_lamp.shader = load("res://world/lamp_light.gdshader")
	_shade.material = _plain
	_shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_shade)
	refresh(0.0)


## sunny je, jak moc se přítmí rozjasnilo, od 0.0 do 1.0.
func refresh(darkness: float, gloom: float = 0.0, sunny: float = 0.0) -> void:
	var forest := GLOOM.lerp(SUNNY, sunny)
	_shade.color = tint(darkness) * Color.WHITE.lerp(forest, gloom * (1.0 - darkness))
	_shade.visible = darkness > 0.0 or gloom > 0.0


## O kolik je teď louka tmavší než ve dne, od 0.0 do 1.0.
func dims() -> float:
	return 1.0 - minf(_shade.color.r, minf(_shade.color.g, _shade.color.b))


## Kolem lucerny je v noci teplé světlo. at a radius jsou v bodech obrazovky, strength 0.0 až 1.0.
func light_up(at: Vector2, radius: float, strength: float) -> void:
	_shade.material = _plain
	if strength > 0.0:
		_shade.material = _with_lamp
	_with_lamp.set_shader_parameter(&"lamp", at)
	_with_lamp.set_shader_parameter(&"radius", radius)
	_with_lamp.set_shader_parameter(&"strength", strength)


static func tint(darkness: float) -> Color:
	var evening := Color.WHITE.lerp(SUNSET, smoothstep(0.0, 0.35, darkness))
	return evening.lerp(MOONLIGHT, smoothstep(0.35, 1.0, darkness))
