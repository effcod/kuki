extends SceneTree
## Vyfotí vybraná místa všech map, vždy stejně, aby šly porovnat dvě verze hry
## (docs/specs/084-replay.md). Pouští ho tools/replay.sh s --fixed-fps: SLOŽKA [MAPA]

## Místa z MapData.places. Které už na mapě není, to se ohlásí a přeskočí.
const PLACES: Dictionary[StringName, Array] = {
	&"meadow": [&"room_nest", &"family"],
	&"web_meadow": [&"nest", &"web", &"frog", &"leaves"],
	&"wolf_forest": [&"branch", &"wolf", &"hideout", &"pond"],
	&"bear_forest": [&"bear", &"hive", &"log", &"burrow_1"],
}
const NOON := 0.35
## Než se fotí: kamera dojede, mapa se rozední.
const SETTLE := 3.0


func _initialize() -> void:
	_run.call_deferred(OS.get_cmdline_user_args())


func _run(arguments: PackedStringArray) -> void:
	var out := arguments[0]
	GameFixture.forget_everything()
	Passage.is_instant = true
	RenderingServer.render_loop_enabled = false
	var bot := SceneBot.new(root, SceneBot.Plays.KEYS)
	bot.open(&"red", &"easy", GameFixture.save_path())
	bot.game.skip()
	if not bot.wait_for(bot.is_free, 20.0):
		print("  NÁLEZ líhnutí se nedalo přeskočit, místa se nevyfotila")
		quit(1)
		return
	for map in PLACES:
		if arguments.size() > 1 and map != StringName(arguments[1]):
			continue
		bot.visit(map)
		bot.main._show_map()
		for place: StringName in PLACES[map]:
			if not bot.game.map.places.has(place):
				print("  NÁLEZ místo %s na mapě %s už není, uprav PLACES" % [place, map])
				continue
			seed(hash(place))
			bot.game.clock.time = NOON
			bot.game._appear_at(bot.game.map.places[place])
			bot.wait(SETTLE)
			await process_frame
			RenderingServer.render_loop_enabled = true
			await RenderingServer.frame_post_draw
			await RenderingServer.frame_post_draw
			var file := out.path_join("%s-%s.png" % [map, place])
			root.get_texture().get_image().save_png(file)
			RenderingServer.render_loop_enabled = false
	bot.close()
	GameFixture.forget_everything()
	quit()
