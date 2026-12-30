class_name Choose
extends Node3D
## Výběr kuřátka na začátku. Vybírá se klepnutím, na klávesnici šipkami a mezerníkem.
## Klepnutím na jméno se dá kuřátko přejmenovat.

const GAME := "res://world/main.tscn"
const PLACES: Dictionary[StringName, Vector3] = {
	&"red": Vector3(-1.6, 0, 0), &"rainbow": Vector3(1.6, 0, 0)
}
const NAMES: Dictionary[StringName, String] = {&"red": "Juli", &"rainbow": "Maja"}
const COLORS: Dictionary[StringName, Color] = {&"red": Color("ff8a6b"), &"rainbow": Color("ffe45c")}
## Jak často kuřátko zamává. Obě se střídají.
const WAVE_SECONDS := 5.0
const TAP_DISTANCE := 190.0
const TITLE_TOP := 141.0
const TITLE_SIZE := 0.66
const NAME_SIZE := 50
## Kde je jméno pod středem kuřátka a jak nejvýš smí být široké, aby se obě vešla vedle sebe.
const NAME_DOWN := 178.0
const NAME_WIDTH := 360.0
const NAME_TOUCH := Vector2(140, 72)
const PENCIL_SIZE := 17.0
const PENCIL_GAP := 32.0
## Jméno, které vybere mezerník, je větší a tepe.
const BEAT := 1.2
const BEAT_SWING := 0.06
## O kolik se smí prst vedle tužky splést.
const FINGER := 24.0
## Vybrané kuřátko se otřepe a pak se raduje, druhé na něj mávne. Potom se setmí a začne hra.
const JOY_SECONDS := 1.0
const SHAKE_SECONDS := 0.35
const FADE_SECONDS := 0.3
const JOY_PRIORITY := 100

## Které kuřátko si hráč vybral, prázdné znamená, že ještě žádné.
var chosen: StringName = &""
## Test si otevření hry vypne a jen se zeptá, kdo je vybraný.
var opens_game: bool = true
## Jestli hráč hru zavřel. Test ji nechá běžet, jen se zeptá.
var is_closed: bool = false

## Kuřátko, které vybere mezerník.
var _focused: StringName = Main.chosen
var _characters: Dictionary[StringName, Character] = {}
var _bodies: Dictionary[StringName, ChickBody] = {}
var _camera: Camera3D
var _overlay: Control
var _title: Title
var _butterfly: Butterfly
var _time: float = 0.0
var _shade: ColorRect
var _field: NameField
## Komu hráč právě píše jméno.
var _renamed: StringName = &""
var _voice: AudioStreamPlayer
## Jak dlouho se ještě vybrané kuřátko raduje.
var _joy_left: float = 0.0


func _ready() -> void:
	if OS.get_cmdline_user_args().has("--smoke-test"):
		get_tree().change_scene_to_file.call_deferred(GAME)
		return
	_build_ground()
	for chick in PLACES:
		_characters[chick] = Character.new(load(Main.CHICK % chick) as CharacterData, Vector2.ZERO)
		var body := ChickBody.new()
		add_child(body)
		body.build(chick)
		# Obě se dívají k sobě, doprostřed obrazovky.
		body.side = -signf(PLACES[chick].x)
		_bodies[chick] = body
	_camera = Camera3D.new()
	_camera.fov = 25.0
	_camera.position = Vector3(0, 5.2, 6.4)
	add_child(_camera)
	_camera.look_at(Vector3(0, 0.62, 0))
	var layer := CanvasLayer.new()
	add_child(layer)
	_overlay = Control.new()
	_title = Title.new()
	_butterfly = Butterfly.new()
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.draw.connect(_draw_overlay)
	for part: Control in [_overlay, _butterfly]:
		part.set_anchors_preset(Control.PRESET_FULL_RECT)
		layer.add_child(part)
	_title.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_title.position.y = TITLE_TOP
	_title.scale = Vector2.ONE * TITLE_SIZE
	_overlay.add_child(_title)
	_shade = ColorRect.new()
	_shade.color = Color(Hud.TRAVEL_SHADE, 0.0)
	_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_field = NameField.new()
	_field.confirmed.connect(_rename)
	layer.add_child(_field)
	layer.add_child(_shade)
	_voice = AudioStreamPlayer.new()
	add_child(_voice)
	Ahead.start()


func _process(delta: float) -> void:
	if _characters.is_empty():
		return
	_time += delta
	var wait := 0.0
	if _joy_left > 0.0:
		_finish_joy(delta)
		# Se spuštěnou hrou obrazovka ze scény hned zmizí, dál už není co ukazovat.
		if not is_inside_tree():
			return
	for chick in _characters:
		var character := _characters[chick]
		if character.brain.current == null and fmod(_time + wait, WAVE_SECONDS) < delta:
			character.brain.notice(WorldEvent.new(&"petted", Vector2.ZERO))
		character.brain.tick(delta)
		if chick == chosen and character.brain.current == null:
			character.brain.start(Intent.new(&"enjoy", JOY_PRIORITY, JOY_SECONDS))
		_bodies[chick].refresh(character, delta, PLACES[chick])
		wait += WAVE_SECONDS / PLACES.size()
	_overlay.queue_redraw()


func _input(event: InputEvent) -> void:
	# Písmena a Enter patří políčku, dotek a Esc už si vzalo samo.
	if _field == null or _field.visible:
		return
	if event is InputEventScreenTouch:
		var touch: InputEventScreenTouch = event
		if touch.pressed:
			_tap(touch.position)
	elif event is InputEventKey:
		var key: InputEventKey = event
		if key.pressed and not key.echo and key.physical_keycode in [KEY_SPACE, KEY_ENTER, KEY_E]:
			choose(_focused)
		elif key.pressed and not key.echo and key.physical_keycode == KEY_ESCAPE:
			close()
		elif key.pressed and key.physical_keycode in [KEY_LEFT, KEY_A]:
			_focused = &"red"
		elif key.pressed and key.physical_keycode in [KEY_RIGHT, KEY_D]:
			_focused = &"rainbow"


## Platí první výběr. Než se kuřátko doraduje, další klepnutí už nic nezmění.
func choose(chick: StringName) -> void:
	if not chosen.is_empty():
		return
	chosen = chick
	_focused = chick
	_joy_left = JOY_SECONDS
	var toward := Vector2(PLACES[chick].x, absf(PLACES[chick].x))
	for other in _characters:
		var kind := &"shake_off" if other == chick else &"point"
		var seconds := SHAKE_SECONDS if other == chick else JOY_SECONDS * 2.0
		if other != chick:
			_characters[other].look_at(toward)
		_characters[other].brain.start(Intent.new(kind, JOY_PRIORITY, seconds))
	var file: String = Sounds.VOICES[&"enjoy"][0]
	_voice.stream = load(Sounds.FOLDER + file)
	_voice.volume_db = Sounds.VOICES[&"enjoy"][1]
	_voice.play()


func _finish_joy(delta: float) -> void:
	_joy_left -= delta
	_shade.color.a = 1.0 - clampf(_joy_left / FADE_SECONDS, 0.0, 1.0)
	if _joy_left <= 0.0:
		_open_game()


func _open_game() -> void:
	if opens_game:
		Main.chosen = chosen
		get_tree().change_scene_to_file(GAME)


## Jméno od hráče, nebo původní.
func name_of(chick: StringName) -> String:
	var own := Main.nickname(chick)
	return NAMES[chick] if own.is_empty() else own


## Místo na obrazovce, kterým se kuřátko přejmenuje: jméno i s tužkou, když jsou největší.
func name_area(chick: StringName) -> Rect2:
	var pencil := _pencil_place(name_of(chick)) * (BEAT + BEAT_SWING)
	var wide := 2.0 * (pencil.x + PENCIL_SIZE * (BEAT + BEAT_SWING))
	var area := Vector2(maxf(NAME_TOUCH.x, wide), NAME_TOUCH.y)
	return Rect2(_name_center(chick) + Vector2(0, pencil.y) - area / 2.0, area)


## Kde je tužka a jak je velká, přesně jak je zrovna nakreslená.
func pencil_circle(chick: StringName) -> Vector3:
	var beat := _beat(chick)
	var at := _name_center(chick) + _pencil_place(name_of(chick)) * beat
	return Vector3(at.x, at.y, PENCIL_SIZE * beat)


func _is_on_name(chick: StringName, at: Vector2) -> bool:
	var pencil := pencil_circle(chick)
	var gap := at.distance_to(Vector2(pencil.x, pencil.y)) - pencil.z
	return name_area(chick).has_point(at) or gap <= FINGER


func _name_center(chick: StringName) -> Vector2:
	return center_of(chick) + Vector2(0, NAME_DOWN)


## Tužka vedle jména, měřeno od středu linky písma.
func _pencil_place(text: String) -> Vector2:
	var letters := _name_size(text)
	return Vector2(Lettering.width(text, letters) / 2.0 + PENCIL_GAP, -letters * 0.3)


## Zvětšení jména. Kreslení i klepání z něj musí vycházet stejně.
func _beat(chick: StringName) -> float:
	return BEAT + BEAT_SWING * sin(_time * 4.0) if chick == _focused else 1.0


func _name_size(text: String) -> int:
	return Lettering.fitting(text, NAME_SIZE, NAME_WIDTH)


func _open_field(chick: StringName) -> void:
	_renamed = chick
	_focused = chick
	_field.open(name_of(chick), NAMES[chick], Character.LONGEST_NAME)


## Prázdné jméno vrátí původní.
func _rename(text: String) -> void:
	Main.rename(_renamed, "" if text == NAMES[_renamed] else text)


## Zavře celou hru. Držené Esc z louky sem dorazí jen jako opakování, to se nepočítá.
func close() -> void:
	is_closed = true
	if opens_game:
		get_tree().quit()


## Kde je kuřátko na obrazovce.
func center_of(chick: StringName) -> Vector2:
	return _camera.unproject_position(PLACES[chick] + Vector3(0, 0.7, 0))


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if _field and _field.visible:
			_field.cancel()
		else:
			close()


func _tap(at: Vector2) -> void:
	if not chosen.is_empty():
		return
	for chick in PLACES:
		if _is_on_name(chick, at):
			_open_field(chick)
			return
	for chick in PLACES:
		if at.distance_to(center_of(chick)) < TAP_DISTANCE:
			choose(chick)
			return


## Jména kuřátek s tužkou. Tepe jméno toho, které vybere mezerník.
func _draw_overlay() -> void:
	for chick in PLACES:
		var text := name_of(chick)
		_overlay.draw_set_transform(_name_center(chick), 0.0, Vector2.ONE * _beat(chick))
		Lettering.write(_overlay, text, Vector2.ZERO, _name_size(text), COLORS[chick])
		if chosen.is_empty():
			Icons.draw(_overlay, &"pencil", _pencil_place(text), PENCIL_SIZE)
	_overlay.draw_set_transform(Vector2.ZERO)


## Kousek louky: stejná tráva a květiny jako ve hře.
func _build_ground() -> void:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_texture = Picture.texture("ground/grass")
	material.uv1_scale = Vector3(5, 3.6, 1)
	var mesh := PlaneMesh.new()
	mesh.size = Vector2(40, 40)
	mesh.material = material
	var ground := MeshInstance3D.new()
	ground.mesh = mesh
	add_child(ground)
	var random := RandomNumberGenerator.new()
	random.seed = 4
	var kinds: Array[String] = ["meadow_grass", "poppy", "tuft_wide", "daisy", "bluebell"]
	for kind in kinds.size():
		var places := PackedVector3Array()
		for i in 22:
			var x := random.randf_range(-8.0, 8.0)
			var is_front := i % 4 == 0 and absf(x) > 4.6
			var y := random.randf_range(2.0, 2.8) if is_front else random.randf_range(-6.0, -2.2)
			var is_grass := kind % 2 == 0 and kind < 4
			var width := random.randf_range(1.4, 2.0) if is_grass else random.randf_range(0.5, 0.75)
			places.append(Vector3(x, y, width))
		Picture.crowd(self, "plants/" + kinds[kind], places, 0.15)
