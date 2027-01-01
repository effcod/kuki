extends SceneTree
## Pomocník pro spec_047_test.gd: hra v dalším procesu. Vypíše, v jakém jazyce začala, a vybere
## ten druhý.


func _initialize() -> void:
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--folder="):
			Main.folder = argument.trim_prefix("--folder=")
	Language.start()
	print("STARTS IN %s" % Language.current())
	Language.choose(Texts.CZECH if Texts.is_english() else Texts.ENGLISH)
	quit()
