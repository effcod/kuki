extends "res://tests/finale_view_suite.gd"
## Titulky na konci závěru, 50–68 s.


func test_title_and_authors_from_credits() -> void:
	_begin()
	_play_to(49.0)
	assert_object(_view()._screen._title).is_null()
	_play_to(53.0)
	assert_object(_view()._screen._title).is_not_null()
	assert_bool(_view()._screen._title.visible).is_true()
	var credits := FileAccess.get_file_as_string("res://CREDITS.md")
	var names: Array[String] = ["effcod", "lindseysewell", "Komiku", "Kenney", "Spring Spring"]
	names.append_array(["schots", "Joseph Sardin", "SpaceJoe", "Godot Engine"])
	# Testeři jsou v titulcích anglicky pod českým řádkem.
	names.append("Juli, Maja and Sima")
	var text := _text_of(0) + _text_of(1)
	for one in names:
		assert_str(credits).contains(one)
		assert_str(text).contains(one)
	assert_str(text).not_contains("@")
	assert_str(text).not_contains("http")


## Testeři jsou lidé, ne kuřátka. Nemění se, ani když se kuřátko jmenuje jinak.
func test_testers_have_the_biggest_line() -> void:
	assert_str(FinaleScreen.TESTERS).is_equal("Juli, Maja a Sima")
	assert_str(_text_of(0)).contains("Juli, Maja a Sima")
	for page in FinaleScreen.PAGES:
		for line: Array in page:
			var font_size: int = line[1]
			if line[3] == FinaleScreen.TESTERS:
				assert_int(font_size).is_equal(58)
			else:
				assert_int(font_size).is_less(58)


## Česky větší, hned pod tím anglicky menší. I nejmenší písmo je na telefonu čitelné.
func test_credits_are_czech_and_smaller_english() -> void:
	var pairs: Dictionary[String, String] = {
		"Autor hry: effcod": "Created by effcod",
		"Hru zkoušeli": "Tested by",
		FinaleScreen.TESTERS: "Juli, Maja and Sima",
		"Obrázky a kód: umělá inteligence": "Art and code: artificial intelligence",
		"Hudba": "Music",
		"Zvuky": "Sounds",
		"Vytvořeno v Godot Engine": "Made with Godot Engine",
	}
	var found := 0
	for page in FinaleScreen.PAGES:
		for i in page.size():
			assert_int(page[i][1]).is_greater_equal(26)
			if pairs.has(page[i][3]):
				found += 1
				assert_str(page[i + 1][3]).is_equal(pairs[page[i][3]])
				var below: int = page[i + 1][1]
				assert_bool(below < page[i][1]).is_true()
	assert_int(found).is_equal(7)


## Řádky se vejdou na počítač i na nejširší telefon, nepřekrývají se a jsou vidět aspoň 4 vteřiny.
func test_credits_fit_and_stay_long_enough() -> void:
	_begin()
	_play_to(51.0)
	var font := _view()._screen._font
	for page in FinaleScreen.PAGES:
		var last := 0.0
		for i in page.size():
			var font_size: int = page[i][1]
			var text: String = page[i][3]
			var wide := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
			if text == FinaleScreen.TESTERS:
				wide += 2.0 * (FinaleScreen.HEART_GAP + FinaleScreen.HEART)
			var height: float = page[i][0]
			for screen: Vector2 in [Vector2(1280, 720), Vector2(1600, 720)]:
				assert_float(screen.x * FinaleScreen.TITLE_AT.x + wide / 2.0).is_less(screen.x - 20)
			assert_float(height * 720 - last).is_greater(font_size * 0.8)
			last = height * 720
		assert_float(last).is_less(700.0)
		var number := FinaleScreen.PAGES.find(page)
		var shown := FinaleScreen.LINES_FROM[number] + FinaleScreen.LINE_EVERY * (page.size() - 1)
		var stays := FinaleScreen.PAGE_SECONDS - FinaleScreen.PAGE_FADES - shown
		assert_float(stays - FinaleScreen.LINE_SECONDS).is_greater(3.9)
	assert_float(FinaleScreen.PAGE_SECONDS * FinaleScreen.PAGES.size()).is_equal(18.0)


func _text_of(page: int) -> String:
	var text := ""
	for line: Array in FinaleScreen.PAGES[page]:
		text += "%s\n" % line[3]
	return text
