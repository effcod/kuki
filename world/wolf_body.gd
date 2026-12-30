class_name WolfBody
extends FourLegsBody
## 3D vlk: v pasti, jako pomocník i u domečku v pelíšku.
## Model a kostru vyrábí tools/build_four_legs_model.sh, pohyby se počítají tady.

const SNOUT := Vector3(0, 1.27, 1.36)
## Kousnutí: kdy zuby klapnou.
const BITES_AT := 0.24
## Kdy při předávání pustí věc z tlamy.
const GIVES_AT := 0.7
## Jak dlouho v pasti zvedá hlavu, když zakňučí.
const WHINE_SECONDS := 1.4
const OVER_SHOULDER := 1.9

const LIE: Dictionary[StringName, Vector3] = {
	&"root": Vector3(0, -0.52, 0),
	&"body": Vector3(-3, 0, 0),
	&"chest": Vector3(1, 0, 0),
	&"tail_1": Vector3(36, 0, 0),
	&"tail_2": Vector3(8, 0, 0),
	&"front_l": Vector3(0.02, 0, 0.5),
	&"front_r": Vector3(-0.02, 0, 0.5),
	&"back_l": Vector3(0.08, 0, 0.4),
	&"back_r": Vector3(-0.08, 0, 0.4)
}
const CURL: Dictionary[StringName, Vector3] = {
	&"root": Vector3(-0.1, -0.55, 0.1),
	&"body": Vector3(0, 12, 0),
	&"chest": Vector3(2, 34, 0),
	&"neck": Vector3(32, 34, 0),
	&"head": Vector3(-6, 26, -6),
	&"ear_l": Vector3(-12, 0, 0),
	&"ear_r": Vector3(-12, 0, 0),
	&"tail_1": Vector3(34, -64, 0),
	&"tail_2": Vector3(16, -74, 0),
	&"tail_3": Vector3(0, -66, 0),
	&"front_l": Vector3(0.0, 0, -0.3),
	&"front_r": Vector3(0.25, 0, -0.55),
	&"back_l": Vector3(0.12, 0, 0.75),
	&"back_r": Vector3(0.36, 0, 0.62)
}
const SIT: Dictionary[StringName, Vector3] = {
	&"root": Vector3(0, -0.52, -0.1),
	&"body": Vector3(-34, 0, 0),
	&"chest": Vector3(-2, 0, 0),
	&"neck": Vector3(16, 0, 0),
	&"head": Vector3(20, 0, 0),
	&"tail_1": Vector3(56, 0, 0),
	&"tail_2": Vector3(6, 0, 0),
	&"tail_3": Vector3(-8, 0, 0),
	&"front_l": Vector3(0, 0, -0.1),
	&"front_r": Vector3(0, 0, -0.1),
	&"back_l": Vector3(0.12, 0, 0.42),
	&"back_r": Vector3(-0.12, 0, 0.42)
}
## Přikrčený, krk nízko, uši dozadu a hřbet nahrbený. Čumák zvedá, jinak by shora nebylo vidět zuby.
const SNARL: Dictionary[StringName, Vector3] = {
	&"root": Vector3(0, -0.12, -0.12),
	&"body": Vector3(9, 0, 0),
	&"chest": Vector3(6, 0, 0),
	&"neck": Vector3(26, 0, 0),
	&"head": Vector3(-32, 0, 0),
	&"ear_l": Vector3(-42, 0, 0),
	&"ear_r": Vector3(-42, 0, 0),
	&"tail_1": Vector3(42, 0, 0),
	&"tail_2": Vector3(14, 0, 0),
	&"front_l": Vector3(0.08, 0, 0.12),
	&"front_r": Vector3(-0.08, 0, 0.12),
	&"back_l": Vector3(0.05, 0, -0.05),
	&"back_r": Vector3(-0.05, 0, -0.05)
}
const HEAD_DOWN: Dictionary[StringName, Vector3] = {
	&"root": Vector3(0, -0.12, 0),
	&"body": Vector3(9, 0, 0),
	&"chest": Vector3(12, 0, 0),
	&"neck": Vector3(54, 0, 0),
	&"head": Vector3(-12, 0, 0),
	&"front_l": Vector3(0.04, 0, 0.12),
	&"front_r": Vector3(-0.04, 0, -0.08)
}

## Je chycený v pasti. Tlapka v ní zůstane, ať dělá cokoli. Nastavuje příběh mapy.
var is_trapped: bool = false

## Jak dlouho už kňučí. Začíná s každým whine(), ať zvuk a pohyb sedí.
var _whining: float = WHINE_SECONDS
var _whistle: Sprite3D
var _fish: Sprite3D


func _ready() -> void:
	_load_model("animals/wolf_model", 1.0)
	_step_time = Vector2(0.75, 0.43)
	_step_height = Vector2(0.13, 0.12)
	_stand_up(Vector2(0.13, 0.22), Vector2(1.625, 1.42), Vector3(0, 1.98, 0.75))
	_add_face("animals/wolf_model_growl", [&"growl", &"bite", &"hold"])
	_fades = {
		&"bite": 0.12, &"growl": 0.3, &"sleep": 0.9, &"trapped": 0.6, &"cheer": 0.25, &"run": 0.22
	}
	var head := _attach(&"head")
	_whistle = _held(head, load("res://assets/ui/whistle.svg") as Texture2D, 0.5, SNOUT)
	_fish = _held(head, Picture.texture("scenery/fish"), 0.95, SNOUT + Vector3(0, -0.08, 0))


## V pasti zvedne hlavu a zakňučí.
func whine() -> void:
	_whining = 0.0


## Kde je v zemi past, posun od vlka. Dokud je chycený, místo se nemění.
func trap_place() -> Vector3:
	return paw(_trapped_leg())


## Kde má čumák a co drží v tlamě, posun od vlka.
func snout() -> Vector3:
	return on_head(SNOUT)


func _animate(blend: float) -> void:
	_whining = minf(WHINE_SECONDS, _whining + _delta)
	super(blend)
	_whistle.visible = _carrying == &"whistle"
	_fish.visible = _carrying == &"fish"


func _trapped_leg() -> StringName:
	return &"front_l" if _near > 0.0 else &"front_r"


func _lies() -> bool:
	return (
		_action in [&"trapped", &"sleep", &"peek_awake", &"doze", &"nosy"]
		or (is_trapped and _action in [&"calm", &"eat", &"idle", &"sniff"])
	)


## V pasti se tělem neotočí. Na toho, kdo k němu jde ze strany nebo zezadu, se vrčí přes rameno.
func _neck_turn() -> float:
	return OVER_SHOULDER if is_trapped and _action in [&"growl", &"bite"] else super()


func _is_held() -> bool:
	return is_trapped or super()


func _holds(leg: Leg) -> bool:
	return is_trapped and leg.name == _trapped_leg()


func _wanted_lids(t: float) -> Vector2:
	match _action:
		&"trapped":
			return super(t).max(Vector2.ONE * (0.3 + 0.3 * _whine_up()))
		&"sleep":
			return Vector2.ONE
		&"cheer", &"eat":
			return Vector2.ONE * (1.0 if sin(t * 2.6) > 0.3 else 0.0)
		&"doze":
			return Vector2.ONE
		&"peek_awake", &"nosy":
			return Vector2.ONE * (1.0 - smoothstep(0.1, 0.3, t))
	return super(t)


## Jak moc zrovna zvedá hlavu a mhouří oči bolestí, 0.0 až 1.0.
func _whine_up() -> float:
	return smoothstep(0.0, 0.25, _whining) * (1.0 - smoothstep(0.9, WHINE_SECONDS, _whining))


func _wanted(t: float) -> Dictionary[StringName, Vector3]:
	var pose: Dictionary[StringName, Vector3] = {}
	match _action:
		&"trapped":
			# Koutek pusy je nakreslený nahoru. Hlavu proto drží skloněnou, jinak by se usmíval.
			var up := _whine_up()
			pose = _plus(
				LIE,
				{
					&"neck": Vector3(36.0 - 20.0 * up, 6.0 * sin(t * 0.7), 0),
					&"head": Vector3(10.0 + 6.0 * up + 1.5 * sin(t * 2.0), 0, -18.0 * up * _near),
					&"ear_l": Vector3(-46.0 - 20.0 * up, 0, -20.0),
					&"ear_r": Vector3(-46.0 - 20.0 * up, 0, 20.0),
					&"tail_1": Vector3(0, 4.0 * sin(t * 1.4), 0)
				}
			)
		&"growl":
			pose = _plus(
				SNARL,
				{
					&"head": Vector3(1.2 * sin(t * 34.0), 1.0 * sin(t * 27.0), 0),
					&"root": Vector3(0, 0.012 * sin(t * 5.0), 0.03 * sin(t * 2.2))
				}
			)
		&"bite":
			# Napřáhne se dozadu, vyrazí, cvakne a stáhne se.
			var back := (
				sin(clampf(t / 0.14, 0.0, 1.0) * PI * 0.5) * (1.0 - smoothstep(0.14, 0.22, t))
			)
			var snap := smoothstep(0.13, BITES_AT, t) * (1.0 - smoothstep(0.32, 0.7, t))
			# Přes rameno tak daleko nevyrazí, tlapka by se vyvlékla z pasti.
			var lunge := lerpf(0.34, 0.04, smoothstep(NECK_TURN, OVER_SHOULDER, absf(_look)))
			pose = _plus(
				SNARL,
				{
					&"root":
					Vector3(0, 0.04 * snap, -0.12 * back + lunge * snap).rotated(Vector3.UP, _look),
					&"neck": Vector3(-14.0 * back - 6.0 * snap, 0, 0),
					&"head": Vector3(-10.0 * back + 10.0 * snap, 0, 0)
				}
			)
		&"eat":
			pose = _plus(
				LIE if is_trapped else HEAD_DOWN,
				{&"head": Vector3(6.0 + 7.0 * sin(t * 9.0), 5.0 * sin(t * 3.1), 0)}
			)
			if is_trapped:
				pose = _plus(pose, {&"neck": Vector3(40, 0, 0), &"head": Vector3(-8, 0, 0)})
		&"calm":
			pose = _plus(
				LIE if is_trapped else SIT,
				{
					&"head": Vector3(1.5 * sin(t * 2.0), 10.0 * sin(t * 0.6), 6.0 * sin(t * 0.45)),
					&"tail_1": _wag(t, 6.0, 14.0),
					&"tail_2": _wag(t - 0.1, 6.0, 12.0)
				}
			)
		&"cheer":
			var landing := 1.0 - absf(sin(t * 6.5))
			pose = {
				&"hop": Vector3(0, 0.26 * absf(sin(t * 6.5)), 0),
				&"root": Vector3(0, -0.1 * landing * landing, 0),
				&"body": Vector3(-8.0 * sin(t * 6.5 + 0.6), 0, 0),
				&"head": Vector3(-6, 0, 9.0 * sin(t * 6.5)),
				&"tail_1": Vector3(52, 0, 0) + _wag(t, 19.0, 34.0),
				&"tail_2": _wag(t - 0.05, 19.0, 26.0),
				&"tail_3": _wag(t - 0.1, 19.0, 20.0)
			}
		&"give":
			var bow := smoothstep(0.0, 0.5, t) * (1.0 - smoothstep(0.9, 1.4, t))
			for part in HEAD_DOWN:
				pose[part] = HEAD_DOWN[part] * bow * 0.72
			pose = _plus(pose, {&"tail_1": Vector3(30, 0, 0) + _wag(t, 12.0, 22.0)})
		&"hold":
			# Drží medvěda v šachu: hopsá ze strany na stranu a doráží na něj.
			var dash := maxf(0.0, sin(t * 4.2 + 0.5)) ** 4.0
			pose = _plus(
				SNARL,
				{
					&"root": Vector3(0.13 * sin(t * 2.1), -0.03 + 0.05 * dash, 0.26 * dash),
					&"body": Vector3(-8.0 * dash, 6.0 * sin(t * 2.1), 0),
					&"head": Vector3(-4.0 * dash + 1.0 * sin(t * 30.0), 0, 0),
					&"tail_1": Vector3(14, 0, 0) + _wag(t, 7.0, 10.0)
				}
			)
		&"pull":
			# Zapře se a trhne vždycky jednou za dvě třetiny vteřiny.
			var tug := absf(sin(t * 4.7)) ** 2.0
			pose = {
				&"root": Vector3(0, -0.12, -0.1 - 0.1 * tug),
				&"body": Vector3(12.0 - 5.0 * tug, 0, 0),
				&"chest": Vector3(6, 0, 0),
				&"neck": Vector3(34.0 - 8.0 * tug, 0, 0),
				&"head": Vector3(-4, 6.0 * sin(t * 9.4), 0),
				&"ear_l": Vector3(-30, 0, 0),
				&"ear_r": Vector3(-30, 0, 0),
				&"tail_1": Vector3(30, 0, 0),
				&"front_l": Vector3(0.03, 0, 0.16),
				&"front_r": Vector3(-0.03, 0, 0.16)
			}
		&"sleep":
			pose = _to_near(CURL)
			pose = _plus(pose, {&"ear_l": Vector3(-16.0 * _twitch(t, 5.3), 0, 0)})
		&"peek_awake":
			pose = _to_near(
				_plus(
					CURL,
					{
						&"neck": Vector3(-24, -10, 0),
						&"head": Vector3(6, -8, 6),
						&"ear_l": Vector3(14, 0, 0),
						&"ear_r": Vector3(14, 0, 0),
						&"tail_1": _wag(t, 9.0, 12.0),
						&"tail_2": _wag(t - 0.1, 9.0, 16.0),
						&"tail_3": _wag(t - 0.2, 9.0, 18.0)
					}
				)
			)
		&"doze":
			# Leží nataženě, hlavu má položenou na okraji pelíšku.
			pose = _plus(LIE, {&"neck": Vector3(40, 0, 0), &"head": Vector3(-6, 0, 0)})
		&"nosy":
			# Vleže natáhne krk a strčí čumák mezi ostatní. Na fotce chce být taky.
			pose = _plus(
				LIE,
				{
					&"root": Vector3(0, 0.05, 0.3),
					&"chest": Vector3(-6, 0, 0),
					&"neck": Vector3(6, 0, 0),
					&"head": Vector3(2.0 + 2.0 * sin(t * 11.0) * maxf(0.0, sin(t * 2.0)), 0, 8),
					&"tail_1": _wag(t, 12.0, 20.0),
					&"tail_2": _wag(t - 0.1, 12.0, 18.0)
				}
			)
		&"sniff":
			pose = _plus(
				LIE if is_trapped else HEAD_DOWN,
				{
					&"head": Vector3(-6.0 + 3.0 * sin(t * 13.0), 0, 0),
					&"neck": Vector3(0, 13.0 * sin(t * 1.6), 0)
				}
			)
		_:
			pose = _plus(LIE, super(t)) if is_trapped else super(t)
	return pose


func _breathe(t: float) -> void:
	if _action == &"sleep":
		_fill_flank(Vector3(0.2 * _near, 1.0, -0.15), 0.75, 0.045 * sin(t * TAU / 3.0))
	else:
		super(t)


func _wag(t: float, speed: float, angle: float) -> Vector3:
	return Vector3(0, angle * sin(t * speed), 0)


## Krátké cuknutí jednou za every vteřin.
func _twitch(t: float, every: float) -> float:
	return maxf(0.0, sin(clampf(fmod(t, every) - every + 0.4, 0.0, 0.4) / 0.4 * TAU * 1.5))
