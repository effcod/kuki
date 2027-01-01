class_name FoodView
extends Node3D
## Trsy trávy, ve kterých žijí žížalky. Jsou větší a světlejší než tráva kolem, vrtí se a žížalka
## z nich vykukuje. Rozhrabaný trs se rozestoupí, vyjedený zůstane polehlý, dokud nová nedoroste.
## Kmeny a pařezy kreslí LogView.

const WORM_WIDTH := 1.5
## Kde je v obrázku samotná žížalka bez hlíny, která by přes trávu prosvítala.
const WORM_ONLY := Rect2(0.3, 0.0, 0.45, 0.56)
## Stébla pravé půlky trsu: místo a šířka. Levá je zrcadlová.
const BLADES: Array[Vector3] = [
	Vector3(0.12, -0.16, 0.95),
	Vector3(0.4, -0.1, 0.85),
	Vector3(0.22, 0.12, 0.46),
	Vector3(0.5, 0.08, 0.55),
]
## Zlatější než okolní tráva, ať trs není k přehlédnutí, i když se zrovna nevrtí.
const FRONT := Color(1.5, 1.3, 0.6)
const BACK := Color(1.15, 1.05, 0.55)
## O kolik se půlky trsu rozestoupí za jedno hrábnutí a jak leží, když je vyjedený.
const PARTS := 0.3
const LIES := 1.15
const EATEN_SIZE := 0.55
const WIGGLE_SECONDS := 2.4
const SHAKES := 5.0
const SHAKE := 0.2
const MOVES := 7.0

var _spots: Array[FoodSpot]
var _tufts: Array[Node3D] = []
## Levá a pravá půlka každého trsu.
var _lefts: Array[Node3D] = []
var _rights: Array[Node3D] = []
var _worms: Array[Sprite3D] = []
## Jak dlouho se který trs ještě bude vrtět.
var _wiggles: Array[float] = []


func _init(spots: Array[FoodSpot]) -> void:
	_spots = spots.filter(func(spot: FoodSpot) -> bool: return not spot.is_log)


func _ready() -> void:
	for spot in _spots:
		var tuft := Node3D.new()
		tuft.position = Vector3(spot.position.x, 0, spot.position.y)
		add_child(tuft)
		for _i in 2:
			Picture.shadow(tuft, 1.0, Vector2(0, 0.05))
		var halves: Array[Node3D] = [Node3D.new(), Node3D.new()]
		for side in 2:
			var half := halves[side]
			tuft.add_child(half)
			var out := side * 2.0 - 1.0
			for blade in BLADES:
				var at := Vector2(blade.x * out, blade.y)
				var grass := Picture.stand(half, "plants/meadow_grass", at, blade.z, 0.08)
				grass.modulate = BACK if blade.y < 0.0 else FRONT
				grass.flip_h = side == 1
		_lefts.append(halves[0])
		_rights.append(halves[1])
		_worms.append(worm(tuft, Vector2(0, 0.02), WORM_WIDTH))
		_tufts.append(tuft)
		_wiggles.append(0.0)


func refresh(delta: float) -> void:
	for i in _spots.size():
		_wiggles[i] = maxf(0.0, _wiggles[i] - delta)
		_pose(i, minf(1.0, delta * MOVES))


func react(event: WorldEvent) -> void:
	for i in _spots.size():
		if event.kind == &"tuft_wiggled" and _spots[i].position == event.position:
			_wiggles[i] = WIGGLE_SECONDS


func _pose(index: int, share: float) -> void:
	var spot := _spots[index]
	var tuft := _tufts[index]
	var t := 1.0 - _wiggles[index] / WIGGLE_SECONDS
	var shake := sin(t * SHAKES * TAU) * (1.0 - t) * SHAKE
	var size := EATEN_SIZE if spot.is_eaten else 1.0
	tuft.scale = tuft.scale.lerp(Vector3.ONE * size, share)
	var lean := LIES if spot.is_eaten else PARTS * spot.digs
	var left := _lefts[index]
	var right := _rights[index]
	left.rotation.z = lerpf(left.rotation.z, lean + shake, share * 2.0)
	right.rotation.z = lerpf(right.rotation.z, -lean + shake, share * 2.0)
	peek(_worms[index], spot, t)


## Schovaná žížalka bez hlíny kolem.
static func worm(parent: Node3D, at: Vector2, width: float) -> Sprite3D:
	var body := Picture.stand(parent, "animals/worm", at, width, 0.0)
	var size := body.texture.get_size()
	body.region_enabled = true
	body.region_rect = Rect2(WORM_ONLY.position * size, WORM_ONLY.size * size)
	body.offset.x = -body.region_rect.size.x / 2.0
	body.hide()
	return body


## Žížalka vykoukne, rozhlédne se a schová se, t je od 0.0 do 1.0.
static func peek(body: Sprite3D, spot: FoodSpot, t: float) -> void:
	var out := sin(PI * minf(1.0, t)) if not spot.is_eaten else 0.0
	body.visible = out > 0.03
	body.texture = Picture.texture("animals/rainbow_worm" if spot.is_rainbow else "animals/worm")
	body.scale.y = clampf(out * 2.2, 0.05, 1.0)
	body.rotation.z = 0.12 * sin(t * 3.0 * TAU)
