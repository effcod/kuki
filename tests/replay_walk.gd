extends SceneTree
## Projde celou hru skutečným ovládáním a cestou ji fotí (docs/specs/084-replay.md). Pouští ho
## tools/replay.sh: SLOŽKA KUŘÁTKO NÁROČNOST keys|touch [MAPA, na které skončí]
## Bez obrazu (--headless) projde totéž, jen nic nevyfotí.

const LONGEST := 1500.0
## Po tolika herních vteřinách dostane Godot snímek na úklid, jinak by se mu práce nahromadila.
const BREATH := 10.0
## Kde bot spí, kde přijde o srdíčka a po čem hru zavře a načte. Stejně jako playthrough_test.gd.
const PLANS: Dictionary[String, Array] = {
	"red easy": [&"meadow", &"bear_forest", &"key_given", false],
	"red hard": [&"web_meadow", &"web_meadow", &"sickle_found", true],
	"rainbow easy": [&"wolf_forest", &"wolf_forest", &"trap_opened", true],
	"rainbow hard": [&"bear_forest", &"bear_forest", &"fish_caught", false],
}
## Kolik herních vteřin po události se fotí: mapa se musí rozednít a blesk foťáku zhasnout.
const AFTER: Dictionary[String, float] = {"map": 2.5, "photo_flashed": 1.5}
const STORY := preload("res://tests/playthrough_test.gd").STORY


## Když se stane něco k vyfocení, nechá cestu být, aby snímek nebyl pozdě.
class PhotoBot:
	extends SceneBot
	var wanted: Array[String] = []
	var map_seconds: Dictionary[StringName, float] = {}
	## Co se teprve vyfotí a v kolik herních vteřin.
	var _later: Dictionary[String, float] = {}
	var _shot: Dictionary[String, bool] = {}

	func want(what: String) -> void:
		if not _shot.has(what):
			_shot[what] = true
			_later[what] = seconds + AFTER.get("map" if what.begins_with("map_") else what, 0.0)

	func step(way: Vector2 = Vector2.ZERO) -> void:
		super(way)
		map_seconds[where()] = map_seconds.get(where(), 0.0) + TICK
		want("map_" + where())
		for what: String in _later.keys():
			if seconds >= _later[what] and not main._passage.shade > 0.0:
				wanted.append(what)
				_later.erase(what)

	func _should_drop_everything() -> bool:
		return not wanted.is_empty() or super()


var _bot: PhotoBot
var _out: String
var _shots: int = 0


func _initialize() -> void:
	_run.call_deferred(OS.get_cmdline_user_args())


func _run(arguments: PackedStringArray) -> void:
	_out = arguments[0]
	var chick := StringName(arguments[1])
	var plan := PLANS["%s %s" % [chick, arguments[2]]]
	var last_map := StringName(arguments[4]) if arguments.size() > 4 else &""
	RenderingServer.render_loop_enabled = false
	GameFixture.forget_everything()
	Game.beetles_on_map = Tuning.BEETLES_ON_MAP
	_bot = PhotoBot.new(
		root, SceneBot.Plays.KEYS if arguments[3] == "keys" else SceneBot.Plays.TOUCH
	)
	_bot.limit = LONGEST
	_bot.sleeps_on = plan[0]
	_bot.loses_on = plan[1]
	_bot.restarts_after = plan[2]
	_bot.goes_quietly = plan[3]
	_bot.on_event = func(event: WorldEvent) -> void:
		if event.kind in STORY:
			_bot.want(event.kind)
	_bot.open(chick, StringName(arguments[2]), GameFixture.save_path())
	var is_done := func() -> bool:
		if _bot.map_seconds.has(last_map) and _bot.where() != last_map:
			return true
		return _bot.game.chick.deeds.has(Letter.ENDED)
	while _bot.is_ok() and not is_done.call():
		var pause := _bot.seconds + BREATH
		_bot.play(
			func() -> bool:
				return is_done.call() or not _bot.wanted.is_empty() or _bot.seconds >= pause
		)
		await _take_pictures()
		await process_frame
	if not _bot.is_ok():
		_bot.wanted.append("trouble")
		await _take_pictures()
	elif not last_map and not _bot.kept_after_restart:
		_bot.trouble = "Po načtení hry něco z věcí nebo skutků chybí"
	_report()
	_bot.close()
	GameFixture.forget_everything()
	quit(0 if _bot.trouble.is_empty() else 1)


func _take_pictures() -> void:
	for what in _bot.wanted:
		if DisplayServer.get_name() == "headless":
			break
		_shots += 1
		RenderingServer.render_loop_enabled = true
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(_out.path_join("%02d_%s.png" % [_shots, what]))
		RenderingServer.render_loop_enabled = false
	_bot.wanted.clear()


func _report() -> void:
	var result := {
		"trouble": _bot.trouble,
		"seconds": _bot.seconds,
		"maps": _bot.map_seconds,
		"nights": _bot.nights,
		"defeats": _bot.defeats,
	}
	FileAccess.open(_out.path_join("result.json"), FileAccess.WRITE).store_string(
		JSON.stringify(result)
	)
