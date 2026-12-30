class_name MeadowStory
extends Story
## Veverka, korýtko, kámen, oříšky a třpyt na louce u domečku.

const HOLLOW_HEIGHT := 1.9
const STONE_WIDTH := 1.65

var props := StoryProps.new()
var squirrel := SquirrelBody.new()
var _level: MeadowLevel
var _map: MapData
var _random := RandomNumberGenerator.new()
var _stone: Node3D
var _sparkle: Node3D
var _bowl_water: Sprite3D
var _bed := WolfBedView.new()
## Máma, nová fotka a schránka po závěru hry.
var _family := FamilyHome.new()
var _old_photo := OldPhotoView.new()
var _rocks: RockView
var _butterfly := MeadowButterfly.new()
var _acorns: Acorns
## Naposledy ukázaná řada strčení. Po odvalení mizí celá vybarvená.
var _pushes: Vector2i


func _init(level: MeadowLevel) -> void:
	_level = level
	_map = level.map
	_rocks = RockView.new(level.rocks)
	_acorns = Acorns.new(level)


func _ready() -> void:
	add_child(squirrel)
	add_child(props)
	add_child(_rocks)
	add_child(_acorns)
	props.build(_map)
	_bowl_water = Picture.stand(
		self, "scenery/bowl_water", _map.bowl + Vector2(0, 0.294), 1.25, 0.05
	)
	_bowl_water.position += Vector3(0, 0.02, 0.02)
	_stone = _pivot(Vector3(_level.stone.position.x, 0, _level.stone.position.y))
	Picture.shadow(_stone, 0.85, Vector2(0, 0.2))
	Picture.stand(_stone, "scenery/rock", Vector2(0, 0.42), STONE_WIDTH, 0.08)
	_build_sparkle()
	add_child(_bed)
	_bed.build(_level.bed.at)
	add_child(_family)
	_family.build(_level, chick.id)
	_butterfly.flowers = flowers
	add_child(_butterfly)
	add_child(_old_photo)
	_old_photo.build(_level.photo, chick.id, _map.home)


func refresh(darkness: float, delta: float) -> void:
	squirrel.carried = _level.quest.carried() if _level.water.solved else 0.0
	squirrel.down = _level.errands.trip.down()
	_bed.visible = _level.bed.is_ready
	_family.refresh(delta)
	if chick.who:
		_butterfly.refresh(delta, chick.who, darkness)
	_old_photo.refresh()
	var body := _level.squirrel
	squirrel.refresh(body, delta, Vector3(body.position.x, 0, body.position.y))
	var share := float(_level.water.cups) / WaterQuest.NEEDED
	_bowl_water.modulate.a = share
	_bowl_water.visible = share > 0.0
	var stone := Vector3(_level.stone.position.x, 0, _level.stone.position.y)
	_stone.position = _stone.position.lerp(stone, minf(1.0, delta * 5.0))
	_rocks.refresh(delta)
	_acorns.refresh(chick.who)
	_sparkle.visible = _level.stump.sickle_taken and _level.quest.solved and not _level.is_open()
	_sparkle.rotation.y += delta * 2.0
	var stump := _level.stump
	props.refresh(_lying_stick(), _level.quest.solved, stump.is_open, not stump.sickle_taken)


func react(event: WorldEvent) -> void:
	_family.react(event)
	_rocks.react(event)
	match event.kind:
		&"squirrel_answered":
			squirrel.glance(Vector2(chick.position.x, chick.position.z))
		&"stone_shaken":
			if event.position == _level.stone.position:
				RockView.swing(_stone, _level.stone_quest.progress())
		&"stone_rolled", &"rock_rolled":
			_pushes.y = _pushes.x
		&"acorn_stored":
			props.catch_acorn()
		&"board_placed":
			props.place_board()
		&"stump_knocked":
			props.shake_stump()
		&"stump_opened":
			props.open_stump()
			_spill_acorns(event.target)
		&"acorn_fell":
			var from := Vector3(_map.tree.x + 0.6, HOLLOW_HEIGHT, _map.tree.y)
			_acorns.throw(from, Vector3(event.target.x, 0.0, event.target.y), 0.7)
		&"place_shown":
			var from := Vector3(_map.tree.x, HOLLOW_HEIGHT, _map.tree.y + 0.9)
			_acorns.throw(from, Vector3(event.target.x, 0.0, event.target.y), 3.0)


func bubbles() -> Array[Bubble]:
	var over_squirrel := squirrel.position + squirrel.above_head()
	var shown: Array[Bubble] = [Bubble.new(_level.squirrel.icon(), over_squirrel)]
	var row := _push_row()
	# Dokud se nestrkalo, řada v seznamu není. Pak už zůstane, aby měla kde zmizet.
	if row.total > 0:
		shown.append(row)
	return shown + _family.bubbles()


## Řada strčení nad kuřátkem, každé hotové se vybarví. Těžší hra ji neukazuje.
func _push_row() -> Bubble:
	var pushes := _level.pushes()
	if pushes.x > 0:
		_pushes = pushes
	var row := Bubble.new(&"push" if pushes.x > 0 else &"", chick.position + chick.above_head())
	row.total = _pushes.x
	row.done = _pushes.y
	return row


## Kde leží dřívko. INF znamená, že ho někdo nese nebo už je z něj prkénko.
func _lying_stick() -> Vector2:
	var is_carried := &"stick" in [_level.chick_carries(), _level.squirrel.carrying]
	return Vector2.INF if is_carried or _level.quest.solved else _level.stick.position


## Z veverčiny skrýše se vysypou oříšky.
func _spill_acorns(at: Vector2, count: int = 4) -> void:
	var from := Vector3(at.x, 0.9, at.y + 0.3)
	for i in count:
		var side := (
			Vector2.from_angle(PI * (i + 0.7) / (count + 0.4)) * _random.randf_range(0.9, 1.3)
		)
		_acorns.throw(from, from + Vector3(side.x, -0.9, side.y * 0.8), 0.6)


func _build_sparkle() -> void:
	_sparkle = _pivot(Vector3(_map.exit.x, 0.8, _map.exit.y))
	for i in 5:
		var star := Picture.dot(_sparkle, 0.4, Color("ffe680"), true)
		var angle := TAU * i / 5.0
		star.position = Vector3(cos(angle) * 0.8, 0.25 * sin(i * 2.4), sin(angle) * 0.8)


func _pivot(at: Vector3) -> Node3D:
	var node := Node3D.new()
	node.position = at
	add_child(node)
	return node
