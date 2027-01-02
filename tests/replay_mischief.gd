extends SceneTree
## Zlobivý hráč dohraje celou hru s každým semínkem od-do (docs/specs/084-replay.md). Pouští ho
## tools/replay.sh: SLOŽKA OD DO [MAPA, na které skončí]. Bez obrazu.

const LONGEST := 9000.0
const LOSES: Array[StringName] = [&"", &"web_meadow", &"wolf_forest", &"bear_forest"]


func _initialize() -> void:
	_run.call_deferred(OS.get_cmdline_user_args())


func _run(arguments: PackedStringArray) -> void:
	var is_bad := false
	var last_map := StringName(arguments[3]) if arguments.size() > 3 else &""
	for dice in range(int(arguments[1]), int(arguments[2]) + 1):
		GameFixture.forget_everything()
		Game.beetles_on_map = Tuning.BEETLES_ON_MAP
		var bot := MischiefBot.new(dice)
		bot.limit = LONGEST
		bot.helps_to_hatch = dice % 2 == 0
		bot.loses_on = LOSES[dice % LOSES.size()]
		var chick: StringName = &"red" if dice % 4 < 2 else &"rainbow"
		var difficulty: StringName = [DifficultyData.EASY, DifficultyData.HARD][dice % 2]
		bot.open(chick, difficulty, GameFixture.save_path())
		var been := {}
		bot.play(
			func() -> bool:
				been[bot.where()] = true
				var is_past: bool = been.has(last_map) and bot.where() != last_map
				return is_past or bot.game.chick.deeds.has(Letter.ENDED)
		)
		var troubles := bot.findings.keys()
		if not bot.is_ok():
			troubles.append(bot.trouble)
		is_bad = is_bad or not troubles.is_empty()
		print(
			(
				"SEMÍNKO %d %s %s: %s | %.0f s, den %d, načtení %d, poslechnutých rad %d"
				% [
					dice,
					chick,
					difficulty,
					"v pořádku" if troubles.is_empty() else "; ".join(troubles),
					bot.seconds,
					bot.game.clock.day,
					bot.restarts,
					bot.obeyed
				]
			)
		)
		await process_frame
	GameFixture.forget_everything()
	quit(1 if is_bad else 0)
