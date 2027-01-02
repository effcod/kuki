class_name ChickBody
extends ModelBody
## 3D kuřátko. Model a kostru vyrábí tools/build_chick_model.py, Maju tools/build_rainbow_chick.py.
## Pohyby se počítají tady a mají je obě stejné.

## Model je vysoký 1.9, kuřátko na louce asi 1.4 metru.
const SIZE := 0.74
const FEET := 0.95
const LOOK_AT_PLAYER_AFTER := 1.5
const PLUNGE_SPEED := 9.0
## Co kuřátko nese, je před špičkou zobáčku (0.05, 0.27, 0.81). Blíž by to procházelo tváří.
const DROP_PLACE := Vector3(0.05, 0.06, 0.92)
const STICK_PLACE := Vector3(0.05, 0.13, 0.91)
## Dřívko je na obrázku šikmo, o tolik se narovná, aby nezakrývalo oko.
const STICK_SLOPE := -0.24
const FISH_PLACE := Vector3(0.05, 0.08, 0.96)
## Čepička ze skořápky: zmenšená, posazená na temeno a trochu nakřivo.
const CROWN := Vector3(0.0, -0.28, 0.17)
const CROWN_SIZE := 1.235

## Prut: šířka v metrech a na obrázku v bodech místo, za které se drží, a špička.
const ROD_WIDTH := 1.9
const ROD_GRIP := Vector2(30, 80)
const ROD_TIP := Vector2(226, 8)
## Od jakého sklonu prut ohýbá ryba a kuřátko se zapírá.
const ROD_PULLED := -0.1
## Konec křídla v osách modelu, na druhé straně zrcadlově.
const WING_TIP := Vector3(0.52, -0.3, 0.12)
## Při čem je vidět věc, kterou drží v křídle. Při ostatních činnostech ji na chvíli schová, křídla
## i zobáček potřebuje na něco jiného.
const HANDS_FREE: Array[StringName] = [
	&"idle",
	&"walk",
	&"sneak",
	&"jump",
	&"fly",
	&"call",
	&"point",
	Advice.POSE,
	&"refuse",
	&"enjoy",
	&"startle",
	&"gaze",
	&"peek",
	&"look_around",
	&"stretch",
	&"shake_off"
]
## O kolik radiánů křídlo s věcí zvedne.
const HOLDS_UP := 1.25
## O kolik musí být druhé křídlo blíž ke kameře, aby si do něj věc přendalo.
const CHANGES_AT := 0.15
## Píšťalka v zobáčku. Dívá se náustkem k němu.
const WHISTLE_PLACE := Vector3(0.05, 0.02, 0.95)
const BLOWS := 0.8
## Mávnutí za letu: dva rozmachy, mnohem větší než třepotání, kterým letí. Jak dlouho trvají a
## jak vysoko a nízko při nich křídla jsou.
const FLAP_SECONDS := 0.5
const FLAP_TOP := 2.0
const FLAP_BOTTOM := -0.2
## Kolikrát se křídla při rozmachu natáhnou. Jsou krátká a z boku by nebyla vidět.
const FLAP_REACH := 1.6
## Jak dlouho letí chycená ryba z vody do zobáčku.
const FISH_FLIES := 0.5
const DROP := "res://assets/ui/water.svg"
const TEAR_SECONDS := 0.7
## Zívnutí: o kolik radiánů zvedne zobáček a křídla, o kolik se protáhne a od kdy má zavřené oči.
const YAWNS_UP := 0.42
const YAWN_LIFTS_WINGS := 0.6
const YAWN_STRETCHES := 0.08
const YAWN_SHUTS_EYES := 0.3
## O kolik radiánů při pípnutí zvedne hlavu.
const PEEPS_UP := 0.4
## Kdy po ztrátě srdíčka ukápnou první slzy a za jak dlouho po nich druhé.
const WEEPS_AFTER: Array[float] = [0.95, 0.4]

## Jak hluboko stojí ve vodě v metrech. Nastavuje hlavní scéna.
var depth: float = 0.0
## Schovává se v křoví, jinak null. Nastavuje BushBed.
var hiding: Hiding
## Jméno kuřátka z content/chicks/.
var id: StringName
## Smí se teď bavit samo, viz Pastime? Nastavuje hlavní scéna.
var may_play: bool = false
var pastime := Pastime.new()
## O kolik radiánů je prut zvednutý. Při chytání ho nastavuje FishingView.
var rod_turn: float = 0.0
## Jak moc zrovna zívá, od 0.0 do 1.0. Jde to i za chůze, viz NightYawns.
var yawn: float = 0.0

var _drop: Sprite3D
var _stick: Sprite3D
var _fish: Sprite3D
var _key: Sprite3D
var _whistle: Sprite3D
var _blows_left: float = 0.0
var _flap_left: float = 0.0
var _rod: Sprite3D
var _wings: Array[BoneAttachment3D] = []
## Jak moc je které křídlo zvednuté kvůli věci, od 0.0 do 1.0.
var _raised: Array[float] = [0.0, 0.0]
## Ve kterém křídle věc drží.
var _hand: int = 0
var _held_thing := HeldThing.new()
var _in_wing: StringName = &""
var _things: Array[StringName] = []
var _icon: StringName = &""
var _head: BoneAttachment3D
var _ripple := Node3D.new()
var _sunk: float = 0.0
## Natočení částí těla v radiánech, squash je svislé smáčknutí a lift nadskočení v metrech.
## Ocásek se perkem zvedá a sklápí, wagem vrtí do stran. Reach je o kolik metrů se celé natáhne
## dopředu.
var _pose: Dictionary[StringName, float] = {
	&"nod": 0.0,
	&"shake": 0.0,
	&"flap": 0.0,
	&"stride": 0.0,
	&"lean": 0.0,
	&"wag": 0.0,
	&"perk": 0.0,
	&"squash": 1.0,
	&"lift": 0.0,
	&"reach": 0.0
}


## Postaví tělo kuřátka podle jeho jména z content/chicks/. Volá se jednou, před prvním refresh().
func build(chick: StringName) -> void:
	id = chick
	_load_model("chicks/%s_model" % chick, SIZE)
	_fill_beak()
	_take_rod()
	Picture.shadow(_shadow, 0.5)
	add_child(_ripple)
	Picture.ripple(_ripple, 0.62)


func refresh(character: Character, delta: float, place: Vector3) -> void:
	_things = character.things
	_in_wing = character.in_wing
	_icon = character.icon()
	super(character, delta, hiding.place if hiding else place)


## Špička prutu ve 3D, od ní vede vlasec.
func rod_tip() -> Vector3:
	var pixels := Vector2(ROD_TIP.x - ROD_GRIP.x, ROD_GRIP.y - ROD_TIP.y) * _rod.pixel_size
	return _rod.global_transform * Vector3(pixels.x * side, pixels.y, 0)


## Místo pro bublinu nad hlavou. Kdo je v křoví, má ji nad křovím.
func above_head() -> Vector3:
	var above := Vector3(0, 1.5 + _height - _sunk, -0.75) * scale
	return above.lerp(hiding.bubble - position, hiding.share) if hiding else above


## Kde má zobáček.
func beak() -> Vector3:
	return _drop.global_position


## Kam na hlavě patří čepička ze skořápky.
func crown() -> Transform3D:
	var rest := _rest(&"head")
	var place := Transform3D(Basis.from_euler(Vector3(-0.1, 0, 0.12)) * CROWN_SIZE, CROWN)
	return _head.global_transform * rest.affine_inverse() * place


## Po srdíčku, o které přišlo, mu dvakrát ukápnou slzy, až když dopadne.
func weep() -> void:
	var tween := create_tween()
	for after in WEEPS_AFTER:
		tween.tween_interval(after)
		tween.tween_callback(_weep_once)


## Zapíská, píšťalku má na chvíli v zobáčku.
func blow() -> void:
	_blows_left = BLOWS


## Mávne za letu křídly a pár bílých pírek se snese dolů.
func flap() -> void:
	_flap_left = FLAP_SECONDS
	Feathers.shed(get_parent_node_3d(), position + Vector3(0, 0.6 + _height, 0) * scale)


func drop_tears() -> void:
	for eye: float in [-1.0, 1.0]:
		var picture := load(DROP) as Texture2D
		var tear := Picture.carried(self, picture, 0.2 * scale.x)
		tear.top_level = true
		tear.no_depth_test = true
		var from := position + Vector3(0.07 + 0.27 * eye, 0.95, 0.65) * scale
		var to := from + Vector3(0.22 * eye, -0.75, 0.15) * scale
		Picture.fly(tear, from, to, 0.12, TEAR_SECONDS)
		tear.create_tween().tween_callback(tear.queue_free).set_delay(TEAR_SECONDS)


func _weep_once() -> void:
	if _action == &"cry":
		drop_tears()


## Kapka, dřívko, ryba a klíč v zobáčku. Vidět je jen to, co kuřátko nese.
func _fill_beak() -> void:
	_head = _attach(&"head")
	_drop = _held(_head, load(DROP) as Texture2D, 0.5, DROP_PLACE)
	_stick = _held(_head, Picture.texture("scenery/stick"), 1.3, STICK_PLACE)
	# Větvička míří dolů a dopředu, nahoře by se zapíchla do čela.
	_stick.flip_v = true
	_stick.flip_h = true
	_fish = _held(_head, Picture.texture("scenery/fish"), 0.95, FISH_PLACE)
	_key = _held(_head, load("res://assets/ui/key.svg") as Texture2D, 0.6, DROP_PLACE)
	var whistle := load("res://assets/ui/whistle.svg") as Texture2D
	_whistle = _held(_head, whistle, 0.55, WHISTLE_PLACE)
	for thing: Sprite3D in [_stick, _fish]:
		thing.billboard = BaseMaterial3D.BILLBOARD_DISABLED


## Dřívko a ryba leží v zobáčku napříč a otáčejí se s hlavou. Kolem své délky se natočí
## ke kameře, jinak by plochý obrázek ze strany zmizel.
func _lay_across(thing: Sprite3D, slope: float = 0.0) -> void:
	var rest := _rest(&"head").basis
	var to_camera := rest * (_head.global_basis.inverse() * Picture.toward())
	var turn := Basis(Vector3.RIGHT, -atan2(to_camera.y, to_camera.z))
	thing.basis = rest.inverse() * turn * Basis(Vector3.BACK, slope)


## Prut drží v křídle, které je blíž k vodě.
func _take_rod() -> void:
	for bone: StringName in [&"wing_l", &"wing_r"]:
		_wings.append(_attach(bone))
	_rod = Picture.stand(self, "scenery/rod", Vector2.ZERO, ROD_WIDTH, 0.0)
	_rod.visible = false
	add_child(_held_thing)


## Konec křídla.
func _wing_tip(wing: BoneAttachment3D) -> Vector3:
	var rest := _rest(wing.bone_name)
	var tip := Vector3(WING_TIP.x * signf(rest.origin.x), WING_TIP.y, WING_TIP.z)
	return wing.global_transform * (rest.affine_inverse() * tip)


## Křídlo na té straně, kam se kuřátko dívá.
func _outer_wing() -> int:
	return 0 if _wing_tip(_wings[0]).x * side > _wing_tip(_wings[1]).x * side else 1


## Věc drží v křídle, které je blíž ke kameře, tělo ji jinak zakryje. Míří od těla ven, a když jde
## kuřátko přímo do strany, dozadu přes rameno.
func _show_held(thing: StringName) -> void:
	var tips: Array[Vector3] = [_wing_tip(_wings[0]), _wing_tip(_wings[1])]
	if tips[1 - _hand].z > tips[_hand].z + CHANGES_AT:
		_hand = 1 - _hand
	var out := tips[_hand].x - global_position.x
	var way := signf(out) if absf(out) > CHANGES_AT else -side
	_held_thing.hold(thing, tips[_hand], way, _delta)


## Věc, která je v křídle právě vidět.
func shown_in_wing() -> StringName:
	var is_busy := hiding != null or not _action in HANDS_FREE or _blows_left > 0.0
	is_busy = is_busy or (_action == &"enjoy" and _icon == &"rod")
	return &"" if is_busy else _in_wing


func _hold_rod() -> void:
	_rod.visible = _action == &"fish" or (_action == &"enjoy" and _icon == &"rod")
	if not _rod.visible:
		rod_turn = 0.0
		return
	_rod.global_position = _wing_tip(_wings[_outer_wing()])
	_rod.flip_h = side < 0.0
	var size := _rod.texture.get_size()
	_rod.offset.x = ROD_GRIP.x - size.x if _rod.flip_h else -ROD_GRIP.x
	_rod.offset.y = ROD_GRIP.y - size.y
	_rod.rotation.z = (0.3 + rod_turn) * side


func _animate(blend: float) -> void:
	var wanted := _wanted_pose(_since)
	for part in _pose:
		var target: float = wanted.get(part, 1.0 if part == &"squash" else 0.0)
		_pose[part] = lerpf(_pose[part], target, blend)
	_swing_wings()
	var closed: Array[StringName] = [&"eat", &"enjoy", &"sleep", &"doze", &"cry", &"stretch"]
	var blinks := _action in closed or fmod(_since, 3.2) > 3.05
	_blink(blinks or yawn > YAWN_SHUTS_EYES)
	_blows_left = maxf(0.0, _blows_left - _delta)
	_whistle.visible = _blows_left > 0.0
	_drop.visible = _carrying == &"water" and not _whistle.visible
	_whistle.flip_h = side > 0.0
	var in_wing := shown_in_wing()
	# Dřívko i rybu nosí v zobáčku. Dokud je má v křídle, v zobáčku nejsou.
	_stick.visible = _carrying == &"stick" and in_wing != &"stick" and not _whistle.visible
	_key.visible = _action == &"open"
	var is_landing := _icon == &"fish" and _since < FISH_FLIES
	var has_fish := _things.has(&"fish") or (_action == &"eat" and _icon == &"fish")
	_fish.visible = has_fish and _carrying.is_empty() and not is_landing
	_fish.visible = _fish.visible and in_wing != &"fish" and not _whistle.visible
	_turn(blend)
	_sunk = lerpf(_sunk, depth, minf(1.0, blend * PLUNGE_SPEED / BLEND_SPEED))
	_shadow.visible = _sunk < 0.05
	_ripple.visible = _sunk >= 0.05
	_ripple.scale = Vector3.ONE * (1.0 + 0.08 * sin(_since * 5.0))
	var squash := _pose[&"squash"] + YAWN_STRETCHES * yawn
	var wide := 1.0 + (1.0 - squash) * 0.5
	_model.scale = Vector3(wide, squash, wide) * SIZE
	_model.position.y = FEET * SIZE * squash
	_model.rotation = Vector3(_pose[&"lean"], _yaw, 0)
	var ahead := Vector3(sin(_yaw), 0, cos(_yaw)) * _pose[&"reach"]
	ahead.y = Picture.LIFT + _height + _pose[&"lift"] - _sunk
	_tilted.position = ahead
	var peep := absf(sin(TAU * _reply_left / REPLY_SECONDS))
	_bend(&"head", Vector3(_pose[&"nod"] - PEEPS_UP * peep - YAWNS_UP * yawn, _pose[&"shake"], 0))
	var holder := -1 if in_wing.is_empty() else _hand
	for i in _raised.size():
		_raised[i] = lerpf(_raised[i], 1.0 if i == holder else 0.0, blend)
		var loose := maxf(_pose[&"flap"], YAWN_LIFTS_WINGS * yawn)
		var raised := lerpf(loose, maxf(loose, HOLDS_UP), _raised[i])
		_bend(_wings[i].bone_name, Vector3(0, 0, raised * (-1.0 if i == 0 else 1.0)))
	_bend(&"leg_l", Vector3(_pose[&"stride"], 0, 0))
	_bend(&"leg_r", Vector3(-_pose[&"stride"], 0, 0))
	_bend(&"tail", Vector3(_pose[&"perk"], _pose[&"wag"], 0))
	_lay_across(_stick, STICK_SLOPE)
	_lay_across(_fish)
	_hold_rod()
	_show_held(in_wing)


## Rozmach se s ostatními pohyby nemísí, na krátký pohyb by míchání bylo moc pomalé.
func _swing_wings() -> void:
	_flap_left = maxf(0.0, _flap_left - _delta) if _action == &"fly" else 0.0
	var reach := lerpf(1.0, FLAP_REACH, sin(PI * _flap_left / FLAP_SECONDS) ** 0.5)
	for wing in _wings:
		var bone := _skeleton.find_bone(wing.bone_name)
		_skeleton.set_bone_pose_scale(bone, Vector3.ONE * reach)
	if _flap_left <= 0.0:
		return
	var done := 1.0 - _flap_left / FLAP_SECONDS
	var raised := 0.5 + 0.5 * cos(TAU * 2.0 * done)
	_pose[&"flap"] = lerpf(FLAP_BOTTOM, FLAP_TOP, raised)
	_pose[&"squash"] = lerpf(1.14, 0.96, raised)


## Stojící kuřátko se může bavit samo. Jakmile dělá něco jiného, je vidět zase to.
func _action_of(character: Character) -> StringName:
	var action := super(character)
	var stands := action == &"idle" and hiding == null
	pastime.tick(_delta, stands, may_play and depth <= 0.0, depth > 0.0)
	if hiding:
		return hiding.action
	return action if pastime.doing.is_empty() else pastime.doing


## Pípne: dvakrát zvedne zobáček, i za chůze. Čím se zrovna bavilo, toho nechá.
func reply() -> void:
	super()
	pastime.stop()


func _hops_by() -> float:
	return 0.0


func _facing_of(character: Character) -> Vector2:
	return hiding.facing if hiding else super(character)


## Dívá se, kam jde. Když chvíli stojí, otočí se napůl k hráči.
func _turn(blend: float) -> void:
	var wanted := atan2(_facing.x, _facing.y)
	if _action == &"sleep" or pastime.standing > LOOK_AT_PLAYER_AFTER:
		wanted = 0.55 * side
	_turn_to(wanted, blend)


func _wanted_pose(t: float) -> Dictionary[StringName, float]:
	var pose: Dictionary[StringName, float] = {}
	match _action:
		&"walk":
			pose = {
				&"stride": 0.75 * sin(t * 15.0),
				&"nod": 0.06 * sin(t * 30.0),
				&"lean": 0.1,
				&"flap": 0.22 + 0.1 * sin(t * 30.0),
				&"wag": 0.07 * sin(t * 15.0 - 0.6),
				&"perk": -0.05 + 0.12 * sin(t * 30.0 - 0.9),
				&"lift": 0.07 * absf(sin(t * 15.0))
			}
		&"sneak":
			# Po špičkách: pomalé vysoké kroky, natažený krk a křídla od těla.
			pose = {
				&"stride": 0.8 * sin(t * 7.5),
				&"nod": -0.16 + 0.05 * sin(t * 15.0),
				&"shake": 0.16 * sin(t * 1.9),
				&"lean": 0.24,
				&"flap": 0.5 + 0.08 * sin(t * 7.5),
				&"perk": 0.3,
				&"squash": 1.08 - 0.05 * absf(cos(t * 7.5)),
				&"lift": 0.05 + 0.05 * absf(sin(t * 7.5))
			}
		&"jump":
			pose = {
				&"flap": 0.8 + 0.25 * sin(t * 40.0),
				&"stride": 0.3,
				&"nod": -0.15,
				&"perk": 0.25,
				&"squash": 1.06
			}
		&"fly":
			pose = {
				&"flap": 0.75 + 0.5 * sin(t * 34.0),
				&"stride": -0.5,
				&"lean": 0.45,
				&"nod": -0.3,
				&"perk": -0.45 + 0.05 * sin(t * 12.0)
			}
		&"point":
			pose = {
				&"flap": 0.75 + 0.12 * sin(t * 12.0),
				&"lean": 0.14,
				&"nod": -0.1,
				&"lift": 0.12 * absf(sin(t * 9.0)) * maxf(0.0, 1.0 - t)
			}
		Advice.POSE:
			# Natáhne se za cílem celé, křídla dozadu, a poskakuje, aby si toho hráč všiml.
			pose = {
				&"lean": 0.3 + 0.08 * sin(t * 7.0),
				&"nod": -0.2,
				&"flap": 0.7 + 0.25 * sin(t * 14.0),
				&"perk": 0.35,
				&"lift": 0.22 * absf(sin(t * 7.0)) * maxf(0.0, 1.0 - t * 0.6)
			}
		&"dig":
			pose = {
				&"stride": 0.9 * sin(t * 26.0),
				&"lean": 0.3,
				&"nod": 0.3,
				&"flap": 0.35,
				&"wag": 0.2 * sin(t * 13.0)
			}
		&"push":
			pose = {
				&"lean": 0.5,
				&"stride": 0.5 * sin(t * 18.0),
				&"nod": 0.15,
				&"flap": 0.7,
				&"squash": 0.95 + 0.03 * sin(t * 30.0)
			}
		&"eat":
			pose = {&"nod": 0.25 + 0.3 * sin(t * 15.0), &"lean": 0.15, &"flap": 0.15}
		&"drink":
			pose = {&"lean": 0.55, &"nod": 0.45 + 0.1 * sin(t * 16.0), &"flap": 0.2}
		HeadDunk.KIND:
			# Nakloní se nad vodu, hlavu má pod ní a ocásek nahoře, na konci se narovná.
			var down := smoothstep(0.0, 0.2, t) * (1.0 - smoothstep(0.75, 0.9, t))
			pose = {
				&"lean": 1.5 * down,
				&"nod": (0.6 + 0.08 * sin(t * 22.0)) * down,
				&"shake": 0.12 * sin(t * 14.0) * down,
				&"flap": 0.45 * down,
				&"wag": 0.35 * sin(t * 20.0),
				&"perk": 0.5 * down,
				&"lift": -0.5 * down,
				&"reach": 0.5 * down
			}
		&"open":
			pose = {&"lean": 0.5, &"nod": 0.3, &"shake": 0.3 * sin(t * 12.0), &"flap": 0.3}
		&"take", &"give":
			pose = {&"lean": 0.55, &"nod": 0.5 * sin(minf(1.0, t * 2.0) * PI), &"flap": 0.3}
		&"throw":
			# Zakloní se a hodí, na konci je nejvíc vpředu.
			var swing := smoothstep(0.2, 0.42, t)
			pose = {
				&"lean": -0.35 * sin(minf(1.0, t / 0.2) * PI / 2.0) * (1.0 - swing) + 0.5 * swing,
				&"nod": -0.45 + 0.7 * swing,
				&"flap": 0.5
			}
		&"knock", &"cut":
			pose = {&"lean": 0.35, &"nod": 0.55 * absf(sin(t * 10.0)), &"flap": 0.15}
		&"pour":
			pose = {&"lean": 0.4, &"nod": 0.4 * sin(minf(1.0, t * 1.6) * PI), &"flap": 0.45}
		&"fish":
			pose = {
				&"nod": 0.1,
				&"flap": 0.75 + 0.03 * sin(t * 2.4),
				&"lean": 0.08 - 0.3 * maxf(0.0, rod_turn),
				&"perk": 0.06 * sin(t * 2.4),
				&"wag": 0.05 * sin(t * 1.5)
			}
			if rod_turn < ROD_PULLED:
				pose[&"lean"] = -0.2 + 0.05 * sin(t * 42.0)
				pose[&"squash"] = 1.04
		&"refuse":
			pose = {&"shake": 0.5 * sin(t * 13.0), &"flap": 0.35, &"nod": 0.12, &"squash": 0.96}
		&"enjoy":
			pose = {
				&"flap": 0.5 + 0.4 * sin(t * 26.0),
				&"nod": -0.12,
				&"shake": 0.18 * sin(t * 8.0),
				&"wag": 0.4 * sin(t * 20.0),
				&"lift": 0.35 * absf(sin(t * 8.0))
			}
		&"curl":
			pose = {&"nod": 0.05, &"squash": 0.92, &"shake": 0.1 * sin(t * 3.0)}
		&"glad":
			# Raduje se mámě pod křídlem, proto se jen vrtí a pohupuje a křídla nechá u těla.
			pose = {
				&"nod": -0.24 + 0.06 * sin(t * 13.0),
				&"shake": 0.28 * sin(t * 9.0),
				&"squash": 1.0 + 0.05 * sin(t * 13.0),
				&"wag": 0.4 * sin(t * 22.0),
				&"perk": 0.2
			}
		&"doze":
			# Spí mámě pod křídlem s hlavou nahoře, jinak by jí křídlo zakrylo obličej.
			pose = {&"nod": 0.08, &"squash": 0.9 + 0.02 * sin(t * 2.0)}
		&"peek":
			pose = {&"nod": -0.12 + 0.08 * sin(t * 5.0), &"shake": 0.45 * sin(t * 2.6)}
		&"sit":
			pose = {&"squash": 0.86 + 0.1 * sin(minf(1.0, t) * PI), &"flap": 0.7, &"nod": 0.1}
		&"shake_off":
			pose = {
				&"shake": 0.4 * sin(t * 30.0),
				&"flap": 0.5 + 0.3 * sin(t * 36.0),
				&"wag": 0.5 * sin(t * 30.0),
				&"squash": 0.97
			}
		&"call":
			pose = {
				&"nod": -0.3 - 0.12 * sin(t * 11.0), &"squash": 1.05, &"flap": 0.25, &"perk": 0.2
			}
		&"look_around":
			pose = {&"shake": 0.55 * sin(t * 2.6), &"nod": -0.08}
		&"gaze":
			pose = {
				&"nod": -0.22 + 0.04 * sin(t * 1.7), &"shake": 0.12 * sin(t * 1.3), &"squash": 1.03
			}
		&"startle":
			pose = {
				&"lift": 0.4 * maxf(0.0, sin(minf(1.0, t * 2.4) * PI)),
				&"flap": 1.0 + 0.2 * sin(t * 40.0),
				&"nod": -0.2,
				&"shake": 0.06 * sin(t * 45.0),
				&"perk": 0.4
			}
		&"cry":
			pose = {
				&"nod": 0.24 - 0.24 * maxf(0.0, sin(t * 3.5)),
				&"shake": 0.05 * sin(t * 24.0),
				&"squash": 0.88 + 0.03 * sin(t * 7.0),
				&"flap": 0.3 + 0.06 * sin(t * 14.0),
				&"perk": -0.4
			}
		&"stretch":
			pose = {
				&"squash": 1.0 + 0.14 * sin(minf(1.0, t * 0.7) * PI),
				&"flap": 1.1 * sin(minf(1.0, t * 0.6) * PI),
				&"nod": -0.3 * sin(minf(1.0, t * 0.7) * PI)
			}
		&"sleep":
			pose = {&"nod": 0.32, &"squash": 0.84 + 0.02 * sin(t * 2.0), &"lean": 0.05}
		&"idle":
			pose = {
				&"nod": 0.03 * sin(t * 1.6),
				&"shake": 0.12 * sin(t * 0.7),
				&"flap": 0.04 * sin(t * 2.4),
				&"squash": 1.0 + 0.012 * sin(t * 2.4),
				&"wag": 0.06 * sin(t * 1.5),
				&"perk": 0.04 * sin(t * 2.4)
			}
	return pose
