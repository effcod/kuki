extends MainButtonSuite
## Žížalka v dutém kmeni a ve štěrbině pařezu, zadání docs/specs/073-hollow-log-and-stump.md.

const MAPS: Array[StringName] = [&"meadow", &"web_meadow", &"wolf_forest", &"bear_forest"]


func after_test() -> void:
	super()
	FoodSpot.rainbow_dice = func() -> float: return 1.0


## Kuřátko stojí před dírou, tedy tam, kde by ji zakrývalo, a pak i kousek vedle.
func test_chick_pulls_the_worm_out_of_the_wood_where_it_can_be_seen() -> void:
	for map in MAPS:
		for aside: float in [0.0, 0.5]:
			var is_rainbow := aside > 0.0
			FoodSpot.rainbow_dice = func() -> float: return 0.0 if is_rainbow else 1.0
			_open(map)
			var spot := _game.level.food.spots[0]
			var logs: LogView = _main._story._logs
			var hole := logs.hole_at(spot.position)
			assert_float(hole.w).is_greater(0.0)
			var from := Vector2(hole.x + aside - spot.position.x, 1.1).limit_length(1.2)
			_put(spot.position + from)
			_step(0.3)
			_main._show_event(WorldEvent.new(&"bark_rustled", spot.position))
			_step(WormBody.PEEK_SECONDS / 2.0)
			assert_bool(logs._worms[0].visible).override_failure_message(map).is_true()
			spot.digs = Tuning.DIG_CHANCES.size() - 1
			_game._announce(_game.level.food.dig())
			_step(0.05)
			var pulled: WormBody = _main._story._dug._worm
			assert_bool(pulled.visible).is_true()
			assert_bool(pulled.is_rainbow).is_equal(is_rainbow)
			assert_vector(pulled.position).is_equal_approx(
				Vector3(hole.x, hole.y, hole.z), Vector3.ONE * 0.001
			)
			_step(DugView.PULLED - 0.1)
			var gap := absf(pulled.position.x - _main._chick.position.x)
			assert_float(gap).override_failure_message("%s %s" % [map, aside]).is_greater(0.6)
			_step(DugView.EATEN)
			assert_bool(pulled.visible).is_false()
			assert_bool(logs._worms[0].visible).is_false()
			assert_array(_main._meadow.holes).is_empty()
