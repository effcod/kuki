class_name EggBody
extends Node3D
## Vajíčko složené z čepičky a dvou půlek spodku. Skořápku maluje tools/make_egg.py.

const HEIGHT := 1.05
const WIDTH := 0.84
## Zubatý okraj čepičky: úhel od vršku, velikost a počet zubů. Stejné hodnoty má tools/make_egg.py.
const SEAM := 1.2
const TOOTH := 0.13
const TEETH := 9
const AROUND := 72
const DOWN := 14

var _material := ShaderMaterial.new()
var _cap: MeshInstance3D
var _halves: Array[MeshInstance3D] = []


func build(chick: StringName) -> void:
	_material.shader = load("res://world/egg.gdshader")
	_material.set_shader_parameter("shell", Picture.texture("chicks/egg_%s" % chick))
	_material.set_shader_parameter("crack_lines", Picture.texture("chicks/egg_cracks"))
	_cap = _piece(0.0, 1.0, true)
	for half in 2:
		_halves.append(_piece(0.5 * half, 0.5 * half + 0.5, false))


## Čepička ze skořápky. Kuřátko si ji odnese na hlavě.
func cap() -> MeshInstance3D:
	return _cap


## Kolik prasklin je vidět a jestli už vypadl první kousek.
func crack(count: int, has_hole: bool) -> void:
	var shown := Vector3(float(count > 0), float(count > 1), float(count > 2))
	_material.set_shader_parameter("cracks", shown)
	_material.set_shader_parameter("hole", float(has_hole))


## Spodek se rozpadne na dvě půlky. Převrátí se do stran, zhoupnou se a nakonec zapadnou
## do slámy. share a sunk jdou od 0.0 do 1.0.
func fall_apart(share: float, sunk: float) -> void:
	var fall := ease(minf(1.0, share * 2.0), 2.2)
	var rest := clampf(share * 2.0 - 1.0, 0.0, 1.0)
	var rock := 0.22 * sin(rest * TAU * 1.5) * (1.0 - rest)
	for i in _halves.size():
		var side := 1.0 if i == 0 else -1.0
		_halves[i].rotation.z = -side * (fall * 1.35 + rock)
		_halves[i].position = Vector3(side * fall * 0.36, -fall * 0.06, fall * 0.06)
		_halves[i].scale = Vector3.ONE * (1.0 - sunk)
		_halves[i].visible = sunk < 1.0


## Jeden díl skořápky mezi dvěma díly otočky, buď nad zubatým okrajem, nebo pod ním.
func _piece(from: float, to: float, is_top: bool) -> MeshInstance3D:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var columns := roundi(AROUND * (to - from))
	for row in DOWN + 1:
		for column in columns + 1:
			var turn := lerpf(from, to, float(column) / columns)
			var seam := SEAM + TOOTH * (4.0 * absf(fposmod(turn * TEETH, 1.0) - 0.5) - 1.0)
			var share := float(row) / DOWN
			var down := lerpf(0.0, seam, share) if is_top else lerpf(seam, PI, share)
			tool.set_uv(Vector2(turn, down / PI))
			tool.set_normal(_normal(turn, down))
			tool.add_vertex(_point(turn, down))
	for row in DOWN:
		for column in columns:
			var corner := row * (columns + 1) + column
			for index: int in [0, 1, columns + 1, 1, columns + 2, columns + 1]:
				tool.add_index(corner + index)
	var piece := MeshInstance3D.new()
	piece.mesh = tool.commit()
	piece.material_override = _material
	add_child(piece)
	return piece


## Povrch vajíčka. turn 0.5 je vpředu, dole je vajíčko širší než nahoře.
static func _point(turn: float, down: float) -> Vector3:
	var radius := WIDTH / 2.0 * sin(down) * (1.0 - 0.13 * cos(down))
	var angle := (turn - 0.5) * TAU
	var height := HEIGHT / 2.0 * (1.0 + cos(down))
	return Vector3(sin(angle) * radius, height, cos(angle) * radius)


static func _normal(turn: float, down: float) -> Vector3:
	var middle := Vector3(0, HEIGHT / 2.0, 0)
	var away := _point(turn, down) - middle
	return (away / Vector3(WIDTH, HEIGHT, WIDTH) / Vector3(WIDTH, HEIGHT, WIDTH)).normalized()
