class_name MotherBody
extends ModelBody
## 3D máma slepička. Model a kostru vyrábí tools/build_mother_model.sh, pohyby se počítají tady.
## Pózu vybírá záměr: hide a peek ve stromě, walk, run, cluck, hug, cheer, sleep, jinak stojí.
## Chodidlo, na kterém stojí, se při chůzi vůči zemi nehýbe.
## Póza je slovník: kosti ve stupních (sklon dopředu, otočení doleva, náklon), root posun těla nad
## chodidly a shift posun celé mámy v metrech.

## Model je vysoký 1.9, máma na louce asi 2.4 metru. Menší by kuřátka pod křídla neschovala.
const SIZE := 1.25
## Vršek těla se posouvá dozadu, aby bylo shora vidět do obličeje, chodidla zůstanou na zemi.
const LEAN_BACK := 0.3
const DEGREE := PI / 180.0
const FADE := 0.3
const FADES: Dictionary[StringName, float] = {&"sleep": 0.8, &"peek": 0.9, &"cluck": 0.2}
const TELEPORT := 1.5
## Po takové době už je v každé póze ustálená.
const SETTLED := 2.0

## Kde stojí kuřátko, které má pod křídlem, posun od mámy. Druhá strana je zrcadlová.
const CHICK_PLACE := Vector2(1.1, -0.46)
## Za jak dlouho křídlo zvedne a za jak dlouho jím potom kuřátko přikryje. Pouští ho stejně.
const OPEN_SECONDS := 0.35
const TUCK_SECONDS := 0.6

## Noha: délka stehna a lýtka, jak daleko před tělem došlapuje při chůzi a v běhu
## a díl kroku, po který chodidlo stojí.
const UPPER := 0.24
const LOWER := 0.19
## O kolik radiánů je lýtko modelu nakloněné dozadu, i když noha stojí rovně.
const SHIN_BACK := 0.053
const REACH := Vector2(0.17, 0.25)
const STANDS := Vector2(0.6, 0.35)
const STEP_HEIGHT := Vector2(0.08, 0.1)
## Jak daleko od středu při otáčení na místě přešlapuje.
const TURNS_ON := 0.25

## Ve stromě: je u levého okraje dutiny, zapadlá pod zem, aby ji kmen zakryl, a natočená do otvoru.
const HIDDEN := Vector3(-1.2, -0.8, -0.45)
const PEEKING := Vector3(-0.5, -0.45, 0)
const IN_HOLLOW_YAW := 0.7

const SIT: Dictionary[StringName, Vector3] = {
	&"root": Vector3(0, -0.27, 0), &"feet": Vector3(0, 0, 0.1)
}
## Křídlo levé strany modelu, pravé je zrcadlové. Kuřátko přikrývá shora a zepředu:
## nejdřív se zvedne, pak jde vysoko dopředu a nakonec se před kuřátkem spustí.
const WING_UP: Array[Vector3] = [Vector3(40, -80, 0), Vector3(10, -10, 0)]
const WING_AHEAD: Array[Vector3] = [Vector3(25, -125, 0), Vector3(0, -10, 0)]
const WING_DOWN: Array[Vector3] = [Vector3(-24, -106, 0), Vector3(-4, 14, 0)]
## O kolik se křídlo natáhne, když přikrývá, jinak by na celé kuřátko nestačilo.
const WING_GROWS := 0.25
## Jak rychle se při objetí otočí k jednomu kuřátku.
const LOOKS_FAST := 3.5

## Které kuřátko má pod křídlem, vlevo a vpravo na obrazovce. Platí při hug a sleep.
## Nastavit až ve chvíli, kdy kuřátko stojí na chick_place().
var tucks_left: bool = false
var tucks_right: bool = false
## Na které kuřátko se má při objetí dívat: -1.0 vlevo, 1.0 vpravo, 0.0 na obě střídavě.
var looks_to: float = 0.0
## Jak moc je ve tmě: 0.0 na světle, 1.0 v dutině skoro není vidět.
var dark: float = 0.0:
	set(value):
		dark = value
		_material.set_shader_parameter("dark", value)

var _pose: Dictionary[StringName, Vector3] = {}
var _left_pose: Dictionary[StringName, Vector3] = {}
var _shown_action: StringName = &"?"
var _was: Vector3
var _was_yaw: float = 0.0
## Kde v kroku je, jak moc jde a jak moc běží, vše 0.0 až 1.0.
var _phase: float = 0.0
var _going: float = 0.0
var _running: float = 0.0
## Jak moc je které křídlo zvednuté a jak moc je přes kuřátko: x vlevo na obrazovce, y vpravo.
var _opened := Vector2.ZERO
var _tucked := Vector2.ZERO
## Na kterou stranu se při objetí dívá, -1.0 až 1.0, a jak moc to platí místo střídání.
var _aim: float = 0.0
var _aims: float = 0.0


func _ready() -> void:
	_load_model("animals/mother_model", SIZE)
	_tilted.basis = Basis(Vector3.RIGHT, Vector3(0, 1, -LEAN_BACK), Vector3.BACK)
	Picture.shadow(_shadow, 0.95)


## Kam si má stoupnout kuřátko, které bude pod křídlem. flank je -1.0 vlevo, 1.0 vpravo.
static func chick_place(mother: Vector2, flank: float) -> Vector2:
	return mother + CHICK_PLACE * Vector2(flank, 1)


## Křídla už jsou tam, kde mají být, všechna kuřátka jsou přikrytá nebo puštěná.
func is_settled() -> bool:
	return _tucked == _wanted_tuck() and _opened == _wanted_opening()


## Místo pro bublinu nad hlavou.
func above_head() -> Vector3:
	return on_model(_bone(&"head") * Vector3(0, 0.62, 0)) + Vector3(0, 0.1, -0.35)


## Bod modelu tam, kde ho je vidět, jako posun od mámy.
func on_model(place: Vector3) -> Vector3:
	return _tilted.transform * (_model.transform * place)


func _bone(bone_name: StringName) -> Transform3D:
	return _skeleton.get_bone_global_pose(_skeleton.find_bone(bone_name))


func _animate(blend: float) -> void:
	var moved := (position - _was) * Vector3(1, 0, 1)
	_was = position
	if _pose.is_empty() or moved.length() > TELEPORT:
		# Nová nebo přemístěná už je tak, jak má být, i s kuřátky pod křídly.
		moved = Vector3.ZERO
		_yaw = _wanted_yaw()
		_was_yaw = _yaw
		_since = maxf(_since, SETTLED)
		_going = 0.0
		_running = 0.0
		_opened = _wanted_opening()
		_tucked = _wanted_tuck()
	_aim_at_chick()
	_mix()
	_turn_to(_wanted_yaw(), blend * 0.6)
	_walk(moved.length())
	_model.rotation.y = _yaw
	var shift := _part(&"shift")
	_tilted.position = shift + Vector3(0, Picture.LIFT + _height, 0)
	_shadow.scale = Vector3.ONE * (1.0 - 0.35 * clampf(_height + shift.y, 0.0, 1.0))
	_shadow.visible = shift.y > -0.1
	_bend_body()
	for flank: float in [-1.0, 1.0]:
		_bend_leg(flank)
		_bend_wing(flank)
	_blink(_is_blinking(_since))


## Kuřátka má po stranách obrazovky, proto se při objetí a ve spánku otočí čelem k hráči.
func _wanted_yaw() -> float:
	if _action == &"hug" or _action == &"sleep":
		return 0.0
	if _action == &"hide" or _action == &"peek":
		return IN_HOLLOW_YAW
	return atan2(_facing.x, _facing.y)


func _walk(far: float) -> void:
	# Když se otáčí na místě, přešlapuje.
	far += absf(angle_difference(_was_yaw, _yaw)) * TURNS_ON
	_was_yaw = _yaw
	_going = move_toward(_going, 1.0 if far > 0.1 * _delta else 0.0, _delta * 6.0)
	_running = move_toward(_running, 1.0 if _action == &"run" else 0.0, _delta * 4.0)
	_phase = fposmod(_phase + far / _stride(), 1.0)


## Jak daleko dojde za dva kroky, v metrech.
func _stride() -> float:
	return 2.0 * _paced(REACH) * SIZE / _paced(STANDS)


## Hodnota pro chůzi a pro běh podle toho, jak moc běží.
func _paced(values: Vector2) -> float:
	return lerpf(values.x, values.y, _running)


## Plynulý přechod z pózy, ve které byla, do té nové.
func _mix() -> void:
	if _action != _shown_action:
		_shown_action = _action
		_left_pose = _pose
	var fade: float = FADES.get(_action, FADE)
	var share := smoothstep(0.0, 1.0, _since / fade)
	var wanted := _wanted(_since)
	_pose = {}
	for part: StringName in _left_pose.keys() + wanted.keys():
		var before: Vector3 = _left_pose.get(part, Vector3.ZERO)
		var after: Vector3 = wanted.get(part, Vector3.ZERO)
		_pose[part] = before.lerp(after, share)


func _part(part: StringName) -> Vector3:
	return _pose.get(part, Vector3.ZERO)


func _bend_body() -> void:
	var step := _step_pose()
	for part: StringName in [&"body", &"chest", &"neck", &"head", &"jaw", &"tail"]:
		var stepping: Vector3 = step.get(part, Vector3.ZERO)
		_bend(part, (_part(part) + stepping * _going) * DEGREE)
	var root := _skeleton.find_bone(&"body")
	var shift := _part(&"root") + step[&"root"] * _going
	_skeleton.set_bone_pose_position(root, _skeleton.get_bone_rest(root).origin + shift)


## Jak se tělo hýbe při chůzi a běhu. Slepice při chůzi kývá hlavou.
func _step_pose() -> Dictionary[StringName, Vector3]:
	var turn := _phase * TAU
	var beat := sin(turn * 2.0)
	var bounce := cos(turn * 2.0)
	var walk: Dictionary[StringName, Vector3] = {
		&"root": Vector3(0, -0.07 + 0.012 * bounce, 0),
		&"body": Vector3(3, 0, 3.5 * sin(turn)),
		&"neck": Vector3(9.0 * beat, 0, -2.0 * sin(turn)),
		&"head": Vector3(-9.0 * beat, 0, 0),
		&"tail": Vector3(4.0 * bounce, 5.0 * sin(turn), 0)
	}
	var run: Dictionary[StringName, Vector3] = {
		&"root": Vector3(0, -0.1 + 0.03 * bounce, 0),
		&"body": Vector3(13, 0, 4.0 * sin(turn)),
		&"neck": Vector3(-4.0 + 4.0 * beat, 0, -3.0 * sin(turn)),
		&"head": Vector3(-8.0 - 4.0 * beat, 0, 0),
		&"tail": Vector3(8.0 + 6.0 * bounce, 0, 0)
	}
	var pose: Dictionary[StringName, Vector3] = {}
	for part in run:
		pose[part] = walk[part].lerp(run[part], _running)
	return pose


## Postaví chodidlo na jeho místo a ohne podle něj kyčel a koleno. flank je 1.0 pro levou nohu.
func _bend_leg(flank: float) -> void:
	var leg := "l" if flank > 0.0 else "r"
	var phase := fposmod(_phase + (0.0 if flank > 0.0 else 0.5), 1.0)
	var stands := _paced(STANDS)
	var reach := _paced(REACH)
	var place := Vector3(0, 0, lerpf(reach, -reach, phase / stands))
	var toe_down := 0.0
	if phase > stands:
		var air := (phase - stands) / (1.0 - stands)
		place.z = lerpf(-reach, reach, smoothstep(0.0, 1.0, air))
		# Když teprve vstává, chodidlo by zvedla až k tělu.
		var room := clampf(1.0 + 3.0 * _part(&"root").y, 0.2, 1.0)
		place.y = _paced(STEP_HEIGHT) * room * sin(air * PI)
		toe_down = 0.9 * sin(air * PI) * (1.0 - air)
	place = place * _going + _part(&"feet")
	var ankle := _rest("foot_" + leg).origin + place
	# Noha visí na těle, její místo se proto počítá od ohnutého těla.
	var hip := _rest("leg_%s_1" % leg).origin
	var way := _rest(&"body") * (_bone(&"body").affine_inverse() * ankle) - hip
	var far := clampf(Vector2(way.y, way.z).length(), 0.07, (UPPER + LOWER) * 0.995)
	var thigh := acos((UPPER * UPPER + far * far - LOWER * LOWER) / (2.0 * UPPER * far))
	var knee := PI - acos((UPPER * UPPER + LOWER * LOWER - far * far) / (2.0 * UPPER * LOWER))
	thigh += atan2(way.z, -way.y)
	# Tělo se při chůzi kolébá, chodidlo ne.
	var aside := atan2(way.x, far)
	_bend("leg_%s_1" % leg, Vector3(-thigh, 0, aside))
	_bend("leg_%s_2" % leg, Vector3(knee - SHIN_BACK, 0, 0))
	var body := _bone(&"body").basis.get_euler()
	_bend(
		"foot_" + leg,
		Vector3(thigh - knee + SHIN_BACK - body.x + toe_down * _going, 0, -body.z - aside)
	)


func _wanted_tuck() -> Vector2:
	if _action != &"hug" and _action != &"sleep":
		return Vector2.ZERO
	return Vector2(1.0 if tucks_left else 0.0, 1.0 if tucks_right else 0.0)


## Než křídlo někoho přikryje, musí se zvednout. Při objetí je zvedne i bez kuřátek, čeká na ně.
func _wanted_opening() -> Vector2:
	var tucks := _wanted_tuck()
	return Vector2.ONE if _action == &"hug" and tucks == Vector2.ZERO else tucks


## flank je 1.0 pro levé křídlo modelu. Máma při objetí kouká na hráče, je tedy vpravo.
func _bend_wing(flank: float) -> void:
	var axis := Vector2.AXIS_Y if flank > 0.0 else Vector2.AXIS_X
	var opens := _wanted_opening()[axis] > 0.0 or _tucked[axis] > 0.0
	_opened[axis] = move_toward(_opened[axis], 1.0 if opens else 0.0, _delta / OPEN_SECONDS)
	var tucks := _wanted_tuck()[axis] if _opened[axis] == 1.0 else 0.0
	_tucked[axis] = move_toward(_tucked[axis], tucks, _delta / TUCK_SECONDS)
	var tucked := _tucked[axis]
	var bones := "wing_%s_" % ("l" if flank > 0.0 else "r")
	for joint in 2:
		var angles := _part("wing_%d" % (joint + 1))
		angles = angles.lerp(WING_UP[joint], smoothstep(0.0, 1.0, _opened[axis]))
		angles = angles.lerp(WING_AHEAD[joint], smoothstep(0.0, 0.55, tucked))
		angles = angles.lerp(WING_DOWN[joint], smoothstep(0.45, 1.0, tucked))
		_bend(bones + str(joint + 1), angles * Vector3(1, flank, flank) * DEGREE)
	var size := 1.0 + WING_GROWS * smoothstep(0.0, 1.0, tucked)
	_skeleton.set_bone_pose_scale(_skeleton.find_bone(bones + "1"), Vector3.ONE * size)


func _is_blinking(t: float) -> bool:
	match _action:
		&"sleep":
			return t > 0.4
		&"hug":
			# Když se na někoho dívá, má oči otevřené.
			var is_happy := is_settled() and _tucked != Vector2.ZERO and _aims <= 0.0
			return is_happy and fmod(t, 3.6) > 1.4
		&"cheer":
			return fmod(t, 1.4) > 0.7
	return fmod(t, 3.4) > 3.26


func _aim_at_chick() -> void:
	var step := _delta * LOOKS_FAST
	if looks_to != 0.0:
		_aim = move_toward(_aim, looks_to, step * 2.0) if _aims > 0.0 else looks_to
	_aims = move_toward(_aims, absf(looks_to), step)


## Kam kouká při objetí: -1.0 na kuřátko vlevo, 1.0 vpravo, když má obě, střídavě na každé.
func _look_at_chicks(t: float) -> float:
	var in_turns := smoothstep(-0.5, 0.5, sin(t * 1.1)) * 2.0 - 1.0
	var by_itself := lerpf(_tucked.y - _tucked.x, in_turns, minf(_tucked.x, _tucked.y))
	return lerpf(by_itself, _aim, smoothstep(0.0, 1.0, _aims))


func _wanted(t: float) -> Dictionary[StringName, Vector3]:
	var pose: Dictionary[StringName, Vector3] = {}
	match _action:
		&"hide":
			pose = {&"shift": HIDDEN, &"body": Vector3(14, 0, 0), &"head": Vector3(-6, -14, 0)}
			pose.merge(SIT)
		&"peek":
			var look := sin(t * 1.7)
			pose = {
				&"shift": PEEKING,
				&"body": Vector3(18, 0, 0),
				&"neck": Vector3(10, -8.0 + 8.0 * look, 0),
				&"head": Vector3(-18, -22.0 + 20.0 * look, 6.0 * look)
			}
			pose.merge(SIT)
		&"cluck":
			# Dvakrát krátce kvokne, zobák se otevře a hlava povyskočí.
			var beat := maxf(0.0, sin(fmod(t, 1.0) * TAU * 1.5)) if fmod(t, 1.0) < 0.67 else 0.0
			pose = {
				&"body": Vector3(-4, 0, 0),
				&"neck": Vector3(-4.0 - 8.0 * beat, 0, 0),
				&"head": Vector3(4.0 - 4.0 * beat, 6.0 * sin(t * 2.0), 0),
				&"jaw": Vector3(36.0 * beat, 0, 0),
				&"tail": Vector3(10.0 * beat, 0, 0),
				&"wing_1": Vector3(6, -14.0 - 10.0 * beat, 0)
			}
		&"hug":
			pose = _hugging(t)
		&"cheer":
			var hop := absf(sin(t * 7.0))
			pose = {
				&"shift": Vector3(0, 0.38 * hop, 0),
				&"root": Vector3(0, -0.05 * (1.0 - hop), 0),
				&"feet": Vector3(0, 0, -0.05 * hop),
				&"body": Vector3(-5, 0, 3.0 * sin(t * 7.0)),
				&"neck": Vector3(-6, 0, 0),
				&"jaw": Vector3(16.0 * hop, 0, 0),
				&"tail": Vector3(12.0 * hop, 0, 0),
				&"wing_1": Vector3(12.0 + 34.0 * sin(t * 28.0), -78, 0),
				&"wing_2": Vector3(14.0 * sin(t * 28.0 - 0.9), -8, 0)
			}
		&"sleep":
			var breath := sin(t * 1.9)
			pose = {
				&"body": Vector3(2.0 + 0.6 * breath, 0, 0),
				&"neck": Vector3(9.0 + breath, 0, 0),
				&"head": Vector3(13, 0, 5),
				&"tail": Vector3(-6, 0, 0)
			}
			pose.merge(SIT)
		&"run":
			pose = {
				&"wing_1": Vector3(10.0 + 16.0 * sin(t * 24.0), -66, 0),
				&"wing_2": Vector3(8, -8, 0)
			}
		&"walk":
			pose = {&"wing_1": Vector3(2, -5, 0)}
		_:
			var glance := (
				18.0 * smoothstep(0.5, 0.9, sin(t * 0.8))
				- 14.0 * smoothstep(0.6, 0.95, sin(t * 0.5 + 3.6))
			)
			pose = {
				&"chest": Vector3(sin(t * 2.0), 0, 0),
				&"head": Vector3(1.5 * sin(t * 2.0), glance, 0),
				&"tail": Vector3(2.0 * sin(t * 1.4), 0, 0),
				&"wing_1": Vector3(0, -1.5 - 1.5 * sin(t * 2.0), 0)
			}
	return pose


## Dřepne si ke kuřátkům. Dokud pod křídly nikdo není, čeká s otevřenou náručí.
func _hugging(t: float) -> Dictionary[StringName, Vector3]:
	var look := _look_at_chicks(t)
	return {
		&"root": Vector3(0, -0.2, 0),
		&"feet": Vector3(0, 0, 0.06),
		&"body": Vector3(3, 0, 1.2 * sin(t * 1.6)),
		&"neck": Vector3(6, 14.0 * look, 0),
		&"head": Vector3(10, 16.0 * look, -10.0 * look),
		&"tail": Vector3(0, 6.0 * sin(t * 9.0), 0),
		&"wing_1": Vector3(4, -20, 0)
	}
