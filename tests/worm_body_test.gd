extends GdUnitTestSuite
## Žížalka vykukuje a nechá se vytáhnout, zadání docs/specs/069-worm-model.md.

var _worm: WormBody


func before_test() -> void:
	_worm = auto_free(WormBody.new(Vector2(2, 3)))
	add_child(_worm)


## Jak vysoko nad zemí kost je, první je ocásek a poslední hlava.
func _height(bone: int) -> float:
	var skeleton := _worm._skeleton
	return (skeleton.global_transform * skeleton.get_bone_global_pose(bone)).origin.y


func test_worm_peeks_out_hides_and_is_pulled_out_whole() -> void:
	var head := _worm._skeleton.get_bone_count() - 1
	assert_bool(_worm.visible).is_false()
	_worm.peek(1.0)
	assert_bool(_worm.visible).is_true()
	assert_float(_height(head)).is_greater(0.2)
	assert_float(_height(0)).is_less(0.0)
	_worm.peek_once(1.0)
	assert_bool(_worm.visible).is_false()
	# Vytahuje se plynule z místa, kde koukala, a na konci z ní v zemi nic nezbude.
	_worm.peek(1.0, 0.3)
	var was := _height(head)
	_worm.pull_out(0.0, 0.3)
	assert_float(_height(head)).is_equal_approx(was, 0.001)
	for i in 20:
		_worm.pull_out((i + 1) / 20.0, 0.3)
		assert_float(absf(_height(head) - was)).is_less(0.12)
		was = _height(head)
	for bone in head + 1:
		assert_float(_height(bone)).is_greater(0.0)
