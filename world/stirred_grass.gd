class_name StirredGrass
extends Node3D
## Pár trsů, které se zavřou za broučkem, když před kuřátkem zaleze. Chvíli se vlní, aby bylo
## vidět, kam zmizel, a zase zajdou. Vypadají jako tráva kolem, ta ale všude neroste.

const PICTURE := "plants/tuft"
## Kde trsy stojí kolem broučka a jak jsou široké.
const TUFTS: Array[Vector3] = [
	Vector3(-0.38, -0.16, 1.15),
	Vector3(0.36, -0.12, -1.25),
	Vector3(-0.1, 0.18, 1.4),
	Vector3(0.46, 0.26, 1.0),
]
const SECONDS := 3.0
const GROWS_FOR := 0.12
const LEAVES_FOR := 0.5
## Jak moc a jak rychle se kývou.
const SWAYS := 0.8
const SPEED := 17.0
## O kolik jsou světlejší než tráva kolem, jinak by v ní zanikly.
const LIGHT := 1.15


## Postaví se předem, při prvním broučkovi by se hra zasekla.
func build() -> void:
	visible = false
	var tufts := Picture.crowd(self, PICTURE, PackedVector3Array(TUFTS), 0.1)
	tufts.sorting_offset = Meadow.DRAW_GAP
	var mesh: QuadMesh = tufts.multimesh.mesh
	(mesh.material as ShaderMaterial).set_shader_parameter("light", LIGHT)


func stir(at: Vector2) -> void:
	position = Vector3(at.x, 0, at.y)
	_sway(0.0)
	visible = true
	var tween := create_tween()
	tween.tween_method(_sway, 0.0, SECONDS, SECONDS)
	tween.tween_callback(hide)


func _sway(since: float) -> void:
	var left := SECONDS - since
	var grown := clampf(minf(since / GROWS_FOR, left / LEAVES_FOR), 0.01, 1.0)
	var lean := SWAYS * sin(since * SPEED) * pow(left / SECONDS, 2.0)
	basis = Basis(Vector3.RIGHT, Vector3(lean, grown, 0), Vector3.BACK)
