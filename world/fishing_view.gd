class_name FishingView
extends Node3D
## Splávek, vlasec, kruhy na hladině a ryba, která se brání. Kdy je záběr, určuje Fishing.

const BOBBER_WIDTH := 0.5
## Jaký díl splávku je pod hladinou, když plave, a o kolik metrů se při záběru ponoří.
const FLOATS := 0.4
const DIVE := 0.36
const DIVE_SPEED := 14.0
const FISH_WIDTH := 1.0
const LINE_WIDTH := 0.03
const LINE_PARTS := 12
const LINE_SAG := 0.35
const RINGS := 3
const DROPS := 9
## Natočení prutu v radiánech: při nahození, při záběru, po škubnutí a kdy se nic neděje.
const ROD_BACK := 1.3
const ROD_DOWN := -0.3
const ROD_UP := 0.75
const PULL_SECONDS := 0.45

var _level: ForestLevel
var _chick: ChickBody
## Kapky a ryba patří příběhu, ať doletí, i když chytání mezitím skončí.
var _story: Story
var _bobber: Sprite3D
var _line := MeshInstance3D.new()
var _strip := ImmediateMesh.new()
var _paint := StandardMaterial3D.new()
var _rings: Array[Node3D] = []
var _random := RandomNumberGenerator.new()
var _time: float = 0.0
var _cast: float = 0.0
var _dive: float = 0.0
var _pull: float = 0.0
var _scare: float = 0.0


func build(level: ForestLevel, story: Story) -> void:
	_level = level
	_story = story
	_chick = story.chick
	_bobber = Picture.stand(self, "scenery/bobber", Vector2.ZERO, BOBBER_WIDTH, FLOATS)
	_paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	_paint.albedo_color = Color("fdf8e8")
	_line.mesh = _strip
	add_child(_line)
	for _i in RINGS:
		var ring := Node3D.new()
		add_child(ring)
		Picture.ripple(ring, 1.0)
		_rings.append(ring)
	visible = false


func refresh(delta: float) -> void:
	visible = _level.is_fishing()
	if not visible:
		return
	var fishing := _level.fishing
	var is_biting := fishing.is_biting()
	_time += delta
	_cast = minf(1.0, _cast + delta / Fishing.CAST_SECONDS)
	_pull = maxf(0.0, _pull - delta / PULL_SECONDS)
	_scare = maxf(0.0, _scare - delta / PULL_SECONDS)
	_dive = lerpf(_dive, 1.0 if is_biting else 0.0, minf(1.0, delta * DIVE_SPEED))
	_chick.rod_turn = _rod_turn(is_biting)
	_place_bobber(fishing.spot)
	for i in RINGS:
		_spread_ring(i, is_biting)
	_draw_line()


func react(event: WorldEvent) -> void:
	match event.kind:
		&"line_cast":
			_time = 0.0
			_cast = 0.0
			_dive = 0.0
			_pull = 0.0
			_scare = 0.0
		&"fish_bites":
			_time = 0.0
			_splash(event.position)
		&"fish_missed":
			_scare = 1.0
		&"fish_tugged":
			_pull = 1.0
			_splash(event.position)
			_leap(event.position, 0.35 + 0.35 * _level.fishing.tugs)
		&"fish_caught":
			_splash(event.position)
			_fly_to_beak(event.position)


## Tři rybky nad kuřátkem, za každé klepnutí včas se jedna vybarví. Při nahození by překážely prutu.
func bubble() -> Bubble:
	var icon := &"fish" if visible and _cast >= 1.0 else &""
	var row := Bubble.new(icon, _chick.position + _chick.above_head())
	row.total = Fishing.NEEDED
	row.done = _level.fishing.tugs
	return row


func _rod_turn(is_biting: bool) -> float:
	if _cast < 1.0:
		return ROD_BACK * (1.0 - smoothstep(0.1, 0.6, _cast))
	if is_biting:
		return ROD_DOWN + 0.07 * sin(_time * 42.0)
	return ROD_UP * sin(_pull * PI) + 0.02 * sin(_time * 2.0)


## Ze špičky prutu dopadne na hladinu, tam se houpe a při záběru zajede pod ni.
func _place_bobber(spot: Vector2) -> void:
	var floating := Vector3(spot.x, 0.0, spot.y)
	var down := DIVE * _dive - 0.03 * sin(_time * 2.6) - 0.12 * absf(sin(_scare * TAU))
	_bobber.position = floating
	Picture.lift(_bobber, -down)
	_bobber.rotation.z = 0.06 * sin(_time * 1.9) + 0.25 * sin(_time * 38.0) * _dive
	if _cast < 1.0:
		var share := smoothstep(0.25, 1.0, _cast)
		var arc := Vector3.UP * 3.0 * share * (1.0 - share)
		_bobber.position = _chick.rod_tip().lerp(floating, share) + arc


## Klidný splávek dělá jeden malý kruh, záběr tři velké rychle za sebou.
func _spread_ring(index: int, is_biting: bool) -> void:
	var ring := _rings[index]
	ring.visible = _cast >= 1.0 and (is_biting or index == 0)
	ring.position = Vector3(_level.fishing.spot.x, Picture.LIFT, _level.fishing.spot.y)
	var share := fmod(_time * (2.0 if is_biting else 0.5) + float(index) / RINGS, 1.0)
	ring.scale = Vector3.ONE * lerpf(0.2, 1.4 if is_biting else 0.5, share)
	var mesh := ring.get_child(0) as MeshInstance3D
	var paint := (mesh.mesh as PlaneMesh).material as StandardMaterial3D
	paint.albedo_color.a = 1.0 - share


## Vlasec je prohnutý. Když ryba táhne, napne se.
func _draw_line() -> void:
	var from := _chick.rod_tip()
	var top := (1.0 - FLOATS - 0.06) * BOBBER_WIDTH * 70.0 / 48.0
	var to := _bobber.position + _bobber.basis.y * top
	var sag := LINE_SAG * (1.0 - maxf(_dive, sin(_pull * PI)))
	var wide := (to - from).cross(Picture.toward()).normalized() * LINE_WIDTH / 2.0
	_strip.clear_surfaces()
	_strip.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP, _paint)
	for i in LINE_PARTS + 1:
		var share := float(i) / LINE_PARTS
		var at := from.lerp(to, share) + Vector3.DOWN * sag * 4.0 * share * (1.0 - share)
		at.y = maxf(at.y, Picture.LIFT)
		_strip.surface_add_vertex(at - wide)
		_strip.surface_add_vertex(at + wide)
	_strip.surface_end()


func _splash(at: Vector2) -> void:
	for _i in DROPS:
		var drop := Picture.dot(_story, _random.randf_range(0.07, 0.15), Color("d6f3ff"))
		var from := Vector3(at.x, 0.1, at.y)
		var way := Vector3(_random.randf_range(-0.8, 0.8), 0.0, _random.randf_range(-0.5, 0.5))
		Picture.fly(drop, from, from + way, _random.randf_range(0.4, 0.9), 0.5)
		drop.create_tween().tween_callback(drop.queue_free).set_delay(0.5)


## Ryba se brání: vyskočí nad hladinu, podruhé výš, a spadne zpátky.
func _leap(at: Vector2, height: float) -> void:
	var fish := Picture.stand(_story, "scenery/fish", at, FISH_WIDTH, 0.5)
	var from := Vector3(at.x - 0.35, -0.3, at.y)
	Picture.fly(fish, from, from + Vector3(0.9, 0, 0), height + 0.3, 0.7)
	var tween := fish.create_tween()
	tween.tween_property(fish, "rotation:z", -0.9, 0.7).from(0.9)
	tween.tween_callback(fish.queue_free)


func _fly_to_beak(at: Vector2) -> void:
	var fish := Picture.stand(_story, "scenery/fish", at, FISH_WIDTH, 0.5)
	var to := _chick.position + Vector3(0, 0.95, 0.6)
	Picture.fly(fish, Vector3(at.x, 0, at.y), to, 0.9, ChickBody.FISH_FLIES)
	var tween := fish.create_tween()
	tween.tween_property(fish, "rotation:z", 0.0, ChickBody.FISH_FLIES).from(TAU)
	tween.tween_callback(fish.queue_free)
