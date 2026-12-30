extends "res://tests/finale_view_suite.gd"
## V závěru hry nikdo nikým neprochází, ani při chůzi a mezi záběry.

## Peří se mámy smí dotknout, víc ne.
const TOUCH := 0.06
const SECONDS: Array[float] = [
	1.0,
	3.0,
	3.6,
	4.2,
	5.5,
	8.0,
	11.0,
	16.6,
	17.6,
	18.6,
	20.5,
	23.0,
	25.5,
	27.0,
	29.0,
	30.0,
	32.0,
	34.5,
	36.5,
	38.6,
	40.0,
	42.0,
	44.0,
	46.5,
	49.0,
	55.0
]


## Kuřátka jsou pod křídly, ne v mámě. Měří se v každém záběru, při chůzi a hned po střihu.
func test_nobody_goes_through_anybody() -> void:
	for id in CHICKS:
		_begin(id)
		for second in SECONDS:
			_play_to(second)
			var mother := BodyShape.new(_view()._mother)
			var chicks: Array[BodyShape] = [BodyShape.new(_main._chick)]
			chicks.append(BodyShape.new(_main._company._friend))
			for i in chicks.size():
				_check_apart(chicks[i], mother, "%s %.1f s, kuřátko %d a máma" % [id, _time, i])
			_check_apart(chicks[0], chicks[1], "%s %.1f s, kuřátka" % [id, _time])


func _check_apart(one: BodyShape, other: BodyShape, what: String) -> void:
	var depths := one.depth_of(other)
	for bone in depths:
		var text := "%s: %s o %.2f m" % [what, bone, depths[bone]]
		assert_float(depths[bone]).override_failure_message(text).is_less(TOUCH)
