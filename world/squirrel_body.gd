class_name SquirrelBody
extends ModelBody
## 3D veverka na římse u dutiny, občas dole u korýtka, pro dřívko nebo u pařezu.
## Model a kostru vyrábí tools/build_squirrel_model.sh, pohyby se počítají tady.

## Prkénko na obrázku stromu: výška v rovině obrázku a posun od veverčina místa ke kmeni.
const LEDGE := 1.72
const ON_LEDGE := Vector3(0.36, 0, -0.95)
## O kolik je na stromě před obrázkem kmene, jinak by do něj zapadl ocas.
const BEFORE_TRUNK := 1.2
## O kolik je při pití před obrázkem korýtka, jinak by v něm zmizely tlapky a čumák.
const BEFORE_BOWL := 0.25
const JUMP_ARC := 0.7
## Model je od čumáku po ocas dlouhý 1.9.
const SIZE := 0.85
const TAIL: Array[StringName] = [&"tail_1", &"tail_2", &"tail_3", &"tail_4"]
const SNOUT := Vector3(0, -0.14, 0.93)
const PAWS := Vector3(0, -0.52, 0.44)

## Pózy: úhly kostí ve stupních (sklon dopředu, otočení, náklon). Model bez úhlů je natažený v běhu.
const STAND: Dictionary[StringName, Vector3] = {
	&"arm_l": Vector3(52, 0, 0),
	&"arm_r": Vector3(8, 0, 0),
	&"leg_l": Vector3(-10, 0, 0),
	&"leg_r": Vector3(-24, 0, 0),
	&"foot_l": Vector3(-14, 0, 0),
	&"tail_1": Vector3(24, 0, 0),
	&"tail_4": Vector3(-22, 0, 0)
}
const SIT: Dictionary[StringName, Vector3] = {
	&"body": Vector3(-48, 0, 0),
	&"chest": Vector3(-10, 0, 0),
	&"head": Vector3(52, 0, 0),
	&"arm_l": Vector3(46, 14, 0),
	&"arm_r": Vector3(52, -14, 0),
	&"leg_l": Vector3(-55, 0, 0),
	&"leg_r": Vector3(-75, 0, 0),
	&"foot_l": Vector3(-15, 0, 0),
	&"foot_r": Vector3(-3, 0, 0),
	&"tail_1": Vector3(76, 0, 0),
	&"tail_2": Vector3(2, 0, 0),
	&"tail_3": Vector3(-14, 0, 0),
	&"tail_4": Vector3(-46, 0, 0)
}
const STRETCHED: Dictionary[StringName, Vector3] = {
	&"body": Vector3(-5, 0, 0),
	&"head": Vector3(5, 0, 0),
	&"arm_l": Vector3(-12, 0, 0),
	&"arm_r": Vector3(-6, 0, 0),
	&"leg_l": Vector3(12, 0, 0),
	&"leg_r": Vector3(6, 0, 0),
	&"tail_1": Vector3(10, 0, 0),
	&"tail_3": Vector3(-8, 0, 0)
}
const GATHERED: Dictionary[StringName, Vector3] = {
	&"body": Vector3(14, 0, 0),
	&"chest": Vector3(16, 0, 0),
	&"head": Vector3(-24, 0, 0),
	&"arm_l": Vector3(62, 0, 0),
	&"arm_r": Vector3(70, 0, 0),
	&"leg_l": Vector3(-62, 0, 0),
	&"leg_r": Vector3(-80, 0, 0),
	&"foot_l": Vector3(15, 0, 0),
	&"foot_r": Vector3(15, 0, 0),
	&"tail_1": Vector3(-22, 0, 0),
	&"tail_4": Vector3(12, 0, 0)
}
## Na zadních, přední tlapky na okraji korýtka a čumák u hladiny. Ocas vyvažuje.
const DRINK: Dictionary[StringName, Vector3] = {
	&"body": Vector3(-36, 0, 0),
	&"chest": Vector3(48, 0, 0),
	&"head": Vector3(46, 0, 0),
	&"arm_l": Vector3(-40, 14, 0),
	&"arm_r": Vector3(-40, -14, 0),
	&"leg_l": Vector3(0, 0, 0),
	&"leg_r": Vector3(0, 0, 0),
	&"foot_l": Vector3(35, 0, 0),
	&"foot_r": Vector3(35, 0, 0),
	&"tail_1": Vector3(50, 0, 0),
	&"tail_4": Vector3(-30, 0, 0)
}
## O kolik zvedne hlavu, když polyká, a jak dlouhé je jedno napití i s polknutím.
const SWALLOW := Vector3(-45, 0, 0)
const SIP_SECONDS := 1.5
## Jak vysoko nad zemí je střed modelu, když v póze stojí na tlapkách.
const STAND_HEIGHT := 0.565
const GLANCE_SECONDS := 1.6
const SIT_HEIGHT := 0.31
const DRINK_HEIGHT := 0.45

## Jak daleko je s oříškem, 0.0 až 1.0. Nastavuje příběh mapy.
var carried: float = 0.0
## 0.0 = na římse, 1.0 = na zemi. Nastavuje příběh mapy.
var down: float = 0.0

var _stick: Sprite3D
## Kam se ohlíží, když odpovídá na pípnutí, a jak dlouho ještě.
var _glance: Vector2
var _glance_left: float = 0.0
var _acorn: Sprite3D
var _height_now: float = STAND_HEIGHT
## Póza, ve které zrovna je. Přechází do nové plynule, vlnění a dýchání se přidává navíc.
var _pose: Dictionary[StringName, Vector3] = {}
## Jak moc se naklání nad korýtko, 0.0 až 1.0.
var _over_bowl: float = 0.0
## Sklon celého těla ve skoku, v radiánech.
var _lean: float = 0.0
## Skáče nahoru na strom? Pozná se podle toho, kde byla minule.
var _is_rising: bool = false
var _down_before: float = 0.0


func _ready() -> void:
	_load_model("animals/squirrel_model", SIZE)
	for bone in _skeleton.get_bone_count():
		_pose[StringName(_skeleton.get_bone_name(bone))] = Vector3.ZERO
	_stick = _held(_attach(&"head"), Picture.texture("scenery/stick"), 0.95 / SIZE, SNOUT)
	_acorn = _held(_attach(&"chest"), Picture.texture("scenery/acorn"), 0.3 / SIZE, PAWS)
	Picture.shadow(_shadow, 0.6)


## Místo pro bublinu nad hlavou.
func above_head() -> Vector3:
	return Vector3(0.4, 2.9, -2.9).lerp(Vector3(0, 1.1, -0.9), down)


## Ohlédne se tam, odkud slyšela pípnutí. Místo tím nezmění.
func glance(to: Vector2) -> void:
	_glance = to - Vector2(position.x, position.z)
	_glance_left = GLANCE_SECONDS
	reply()


func _animate(blend: float) -> void:
	_glance_left = maxf(0.0, _glance_left - _delta)
	var is_jumping := down > 0.0 and down < 1.0
	# Mezi dvěma kroky hry se nezmění nic, proto si směr pamatuje.
	if not is_equal_approx(down, _down_before):
		_is_rising = down < _down_before
		_down_before = down
	var is_sitting := _sits()
	var pose := SIT if is_sitting else STAND
	var hop := 0.0
	var lean := 0.0
	if is_jumping:
		pose = STRETCHED if down < 0.6 else GATHERED
		# Dolů míří čumákem k zemi, nahoru ke koruně.
		lean = -0.6 if _is_rising else 0.5
		# U země se narovná, jinak by čumákem zajela za korýtko.
		lean *= minf(1.0, (1.0 - down) * 3.0)
	elif _action == &"walk":
		var stride := fmod(_since, 0.36) / 0.36
		pose = GATHERED if stride < 0.45 else STRETCHED
		hop = 0.16 * absf(sin(stride * PI))
	elif _action == &"drink":
		pose = DRINK
	elif _action == &"cheer":
		hop = absf(sin(_since * 9.0)) * 0.3
	var height := SIT_HEIGHT if is_sitting else STAND_HEIGHT
	if pose == DRINK:
		height = DRINK_HEIGHT
	_height_now = lerpf(_height_now, height, blend)
	_over_bowl = lerpf(_over_bowl, float(_action == &"drink"), blend)
	var extras := _wanted_extras(_since)
	for part in _pose:
		var wanted: Vector3 = pose.get(part, Vector3.ZERO) + extras.get(part, Vector3.ZERO)
		_pose[part] = _pose[part].lerp(wanted, blend)
		_bend(part, _pose[part] * (PI / 180.0))
	for joint in TAIL.size():
		_bend(TAIL[joint], (_pose[TAIL[joint]] + _tail_extra(joint, _since)) * (PI / 180.0))
	_turn(blend, is_sitting)
	_model.scale = Vector3.ONE * SIZE
	_model.position.y = _height_now * SIZE
	_lean = lerpf(_lean, lean, blend)
	_model.rotation = Vector3(_lean, _yaw, 0)
	_place(hop)
	var blinks := _action in [&"cheer", &"sad"] or fmod(_since, 3.7) > 3.55
	_blink(blinks)
	_shadow.visible = down > 0.5
	_stick.visible = _carrying == &"stick"
	_acorn.visible = _holds_acorn()


## Na římse před kmenem, na zemi, nebo ve skoku mezi nimi.
func _place(hop: float) -> void:
	var along := Picture.along()
	var ledge := along * LEDGE + ON_LEDGE
	_tilted.position = ledge.lerp(Vector3(0, Picture.LIFT, 0), down)
	_tilted.position += along * (hop + JUMP_ARC * 4.0 * down * (1.0 - down))
	# Přímo ke kameře, aby na obrazovce zůstala na prkénku, ať je kamera kdekoli.
	var camera := get_viewport().get_camera_3d()
	if camera != null:
		var way := _tilted.global_position.direction_to(camera.global_position)
		_tilted.global_position += way * (BEFORE_TRUNK * (1.0 - down) + BEFORE_BOWL * _over_bowl)


func _holds_acorn() -> bool:
	return _action == &"idle" and carried > 0.35 and down <= 0.0


## Na římse je místo jen na sezení.
func _sits() -> bool:
	return down <= 0.0 or _action in [&"cheer", &"knock"]


## Dívá se, kam jde nebo ukazuje. Jinak je natočená napůl k hráči.
func _turn(blend: float, is_sitting: bool) -> void:
	var wanted := atan2(_facing.x, _facing.y)
	if _action in [&"idle", &"cheer", &"sad"] and (down <= 0.0 or down >= 1.0):
		wanted = (0.75 if is_sitting else 0.95) * side
	if _glance_left > 0.0:
		wanted = atan2(_glance.x, _glance.y)
	_turn_to(wanted, blend)


## Co se k póze přidává v čase: dech, rozhlížení a pohyby podle činnosti.
func _wanted_extras(t: float) -> Dictionary[StringName, Vector3]:
	var extras: Dictionary[StringName, Vector3] = {}
	match _action:
		&"cheer":
			var wave := Vector3(-45.0 + 25.0 * sin(t * 18.0), 0, 0)
			extras = {&"arm_l": wave, &"arm_r": wave}
		&"sad":
			extras = {&"head": Vector3(28, 10.0 * sin(t * 4.0), 0)}
		&"point":
			extras = {
				&"arm_r": Vector3(-42.0 + 8.0 * sin(t * 14.0), 0, 0), &"head": Vector3(-8, 0, 0)
			}
		&"drink":
			extras = {&"head": _sip(t)}
		&"fetch":
			# Skloní se pro dřívko, přední tlapky zůstanou na zemi.
			extras = {
				&"chest": Vector3(20, 0, 0),
				&"head": Vector3(18, 0, 0),
				&"arm_l": Vector3(-34, 0, 0),
				&"arm_r": Vector3(-20, 0, 0)
			}
		&"knock":
			# Tři ťuknutí předníma tlapkama.
			var hit := absf(sin(t * TAU))
			extras = {
				&"arm_l": Vector3(-30.0 * hit, 0, 0),
				&"arm_r": Vector3(-30.0 * hit, 0, 0),
				&"body": Vector3(18.0 * hit, 0, 0)
			}
		&"idle":
			var breath := sin(t * 2.4)
			var look := 24.0 * smoothstep(0.5, 0.9, sin(t * 0.9))
			extras = {
				&"head": Vector3(3.0 * breath, look, 0), &"chest": Vector3(1.5 * breath, 0, 0)
			}
	return extras


## Hlava při pití: párkrát si lízne, pak ji zvedne, polkne a skloní se znovu.
func _sip(t: float) -> Vector3:
	var turn := fmod(t, SIP_SECONDS) / SIP_SECONDS
	var up := smoothstep(0.58, 0.72, turn) * (1.0 - smoothstep(0.88, 1.0, turn))
	var lick := 3.0 * sin(t * 20.0) * (1.0 - up)
	var gulp := 5.0 * sin(t * 16.0) * up
	return SWALLOW * up + Vector3(lick + gulp, 0, 0)


## Vlna běží od kořene ke špičce, proto má každá kost zpoždění.
func _tail_extra(joint: int, t: float) -> Vector3:
	var wave := sin(t * 2.2 - joint * 0.9)
	match _action:
		&"walk":
			return Vector3(7.0 * sin(t * TAU / 0.36 - joint * 0.9), 0, 0)
		&"cheer":
			return Vector3(4.0 * wave, 13.0 * sin(t * 11.0 - joint * 0.8), 0)
		&"sad":
			return Vector3(-22.0 if joint == 0 else -6.0, 2.0 * wave, 0)
	return Vector3(2.5 * wave, 5.0 * sin(t * 1.7 - joint * 0.8), 0)
