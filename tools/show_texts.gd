extends SceneTree
## Zkouška překladu: v angličtině otevře každou obrazovku s textem a nechá ji nakreslit.
## Nepřeložený text ohlásí Texts.check() jako chybu. Text z texts/en.po, který se nikde neukázal,
## je chyba taky: přibyla obrazovka, na kterou tahle zkouška zapomněla.
## Pouští ji verify.sh na vyexportované hře:
## godot --headless --main-pack HRA -s tools/show_texts.gd -- --new-game

const ANIMALS := "res://content/animals"
## Hráč mohl kuřátko pojmenovat stejně jako nějaký text. Jméno se přeložit nesmí.
const NAME := "Konec"


func _initialize() -> void:
	_show_all.call_deferred()


func _show_all() -> void:
	if Texts.english() == null:
		push_error("Ve hře chybí texts/en.po.")
		quit(1)
		return
	Language.choose(Texts.ENGLISH)
	await _show_choose()
	if Texts.shown.has(tr(NAME)):
		push_error("Jméno od hráče „%s“ se přeložilo." % NAME)
	await _show_name_tags()
	await _show_end()
	for text in Texts.english().get_message_list():
		if not text.is_empty() and not Texts.shown.keys().any(_is_shown.bind(tr(text))):
			push_error("Text „%s“ zkouška neviděla, přidej jeho obrazovku do show_texts.gd." % text)
	print("TEXTS SHOWN, %d" % Texts.shown.size())
	# Zastavený zvuk pustí až zvukové vlákno, bez pauzy by Godot při konci hlásil chybu.
	await create_timer(0.3).timeout
	quit()


func _is_shown(shown: String, translated: String) -> bool:
	return Texts.is_filled(translated, shown)


## Dva snímky: v prvním se obrazovka připraví, ve druhém nakreslí.
func _draw_it() -> void:
	for _i in 2:
		await process_frame


func _show_choose() -> void:
	Main._nicknames = {&"red": NAME, &"rainbow": NAME}
	var choose: Choose = (load("res://world/choose.tscn") as PackedScene).instantiate()
	choose.opens_game = false
	root.add_child(choose)
	await _draw_it()
	for chick in Choose.PLACES:
		choose.pick(chick)
		choose._panel.ask(choose._panel._heading, choose.tr(Choose.LOST))
		await _draw_it()
		choose._games[chick] = DifficultyData.EASY
		choose._panel.cancel()
		choose.ask_again(chick)
		await _draw_it()
		choose._panel.cancel()
	choose._open_field(&"red")
	await _draw_it()
	choose.queue_free()
	await process_frame


func _show_name_tags() -> void:
	Passage.is_instant = true
	var main: Main = (load("res://world/main.tscn") as PackedScene).instantiate()
	main.arguments = ["--map=meadow"]
	root.add_child(main)
	main.set_process(false)
	for folder in ResourceLoader.list_directory(ANIMALS):
		main._introduce(load(ANIMALS.path_join(folder) + "animal.tres") as CharacterData)
		main._name_tag.show()
		main._name_tag.queue_redraw()
		await _draw_it()
	main._sounds.stop()
	main.queue_free()
	await process_frame


func _show_end() -> void:
	var end := EndScreen.new()
	root.add_child(end)
	await _draw_it()
	end.queue_free()
	await process_frame
