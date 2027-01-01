extends SceneTree
## Pouští ho tools/record.sh: porovná hru s uloženými záznamy, nebo je s --save vyrobí znovu.

const SAVE := "user://recorded.json"


func _initialize() -> void:
	var saves := OS.get_cmdline_user_args().has("--save")
	var differs := false
	var is_stuck := false
	var recorded: Dictionary[StringName, PackedStringArray] = {}
	Game.rocks_dice = func() -> int: return GameFixture.ROCKS_SEED
	Game.beetles_on_map = 0
	FoodSpot.rainbow_dice = func() -> float: return 1.0
	WormRocks.returns_dice = func() -> float: return 1.0
	for name in Recording.NAMES:
		SaveFile.new(SAVE).erase()
		var recording := Recording.new(SAVE)
		recorded[name] = recording.play(name)
		var difference := Recording.difference(Recording.load_lines(name), recorded[name])
		differs = differs or not difference.is_empty()
		print("%s: %s" % [name, "beze změny" if difference.is_empty() else difference])
		if not recording.bot.is_ok():
			is_stuck = true
			print("%s: automat se zasekl: %s" % [name, recording.bot.trouble])
	if saves and is_stuck:
		print("Záznamy jsem neuložil. Nejdřív je potřeba, aby automat hru dohrál.")
	elif saves:
		for name in recorded:
			var file := FileAccess.open(Recording.FOLDER + name + ".txt", FileAccess.WRITE)
			file.store_string("\n".join(recorded[name]) + "\n")
	quit(1 if is_stuck or (differs and not saves) else 0)
