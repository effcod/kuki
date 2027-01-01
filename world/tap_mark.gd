class_name TapMark
extends MeshInstance3D
## Krátce ukáže, že hra ťuknutí přijala: na zemi se kolem tečky rozběhne kruh. Vidět je i přes
## strom, vodu a trávu, hráč ťuká na obrázek, ne na zem za ním.

const SECONDS := 0.9
const SIZE := 0.7
const DOT := 0.24
const ABOVE_GROUND := 0.04
const FADES_FROM := 0.5
const COLOR := Color(1.0, 0.95, 0.62)

var _left: float = 0.0
var _paint := StandardMaterial3D.new()
var _dot := MeshInstance3D.new()


func _init() -> void:
	var ring := TorusMesh.new()
	ring.inner_radius = 0.76
	ring.outer_radius = 1.0
	mesh = ring
	var disc := CylinderMesh.new()
	disc.top_radius = DOT
	disc.bottom_radius = DOT
	disc.height = 0.01
	_dot.mesh = disc
	_paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_paint.no_depth_test = true
	_paint.render_priority = Material.RENDER_PRIORITY_MAX
	for part: MeshInstance3D in [self, _dot]:
		part.material_override = _paint
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_dot)
	_dot.top_level = true
	hide()


## Označí, kam kuřátko jde. Věc se má místo kruhu sama rozsvítit nebo povyskočit.
func point_at(goal: TapGoal) -> void:
	_left = SECONDS
	position = Vector3(goal.at().x, ABOVE_GROUND, goal.at().y)
	_dot.position = position
	refresh(0.0)


func refresh(delta: float) -> void:
	_left = maxf(0.0, _left - delta)
	visible = _left > 0.0
	var share := 1.0 - _left / SECONDS
	var grown := SIZE * lerpf(0.3, 1.0, sqrt(share))
	scale = Vector3(grown, 0.1, grown)
	_paint.albedo_color = Color(COLOR, 1.0 - smoothstep(FADES_FROM, 1.0, share))
