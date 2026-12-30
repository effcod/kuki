class_name SpiderBody
extends ModelBody
## 3D pavouk s noční čepičkou: spustí se na vlákně, opraví pavučinu, odkráčí, spí a polehává.
## Vzbuzený ustoupí, nebo kousne a honí.
## Model a kostru vyrábí tools/build_small_animals.sh, pohyby se počítají tady.
## Nohy stojí na podkladu a tělo se nese nad nimi. Podklad je louka, nebo pavučina.

const DROP := 7.0
## Jak daleko vyrazí tělem, když kousne. Klapne přesně, když kousnutí platí.
const LUNGE := 0.5
const TELEPORT := 1.5
const DEGREE := PI / 180.0
## Vršek těla se posouvá dozadu, aby bylo shora vidět do obličeje.
const LEAN_BACK := 0.2
const SHADOW := 0.95

## Kudy po pavučině chodí: výška jejího středu, poloměr okruhu a jak rychle ho obchází.
const WEB_MIDDLE := 1.65
const BEFORE_WEB := 0.12
const ROUND := Vector2(0.62, 0.45)
const ROUND_SPEED := 0.9
const CLIMBS_OFF := 0.8

## Díl kroku, po který noha stojí, a jak dlouhý je krok: vteřiny, nejmíň a nejvíc metrů.
## Zvlášť při chůzi a při útoku.
const STANDS := Vector2(0.62, 0.46)
const STRIDE_SECONDS := 0.42
const STRIDE := Vector2(0.34, 1.15)
const STEP_HEIGHT := Vector2(0.2, 0.26)
const STEP_SECONDS := 0.24
## Od jaké vzdálenosti si stojící pavouk přešlápne.
const STEP_AFTER := 0.1
## Kolik metrů chůze je pro nohy jeden radián otáčení.
const TURN_REACH := 0.9
const CALM_TURN := 4.0
const FAST_TURN := 13.0
const HEAD_TOP := Vector3(0, 1.1, 0.2)
## Kde na zádech drží vlákno.
const THREAD_AT := Vector3(0, 0.95, -0.22)
## Jak moc se na pavučině položí do její roviny. Celý ne, nebylo by mu vidět do obličeje.
const LIES_ON_WEB := 0.5
## Než se začne válet, protáhne se.
const STRETCHES := 1.1

## Jak vysoko ještě visí, 1.0 až 0.0, a jestli právě opravuje. Nastavuje příběh mapy.
var hanging: float = 0.0
var is_mending: bool = false

var _thread: MeshInstance3D
var _legs: Array[SpiderLeg] = []
var _was: Vector3
var _is_shown: bool = false
## Kde tělo je na podkladu, kam jde a kde v kroku je.
var _spot: Vector3
var _way: Vector3 = Vector3.BACK
var _phase: float = 0.0
var _going: float = 0.0
## Jak moc je na pavučině, jak dlouho už opravuje a kde na ní proti středu je.
var _on_web: float = 0.0
var _flat: float = 0.0
var _mended_for: float = 0.0
var _round: Vector3
## Jak moc visí ve vzduchu, pak mají nohy volno.
var _hangs: float = 0.0
## Póza jako čísla. Každé se k tomu, co má být, blíží plynule.
var _pose: Dictionary[StringName, float] = {}
var _lids: float = 0.0


func _ready() -> void:
	_load_model("animals/spider_model", 1.0)
	_add_face("animals/spider_model_angry", [&"rush", &"glare", &"bite"])
	_tilted.basis = Basis(Vector3.RIGHT, Vector3(0, 1, -LEAN_BACK), Vector3.BACK)
	for number in 4:
		_legs.append(SpiderLeg.new(_skeleton, number, true))
		_legs.append(SpiderLeg.new(_skeleton, number, false))
	_material.set_shader_parameter("eyes", Vector2(0.85, 0.5))
	Picture.shadow(_shadow, SHADOW)
	var line := QuadMesh.new()
	line.size = Vector2(0.04, DROP)
	line.center_offset = Vector3(0, DROP / 2.0, 0)
	var white := StandardMaterial3D.new()
	white.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	white.albedo_color = Color(0.95, 0.97, 0.95)
	line.material = white
	_thread = MeshInstance3D.new()
	_thread.mesh = line
	_thread.rotation.x = Picture.TILT
	add_child(_thread)


func above_head() -> Vector3:
	# Vztyčenému pavoukovi by bublina zakryla obličej.
	return _shown(_trunk() * HEAD_TOP) + Vector3(0, 0.5, -0.4)


## Kde je při chůzi po zemi špička nohy, posun od postavy.
func foot(leg: SpiderLeg) -> Vector3:
	return _shown(leg.tip())


func _shown(on_model: Vector3) -> Vector3:
	return _tilted.transform * (_model.transform * on_model)


## Jak se tělo posunulo proti modelu bez pózy.
func _trunk() -> Transform3D:
	var bone := _skeleton.find_bone(&"body")
	return _skeleton.get_bone_global_pose(bone) * _rest(&"body").affine_inverse()


func _animate(_blend: float) -> void:
	var moved := (position - _was) * Vector3(1, 0, 1)
	_was = position
	var is_new := not _is_shown or moved.length() > TELEPORT
	_is_shown = true
	var is_up := hanging > 0.0 or is_mending
	_on_web = 1.0 if is_up else move_toward(_on_web, 0.0, _delta / CLIMBS_OFF)
	_flat = move_toward(_flat, 1.0 if is_mending else 0.0, _delta / CLIMBS_OFF)
	_hangs = 1.0 if hanging > 0.0 else move_toward(_hangs, 0.0, _delta / 0.35)
	if is_new:
		moved = Vector3.ZERO
	moved += _walk_the_web()
	_spot += moved
	var turned := _turn_body(moved, is_new)
	_measure_walk(moved, turned)
	_strike_pose(is_new)
	_bend_body()
	_place_legs(moved, turned, is_new)
	_stand()
	_draw_after(Meadow.AFTER_WEB if is_mending or hanging > 0.0 else 0.0)
	_look_out()


## Obchází střed pavučiny a po opravě sleze. Vrátí, o kolik se po ní pohnul.
func _walk_the_web() -> Vector3:
	_mended_for = _mended_for + _delta if is_mending else _mended_for
	if _on_web <= 0.0:
		_mended_for = 0.0
	var before := _round
	var turn := _mended_for * ROUND_SPEED
	var starts := smoothstep(0.0, 1.5, _mended_for) * _on_web
	_round = Vector3(ROUND.x * sin(turn), 0, ROUND.y * sin(turn * 2.0)) * starts
	return _round - before


func _turn_body(moved: Vector3, is_new: bool) -> float:
	var wanted := atan2(_facing.x, _facing.y)
	if hanging > 0.0:
		wanted = 0.0
	elif is_mending:
		wanted = atan2(moved.x, moved.z) if moved.length() > 0.0005 else _yaw
	if is_new:
		_yaw = wanted
		return 0.0
	var most := (FAST_TURN if _is_angry() else CALM_TURN) * _delta
	var rest := angle_difference(_yaw, wanted) * (1.0 - exp(-12.0 * _delta))
	var turned := clampf(rest, -most, most)
	_yaw = wrapf(_yaw + turned, -PI, PI)
	return turned


func _measure_walk(moved: Vector3, turned: float) -> void:
	if moved.length() > 0.0005:
		_way = moved.normalized()
	var is_going := moved.length() > 0.1 * _delta or absf(turned) > 0.4 * _delta
	_going = move_toward(_going, 1.0 if is_going else 0.0, _delta * 5.0)


func _is_angry() -> bool:
	return _action in [&"rush", &"glare", &"bite"]


## Co má dělat tělo: výška v metrech, sklony ve stupních, zbytek 0.0 až 1.0.
## rear jsou zvednuté přední nohy, curl nohy přitažené k tělu.
func _wanted() -> Dictionary[StringName, float]:
	var t := _since
	if _hangs > 0.5:
		return {&"curl": 0.55 + 0.1 * sin(t * 2.2), &"roll": 5.0 * sin(t * 1.4)}
	if is_mending:
		return {&"height": -0.08, &"roll": 4.0 * sin(_mended_for * 5.0)}
	var pose: Dictionary[StringName, float] = {&"height": 0.012 * sin(t * 1.8)}
	match _action:
		&"sleep":
			# Trochu zakloněný, ať jsou vidět zavřené oči.
			pose = {&"height": -0.14, &"pitch": -13.0, &"curl": 0.42, &"droop": 1.0}
		&"laze":
			pose = _laze(t)
		&"wrap":
			# Předními nohama motá vlákno a kolébá se u toho.
			pose = {&"height": 0.05, &"pitch": -6.0, &"roll": 5.0 * sin(t * 5.0), &"reel": 1.0}
		&"stand":
			# Trhne sebou a zvedne se na nohy.
			var start := sin(PI * clampf(t * 2.5, 0.0, 1.0))
			pose = {&"height": 0.06 + 0.08 * start, &"pitch": -5.0 * start}
		&"rush":
			pose = {&"height": 0.02, &"pitch": -6.0, &"rear": 0.35}
		&"glare":
			var high := 0.08 + 0.03 * sin(t * 9.0)
			pose = {&"height": high, &"pitch": -14.0, &"rear": 1.0, &"wave": 1.0}
	return pose


## Protáhne se, opře se dozadu, přední nohy dá za hlavu a druhýma pohupuje ve vzduchu.
func _laze(t: float) -> Dictionary[StringName, float]:
	if t < STRETCHES:
		var reach := sin(PI * t / STRETCHES)
		return {&"height": 0.1 * reach, &"pitch": -8.0 * reach, &"curl": -0.3 * reach}
	return {
		&"height": -0.13,
		&"pitch": -30.0 + 2.0 * sin(t * 1.5),
		&"roll": 6.0 * sin(t * 0.8),
		&"lounge": 1.0,
		&"droop": 0.6
	}


func _strike_pose(is_new: bool) -> void:
	var wanted := _wanted()
	var rate := 16.0 if _is_angry() else 6.0
	for part: StringName in [
		&"height", &"pitch", &"roll", &"rear", &"wave", &"curl", &"droop", &"lounge", &"reel"
	]:
		var goal: float = wanted.get(part, 0.0)
		var now: float = _pose.get(part, goal)
		_pose[part] = goal if is_new else lerpf(now, goal, 1.0 - exp(-rate * _delta))
	_pose[&"snap"] = 0.0
	if _action == &"bite":
		var snap := smoothstep(0.0, SpiderDen.SNAPS_AFTER, _since)
		_pose[&"snap"] = snap * (1.0 - smoothstep(0.2, SpiderDen.BITE_SECONDS, _since))


func _bend_body() -> void:
	var turn := _phase * TAU
	var sway := _going * (0.4 if _is_angry() else 1.0)
	var snap := _pose[&"snap"]
	var roll := _pose[&"roll"] + 4.0 * sin(turn) * sway
	var pitch := _pose[&"pitch"] + 1.2 * sin(turn * 2.0) * sway + 13.0 * snap
	_bend(&"body", Vector3(pitch, 2.5 * sin(turn) * sway, roll) * DEGREE)
	_bend_cap(turn, sway)
	var root := _skeleton.find_bone(&"body")
	var shift_by := Vector3(0, _pose[&"height"] + 0.014 * cos(turn * 2.0) * sway, LUNGE * snap)
	_skeleton.set_bone_pose_position(root, _skeleton.get_bone_rest(root).origin + shift_by)


## Špička čepičky se klátí za tělem, při běhu vlaje dozadu a ve spánku visí na stranu.
func _bend_cap(turn: float, sway: float) -> void:
	var flies := -20.0 * _going if _is_angry() else 0.0
	for i in 3:
		var late := 0.7 * (i + 1)
		var swings := 9.0 * sin(turn - late) * sway + 1.5 * sin(_since * 1.6 - late)
		var bounces := 7.0 * cos(turn * 2.0 - late) * sway
		var droops := -13.0 * _pose[&"droop"]
		_bend(StringName("cap_%d" % (i + 1)), Vector3(flies + bounces, 0, swings + droops) * DEGREE)


## Každá noha stojí na místě, dokud na ni nepřijde řada. Ve vzduchu letí tam, kde bude potřeba.
func _place_legs(moved: Vector3, turned: float, is_new: bool) -> void:
	var travel := moved.length() + absf(turned) * TURN_REACH
	var speed := travel / maxf(_delta, 0.001)
	var fast := smoothstep(2.0, 4.5, speed)
	var stride := clampf(speed * STRIDE_SECONDS, STRIDE.x, STRIDE.y)
	var stands := lerpf(STANDS.x, STANDS.y, fast)
	var ahead := travel / stride
	_phase = fposmod(_phase + ahead, 1.0)
	var lead := (
		_way * stride * stands * 0.5 * smoothstep(0.0, 0.3, moved.length() / maxf(travel, 0.001))
	)
	var to_model := Basis(Vector3.UP, -_yaw)
	for leg in _legs:
		var to := _home(leg)
		if is_new:
			leg.put(to)
		var off := leg.at.distance_to(to)
		var phase := fposmod(_phase + leg.offset, 1.0)
		if ahead > 0.0005:
			var is_late := off > stride * stands * 0.75 + 0.05
			if not leg.is_lifted and ((phase > stands and phase < 0.9) or is_late):
				leg.lift()
			var share := maxf(ahead / (1.0 - stands), _delta / STEP_SECONDS * 0.5)
			if leg.is_lifted:
				leg.swing(share, to + lead, lerpf(STEP_HEIGHT.x, STEP_HEIGHT.y, fast))
		elif leg.is_lifted:
			leg.swing(_delta / STEP_SECONDS, to, 0.0)
		elif off > STEP_AFTER and _may_step(leg):
			leg.lift()
		var place := to_model * (leg.at - _spot)
		leg.reach(_in_the_air(leg, place))


## Místo na podkladu, kam noha patří. Spící ji má přitaženou k tělu.
func _home(leg: SpiderLeg) -> Vector3:
	var place := leg.home * (1.0 - 0.45 * _pose[&"curl"])
	return _spot + place.rotated(Vector3.UP, _yaw)


## Stojící pavouk nezvedne dvě sousední nohy najednou.
func _may_step(leg: SpiderLeg) -> bool:
	for other in _legs:
		var is_near := absi(other.row - leg.row) + (0 if other.side == leg.side else 1) == 1
		if is_near and other.is_lifted:
			return false
	return true


## Nohy, které zrovna nestojí: visící je má volně pod sebou, hrozící má přední nahoře.
func _in_the_air(leg: SpiderLeg, place: Vector3) -> Vector3:
	if _hangs > 0.0:
		var slow := 0.05 * sin(_since * 2.6 + leg.row * 1.3 + leg.side)
		var loose := leg.home * (0.74 + slow) + Vector3(0, -0.25 + slow, 0)
		return place.lerp(loose, smoothstep(0.0, 1.0, _hangs))
	if leg.row <= 1 and _pose[&"reel"] > 0.01:
		var spin := _since * 9.0 + PI * leg.row + (0.0 if leg.side > 0.0 else PI / 2.0)
		var winds := Vector3((0.36 + 0.16 * leg.row) * leg.side, 0.34 + 0.16 * sin(spin), 1.0)
		winds.z += 0.16 * cos(spin)
		return place.lerp(winds, _pose[&"reel"])
	if leg.row <= 1 and _pose[&"lounge"] > 0.01:
		var swings := 0.09 * sin(_since * 2.4 + PI * 0.5 * leg.side)
		var rests := Vector3(0.62 * leg.side, 1.0, -0.42)
		if leg.row == 1:
			rests = Vector3(0.62 * leg.side, 0.85 + swings, 0.62)
		return place.lerp(rests, _pose[&"lounge"])
	if leg.row > 0:
		return place
	var snap := _pose[&"snap"]
	var wave := 0.12 * sin(_since * 8.0 + leg.side) * _pose[&"wave"]
	# Do stran a vysoko, dopředu by mířily proti kameře a nebylo by je vidět.
	var high := Vector3((0.85 - 0.5 * wave) * leg.side, 1.2 + wave, 0.4)
	var strikes := Vector3(0.3 * leg.side, 0.2, 1.5)
	place = place.lerp(high, _pose[&"rear"])
	return place.lerp(strikes, snap)


## Postaví model na louku nebo na pavučinu, a dokud visí, spustí ho na vlákně.
func _stand() -> void:
	var share := smoothstep(0.0, 1.0, _on_web)
	var flat := smoothstep(0.0, 1.0, _flat)
	var floor_turn := Basis(Vector3.RIGHT, (PI / 2.0 + Picture.TILT) * flat * LIES_ON_WEB)
	var web := Picture.along() * WEB_MIDDLE + Picture.toward() * BEFORE_WEB
	var middle := web * share + floor_turn * _round
	middle += Picture.along() * DROP * hanging * hanging
	_model.basis = floor_turn * Basis(Vector3.UP, _yaw)
	_model.position = middle
	_tilted.basis = Basis(Vector3.RIGHT, Vector3(0, 1, -LEAN_BACK * (1.0 - flat)), Vector3.BACK)
	_tilted.position.y = Picture.LIFT + _height
	_thread.visible = hanging > 0.0
	_thread.position = _shown(_trunk() * THREAD_AT)
	_shadow.visible = hanging < 0.3
	var trunk := Vector3(0, 0, -0.1 + LUNGE * _pose[&"snap"]).rotated(Vector3.UP, _yaw)
	_shadow.position = trunk
	_shadow.scale = Vector3.ONE * (1.0 - 0.35 * share)


func _look_out() -> void:
	_show_face()
	var wanted := 1.0 if fmod(_since, 4.6) > 4.45 else 0.0
	if _action == &"sleep" and _on_web <= 0.0:
		wanted = 1.0
	_lids = lerpf(_lids, wanted, 1.0 - exp(-16.0 * _delta))
	_material.set_shader_parameter("lids", Vector2.ONE * _lids)
	_material.set_shader_parameter("to_head", _trunk().affine_inverse())
	var middle := _trunk() * Vector3(0, 0.45, -0.1)
	_material.set_shader_parameter("flank", Vector4(middle.x, middle.y, middle.z, 0.65))
	var depth := 0.03 if _action == &"sleep" else 0.012
	_material.set_shader_parameter("breath", depth * sin(_since * 1.6))
