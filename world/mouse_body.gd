class_name MouseBody
extends FourLegsBody
## 3D myška: nejdřív sebou mrská v pavučině, potom cupitá po čtyřech před kuřátkem
## a nakonec žije po svém: jí žaludy, honí si ocásek a spí.
## Model a kostru vyrábí tools/build_small_animals.sh, pohyby se počítají tady.

const HANGS := 1.15
const FALL_SECONDS := 0.5
## Jak dlouho trvá jedno přičichnutí k zemi. MouseLife.SNIFFS_FOR jich má mít celý počet.
const SNIFF_SECONDS := 0.8
const SNOUT := Vector3(0, 0.4, 0.72)
const ACORN_WIDTH := 0.26
## O kolik ho při jídle drží níž než v tlamičce.
const HELD_LOWER := Vector3(0, -0.1, -0.05)
## Kolik ze žaludu na konci jídla zbývá a jak rychle ho okusuje.
const EATEN := 0.45
const NIBBLES := 26.0

## Pořadí nohou: přední a protější zadní jdou skoro spolu.
const PATTER: Dictionary[StringName, float] = {
	&"back_l": 0.0, &"front_r": 0.08, &"back_r": 0.5, &"front_l": 0.58
}
## Díl kroku, po který tlapka stojí, a jak je krok dlouhý: vteřiny, nejmíň a nejvíc metrů.
const PATTER_STANDS := 0.45
const PATTER_SECONDS := 0.2
const PATTER_STRIDE := Vector2(0.22, 0.6)
const PAW_HEIGHT := 0.05
## Stojící myška si přešlápne už kvůli maličkosti.
const SHUFFLE_AFTER := 0.045
const SHUFFLE_SECONDS := 0.1

## V pavučině visí hlavou nahoru, zády k ní a bříškem k hráči.
const HANG_TURN := -PI / 2.0 + Picture.TILT
const HANG_MIDDLE := Vector3(0, 0.36, 0.1)
const HANG_ABOVE := 0.55
## Trochu nakřivo a při mrskání se kývá.
const HANG_ASKEW := 0.3
const BEFORE_WEB := 0.3
## Bublina drží nad ušima vztyčené myšky, ať zrovna panáčkuje, nebo ne. Jinak by poskakovala.
const BUBBLE_UP := 1.5

## Na zadních: předními tlapkami si drží bříško.
const UPRIGHT: Dictionary[StringName, Vector3] = {
	&"root": Vector3(0, -0.05, 0.02),
	&"body": Vector3(-56, 0, 0),
	&"chest": Vector3(-8, 0, 0),
	&"neck": Vector3(26, 0, 0),
	&"head": Vector3(34, 0, 0),
	&"tail_1": Vector3(62, 0, 0),
	&"front_l": Vector3(-0.045, 0.36, -0.02),
	&"front_r": Vector3(0.045, 0.36, -0.02)
}
## Tlapky zvedne k tlamičce, drží v nich žalud.
const EATING: Dictionary[StringName, Vector3] = {
	&"head": Vector3(20, 0, 0),
	&"front_l": Vector3(-0.03, 0.13, 0.1),
	&"front_r": Vector3(0.03, 0.13, 0.1)
}
## Ohne se za vlastním ocáskem.
const TAIL_CHASE: Dictionary[StringName, Vector3] = {
	&"body": Vector3(0, -8, 0),
	&"chest": Vector3(0, 26, 0),
	&"neck": Vector3(0, 28, 0),
	&"head": Vector3(0, 24, -8),
	&"tail_1": Vector3(0, -34, 0),
	&"tail_2": Vector3(0, -24, 0),
	&"tail_3": Vector3(0, -18, 0)
}
const NOSE_DOWN: Dictionary[StringName, Vector3] = {
	&"root": Vector3(0, -0.02, 0),
	&"body": Vector3(6, 0, 0),
	&"chest": Vector3(10, 0, 0),
	&"neck": Vector3(24, 0, 0),
	&"head": Vector3(8, 0, 0)
}
const CURL: Dictionary[StringName, Vector3] = {
	&"root": Vector3(-0.05, -0.085, 0.04),
	&"body": Vector3(0, 16, 0),
	&"chest": Vector3(4, 40, 0),
	&"neck": Vector3(22, 34, 0),
	&"head": Vector3(6, 24, -6),
	&"ear_l": Vector3(-20, 0, 0),
	&"ear_r": Vector3(-20, 0, 0),
	&"tail_1": Vector3(24, -62, 0),
	&"tail_2": Vector3(-14, -58, 0),
	&"tail_3": Vector3(-8, -46, 0),
	&"tail_4": Vector3(0, -34, 0),
	&"tail_5": Vector3(0, -28, 0),
	&"front_l": Vector3(0.0, 0, -0.1),
	&"front_r": Vector3(0.08, 0, -0.14),
	&"back_l": Vector3(0.03, 0, 0.14),
	&"back_r": Vector3(0.05, 0, 0.12)
}
const CAUGHT: Dictionary[StringName, Vector3] = {
	&"chest": Vector3(12, 0, 0),
	&"neck": Vector3(50, 0, 0),
	&"head": Vector3(58, 0, 0),
	&"front_l": Vector3(0.17, 0.15, 0.1),
	&"front_r": Vector3(-0.17, 0.15, 0.1),
	&"back_l": Vector3(0.13, 0.11, -0.05),
	&"back_r": Vector3(-0.13, 0.11, -0.05)
}

## Jestli je ještě chycená. Nastavuje příběh mapy.
var is_caught: bool = true

var _key: Sprite3D
var _acorn: Sprite3D
var _up: float = HANGS


func _ready() -> void:
	_load_model("animals/mouse_model", 1.0)
	_turn_speed = 11.0
	_fades = {&"sleep": 0.8, &"nap": 0.8, &"cheer": 0.18, &"sniff": 0.2}
	_stand_up(Vector2(0.1, 0.16), Vector2(0.65, 0.49), Vector3(0, 0.73, 0.3))
	_key = _held(_attach(&"head"), load("res://assets/ui/key.svg") as Texture2D, 0.5, SNOUT)
	_acorn = _held(_attach(&"head"), Picture.texture("scenery/acorn"), ACORN_WIDTH, SNOUT)


func above_head() -> Vector3:
	return Picture.along() * (_up + BUBBLE_UP + HANG_ABOVE * _up / HANGS)


func _animate(blend: float) -> void:
	_up = move_toward(_up, HANGS if is_caught else 0.0, _delta * HANGS / FALL_SECONDS)
	super(blend)
	_key.visible = _carrying == &"key"
	_acorn.visible = _carrying == &"acorn"
	var eaten := smoothstep(0.6, MouseLife.EATS_FOR, _since) if _action == &"eat" else 0.0
	_acorn.scale = Vector3.ONE * lerpf(1.0, EATEN, eaten)
	var held := SNOUT + (HELD_LOWER * _share if _action == &"eat" else Vector3.ZERO)
	_acorn.position = _rest(&"head").affine_inverse() * held
	_shadow.visible = _up < 0.2
	_draw_after(Meadow.AFTER_WEB if _up > 0.0 else 0.0)


func _lies() -> bool:
	return is_caught or _up > 0.0 or _sleeps()


func _sleeps() -> bool:
	return _action in [&"sleep", &"nap"]


func _share_of_sleep() -> float:
	return _share if _sleeps() else 0.0


func _wanted_lids(t: float) -> Vector2:
	return Vector2.ONE if _sleeps() else super(t)


func _wanted(t: float) -> Dictionary[StringName, Vector3]:
	if is_caught or _up > 0.0:
		return _struggle(t)
	var pose: Dictionary[StringName, Vector3] = {}
	match _action:
		&"cheer":
			pose = _cheer(t)
		&"sniff":
			pose = _sniff(t)
		&"eat":
			pose = _eat(t)
		&"play":
			pose = _play(t)
		&"sleep", &"nap":
			pose = _to_near(CURL)
		&"walk":
			# Prázdná póza by znamenala, že se teprve objevila.
			pose = {&"root": Vector3.ZERO}
		_:
			pose = _wait(t)
	return pose


func _cheer(t: float) -> Dictionary[StringName, Vector3]:
	var jump := absf(sin(t * 7.5))
	var wave := Vector3(0, 0.07 * sin(t * 15.0), 0.03)
	return _plus(
		UPRIGHT,
		{
			&"hop": Vector3(0, 0.17 * jump, 0),
			&"root": Vector3(0, -0.03 * (1.0 - jump), 0),
			&"head": Vector3(-10, 0, 8.0 * sin(t * 7.5)),
			&"front_l": wave + Vector3(0.05, 0.05, 0),
			&"front_r": Vector3(-0.05, 0.05, 0.03) - wave * Vector3(0, 1, 0)
		}
	)


func _sniff(t: float) -> Dictionary[StringName, Vector3]:
	var down := pow(sin(PI * fmod(t, SNIFF_SECONDS) / SNIFF_SECONDS), 0.6)
	var pose: Dictionary[StringName, Vector3] = {}
	for part in NOSE_DOWN:
		pose[part] = NOSE_DOWN[part] * down
	var search := 12.0 * sin(t * TAU / (2.0 * SNIFF_SECONDS))
	return _plus(pose, {&"neck": Vector3(0, search, 0), &"head": _nose(t) * down})


## Sedí, drží žalud v tlapkách a rychle ho okusuje.
func _eat(t: float) -> Dictionary[StringName, Vector3]:
	var bites := sin(t * NIBBLES) * smoothstep(-0.4, 0.1, sin(t * 2.6))
	var nibble: Dictionary[StringName, Vector3] = {
		&"head": Vector3(2.4 * bites, 5.0 * sin(t * 1.3), 0),
		&"front_l": Vector3(0, 0.008 * bites, 0),
		&"front_r": Vector3(0, 0.008 * bites, 0)
	}
	return _plus(_plus(UPRIGHT, EATING), nibble)


## Chvíli panáčkuje a větří, chvíli čeká na všech čtyřech.
func _wait(t: float) -> Dictionary[StringName, Vector3]:
	var turn := fmod(t, 4.2)
	var rises := smoothstep(0.35, 0.75, turn) * (1.0 - smoothstep(2.9, 3.3, turn))
	var stands: Dictionary[StringName, Vector3] = {}
	if _going <= 0.0:
		for part in UPRIGHT:
			stands[part] = UPRIGHT[part] * rises
	var flick := 22.0 * maxf(0.0, sin(t * 2.1)) ** 12.0
	return _plus(
		stands,
		{
			&"head": _nose(t) * 0.7 + Vector3(0, 14.0 * sin(t * 1.1) * rises, 0),
			&"ear_l": Vector3(-flick, 0, 0),
			&"ear_r": Vector3(-22.0 * maxf(0.0, sin(t * 1.7 + 2.0)) ** 12.0, 0, 0)
		}
	)


## Honí si ocásek dokola, a když se jí zamotá hlava, posadí se a kývá se.
func _play(t: float) -> Dictionary[StringName, Vector3]:
	if t < MouseLife.PLAYS_FOR - MouseLife.DIZZY_FOR:
		var hop := Vector3(0, 0.09 * absf(sin(t * 9.0)), 0)
		return _plus(TAIL_CHASE, {&"hop": hop})
	var sways := 11.0 * sin(t * 5.0)
	return _plus(
		UPRIGHT, {&"body": Vector3(0, 0, 0.4 * sways), &"head": Vector3(-6, 0.6 * sways, sways)}
	)


## Rychlé čenichání, mezi nádechy se nosík na chvilku zastaví.
static func _nose(t: float) -> Vector3:
	return Vector3(2.6 * sin(t * 32.0) * smoothstep(-0.3, 0.4, sin(t * 4.0)), 0, 0)


## Chvíli sebou mrská, chvíli jen visí a oddechuje.
func _struggle(t: float) -> Dictionary[StringName, Vector3]:
	var fights := maxf(0.0, sin(t * 1.7))
	var kick := func(shift: float) -> Vector3:
		return Vector3(0, 0.05 * sin(t * 13.0 + shift), 0.08 * cos(t * 13.0 + shift)) * fights
	return _plus(
		CAUGHT,
		{
			&"body": Vector3(0, 9.0 * sin(t * 9.0) * fights, 0),
			&"chest": Vector3(0, -12.0 * sin(t * 9.0) * fights, 0),
			&"head": Vector3(3.0 * sin(t * 2.4), 0, 10.0 * sin(t * 9.0) * fights),
			&"tail_1": Vector3(0, 14.0 * sin(t * 6.0) * fights, 0),
			&"front_l": kick.call(0.0),
			&"front_r": kick.call(2.4),
			&"back_l": kick.call(3.6),
			&"back_r": kick.call(1.2)
		}
	)


## Při cupitání se tělo skoro nehoupe, jen se vlní do stran.
func _step_pose() -> Dictionary[StringName, Vector3]:
	var turn := _phase * TAU
	return {
		&"root": Vector3(0, -0.025 + 0.008 * cos(turn * 2.0), 0),
		&"body": Vector3(1.2 * sin(turn * 2.0), 4.0 * sin(turn), 1.5 * sin(turn)),
		&"chest": Vector3(-1.0 * sin(turn * 2.0), -7.0 * sin(turn), -1.5 * sin(turn)),
		&"neck": Vector3(6, 2.0 * sin(turn), 0),
		&"head": Vector3(-4.0 + 1.5 * sin(turn * 2.0 + 0.8), 1.5 * sin(turn), 0),
		&"ear_l": Vector3(-16, 0, 0),
		&"ear_r": Vector3(-16, 0, 0)
	}


func _bend_body() -> void:
	super()
	for joint: int in [3, 4]:
		var part := StringName("tail_%d" % (joint + 1))
		var wave := _tail_wave(joint, _since) * (1.0 - _share_of_sleep())
		_bend(part, (_part(part) + wave) * DEGREE)
	# Cíp šátku povlává.
	var flies := lerpf(3.0 * sin(_since * 1.7), 16.0 + 14.0 * sin(_phase * TAU * 2.0), _going)
	_bend(&"scarf", Vector3(flies, 0, 0.5 * flies) * DEGREE)


## Ocásek se vlní do stran, od kořene ke špičce čím dál víc.
func _tail_wave(joint: int, t: float) -> Vector3:
	var more := 1.0 + 0.45 * joint
	var stands := Vector3(-2.0 * joint, 5.0 * more * sin(t * 1.9 - joint * 0.8), 0)
	var walks := Vector3(-3.0, 7.0 * more * sin(_phase * TAU - joint * 0.95), 0)
	return stands.lerp(walks, _going)


## Rychlé drobné krůčky. Běžná chůze čtyřnohých zvířat počítá s delšíma nohama.
func _walk_leg(leg: Leg, to: Vector3, _stride: float, _stands: float, _ahead: float) -> void:
	var stride := _patter_stride()
	var stance := stride * PATTER_STANDS
	var phase := fposmod(_phase + PATTER[leg.name], 1.0)
	var late := (to - leg.at).dot(_way)
	if not leg.is_lifted:
		var is_late := late > stance * 0.7 or to.distance_to(leg.at) > stance * 1.2
		if not (phase > PATTER_STANDS and phase < 0.85) and not is_late:
			var tip := 0.45 * smoothstep(0.0, 0.6, late / leg.length)
			leg.tip = lerpf(leg.tip, tip, 1.0 - exp(-30.0 * _delta))
			return
		leg.lift(maxf(0.25, 1.0 - phase))
	leg.swing(_speed * _delta / stride / leg.air, to + _way * stance * 0.5, _yaw, PAW_HEIGHT, 0.7)


func _patter_stride() -> float:
	return clampf(_speed * PATTER_SECONDS, PATTER_STRIDE.x, PATTER_STRIDE.y)


func _place_paws(moved: Vector3, is_moved: bool) -> void:
	var before := _phase
	super(moved, is_moved)
	if not is_moved:
		_phase = fposmod(before + moved.length() / _patter_stride(), 1.0)


func _stand_leg(leg: Leg, to: Vector3) -> void:
	if not leg.is_lifted:
		var is_off := to.distance_to(leg.at) > SHUFFLE_AFTER
		is_off = is_off or absf(angle_difference(leg.yaw, _yaw)) > STEP_AFTER_TURN
		var lifted := _legs.filter(func(other: Leg) -> bool: return other.is_lifted).size()
		leg.tip = lerpf(leg.tip, 0.0, 1.0 - exp(-18.0 * _delta))
		leg.at.y = move_toward(leg.at.y, 0.0, _delta)
		if not is_off or lifted >= 2:
			return
		leg.lift()
	leg.swing(_delta / SHUFFLE_SECONDS, to, _yaw, PAW_HEIGHT * 0.7, 0.3)


func _breathe(t: float) -> void:
	var height := 0.016 * sin(t * 1.9) if _sleeps() else 0.005 * sin(t * 9.0)
	_fill_flank(Vector3(0, 0.31, -0.14), 0.32, height)


## Stín je pod tlapkami, na kterých zrovna stojí.
func _shade() -> void:
	super()
	var middle := Vector3.ZERO
	var most := 0.001
	for leg in _legs:
		var place := leg.sole()
		var share := 1.0 - smoothstep(0.05, 0.25, place.y)
		middle += (place + Vector3(0, 0, 0.06)) * share
		most += share
	middle /= most
	_shadow.position = Vector3(middle.x, 0, middle.z).rotated(Vector3.UP, _yaw)
	_shadow.scale *= 0.44


func _look_out() -> void:
	_hang()
	super()


## Zvedne ji do pavučiny a natočí. Když padá, vrací se do obyčejného postoje.
func _hang() -> void:
	var share := smoothstep(0.0, 1.0, _up / HANGS)
	_tilted.basis = Basis(Vector3.RIGHT, Vector3(0, 1, -LEAN_BACK * (1.0 - share)), Vector3.BACK)
	var turn := Basis(Vector3.RIGHT, HANG_TURN * share)
	turn *= Basis(Vector3.UP, lerp_angle(_yaw, HANG_ASKEW, share))
	_model.basis = turn
	var middle := Picture.along() * (_up + HANG_ABOVE) + Picture.toward() * BEFORE_WEB
	_model.position = (middle - turn * HANG_MIDDLE) * share
