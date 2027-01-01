extends MainButtonSuite
## Hlavní tlačítko (docs/specs/042-main-button.md): každá nabídka ve hře ve skutečné scéně,
## mezerníkem i prstem. Novou nabídku přidej do Offers (tests/offers.gd) a do _set_up()
## ve spec_042_suite.gd.


## Udělalo se právě tohle, a ne skok ani jiná činnost?
func _check(offer: StringName, message: String) -> void:
	# Do travnatého domečku si kuřátko jde lehnout skokem.
	var is_jumping := _seen.has(&"jumped") or _seen.has(&"took_off")
	assert_bool(is_jumping).override_failure_message(message + " skočilo").is_false()
	match offer:
		&"whistle":
			assert_array(_seen).override_failure_message(message).contains([&"whistled"])
		&"bite":
			var tugs := (_game.level as ForestLevel).fishing.tugs
			assert_int(tugs).override_failure_message(message).is_equal(1)
		&"beetle":
			_step()
			assert_array(_seen).override_failure_message(message).contains([Beetle.EATEN])
		_:
			var said := "%s: %s (%s)" % [message, _doing(), _game._actions._doing]
			var does := String(Offers.ALL[offer])
			assert_str(String(_doing())).override_failure_message(said).is_equal(does)
			var started := String(_game._actions._doing)
			assert_str(started).override_failure_message(said).is_equal(String(offer))


func test_space_and_the_big_button_do_what_every_place_offers() -> void:
	for id in CHICKS:
		for place: Array in Offers.PLACES:
			for way: String in ["mezerník", "velké tlačítko", "E"]:
				# Na kuřátku tlačítko nezáleží, druhé stačí zkusit jedním způsobem.
				if id != CHICKS[0] and way != "velké tlačítko":
					continue
				var name: StringName = place[1]
				var map: StringName = place[0]
				var offer: StringName = place[2]
				var message := "%s, %s, %s" % [id, name, way]
				_open(map, id)
				_set_up(name)
				var icon := String(_controls()._shown_main)
				assert_str(icon).override_failure_message(message).is_equal(String(offer))
				_press_main_by(way)
				_check(offer, message)


## Každé jméno ve funkcích, které v core/ něco nabízejí, musí být v Offers.ALL a každé v Offers.ALL
## mít místo v Offers.PLACES. Podmínky se nečtou, v nich jsou jména věcí. Nabídku z pomocné funkce
## tohle nevidí, tu najde až test_every_offer_met_on_the_maps_is_tried a boti.
func test_no_offer_written_in_the_code_is_forgotten() -> void:
	var found: Array[StringName] = []
	var names := {"Letter.MAILBOX": Letter.MAILBOX, "WHISTLE": ChickActions.WHISTLE}
	names["Beetle.OFFER"] = Beetle.OFFER
	names["ChickActions.WHISTLE"] = ChickActions.WHISTLE
	var literal := RegEx.create_from_string('^(?:&"(\\w+)"|((?:[A-Z]\\w+\\.)?[A-Z_]{3,}))$')
	for file in DirAccess.get_files_at("res://core"):
		if not file.ends_with(".gd"):
			continue
		var is_offer := false
		for line in FileAccess.get_file_as_string("res://core/" + file).split("\n"):
			if line.begins_with("func "):
				is_offer = line.contains("offer(") or line.contains("func _offer")
			elif is_offer:
				for part in _values_of(line):
					for hit in literal.search_all(part):
						var constant := hit.get_string(2)
						var known: StringName = names.get(constant, StringName(hit.get_string(1)))
						var message := "%s: neznámá nabídka %s" % [file, hit.get_string()]
						(
							assert_bool(Offers.ALL.has(known))
							. override_failure_message(message)
							. is_true()
						)
						found.append(known)
	for offer in Offers.ALL:
		assert_array(found).contains([offer])
		var is_tried := Offers.PLACES.any(func(place: Array) -> bool: return place[2] == offer)
		assert_bool(is_tried).override_failure_message(offer).is_true()


## Jména, která řádek vrací nebo ukládá do proměnné, bez podmínek a poznámek.
func _values_of(line: String) -> Array[String]:
	var values: Array[String] = []
	var code := line.get_slice("#", 0).strip_edges()
	var is_return := code.begins_with("return ")
	var value := code.trim_prefix("return ") if is_return else code.get_slice("= ", 1)
	for part in value.split(" else "):
		var name := part.get_slice(" if ", 0).strip_edges()
		# Konstanta v proměnné je vzdálenost nebo čas.
		if is_return or name.begins_with("&"):
			values.append(name)
	return values
