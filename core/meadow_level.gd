class_name MeadowLevel
extends Level
## Louka u domečku: veverka, voda, oříšky, kámen s dřívkem a pařez se srpem.

const SQUIRREL := "res://content/animals/squirrel/animal.tres"
const DRINK_SECONDS := 0.7
const POUR_SECONDS := 0.8
const TAKE_SECONDS := 0.5
const GIVE_SECONDS := 0.6
const KNOCK_SECONDS := 0.9
const GIVE_REACH := 1.3
const SECONDS: Dictionary[StringName, float] = {
	&"drink": DRINK_SECONDS,
	&"pour": POUR_SECONDS,
	&"push": PUSH_SECONDS,
	&"stick": TAKE_SECONDS,
	&"sickle": TAKE_SECONDS,
	&"give": GIVE_SECONDS,
	&"knock": KNOCK_SECONDS,
	Letter.MAILBOX: TAKE_SECONDS,
}
## O kolik se kámen odchýlí od směru strčení, když by tam překážel. Zkouší se po řadě.
const ROLL_TURNS: Array[float] = [0.0, 0.4, -0.4, 0.8, -0.8, 1.2, -1.2]
## Jak daleko od kuřátka dopadne žalud a kolik místa tam musí být. Nejradši šikmo před ním na straně
## k veverce, aby přes kuřátko neletěl, jinak se od směru ke kameře odchýlí o další z těch úhlů.
const TOSS_BESIDE := 1.0
const TOSS_ROOM := 0.3
const TOSS_TURNS: Array[float] = [0.9, 1.5, 0.4, -0.4, -0.9, -1.5, 2.1, -2.1]

var squirrel: Character
var water: WaterQuest
var quest: AcornQuest
var stone_quest := StoneQuest.new()
var stick: Stick
var stump: Stump
var errands: SquirrelErrands
var bed: WolfBed
## Máma a pírko ve schránce, obojí až po závěru hry.
var mother: MotherHome
var letter: Letter
## Stará fotografie na zdi domečku.
var photo: OldPhoto
var stone := ObstacleData.new()
## Veverka na zemi. Projít skrz ni nejde.
var _squirrel_place := ObstacleData.new()
var _stone_walkable: Walkable
## Kuřátko se dívá na obrázek maminky a hned potom si zazpívá.
var _admires_feather: bool = false


func _init(map_data: MapData, chick: Character) -> void:
	super(map_data, chick)
	_stone_walkable = Walkable.new(map, false)
	squirrel = Character.new(load(SQUIRREL) as CharacterData, map.tree + Vector2(0, 0.95))
	_squirrel_place.radius = squirrel.data.radius
	water = WaterQuest.new(map)
	quest = AcornQuest.new(map)
	stick = Stick.new(map.stone)
	stump = Stump.new(map)
	errands = SquirrelErrands.new(squirrel, map, water, quest, stick, stump)
	bed = WolfBed.new(map)
	mother = MotherHome.new(map, chick)
	letter = Letter.new(map, chick)
	photo = OldPhoto.new(map, chick)
	milestones.append_array([&"thirst_gone", &"stone_rolled", &"board_placed", &"sickle_found"])
	milestones.append_array([Letter.FOUND, Letter.ENDED, FamilyFeather.FOUND])
	stone.kind = &"stone"
	stone.radius = map.stone_radius
	stone.position = map.stone


func start_day(has_slept: bool = true) -> void:
	super(has_slept)
	water.day = day
	errands.start_day(has_slept)
	mother.start_day()


func tick(delta: float, day_time: float) -> Array[WorldEvent]:
	var events := errands.tick(delta, _chick.position, day_time) + mother.tick(day_time)
	if errands.tosses(delta):
		events.append_array(_toss_acorn())
	return events + letter.tick(delta) + photo.tick(delta)


func tick_animals(delta: float) -> void:
	mother.rest(delta)
	photo.rest(delta)
	if squirrel.brain.tick(delta * squirrel.tempo) != null and not errands.trip.is_away():
		squirrel.facing = Vector2.DOWN


func offer() -> StringName:
	var radius := _chick.data.radius
	var with_water := water.offer(_chick.position, radius, _chick.carrying == &"water")
	if not with_water.is_empty():
		return with_water
	var with_stick := _offer_stick()
	if not with_stick.is_empty():
		return with_stick
	# Jedna žížalka pod kamenem je hned vedle pařezu, má proto přednost.
	var at_stump := &"dig" if rocks.worm_here() >= 0 else stump.offer(_chick.position, radius)
	if not at_stump.is_empty():
		return at_stump
	if _is_by_quest_stone():
		return &"push"
	if letter.can_take():
		return Letter.MAILBOX
	return super()


func begin(what: StringName) -> Intent:
	if not SECONDS.has(what) or (what == &"push" and not _is_by_quest_stone()):
		return super(what)
	match what:
		&"pour":
			_chick.look_at(map.bowl)
		&"push":
			_chick.look_at(stone.position)
		&"stick":
			_chick.look_at(stick.position)
		&"sickle", &"knock":
			_chick.look_at(map.stump)
		&"give":
			_chick.look_at(map.gift)
		Letter.MAILBOX:
			_chick.look_at(letter.at)
	# Dřívko, srp i pírko ze schránky bere kuřátko stejným pohybem.
	var kind := &"take" if what in [&"stick", &"sickle", Letter.MAILBOX] else what
	return Intent.new(kind, ACT_PRIORITY, SECONDS[what])


func finish(what: StringName) -> Array[WorldEvent]:
	var event: WorldEvent
	match what:
		&"drink":
			_put_stick_down()
			_carry(&"water")
			event = WorldEvent.new(&"water_taken", _chick.position)
		&"pour":
			event = _finish_pour()
		&"push" when _is_by_quest_stone():
			event = _finish_push()
		&"take":
			event = _finish_take()
		&"give":
			_carry(&"")
			stick.give(map.gift)
			event = WorldEvent.new(&"stick_given", map.gift, SquirrelErrands.HEARD_TO)
		&"knock":
			event = WorldEvent.new(&"stump_knocked", _chick.position, 0.0, map.stump)
		&"cut":
			return super(what) + _find_feather()
		&"gaze" when _admires_feather:
			_admires_feather = false
			event = WorldEvent.new(FamilyFeather.SUNG, _chick.position)
		_:
			return super(what)
	return [event]


func obstacles() -> Array[ObstacleData]:
	var others: Array[ObstacleData] = [stone]
	others.append_array(super() + bed.obstacles() + mother.obstacles())
	if errands.trip.is_there():
		_squirrel_place.position = squirrel.position
		others.append(_squirrel_place)
	return others


## Co kuřátko nese, aby věc nebyla vidět na dvou místech.
func chick_carries() -> StringName:
	return _chick.carrying


func _pushes_here() -> Vector2i:
	return Vector2i(StoneQuest.NEEDED, stone_quest.tries) if _is_by_quest_stone() else super()


## Veverka jen ze stromu a máma, když je doma a vzhůru.
func _replies() -> Array[WorldEvent]:
	var those: Array[WorldEvent] = []
	if not errands.trip.is_away() and squirrel.brain.current == null:
		those.append(WorldEvent.new(&"squirrel_answered", squirrel.position, Peeping.LOUD))
	if mother.is_home() and mother.character.brain.current == null:
		those.append(WorldEvent.new(&"mother_answered", mother.character.position, Peeping.LOUD))
	return those


func perceive(event: WorldEvent) -> void:
	squirrel.perceive(event)
	# Na jiné mapě by kuřátko vodu nemělo kam nalít.
	if event.kind == LEFT and _chick.carrying == &"water":
		_carry(&"")


## Voda se do rána vylije, dřívko si kuřátko ohlídá i ve spánku.
func before_sleep(_at_home: bool) -> void:
	if _chick.carrying == &"water":
		_carry(&"")


func write(data: SaveData) -> void:
	data.quest_solved = quest.solved
	data.water_cups = water.cups
	data.water_done = water.solved
	data.poured_on = water.poured_on
	data.thirsty_on = water.thirsty_on
	data.stone_tries = stone_quest.tries
	data.stone_rolled = stone_quest.solved
	data.has_stick = _chick.carrying == &"stick"
	data.stick_given = stick.is_given
	data.stick = stick.position
	data.stump_open = stump.is_open
	data.sickle_taken = stump.sickle_taken
	data.meadow_cuts = cuts


func read(data: SaveData) -> void:
	# Tahle mapa se otevírá dřív, než má kuřátko svoje skutky.
	rocks.restore(data.deeds)
	photo.restore(data.deeds)
	quest.solved = data.quest_solved
	water.cups = data.water_cups
	water.solved = data.water_done
	water.poured_on = data.poured_on
	water.thirsty_on = data.thirsty_on
	stone_quest.tries = data.stone_tries
	stone_quest.solved = data.stone_rolled
	if stone_quest.solved:
		_roll_stone(Vector2.UP)
	stick.is_free = stone_quest.solved
	stick.is_given = data.stick_given
	if data.stick.is_finite():
		stick.position = data.stick
	if data.has_stick:
		_carry(&"stick")
	stump.is_open = data.stump_open
	stump.sickle_taken = data.sickle_taken
	cuts = data.meadow_cuts


## Zvednout dřívko jde s prázdným zobáčkem, položit ho pod strom, až když ho veverka chce.
func _offer_stick() -> StringName:
	if _chick.carrying == &"stick":
		var is_by_tree := _chick.position.distance_to(map.gift) <= GIVE_REACH
		return &"give" if is_by_tree and errands.wants_stick() else &""
	var is_empty := _chick.carrying.is_empty()
	return &"stick" if is_empty and stick.can_take(_chick.position, _chick.data.radius) else &""


func _finish_pour() -> WorldEvent:
	_carry(&"")
	water.pour()
	errands.thank()
	var event := &"thirst_gone" if water.is_full() else &"water_poured"
	return WorldEvent.new(event, map.bowl, SquirrelErrands.HEARD_TO)


## Z trávy na konci louky vyletí mámino pírko. Kdo ji posekal celou, ten ho má určitě.
func _find_feather() -> Array[WorldEvent]:
	var is_early := cuts < mini(Tuning.FAMILY_FEATHER_AT_CUT, CUTS_NEEDED)
	if is_early or _chick.deeds.has(FamilyFeather.FOUND):
		return []
	FamilyFeather.give(_chick)
	_admires_feather = true
	# Otočí se k hráči, aby mu bylo vidět do obličeje.
	var ahead := _chick.position + Vector2.DOWN
	return [WorldEvent.new(FamilyFeather.FOUND, _chick.position, 0.0, ahead)]


## Žalud za vodu je jen pro radost. Jádro řekne, kam letí, ale že tam leží, si nepamatuje.
func _toss_acorn() -> Array[WorldEvent]:
	var walls := obstacles()
	var side := 1.0 if squirrel.position.x < _chick.position.x else -1.0
	for turn in TOSS_TURNS:
		var place := _chick.position + Vector2(0, TOSS_BESIDE).rotated(turn * side)
		if _stone_walkable.is_free(place, TOSS_ROOM, walls):
			var from := squirrel.position
			return [WorldEvent.new(&"acorn_tossed", from, SquirrelErrands.HEARD_TO, place)]
	return []


func _is_by_quest_stone() -> bool:
	return stone_quest.can_push(_chick.position, _chick.data.radius, stone)


func _lying_stick() -> Vector2:
	var is_carried := &"stick" in [_chick.carrying, squirrel.carrying]
	return Vector2.INF if is_carried or stick.is_given else stick.position


## Kámen se pokaždé víc zakýve. Napoprvé to nejde, nakonec se odvalí a pod ním je dřívko.
func _finish_push() -> WorldEvent:
	_chick.energy.spend(_chick.rules.push_energy)
	stone_quest.push()
	if not stone_quest.solved:
		return WorldEvent.new(&"stone_shaken", stone.position)
	var place := stone.position
	_roll_stone(_chick.position.direction_to(place))
	stick.is_free = true
	return WorldEvent.new(&"stone_rolled", _chick.position, 0.0, place)


func _finish_take() -> WorldEvent:
	if _offer_stick() == &"stick":
		_carry(&"stick")
		return WorldEvent.new(&"stick_taken", _chick.position)
	if letter.can_take():
		return letter.take()
	stump.sickle_taken = true
	_chick.things.append(&"sickle")
	return WorldEvent.new(&"sickle_found", _chick.position, 0.0, map.stump)


## Do zobáčku se vejde jen jedna věc. Dřívko počká na suchu, kde ho kuřátko odložilo.
func _put_stick_down() -> void:
	if _chick.carrying == &"stick":
		var in_water := map.water_distance(_chick.position) < _chick.data.radius
		stick.position = nearest_shore(_chick.position) if in_water else _chick.position


## Mámě u domečku nechá kámen místo, i když se ještě nevrátila, a kuřátko mezi nimi projde.
func _roll_stone(way: Vector2) -> void:
	var from := stone.position
	var clear := stone.radius + mother.character.data.radius + 2.0 * _chick.data.radius
	for turn in ROLL_TURNS:
		var rolled := way.rotated(turn) * StoneQuest.ROLL
		stone.position = _stone_walkable.move(from, rolled, stone.radius)
		if stone.position.distance_to(map.places[MotherHome.PLACE]) >= clear:
			return
