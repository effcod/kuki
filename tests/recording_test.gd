extends GdUnitTestSuite
## Hra se chová přesně jako v uloženém záznamu (docs/specs/040-safety-net.md).
## Když se liší schválně, vyrob záznam znovu: tools/record.sh --save.

## Co v kterém záznamu musí být, aby po novém nahrání nehlídal míň.
const COVERS: Dictionary[StringName, Array] = {
	&"story_red_hard":
	[
		"! grass_dug",
		"! worm_found",
		"! white_feather_found",
		"! petted",
		"! spider_bit",
		"! heart_lost",
		"! branch_pulled",
		"! whistled",
		"! wolf_waits",
		"! family_met",
		"načteno:",
		"den 3"
	],
	&"story_rainbow_easy":
	[
		"! petted",
		"! grass_dug",
		"! worm_found",
		"! white_feather_found",
		"! bitten",
		"! song_done",
		"! branch_pulled",
		"! hive_fell",
		"! log_cracked",
		"! family_met",
		"načteno:",
		"sleep sleep",
		"den 4"
	],
	&"spider": ["! spider_woke", "! spider_rushed", "! spider_bit", " rush alert", "sleep sleep"],
	&"bear": ["! clawed", "! bear_held", "! bear_gave_up", "srdíčka 0/3", "načteno:"],
	# Ráno 3 přijde bez spánku, ráno 4 po spánku.
	&"friend":
	[
		"! white_feather_found",
		"! wolf_came",
		"! friend_answered",
		"druhé: ",
		" fly",
		"! flapped",
		"meadow den 3",
		"načteno:",
		"sleep sleep",
		"meadow den 4"
	],
	&"lake":
	["! pad_sank", "! splashed", "! took_off", "! verse_done", "! song_done", "sleep sleep"],
}


func after() -> void:
	GameFixture.forget_save()


func test_whole_story_of_the_red_chick() -> void:
	_compare(&"story_red_hard")


func test_whole_story_of_the_rainbow_chick() -> void:
	_compare(&"story_rainbow_easy")


func test_spider() -> void:
	_compare(&"spider")


func test_bear_wolf_and_defeat() -> void:
	_compare(&"bear")


func test_friend_wolf_and_night_at_home() -> void:
	_compare(&"friend")


func test_lily_pads_in_the_harder_game() -> void:
	_compare(&"lake")


func test_every_recording_is_checked_and_covers_what_it_should() -> void:
	assert_array(COVERS.keys()).is_equal(Recording.NAMES)
	for name in Recording.NAMES:
		var text := "\n".join(Recording.load_lines(name))
		for what: String in COVERS[name]:
			assert_str(text).override_failure_message("%s: %s" % [name, what]).contains(what)


func test_difference_names_the_first_changed_step() -> void:
	var was := PackedStringArray(
		["10 kuřátko: 1.00;0.00", "20 vlk: 2.00;0.00", "30 vlk: 3.00;0.00"]
	)
	assert_str(Recording.difference(was, was)).is_empty()
	var now := was.duplicate()
	now[1] = "25 vlk: 2.50;0.00"
	now[2] = "35 vlk: 3.00;0.00"
	var said := Recording.difference(was, now)
	assert_str(said).contains("krok 20 (0.7 s hry)")
	assert_str(said).contains("mělo být: 20 vlk: 2.00;0.00")
	assert_str(said).contains("je teď:   25 vlk: 2.50;0.00")
	assert_str(Recording.difference(was, was.slice(0, 2))).contains("konec záznamu")


func _compare(name: StringName) -> void:
	GameFixture.forget_save()
	var now := Recording.new(GameFixture.save_path()).play(name)
	var difference := Recording.difference(Recording.load_lines(name), now)
	assert_str(difference).override_failure_message("%s: %s" % [name, difference]).is_empty()
