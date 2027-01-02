class_name TapBot
extends SceneBot
## Projde příběh ve skutečné scéně jen ťukáním: na věci, na zem a na kuřátko. Joystick nemá vůbec
## a tlačítka zmáčkne jen dvě: skok pod úlem a první hrábnutí v trávě. Když by potřeboval jiné,
## vzdá to a řekne kde.

## Kousek od ukazatelů a okraje obrazovky, kam dítě ještě ťukne.
const SPARE := 12.0
## Blíž k sobě kuřátko na zem poslat nejde, ťuknutí tam by ho pohladilo.
const TOO_CLOSE := 1.3
## Jak daleko od místa, kam bot jde, je věc, kvůli které tam jde.
const NEARBY := 4.0
## Jak dlouho hráč čeká, než ťukne znovu.
const PATIENCE := 12.0

## Na co ťukal a kolikrát. Zem je "ground" a poklepání do čekající hry "anywhere".
var taps: Dictionary[StringName, int] = {}
## Kam bot naposledy šel. Věc, kterou potom použije, je u toho místa.
var _heads_to: Vector2
## Jde jen kolem a u cíle nic dělat nechce.
var _passes_by: bool = false


func _init(parent: Node) -> void:
	super(parent, Plays.TOUCH)


func _advance(way: Vector2) -> void:
	if way != Vector2.ZERO:
		give_up("Joystick nemá")
	super(Vector2.ZERO)


## Věci v řadě nechá být, pro příběh je do křídla brát nemusí.
func _take_new_things() -> void:
	most_things = maxi(most_things, controls().things.size())


## Hráč, který jen přemýšlí, čas nezastaví.
func _think() -> void:
	var before := seconds
	super()
	if seconds == before:
		step()


# --- prst


func _tap_at(at: Vector2, what: StringName) -> void:
	taps[what] = taps.get(what, 0) + 1
	_touch(at, true)
	_touch(at, false)


func _camera() -> Camera3D:
	return main._camera


func _can_tap(at: Vector2) -> bool:
	if not main.get_viewport().get_visible_rect().grow(-SPARE).has_point(at):
		return false
	for area: Rect2 in main._hud.taken() + controls().taken():
		if area.grow(SPARE).has_point(at):
			return false
	return true


func _on_screen(place: Vector2) -> Vector2:
	return _camera().unproject_position(Vector3(place.x, 0, place.y))


## Co by se stalo po ťuknutí sem: věc, nebo null, když je tam zem.
func _thing_at(at: Vector2) -> TapGoal:
	return TapFinder.thing(game.tap_things, at, _camera())


## Kde na věc ťuknout, INF, když není celá vidět, nebo je pod prstem něco jiného. Na velkou věc na
## zemi, třeba na vodu, ťukne tam, kam mířil.
func _finger_for(goal: TapGoal) -> Vector2:
	var middle := TapFinder.center(goal, _camera())
	var towards := middle
	if goal.tall == 0.0:
		var way := (_heads_to - goal.seen_at()).limit_length(goal.wide * 0.6)
		towards = _on_screen(goal.seen_at() + way)
	for at: Vector2 in [
		towards, middle, middle + Vector2(30, 0), middle - Vector2(30, 0), middle + Vector2(0, 30)
	]:
		if _can_tap(at) and _is_same(main._thing_at(at, _from_chick(at)), goal):
			return at
	return Vector2.INF


## Seznam věcí se při každém čtení skládá znovu.
func _is_same(one: TapGoal, other: TapGoal) -> bool:
	return one and one.what == other.what and one.seen_at().distance_to(other.seen_at()) < 0.1


func _from_chick(at: Vector2) -> Vector2:
	var middle := main._chick.position + Vector3(0, Main.PET_HEIGHT, 0)
	return at - _camera().unproject_position(middle)


func _tap_thing(goal: TapGoal) -> bool:
	var finger := _finger_for(goal)
	if finger.is_finite():
		_tap_at(finger, goal.what)
	return finger.is_finite()


## Počká, až kuřátko dojde a dodělá, co začalo.
func _let_it_go(flees: bool = false) -> void:
	step()
	var rests := func() -> bool:
		var is_moving := game.is_going or is_busy() or game.chick.leap.is_airborne()
		return not is_free() or (_is_chased() and not flees) or not is_moving
	wait_for(rests, PATIENCE)


# --- chůze


## Věc, kterou jde z místa použít, nechá na act(). Jinam se dojde ťuknutím, daleko i několika.
func walk_to(to: Vector2, near: float = 0.25, patience: float = 90.0, flees: bool = false) -> bool:
	_heads_to = to
	var level := game.level
	var end := seconds + patience
	while seconds < end and is_free() and game.level == level:
		if at().distance_to(to) <= near:
			return true
		if _should_drop_everything() and not flees:
			return false
		if _should_freeze() and not flees:
			step()
			continue
		if not _passes_by and _usable():
			return true
		var finger := _on_screen(to)
		var goal := _thing_at(finger) if _can_tap(finger) else _standing_at(to)
		if goal and (goal.is_useful or goal.who):
			if not _tap_thing(goal):
				_tap_at(finger, goal.what)
		elif at().distance_to(to) <= TOO_CLOSE:
			return true
		elif not _tap_towards(to):
			# Třeba stojí někdo v cestě nebo kamera ukazuje jinam. Počká chvilku a zkusí to znovu.
			wait(0.3)
		_let_it_go(flees)
		if goal and goal.who:
			return false
	return at().distance_to(to) <= near


## Nejvzdálenější místo cesty, které je vidět a je na něm jen zem.
func _tap_towards(to: Vector2) -> bool:
	_way_to(to)
	var way := _finder.path(at(), to, game.level.obstacles())
	way.append(to)
	var best := Vector2.INF
	var from := at()
	for point in way:
		for i in range(1, 9):
			var place := from.lerp(point, i / 8.0)
			var finger := _on_screen(place)
			var is_far := _from_chick(finger).length() > Main.PET_TAP_DISTANCE + SPARE
			# Bublina u okraje by kuřátko zavedla jinam.
			var is_ground := _thing_at(finger) == null and main._asking_at(finger) == null
			if is_far and _can_tap(finger) and is_ground:
				best = finger
		from = point
	if best.is_finite():
		_tap_at(best, &"ground")
	return best.is_finite()


## Věc, ke které se odtud jen dojde a stojí tam, kam bot jde, i když to místo samo vidět není.
func _standing_at(to: Vector2) -> TapGoal:
	for goal in game.tap_things:
		var is_there := goal.is_useful and goal.at().distance_to(to) <= TOO_CLOSE
		if is_there and _finger_for(goal).is_finite():
			return goal
	return null


func follow(points: Array[Vector2], near: float = 0.25, _patience: float = 6.0) -> bool:
	for point in points:
		if at().distance_to(point) > near:
			_tap_towards(point)
			_let_it_go()
	return is_free() and at().distance_to(points[-1]) <= maxf(near, TOO_CLOSE)


func _leave_home() -> void:
	_aim("ven z domečku")
	_tap_towards(game.map.door + Vector2(1.0, 1.0))
	_let_it_go()


func go_to(map: StringName) -> void:
	_passes_by = true
	super(map)
	_passes_by = false


## Ťukne přímo na pírko, obrázek je kousek nad zemí. Když není vidět, jde k němu po zemi.
func _take_the_white_feather() -> void:
	for goal in game.tap_things:
		if goal.what == &"white_feather" and _has_crossed_to(goal.place) and _tap_thing(goal):
			_let_it_go()
			return
	_passes_by = true
	super()
	_passes_by = false


## Jakmile je úl vidět, ťukne přímo na něj. Do té doby jde k němu po zemi.
func _go_under_the_hive() -> void:
	for goal in game.tap_things:
		if goal.what == &"hive" and _tap_thing(goal):
			_let_it_go()
			return
	# Od klády je z něj vidět jen horní kus, jeho střed je pod okrajem obrazovky.
	var finger := _on_screen(place(&"hive") + Vector2(0, -3))
	var top := _thing_at(finger) if _can_tap(finger) else null
	if top and top.what == &"hive":
		_tap_at(finger, top.what)
	elif not _tap_towards(place(&"hive") + Vector2(0, -3)):
		super()
	_let_it_go()


## Ťukne na myšku, kuřátko za ní jde samo.
func _follow_the_mouse(mouse: Vector2) -> void:
	_passes_by = true
	super(mouse)
	_passes_by = false


func _in_the_bear_forest() -> void:
	var is_by_oak := at().distance_to(place(&"hive")) < 3.0
	if (game.level as BearLevel).is_bear_gone() and is_by_oak:
		# Cestu ke kládě zakrývá dub, ťuknutí by patřilo jemu. Nejdřív jde stranou.
		_tap_towards(at() + Vector2(-4, -1))
		_let_it_go()
	_passes_by = not _goal.begins_with("kláda")
	super()
	_passes_by = false


# --- co s věcmi


## Ťukne na věc u místa, kam šel, a počká, až s ní kuřátko udělá, co se nabízí.
func act(_want: StringName, patience: float = 2.0) -> bool:
	if not wait_for(func() -> bool: return not (is_busy() or _should_freeze()), patience):
		return false
	var goal := _usable()
	if goal == null or not _tap_thing(goal):
		step()
		return false
	_let_it_go()
	return true


## Věc u místa, kam bot jde, se kterou se teď dá něco dělat a jde na ni ťuknout.
func _usable() -> TapGoal:
	var best: TapGoal = null
	for goal in game.tap_things:
		var is_nearer := best == null or _gap(goal) < _gap(best)
		if goal.what in [&"home", &"nest", &"burrow"] or _gap(goal) > NEARBY or not is_nearer:
			continue
		goal.settle()
		if goal.then == TapGoal.Then.ACT and _finger_for(goal).is_finite():
			best = goal
	return best


func _gap(goal: TapGoal) -> float:
	var gap := goal.seen_at().distance_to(_heads_to)
	return maxf(0.0, gap - goal.wide) if goal.tall == 0.0 else gap


## Do trávy ťukne na zem a hrábne tlačítkem, potom ťuká na hnědou půdu.
func _eat() -> void:
	_aim("jídlo")
	if game.nearby == ChickActions.GRASS:
		wait_for(_can_dig, 1.0)
	if _can_dig():
		_dig()
		return
	var food := _food()
	if food.action != ChickActions.GRASS:
		if walk_to(food.place, 0.45):
			act(&"dig")
		return
	var to := food.place
	if at().distance_to(to) <= TOO_CLOSE:
		to = at() + at().direction_to(to) * (TOO_CLOSE + 0.5)
	_passes_by = true
	walk_to(to, 0.3, 15.0)
	_passes_by = false


func press(button: StringName) -> void:
	match button:
		&"dig":
			for goal in game.tap_things:
				if goal.what == TapThings.DUG and at().distance_to(goal.seen_at()) < 1.0:
					if _tap_thing(goal):
						step()
						return
			super(&"dig")
		&"act":
			if game.hatching or controls().wants_taps:
				# Vejce i splávek stačí trefit kamkoli.
				_tap_at(main.get_viewport().get_visible_rect().get_center(), &"anywhere")
			else:
				give_up("Tady je potřeba hlavní tlačítko „%s“" % offered())
		&"jump":
			if where() != &"bear_forest" or at().distance_to(place(&"hive")) > 1.5:
				give_up("Tady je potřeba skok")
			super(&"jump")
		_:
			super(button)


## Ťukne na leknín, na zpívající i na ten, po kterém se jen přechází.
func _hop(target: Vector2) -> void:
	for goal in game.tap_things:
		if goal.what == &"pad" and goal.stands.is_equal_approx(target):
			_tap_thing(goal)
	_let_it_go()
	wait(0.15)


## První ťuknutí na postel jen dojde dovnitř, dalším, po chvíli klidu, si kuřátko lehne.
func _sleep_at_home() -> void:
	_aim("spánek v domečku")
	_heads_to = game.map.home
	var bed := _on_screen(game.map.nest() + TapThings.NEST_AT_HOME.get_center())
	var goal := _thing_at(bed) if _can_tap(bed) else null
	if goal == null or goal.what != &"home":
		walk_to(game.map.door, 0.5)
		return
	_tap_at(bed, &"home")
	_let_it_go()
	wait(Night.LONE_TAP + 0.3)


func _fish(fishing: Fishing) -> void:
	act(&"rod")
	while is_free() and game.chick.is_tapped():
		if fishing.is_biting():
			wait(REACTS)
			press(&"act")
		step()
