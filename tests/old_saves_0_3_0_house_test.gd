extends OldSavesSuite
## Uložená hra z verze 0.3.0, ve které kuřátko v travnatém domečku usnulo dřív, než mu myška dala
## klíč. Po načtení stojí uvnitř a stěny jsou teď jiné (docs/specs/070-grass-house-and-morning.md).
## Vyrobila ji sama hra 0.3.0, viz tools/old_saves/0.3.0/make.gd.

const OUTSIDE := Vector2(-11.5, -0.4)


func before() -> void:
	_version = "0.3.0"


func before_test() -> void:
	super()
	_load("2_grass_house", &"rainbow", DifficultyData.EASY)
	_check(&"web_meadow", 2, [&"sickle"], 2)
	assert_str(_bot.game.chick.nickname).is_equal("Bublinka")
	assert_vector(_bot.at()).is_equal(_bot.place(WebLevel.BED))
	assert_bool(_level().nest_shown).is_true()
	assert_bool(_level().key_given).is_false()


func _level() -> WebLevel:
	return _bot.game.level as WebLevel


func _has_key() -> bool:
	return _level().key_given and not _bot.is_busy()


## Zůstane v domečku. Myška mu klíč přinese, potom se v něm ještě vyspí a hru dohraje.
func test_waits_inside_for_the_key_and_sleeps_there() -> void:
	assert_bool(_bot.wait_for(_has_key, 60.0)).is_true()
	assert_vector(_bot.at()).is_equal(_bot.place(WebLevel.BED))
	# Ven otvorem a zase dovnitř.
	assert_bool(_bot.walk_to(OUTSIDE, 0.5, 20.0)).is_true()
	_bot._sleep_in_the_nest()
	assert_bool(_bot.game.is_sleeping()).is_true()
	assert_bool(_bot.wait_for(_bot.is_free, 10.0)).is_true()
	assert_int(_bot.game.clock.day).is_equal(3)
	_finish()
	_visit_the_feather(true)


## Hned vyjde myšce naproti.
func test_goes_out_to_meet_the_mouse() -> void:
	_save_again()
	_finish()
	assert_bool(_bot.has_seen(&"mouse_freed")).is_false()
	assert_bool(_bot.has_seen(&"key_given")).is_true()
