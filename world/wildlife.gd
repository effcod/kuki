class_name Wildlife
extends Node3D
## Drobný život na mapě: malí motýlci, kteří pořád poletují, a pyl ve vzduchu. Je jen na okrasu.
## Větší motýl, který vyletí z květin, je MeadowButterfly. Tihle kuřátku uhýbají, u něj létá sám.

const BUTTERFLIES := 6
const COLORS: Array[Color] = [Color("ffd45e"), Color("fff4e2"), Color("8fc6ff"), Color("ff9fb8")]
const PIXEL := 0.0021
const SEEDS := 46
const SEED_COLOR := Color(1.0, 0.98, 0.82, 0.6)
const SEED_SIZE := 0.055
const SEED_SECONDS := 9.0
## Jak daleko od kuřátka se motýlci drží a jak rychle uhýbají.
const SHY := 2.4
const DODGES := 1.5
## Za jak dlouho se motýlci ve tmě schovají nebo zase vyletí.
const HIDES := 2.0

var _half_size: Vector2
var _time: float = 0.0
## Jak moc jsou motýlci venku, 0.0 až 1.0. Než mapa začne, záporné.
var _awake: float = -1.0
var _butterflies: Array[Node3D] = []
var _wings: Array[Sprite3D] = []
## O kolik který motýlek zrovna uhnul.
var _aside := PackedVector2Array()
var _seeds := CPUParticles3D.new()


func _init(half_size: Vector2) -> void:
	_half_size = half_size
	_aside.resize(BUTTERFLIES)
	for i in BUTTERFLIES:
		var butterfly := Node3D.new()
		add_child(butterfly)
		_butterflies.append(butterfly)
		for side: float in [-1.0, 1.0]:
			_add_wing(butterfly, side, COLORS[i % COLORS.size()])
	_blow_seeds()


## darkness je tma i přítmí lesa, motýlci v ní spí.
func refresh(delta: float, chick: Vector2, darkness: float) -> void:
	_time += delta
	_seeds.speed_scale = 1.0 if delta > 0.0 else 0.0
	var wanted := 0.0 if darkness > MeadowButterfly.SLEEPS_FROM else 1.0
	_awake = wanted if _awake < 0.0 else move_toward(_awake, wanted, delta / HIDES)
	for i in _butterflies.size():
		_butterflies[i].visible = _awake > 0.0
		if _awake > 0.0:
			_fly(i, delta, chick)


func _fly(i: int, delta: float, chick: Vector2) -> void:
	var t := _time * 0.22 + i * 7.3
	var home := Vector2(sin(i * 2.4), cos(i * 3.7)) * _half_size * 0.55
	var at := home + Vector2(sin(t) * 2.6 + sin(t * 2.7) * 0.8, cos(t * 1.3) * 1.7)
	var away := Vector2.ZERO
	if at.distance_to(chick) < SHY:
		away = chick.direction_to(at) * (SHY - at.distance_to(chick))
	_aside[i] = _aside[i].lerp(away, minf(1.0, delta * DODGES))
	at += _aside[i]
	var high := 0.75 + 0.35 * sin(t * 3.1) + 0.06 * sin(_time * 9.0 + i)
	_butterflies[i].position = Vector3(at.x, high, at.y)
	_butterflies[i].rotation = Vector3(-0.9, 0, sin(t * 2.0) * 0.7)
	_butterflies[i].scale = Vector3.ONE * _awake
	var flap := 0.95 * absf(sin(_time * 8.0 + i * 1.9))
	_wings[2 * i].rotation.y = flap
	_wings[2 * i + 1].rotation.y = -flap


func _add_wing(butterfly: Node3D, side: float, color: Color) -> void:
	var wing := Sprite3D.new()
	wing.texture = Picture.texture("animals/butterfly_wing")
	wing.pixel_size = PIXEL
	wing.centered = false
	wing.offset = Vector2(0, -75)
	wing.modulate = color
	# Píše do hloubky, jinak by motýlka přemalovala rostlina, která je za ním.
	wing.alpha_cut = SpriteBase3D.ALPHA_CUT_OPAQUE_PREPASS
	wing.scale.x = side
	butterfly.add_child(wing)
	_wings.append(wing)


func _blow_seeds() -> void:
	_seeds.amount = SEEDS
	_seeds.lifetime = SEED_SECONDS
	_seeds.preprocess = SEED_SECONDS
	_seeds.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_seeds.emission_box_extents = Vector3(_half_size.x, 1.2, _half_size.y)
	_seeds.position.y = 1.6
	_seeds.direction = Vector3(1, 0.15, 0.2)
	_seeds.initial_velocity_min = 0.15
	_seeds.initial_velocity_max = 0.45
	_seeds.gravity = Vector3.ZERO
	var one := Picture.dot(self, SEED_SIZE, SEED_COLOR)
	_seeds.mesh = one.mesh
	one.free()
	add_child(_seeds)
