class_name BearBody
extends FourLegsBody
## 3D medvěd: spí, hlídá, honí kuřátko a utíká před včelami. Působí nebezpečně, ne děsivě.
## Model a kostru vyrábí tools/build_four_legs_model.sh, pohyby se počítají tady.

const SNOUT := Vector3(0, 0.92, 2.13)
## Kdy tlapa při seknutí dopadne. Do té doby se napřahuje.
const HITS_AT := 0.5
## Jeden nádech a výdech ve spánku.
const BREATH_SECONDS := 3.2

const LIE: Dictionary[StringName, Vector3] = {
	&"root": Vector3(0, -0.63, -0.04),
	&"body": Vector3(-4, 0, 0),
	&"chest": Vector3(4, 0, 0),
	&"neck": Vector3(14, 4, 0),
	&"head": Vector3(14, 10, 0),
	&"front_l": Vector3(0.1, 0, 0.55),
	&"front_r": Vector3(-0.1, 0, 0.6),
	&"back_l": Vector3(0.18, 0, 0.95),
	&"back_r": Vector3(-0.18, 0, 0.95)
}
const REAR_UP: Dictionary[StringName, Vector3] = {
	&"root": Vector3(0, 0.1, -0.3),
	&"body": Vector3(-56, 0, 0),
	&"chest": Vector3(-8, 0, 0),
	&"neck": Vector3(28, 0, 0),
	&"head": Vector3(34, 0, 0),
	&"front_l": Vector3(0.16, 1.75, 0.3),
	&"front_r": Vector3(-0.16, 1.9, 0.2),
	&"tip_front_l": Vector3(-50, 0, 0),
	&"tip_front_r": Vector3(-50, 0, 0),
	&"back_l": Vector3(0.04, 0, 0),
	&"back_r": Vector3(-0.04, 0, 0)
}


func _ready() -> void:
	_load_model("animals/bear_model", 1.0)
	_stand_up(Vector2(0.28, 0.36), Vector2(1.24, 1.12), Vector3(0, 1.62, 1.5))
	_add_face("animals/bear_model_roar", [&"roar", &"swipe", &"held"])
	_run_ahead = Vector2(0.12, 0.3)
	_run_heel = 0.2
	_turn_speed = 3.6
	_step_time = Vector2(0.85, 0.5)
	_step_height = Vector2(0.12, 0.2)
	_shadow_size = 0.95
	_fades = {
		&"sleep": 1.1, &"stir": 0.3, &"one_eye": 0.35, &"wake": 0.6, &"roar": 0.4, &"swipe": 0.2
	}


## Kde má čumák, posun od medvěda.
func snout() -> Vector3:
	return on_head(SNOUT)


func _lies() -> bool:
	return _action in [&"sleep", &"stir", &"one_eye"]


func _runs() -> bool:
	return _action in [&"run", &"stung"]


func _wanted_lids(t: float) -> Vector2:
	match _action:
		&"sleep", &"stir":
			return Vector2.ONE
		&"one_eye":
			return Vector2(1.0 - smoothstep(0.05, 0.2, t), 1.0)
		&"stung":
			return Vector2.ONE * (1.0 if sin(t * 5.0) > 0.0 else 0.0)
	return super(t)


func _wanted(t: float) -> Dictionary[StringName, Vector3]:
	var pose: Dictionary[StringName, Vector3] = {}
	match _action:
		&"sleep":
			var breath := sin(t * TAU / BREATH_SECONDS)
			pose = _to_near(
				_plus(
					LIE,
					{&"head": Vector3(-1.2 * breath, 0, 0), &"root": Vector3(0, 0.012 * breath, 0)}
				)
			)
		&"stir":
			var fidget := sin(clampf(t / 0.8, 0.0, 1.0) * PI)
			pose = _to_near(
				_plus(
					LIE,
					{
						&"root": Vector3(0.05 * sin(t * 9.0) * fidget, 0.03 * fidget, 0),
						&"body": Vector3(0, 0, 4.0 * sin(t * 9.0) * fidget),
						&"neck": Vector3(-8.0 * fidget, 0, 0),
						&"head": Vector3(-4.0 * fidget, 8.0 * sin(t * 10.0) * fidget, 6.0 * fidget),
						&"ear_l": Vector3(20.0 * sin(t * 24.0) * fidget, 0, 0),
						&"ear_r": Vector3(-20.0 * sin(t * 21.0) * fidget, 0, 0)
					}
				)
			)
		&"one_eye":
			pose = _to_near(
				_plus(
					LIE,
					{
						&"neck": Vector3(-12, 0, 0),
						&"head": Vector3(-14, 6.0 * sin(t * 1.8), 7),
						&"ear_l": Vector3(16, 0, -10),
						&"ear_r": Vector3(-6, 0, 0)
					}
				)
			)
		&"wake":
			var shake := sin(t * 20.0) * smoothstep(0.35, 0.5, t) * (1.0 - smoothstep(0.7, 1.0, t))
			pose = {
				&"head": Vector3(4, 12.0 * shake, 8.0 * shake), &"neck": Vector3(4, 5.0 * shake, 0)
			}
		&"roar":
			var loud := smoothstep(0.25, 0.45, t)
			pose = _plus(
				REAR_UP,
				{
					&"head":
					Vector3((-20.0 + 2.5 * sin(t * 38.0)) * loud, 5.0 * sin(t * 6.0) * loud, 0),
					&"chest": Vector3(2.0 * sin(t * 6.0), 0, 0),
					&"front_l": Vector3(0.18, 0.1, 0) * loud,
					&"front_r": Vector3(-0.18, 0.1, 0) * loud
				}
			)
		&"swipe":
			pose = _swipe(t)
		&"held":
			# Couvá před vlkem, kývá se a občas po něm mávne tlapou.
			var wave := maxf(0.0, sin(t * 2.4)) ** 6.0
			pose = _to_near(
				{
					&"root": Vector3(0.06 * sin(t * 1.7), -0.06, -0.14),
					&"body": Vector3(4.0 - 18.0 * wave, 5.0 * sin(t * 1.7), 0),
					&"neck": Vector3(12.0 - 10.0 * wave, 6.0 * sin(t * 1.7), 0),
					&"head": Vector3(-4.0 + 1.0 * sin(t * 30.0), 8.0 * sin(t * 2.4), 0),
					&"ear_l": Vector3(-24, 0, 0),
					&"ear_r": Vector3(-24, 0, 0),
					&"front_l": Vector3(-0.1, 1.1 * wave, 0.4 * wave),
					&"front_r": Vector3(0, 0.35 * wave, 0.1 * wave)
				}
			)
		&"stung":
			pose = _stung(t)
		_:
			pose = super(t)
	return pose


## Vztyčí se s tlapou nad hlavou, v HITS_AT ji natáhne před čumák a vrátí se na zem.
func _swipe(t: float) -> Dictionary[StringName, Vector3]:
	var down := smoothstep(0.38, HITS_AT, t)
	var raised := smoothstep(0.0, 0.3, t) * (1.0 - down)
	var hit := down * (1.0 - smoothstep(0.72, 1.1, t))
	# Tlapa letí obloukem kolem ramene, rovnou cestou by se složila na prsou.
	var arc := raised * down * 4.0
	return _to_near(
		{
			&"root": Vector3(0, 0.1 * raised - 0.06 * hit, -0.3 * raised + 0.25 * hit),
			&"body": Vector3(-50.0 * raised - 12.0 * hit, 0, 10.0 * raised),
			&"chest": Vector3(-6.0 * raised - 4.0 * hit, 14.0 * raised - 25.0 * hit, 14.0 * raised),
			&"neck":
			Vector3(24.0 * raised - 20.0 * hit, -6.0 * raised + 12.0 * hit, -10.0 * raised),
			&"head": Vector3(26.0 * raised - 8.0 * hit, -8.0 * raised + 12.0 * hit, -10.0 * raised),
			&"front_l":
			(
				Vector3(0.0, 3.5, -1.0) * raised
				+ Vector3(-0.45, 0.6, 1.05) * hit
				+ Vector3(0.3, 0.3, 0.5) * arc
			),
			&"front_r": Vector3(-0.25, 1.2, 0.2) * raised,
			&"tip_front_l": Vector3(-100.0 * raised + 10.0 * hit, 0, 0)
		}
	)


## Ohání se před včelami: hází hlavou, a když zrovna stojí, i tlapou.
func _stung(t: float) -> Dictionary[StringName, Vector3]:
	var paw_up := maxf(0.0, sin(t * 7.0)) * (1.0 - _going)
	return _to_near(
		{
			&"root": Vector3(0, -0.05, 0),
			&"body": Vector3(-20.0 * paw_up, 0, 0),
			&"chest": Vector3(0, 5.0 * sin(t * 7.0), 0),
			&"neck": Vector3(4.0 * sin(t * 11.0), 10.0 * sin(t * 9.0), 0),
			&"head": Vector3(6.0 * sin(t * 13.0), 16.0 * sin(t * 9.0 + 0.5), 12.0 * sin(t * 9.0)),
			&"ear_l": Vector3(-26, 0, 0),
			&"ear_r": Vector3(-26, 0, 0),
			&"front_l": Vector3(0.0, 1.5, 0.45) * paw_up,
			&"front_r": Vector3(0, 0.4, 0.1) * paw_up,
			&"tip_front_l": Vector3(-30.0 * paw_up, 0, 0)
		}
	)


func _breathe(t: float) -> void:
	if _lies():
		# Když se zavrtí, přestane oddechovat.
		var deep := 0.085 if _action == &"sleep" else 0.02
		_fill_flank(Vector3(0.35 * _near, 1.15, -0.1), 1.15, deep * sin(t * TAU / BREATH_SECONDS))
	else:
		super(t)
