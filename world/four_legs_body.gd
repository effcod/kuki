class_name FourLegsBody
extends ModelBody
## Čtyřnohé zvíře. Tlapky stojí na mapě a tělo se hýbe nad nimi, proto při chůzi nekloužou.
## Póza je slovník: kosti ve stupních (sklon dopředu, otočení, náklon), root posun těla
## a hop výskok celého zvířete v metrech, front_l a další tři posun tlapky v metrech
## a tip_front_l zvednutí paty ve stupních.

const LEGS: Array[StringName] = [&"back_l", &"front_l", &"back_r", &"front_r"]
## Pořadí nohou při chůzi a v běhu.
const OFFSETS: Dictionary[StringName, Vector2] = {
	&"back_l": Vector2(0.0, 0.0),
	&"front_l": Vector2(0.75, 0.5),
	&"back_r": Vector2(0.5, 0.9),
	&"front_r": Vector2(0.25, 0.4)
}
## Vršek těla se posouvá dozadu, aby bylo shora vidět do obličeje. Naklonění celého modelu
## jako u kuřátka by dlouhému zvířeti zvedlo přední tlapky ze země.
const LEAN_BACK := 0.26
const DEGREE := PI / 180.0
## Díl kroku, po který tlapka stojí, při chůzi a v běhu.
const STANDS := Vector2(0.62, 0.3)
## Nejkratší a nejdelší krok jako díl délky nohy, při chůzi a v běhu.
const WALK_STRIDE := Vector2(0.55, 1.2)
const RUN_STRIDE := Vector2(1.1, 2.7)
## Od jaké vzdálenosti a natočení si stojící zvíře přešlápne.
const STEP_AFTER := 0.07
const STEP_AFTER_TURN := 0.3
## Ani v běhu tlapka neletí vzduchem kratší dobu.
const FASTEST_STEP := 0.14
## O kolik se tělo nejvýš sníží, aby nohy dosáhly na zem.
const LOWEST := 0.2
## Jak rychle se nejvýš ohne kloub nohy, v radiánech za vteřinu. V běhu to stačí.
const JOINT_SPEED := 26.0
const TELEPORT := 1.5
## Jak dlouho se ještě smí otáčet, když si lehá. Potom už se otáčí jen hlava.
const SETTLES := 0.9
const NECK_TURN := 0.85
const FADE := 0.35

var _legs: Array[Leg] = []
## Jak rychle se nejvýš otáčí v radiánech za vteřinu.
var _turn_speed: float = 5.0
## Vteřiny na jeden krok při chůzi a v běhu. Když na rychlost nestačí ani nejdelší krok, zrychlí.
var _step_time := Vector2(0.75, 0.5)
var _step_height := Vector2(0.13, 0.26)
## O kolik jsou v běhu přední a zadní tlapky víc vpředu než vestoje.
var _run_ahead := Vector2(0.12, -0.12)
## Jak moc v běhu zvedá paty proti chůzi.
var _run_heel: float = 1.0
var _shadow_size: float = 0.6
## Vzdálenost předních a zadních tlapek vestoje.
var _legs_apart: float = 1.0
## Za jak dlouho přejde do pózy. Co tu není, trvá FADE.
var _fades: Dictionary[StringName, float] = {}
## Póza, která je vidět, a ta, ze které se přechází.
var _pose: Dictionary[StringName, Vector3] = {}
var _left: Dictionary[StringName, Vector3] = {}
## Díl přechodu do nové pózy.
var _share: float = 1.0
## Bok blíž ke kameře: 1.0 levý, -1.0 pravý. Během činnosti se nemění.
var _near: float = -1.0
var _shown_action: StringName = &"?"
var _was: Vector3
var _speed: float = 0.0
var _way: Vector3 = Vector3.BACK
## Kde v kroku je, jak moc jde a jak moc běží, vše 0.0 až 1.0.
var _phase: float = 0.0
var _going: float = 0.0
var _running: float = 0.0
var _lying: float = 0.0
var _lowered: float = 0.0
var _look: float = 0.0
var _lids := Vector2.ZERO
## Místo mezi ušima.
var _head_top: Vector3
var _icon_place: Vector3


## toes je vzdálenost špičky od kotníku vpředu a vzadu, eyes výška horního a dolního okraje očí,
## top místo mezi ušima.
func _stand_up(toes: Vector2, eyes: Vector2, top: Vector3) -> void:
	_tilted.basis = Basis(Vector3.RIGHT, Vector3(0, 1, -LEAN_BACK), Vector3.BACK)
	_tilted.position.y = Picture.LIFT
	for leg in LEGS:
		var toe := toes.x if leg.begins_with("front") else toes.y
		_legs.append(Leg.new(_skeleton, leg, OFFSETS[leg], toe))
	_legs_apart = _legs[1].home.z - _legs[0].home.z
	_material.set_shader_parameter("eyes", eyes)
	_head_top = top
	Picture.shadows(
		_shadow,
		PackedVector3Array([Vector3(0, 0.55, _shadow_size), Vector3(0, -0.45, _shadow_size)])
	)


## Místo pro bublinu nad hlavou.
func above_head() -> Vector3:
	return _icon_place


## Místo na hlavě, třeba tlama. place je bod na modelu bez pózy, výsledek je posun od postavy.
func on_head(place: Vector3) -> Vector3:
	return _shown(_bone(&"head") * (_rest(&"head").affine_inverse() * place))


## Místo mezi ušima na modelu bez pózy.
func top_of_head() -> Vector3:
	return _head_top


## Kde na zemi stojí tlapka, posun od postavy.
func paw(leg_name: StringName) -> Vector3:
	return _shown(_leg(leg_name).sole())


## Bod modelu tam, kde ho je vidět, jako posun od postavy.
func _shown(on_model: Vector3) -> Vector3:
	return _tilted.transform * (_model.transform * on_model)


func _bone(bone_name: StringName) -> Transform3D:
	return _skeleton.get_bone_global_pose(_skeleton.find_bone(bone_name))


func _leg(leg_name: StringName) -> Leg:
	return _legs[LEGS.find(leg_name)]


func _animate(_blend: float) -> void:
	var is_first := _pose.is_empty()
	var moved := (position - _was) * Vector3(1, 0, 1)
	_was = position
	var is_moved := is_first or moved.length() > TELEPORT
	if is_moved:
		moved = Vector3.ZERO
		_yaw = atan2(_facing.x, _facing.y)
	_measure_walk(moved)
	if _action != _shown_action:
		_start_action(is_first)
	_turn_body()
	_mix(_since)
	_bend_body()
	_place_paws(moved, is_moved)
	_stand_on_paws(is_moved)
	_tilted.position.y = Picture.LIFT + _height + _hop()
	_model.rotation.y = _yaw
	_shade()
	_look_out()


## Co dělá podle činnosti a času. Potomek přidá svoje, tady je, co umí každé čtyřnohé zvíře.
func _wanted(t: float) -> Dictionary[StringName, Vector3]:
	if _going > 0.0:
		return {}
	var look := (
		20.0 * smoothstep(0.5, 0.9, sin(t * 0.8)) - 14.0 * smoothstep(0.6, 0.95, sin(t * 0.5 + 3.6))
	)
	return {&"head": Vector3(1.5 * sin(t * 2.0), look, 0), &"chest": Vector3(sin(t * 2.0), 0, 0)}


## Při těchto činnostech leží: tlapky si nepřešlapují a tělo se neotáčí.
func _lies() -> bool:
	return false


## Kam nejdál se smí tělo otočit. Potomek ho může přidržet.
func _is_held() -> bool:
	return _lies() and _lying > SETTLES


## Jak daleko se otočí za tím, na koho se dívá, když tělo zůstane na místě.
func _neck_turn() -> float:
	return NECK_TURN


func _runs() -> bool:
	return _action == &"run"


## Víčka 0.0 otevřená, 1.0 zavřená: bližší a vzdálenější oko.
func _wanted_lids(t: float) -> Vector2:
	return Vector2.ONE * (1.0 if fmod(t, 3.4) > 3.26 else 0.0)


## Dýchání. Potomek ho ve spánku prohloubí.
func _breathe(t: float) -> void:
	_fill_flank(Vector3(0, 1.0, -0.2), 1.0, 0.012 * sin(t * 2.4))


## Bok se při nádechu zvedne: místo na modelu bez pózy, poloměr a výška v metrech.
func _fill_flank(place: Vector3, radius: float, height: float) -> void:
	var center := _bone(&"body") * (_rest(&"body").affine_inverse() * place)
	_material.set_shader_parameter("flank", Vector4(center.x, center.y, center.z, radius))
	_material.set_shader_parameter("breath", height)


func _fade() -> float:
	return _fades[_action] if _fades.has(_action) else FADE


static func _of(pose: Dictionary[StringName, Vector3], part: StringName) -> Vector3:
	return pose[part] if pose.has(part) else Vector3.ZERO


func _measure_walk(moved: Vector3) -> void:
	var speed := moved.length() / maxf(_delta, 0.001)
	if speed > 0.05:
		_way = moved.normalized()
	_speed = lerpf(_speed, speed, 1.0 - exp(-8.0 * _delta)) if _going > 0.0 else speed
	_going = move_toward(_going, 1.0 if speed > 0.1 else 0.0, _delta * 4.0)
	_running = move_toward(_running, 1.0 if _runs() else 0.0, _delta * 3.5)


func _start_action(is_first: bool) -> void:
	_shown_action = _action
	_left = _pose.duplicate()
	if is_first:
		_left = _wanted(0.0)
	if is_first or not _is_held():
		_near = -side


func _turn_body() -> void:
	_lying = _lying + _delta if _lies() else 0.0
	var wanted := atan2(_facing.x, _facing.y)
	var rest := angle_difference(_yaw, wanted)
	var neck := 0.0
	if _is_held():
		var most_neck := _neck_turn()
		neck = clampf(rest, -most_neck, most_neck) if absf(rest) < PI * 0.8 else 0.0
	else:
		var most := _turn_speed * _delta
		_yaw += clampf(rest * (1.0 - exp(-10.0 * _delta)), -most, most)
	_look = lerpf(_look, neck, 1.0 - exp(-7.0 * _delta))


## Plynulý přechod z pózy, ve které byl, do té nové.
func _mix(t: float) -> void:
	_share = smoothstep(0.0, 1.0, t / _fade())
	var wanted := _wanted(t)
	var parts: Dictionary[StringName, Vector3] = {}
	for part: StringName in _left.keys() + wanted.keys():
		var before: Vector3 = _of(_left, part)
		parts[part] = before.lerp(_of(wanted, part), _share)
	_pose = parts


func _bend_body() -> void:
	var step := _step_pose()
	for part: StringName in [&"body", &"chest", &"neck", &"head", &"ear_l", &"ear_r"]:
		_bend(part, (_part(part) + _of(step, part) * _going) * DEGREE)
	for joint in 3:
		var part := StringName("tail_%d" % (joint + 1))
		if _skeleton.find_bone(part) >= 0:
			_bend(
				part, (_part(part) + _tail_wave(joint, _since) * (1.0 - _share_of_sleep())) * DEGREE
			)
	var root := _skeleton.find_bone(&"body")
	var shift := _part(&"root") + _of(step, &"root") * _going
	_skeleton.set_bone_pose_position(root, _skeleton.get_bone_rest(root).origin + shift)


func _hop() -> float:
	return _part(&"hop").y


func _share_of_sleep() -> float:
	return _share if _action == &"sleep" else 0.0


## Šikmou pózu píšu pro levý bok. Když je blíž ke kameře pravý, převrátí se.
func _to_near(pose: Dictionary[StringName, Vector3]) -> Dictionary[StringName, Vector3]:
	if _near > 0.0:
		return pose
	var turned: Dictionary[StringName, Vector3] = {}
	for part in pose:
		var other := String(part)
		if other.ends_with("_l") or other.ends_with("_r"):
			other = other.left(-1) + ("r" if other.ends_with("_l") else "l")
		var is_place := part == &"root" or part in LEGS
		turned[StringName(other)] = (
			pose[part] * (Vector3(-1, 1, 1) if is_place else Vector3(1, -1, -1))
		)
	return turned


## Póza s něčím navíc.
func _plus(
	pose: Dictionary[StringName, Vector3], extra: Dictionary[StringName, Vector3]
) -> Dictionary[StringName, Vector3]:
	var both := pose.duplicate()
	for part in extra:
		both[part] = _of(both, part) + extra[part]
	return both


## Co k póze patří vždycky: hlavu drží výš, aby jí bylo shora vidět do obličeje, a kouká na strany.
func _part(part: StringName) -> Vector3:
	var pose: Vector3 = _of(_pose, part)
	var look := clampf(_look, -NECK_TURN, NECK_TURN)
	# Co krk sám nezvládne, dotočí hrudník.
	var twist := rad_to_deg(_look - look)
	match part:
		&"chest":
			return pose + Vector3(0, twist * 0.6, 0)
		&"neck":
			return pose + Vector3(-14.0 * _raised(), rad_to_deg(look) * 0.4 + twist * 0.25, 0)
		&"head":
			return pose + Vector3(-16.0 * _raised(), rad_to_deg(look) * 0.6 + twist * 0.15, 0)
	return pose


## Z boku je do obličeje vidět i bez zvednuté hlavy.
func _raised() -> float:
	return lerpf(0.35, 1.0, smoothstep(-0.2, 0.8, cos(_yaw + _look)))


## Jak se tělo hýbe při chůzi a běhu. Úhly ve stupních, root v metrech.
func _step_pose() -> Dictionary[StringName, Vector3]:
	var turn := _phase * TAU
	var walk: Dictionary[StringName, Vector3] = {
		&"root": Vector3(0.02 * sin(turn), -0.045 + 0.018 * cos(turn * 2.0), 0),
		&"body": Vector3(1.0 * sin(turn * 2.0), 3.5 * sin(turn), 2.0 * sin(turn)),
		&"chest": Vector3(-1.0 * sin(turn * 2.0), -5.0 * sin(turn), -3.0 * sin(turn)),
		&"neck": Vector3(2.0 * sin(turn * 2.0 + 0.6), 1.5 * sin(turn), 1.0 * sin(turn)),
		&"head": Vector3(-2.0 * sin(turn * 2.0 + 0.9), 0, 0)
	}
	# V běhu se tělo natáhne, když se odrazí zadníma, a skrčí, když se odrazí předníma.
	var reach := cos((_phase - 0.33) * TAU)
	var run: Dictionary[StringName, Vector3] = {
		&"root": Vector3(0, -0.07 + 0.05 * cos((_phase - 0.36) * TAU * 2.0), 0),
		&"body": Vector3(-7.0 * reach, 0, 0),
		&"chest": Vector3(4.0 - 5.0 * reach, 0, 0),
		&"neck": Vector3(2.0 + 6.0 * reach, 0, 0),
		&"head": Vector3(-2.0 + 5.0 * reach, 0, 0),
		&"ear_l": Vector3(-14, 0, 0),
		&"ear_r": Vector3(-14, 0, 0)
	}
	var pose: Dictionary[StringName, Vector3] = {}
	for part in run:
		pose[part] = _of(walk, part).lerp(run[part], _running)
	return pose


## Vlna běží od kořene ke špičce, proto má každá kost zpoždění.
func _tail_wave(joint: int, t: float) -> Vector3:
	var stands := Vector3(2.0 * sin(t * 1.6 - joint * 0.9), 5.0 * sin(t * 1.3 - joint * 0.8), 0)
	var turn := _phase * TAU
	var walks := Vector3(5.0 * sin(turn * 2.0 - joint * 0.9), 8.0 * sin(turn - joint * 0.8), 0)
	var runs := Vector3(26.0 if joint == 0 else 6.0, 0, 0)
	runs.x += 9.0 * sin(turn - joint * 0.9)
	return stands.lerp(walks.lerp(runs, _running), _going)


## Místo na mapě, kam v póze patří tlapka.
func _home(leg: Leg, pose: Dictionary[StringName, Vector3]) -> Vector3:
	return _on_map(leg.home + _of(pose, leg.name))


func _on_map(on_model: Vector3) -> Vector3:
	return position * Vector3(1, 0, 1) + on_model.rotated(Vector3.UP, _yaw)


func _place_paws(moved: Vector3, is_moved: bool) -> void:
	var stands := lerpf(STANDS.x, STANDS.y, _running)
	var length := _legs[0].length
	var walk := clampf(_speed * _step_time.x, WALK_STRIDE.x * length, WALK_STRIDE.y * length)
	var run := clampf(_speed * _step_time.y, RUN_STRIDE.x * length, RUN_STRIDE.y * length)
	var stride := lerpf(walk, run, _running)
	var ahead := moved.length() / stride
	_phase = fposmod(_phase + ahead, 1.0)
	var is_going := ahead > 0.0005
	for leg in _legs:
		var pose: Vector3 = _of(_pose, leg.name)
		var to := _home(leg, _pose)
		if is_moved:
			leg.at = to
			leg.yaw = _yaw
			leg.is_lifted = false
		elif _holds(leg):
			pass
		elif _lies() or pose.y > 0.02:
			# Leží nebo má tlapku ve vzduchu: jde rovnou za pózou.
			_free_leg(leg, to)
		elif is_going:
			leg.is_free = false
			_walk_leg(leg, to, stride, stands, ahead)
		else:
			leg.is_free = false
			_stand_leg(leg, to)


## Tahle tlapka se nehýbe, ať zvíře dělá cokoli.
func _holds(_leg_there: Leg) -> bool:
	return false


func _free_leg(leg: Leg, to: Vector3) -> void:
	if not leg.is_free:
		leg.is_free = true
		leg.is_lifted = false
		leg.slack = leg.at - to
	var share := 1.0 - exp(-9.0 * _delta)
	leg.slack *= 1.0 - share
	leg.at = to + leg.slack
	leg.yaw = lerp_angle(leg.yaw, _yaw, share)
	leg.tip = lerpf(leg.tip, _tip(leg), 1.0 - exp(-14.0 * _delta))


func _tip(leg: Leg) -> float:
	return _of(_pose, leg.tip_name).x * DEGREE


func _walk_leg(leg: Leg, to: Vector3, stride: float, stands: float, ahead: float) -> void:
	var stance := stride * stands
	to += _way * _running * (_run_ahead.x if leg.is_front else _run_ahead.y)
	var phase := fposmod(_phase + lerpf(leg.walk_offset, leg.run_offset, _running), 1.0)
	var late := (to - leg.at).dot(_way)
	var heel := lerpf(1.0, _run_heel, _running)
	if not leg.is_lifted:
		# Zvedne se, když na ni přijde řada, nebo když už by zůstala moc pozadu.
		# Přední v běhu dřív, dozadu natažená by zmačkala hrudník.
		var most_late := lerpf(0.6, 0.25, _running) if leg.is_front else 0.6
		var is_late := late > stance * most_late or to.distance_to(leg.at) > stance
		if (phase > stands and phase < 0.8) or is_late:
			leg.lift(maxf(0.25, 1.0 - phase))
		else:
			var tip := 0.5 * heel * smoothstep(0.1, 0.5, late / leg.length)
			leg.tip = lerpf(leg.tip, tip, 1.0 - exp(-20.0 * _delta))
			return
	# Když teprve vstává, krčí se a tlapky by zvedal až k tělu.
	var height := lerpf(_step_height.x, _step_height.y, _running)
	height *= clampf(1.0 + 2.0 * _part(&"root").y, 0.2, 1.0)
	var share := minf(ahead / leg.air, _delta / FASTEST_STEP)
	leg.swing(share, to + _way * stance * 0.5, _yaw, height, 0.9 * heel)


## Stojí. Když je tělo jinde než tlapky, přešlápne si, ale nikdy víc než dvěma najednou.
func _stand_leg(leg: Leg, to: Vector3) -> void:
	if not leg.is_lifted:
		var is_off := to.distance_to(leg.at) > STEP_AFTER
		is_off = is_off or absf(angle_difference(leg.yaw, _yaw)) > STEP_AFTER_TURN
		var lifted := _legs.filter(func(other: Leg) -> bool: return other.is_lifted).size()
		leg.tip = lerpf(leg.tip, _tip(leg), 1.0 - exp(-12.0 * _delta))
		leg.at.y = move_toward(leg.at.y, 0.0, _delta)
		if not is_off or lifted >= 2:
			return
		leg.lift()
	leg.swing(_delta / Leg.STEP_SECONDS, to, _yaw, 0.1, 0.4)


## Sníží tělo tak, aby nohy na tlapky dosáhly, a ohne je.
func _stand_on_paws(is_moved: bool) -> void:
	var back := Transform3D(Basis(Vector3.UP, _yaw), position * Vector3(1, 0, 1)).affine_inverse()
	var ankles: Array[Vector3] = []
	var turns: Array[Basis] = []
	var lower := 0.0
	for leg in _legs:
		leg.find_hip()
		var turn := Basis.from_euler(Vector3(leg.tip, leg.yaw - _yaw, 0))
		turns.append(turn)
		ankles.append(leg.ankle(back * leg.at, turn))
		lower = maxf(lower, leg.missing(back, ankles[-1]))
	var root := _skeleton.find_bone(&"body")
	var place := _skeleton.get_bone_pose_position(root)
	_lowered = move_toward(_lowered, minf(lower, LOWEST), 2.0 * _delta)
	_skeleton.set_bone_pose_position(root, place - Vector3(0, _lowered, 0))
	var most_turn := TAU if is_moved else JOINT_SPEED * _delta
	for i in _legs.size():
		_legs[i].lower_hip(_lowered)
		_legs[i].reach(ankles[i], turns[i], most_turn)


## Stín leží mezi trupem a tlapkami, které jsou na zemi, i když se zvíře vztyčí nebo poskočí.
func _shade() -> void:
	var trunk := (_bone(&"neck").origin + _bone(&"body").origin) / 2.0
	var paws := Vector3.ZERO
	var most := 0.001
	var ends := Vector2(9.0, -9.0)
	for leg in _legs:
		var place := leg.sole()
		var share := 1.0 - smoothstep(0.1, 0.7, place.y)
		paws += place * share
		most += share
		var along := lerpf(trunk.z, place.z, share)
		ends = Vector2(minf(ends.x, along), maxf(ends.y, along))
	# Čím víc tlapek je ve vzduchu, tím víc stín patří k těm, na kterých zvíře stojí.
	var center := (paws / most).lerp(trunk, most / 12.0) if most > 0.5 else trunk
	_shadow.position = Vector3(center.x, 0, center.z).rotated(Vector3.UP, _yaw)
	_shadow.rotation.y = _yaw
	var long := clampf((ends.y - ends.x) / _legs_apart, 0.55, 1.15)
	_shadow.scale = Vector3(1.0, 1.0, long) * (1.0 - 0.4 * clampf(_height + _hop(), 0.0, 1.0))


func _look_out() -> void:
	_show_face()
	_lids = _lids.lerp(_wanted_lids(_since), 1.0 - exp(-22.0 * _delta))
	var head := _bone(&"head")
	_material.set_shader_parameter("to_head", _rest(&"head") * head.affine_inverse())
	_material.set_shader_parameter("lids", _lids if _near > 0.0 else Vector2(_lids.y, _lids.x))
	_breathe(_since)
	var top := on_head(_head_top) + Vector3(0, 0.3, -0.35)
	_icon_place = (
		top if _icon_place == Vector3.ZERO else _icon_place.lerp(top, 1.0 - exp(-9.0 * _delta))
	)
