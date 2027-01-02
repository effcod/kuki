class_name HollowView
extends Node3D
## Důlek po odvaleném kameni. Zarůstá od okraje: je menší a kolem něj a potom i v něm roste tráva.

## Důlek proti kameni.
const SIZE := Vector2(2.3, 2.4)
## Jak rychle zarůstá a jak rychle se zase otevře, za vteřinu. Kdo u něj stojí, nesmí vidět skok.
const GROWS := 0.12
const OPENS := 0.6
## Kde v důlku roste tráva: jak daleko od středu, 1.0 je okraj, a kolik trsů tam je.
const RINGS: Dictionary[float, int] = {0.15: 1, 0.5: 5, 0.9: 9}
## Obrázek důlku má kolem hlíny průhledný okraj.
const SOIL := 0.85
## O jaký díl důlku se hlína od trsu stáhne, než doroste.
const SPROUTS := 0.3
const TUFT_WIDTH := Vector2(0.45, 0.7)

## Kolik z důlku zrovna zbývá, 1.0 je celý.
var left: float
var _radius: float
var _soil := MeshInstance3D.new()
## Trsy a jejich místa v plné velikosti, po druzích z Meadow.TUFTS. Zasadí se, až když je potřeba.
var _tufts: Array[MultiMesh] = []
var _full: Array[Array] = []


func _init(rock: RockData, left_now: float) -> void:
	left = left_now
	_radius = rock.radius
	position = Vector3(rock.position.x, 0, rock.position.y)
	var mesh := PlaneMesh.new()
	mesh.size = SIZE * _radius
	mesh.material = Picture.flat("scenery/hollow")
	_soil.mesh = mesh
	_soil.position.y = Picture.LIFT / 3.0
	add_child(_soil)
	_show()


## wanted je, kolik z důlku má zbývat, viz WormRocks.hole_left().
func refresh(wanted: float, delta: float) -> void:
	if is_equal_approx(wanted, left):
		return
	left = move_toward(left, wanted, delta * (OPENS if wanted > left else GROWS))
	_show()


func _show() -> void:
	_soil.visible = left > 0.0
	_soil.scale = Vector3(left, 1.0, left)
	if left < 1.0 and _tufts.is_empty():
		_plant()
	for i in _tufts.size():
		for k in _full[i].size():
			var full: Transform3D = _full[i][k]
			var away := Vector2(full.origin.x, full.origin.z).length() / _reach()
			var grown := clampf((away - left) / SPROUTS, 0.001, 1.0)
			_tufts[i].set_instance_transform(k, full.scaled_local(Vector3.ONE * grown))


## U stejného důlku rostou pokaždé stejně, i po načtení hry.
func _plant() -> void:
	var random := RandomNumberGenerator.new()
	random.seed = hash(position)
	var places: Array[PackedVector3Array] = []
	for _picture in Meadow.TUFTS:
		places.append(PackedVector3Array())
	for ring in RINGS:
		for i in RINGS[ring]:
			var angle := TAU * (i + random.randf_range(0.2, 0.8)) / RINGS[ring]
			var at := Vector2.from_angle(angle) * ring * _reach()
			var width := random.randf_range(TUFT_WIDTH.x, TUFT_WIDTH.y)
			places[random.randi() % places.size()].append(Vector3(at.x, at.y, width))
	for i in places.size():
		var tufts := Picture.crowd(self, Meadow.TUFTS[i], places[i], 0.05).multimesh
		_tufts.append(tufts)
		_full.append(range(tufts.instance_count).map(tufts.get_instance_transform))


func _reach() -> float:
	return _radius * SIZE.x / 2.0 * SOIL
