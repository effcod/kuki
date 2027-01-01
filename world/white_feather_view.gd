class_name WhiteFeatherView
extends Node3D
## Bílé pírko na mapě: pomalu se točí, pohupuje a leskne. Když ho kuřátko vezme, zmizí a do řádky
## nahoře letí už jen jeho ikona, viz FeatherRow.

const WIDTH := 0.54
const TURNS := 1.5
const SWINGS := 0.07
## Jak často po něm přeběhne lesk a jak dlouho to trvá.
const SHINES_EVERY := 2.6
const SHINES_FOR := 0.8
const GLOW := Color(1.0, 0.95, 0.7, 0.5)
const RING := Color(1.0, 1.0, 0.9)
const SPARKS := 4

## V závěru by rodině svítilo za zády.
var is_shown: bool = true

var _level: Level
var _feather: MeshInstance3D
var _paint := ShaderMaterial.new()
var _sparks: Array[MeshInstance3D] = []
var _bottom: float = WhiteFeather.STANDS
var _tall: float = 0.0
var _time: float = 0.0


func _init(level: Level) -> void:
	_level = level


func _ready() -> void:
	var at := _level.map.white_feather
	if not _level.offers_white_feather:
		return
	position = Vector3(at.x, 0, at.y)
	Picture.shadow(self, 0.5)
	if at.z > 0.0:
		_bottom = WhiteFeather.HANGS
		_paint.set_shader_parameter(&"nearer", 0.7)
		_paint.render_priority = 1
		# Bez kruhu na zemi by nebylo poznat, že visí ve vzduchu a kde pod ním mávnout.
		Picture.ripple(self, 0.6, RING)
	var image := Picture.texture("scenery/white_feather")
	_tall = WIDTH * image.get_height() / image.get_width()
	_paint.shader = load("res://world/white_feather.gdshader")
	_paint.set_shader_parameter(&"picture", image)
	var mesh := QuadMesh.new()
	mesh.size = Vector2(WIDTH, _tall)
	mesh.subdivide_width = 6
	mesh.subdivide_depth = 6
	mesh.material = _paint
	_feather = MeshInstance3D.new()
	_feather.mesh = mesh
	add_child(_feather)
	_feather.rotation.x = Picture.TILT
	var glow := Picture.dot(_feather, _tall * 1.7, GLOW, true)
	glow.position.z = -0.3
	for i in SPARKS:
		_sparks.append(Picture.dot(_feather, 0.2, Color(1, 1, 0.9), true))
	refresh(0.0)


func refresh(delta: float) -> void:
	if _feather == null:
		return
	visible = is_shown and _level.offers_white_feather
	_time += delta
	var up := _bottom + _tall / 2.0 + SWINGS * sin(_time * 1.7)
	_feather.position = Picture.along() * up
	# Přes hranu se přetočí rychleji, úzké je jen na okamžik.
	var turn := _time * TURNS
	_paint.set_shader_parameter(&"turn", turn - 0.3 * sin(2.0 * turn))
	var shine := fposmod(_time, SHINES_EVERY) / SHINES_FOR
	_paint.set_shader_parameter(&"shine", lerpf(-0.3, 1.3, shine))
	for i in SPARKS:
		var beat := _time * 0.8 + float(i) / SPARKS
		var dice := floorf(beat) * 2.4 + i * 1.7
		_sparks[i].position = Vector3(0.42 * sin(dice), 0.6 * _tall * cos(dice * 1.9), 0.3)
		_sparks[i].scale = Vector3.ONE * maxf(0.01, sin(PI * fposmod(beat, 1.0)))


## Kde je, nebo kde bylo, než ho kuřátko vzalo.
func middle() -> Vector3:
	return _feather.global_position if _feather else global_position
