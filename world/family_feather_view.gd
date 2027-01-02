class_name FamilyFeatherView
extends Node3D
## Mámino pírko ve světě: na louce vyletí z trávy ke kuřátku a poblíž někoho z rodiny se vznáší
## vedle něj, chvěje se a svítí. Jinak ho má kuřátko jen mezi věcmi.

const WIDTH := 0.36
## Kde se vznáší: kousek vedle kuřátka a výš, pod bublinou nad hlavou, a o kolik blíž ke kameře.
const ASIDE := 0.95
const UP := 0.95
const IN_FRONT := 0.5
## Z levé strany ho vyžene jen druhé kuřátko nebo jeho roští takhle blízko. Směr tím neukazuje.
const CROWDED := Vector2(2.0, 1.3)
const SWINGS := 0.06
const FOLLOWS := 7.0
const APPEARS := 2.5
## Náklon a o kolik radiánů a jak rychle se chvěje daleko (x) a úplně blízko (y).
const LEANS := 0.2
const TREMBLES := Vector2(0.06, 0.3)
const TREMBLES_FAST := Vector2(5.0, 19.0)
const GLOW := Color(1.0, 0.66, 0.22)
const GLOWS := Vector2(0.25, 1.0)
const GLOW_SIZE := Vector2(0.9, 1.7)
## Let z trávy ke kuřátku.
const FLIES := 1.3
const FLIES_UP := 0.75
## Celou cestu letí před trávou i před kuřátkem a skončí mu u bříška, ať na něj nesahá bublina.
const FLIES_IN_FRONT := 1.3
const LANDS_UP := 0.35
const FLIES_TURNS := 7.0

## Kuřátko je schované v křoví, pírko si vzalo s sebou.
var is_tucked: bool = false
## Jak silně cítí rodinu a o kolik radiánů se právě vychýlilo. Stejně se kývá i ikona.
var pull: float = 0.0
var sway: float = 0.0
var _feather: Sprite3D
var _glow: MeshInstance3D
var _light: StandardMaterial3D
var _shown: float = 0.0
var _seconds: float = 0.0
var _beat: float = 0.0
var _flight: float = FLIES
var _from: Vector3
var _side: float = -1.0


func _ready() -> void:
	_feather = Picture.carried(self, Picture.texture("scenery/family_feather"), WIDTH)
	_feather.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	_glow = Picture.dot(self, 1.0, GLOW, true)
	_glow.position = -0.2 * Picture.toward()
	_glow.rotation.x = Picture.TILT
	_light = (_glow.mesh as QuadMesh).material as StandardMaterial3D
	# Kdyby louku jen zesvětlilo, bylo by žluté jako u bílého pírka.
	_light.blend_mode = BaseMaterial3D.BLEND_MODE_MIX
	visible = false


## Vyletí z místa na zemi ke kuřátku.
func fly_from(at: Vector2) -> void:
	_from = Vector3(at.x, 0.3, at.y)
	_flight = 0.0


func is_flying() -> bool:
	return _flight < FLIES


## felt je FamilyFeather.pull(), beside je místo, kde stojí kuřátko, a taken, kde je obsazeno.
func refresh(felt: float, beside: Vector3, taken: Vector3, delta: float) -> void:
	pull = felt
	_seconds += delta
	_beat += delta * lerpf(TREMBLES_FAST.x, TREMBLES_FAST.y, pull)
	sway = lerpf(TREMBLES.x, TREMBLES.y, pull) * sin(_beat) if pull > 0.0 else 0.0
	if is_flying():
		_fly(beside, delta)
		return
	var was_hidden := _shown <= 0.0
	_shown = move_toward(_shown, 1.0 if pull > 0.0 and not is_tucked else 0.0, delta * APPEARS)
	visible = _shown > 0.0
	_make_way(taken - beside)
	var wanted := beside + Vector3(ASIDE * _side, 0, 0) + Picture.toward() * IN_FRONT
	wanted += Picture.along() * (UP + SWINGS * sin(_seconds * 1.9))
	position = wanted if was_hidden else position.lerp(wanted, minf(1.0, delta * FOLLOWS))
	_turn(-LEANS * _side + sway)
	_feather.scale = Vector3.ONE * smoothstep(0.0, 1.0, _shown)
	_shine(_shown * lerpf(GLOWS.x, GLOWS.y, pull), lerpf(GLOW_SIZE.x, GLOW_SIZE.y, pull))


## Přeletí na druhou stranu, jen když má místo obsazené.
func _make_way(gap: Vector3) -> void:
	var is_close := absf(gap.x) < CROWDED.x and absf(gap.z) < CROWDED.y
	if is_close and gap.x * _side > 0.3:
		_side = -_side
	elif not is_close:
		_side = -1.0


func _fly(to: Vector3, delta: float) -> void:
	_flight += delta
	var share := smoothstep(0.0, 1.0, _flight / FLIES)
	position = (
		_from.lerp(to + Picture.along() * LANDS_UP, share) + Picture.toward() * FLIES_IN_FRONT
	)
	position += Picture.along() * FLIES_UP * sin(share * PI)
	_turn(0.5 * sin(_flight * FLIES_TURNS))
	_feather.scale = Vector3.ONE
	_shine(0.5, GLOW_SIZE.x)
	visible = is_flying()


func _turn(angle: float) -> void:
	_feather.basis = Basis.from_euler(Vector3(Picture.TILT, 0, 0)) * Basis(Vector3.BACK, angle)


func _shine(strength: float, wide: float) -> void:
	_glow.scale = Vector3.ONE * wide
	_light.albedo_color.a = strength
