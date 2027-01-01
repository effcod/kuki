class_name Feathers
extends RefCounted
## Pár pírek, která z kuřátka vyletí, když mu někdo ublíží, a bílá, která ztratí při mávnutí.

const COUNT := 6
const WIDTH := 0.34
const STAYING_WIDTH := 0.55
const SECONDS := 1.0
const COLORS: Dictionary[StringName, Array] = {
	&"red": [Color("f2503a"), Color("ff8a3c")],
	&"rainbow":
	[Color("f2503a"), Color("ffc93c"), Color("6fce5a"), Color("4aa8f0"), Color("b07be8")]
}

## Při mávnutí: kolik jich je, jak jsou velká a jak dlouho se snášejí.
const SHED := 6
const SHED_WIDTH := 0.36
const SHED_SECONDS := 1.2


## Dopadnou kolem kuřátka a zmizí. Když stays, jsou větší a zůstanou ležet.
static func fall(parent: Node3D, chick: ChickBody, stays: bool = false) -> void:
	var from := chick.position + Vector3(0, 0.8, 0.3)
	var width := STAYING_WIDTH if stays else WIDTH
	var colors: Array = COLORS[chick.id]
	for i in COUNT:
		var feather := Picture.stand(parent, "scenery/feather", Vector2.ZERO, width)
		var tint: Color = colors[i % colors.size()]
		feather.modulate = tint
		var side := Vector2.from_angle(TAU * i / COUNT + randf_range(-0.3, 0.3))
		var to := from + Vector3(side.x, 0, side.y * 0.7) * randf_range(0.7, 1.2)
		to.y = Picture.LIFT
		Picture.fly(feather, from, to, randf_range(0.5, 0.9), SECONDS)
		var turn := randf_range(-PI, PI)
		var tween := feather.create_tween()
		tween.tween_property(feather, "rotation:z", turn + 2.0, SECONDS).from(turn)
		if not stays:
			tween.tween_property(feather, "modulate:a", 0.0, 0.5).set_delay(0.7)
			tween.tween_callback(feather.queue_free)


## Odletí od křídel do stran, zhoupnou se dolů a zmizí dřív, než dopadnou.
static func shed(parent: Node3D, from: Vector3) -> void:
	for i in SHED:
		var feather := Picture.stand(parent, "scenery/feather", Vector2.ZERO, SHED_WIDTH)
		var side := 1.0 if i % 2 == 0 else -1.0
		var out := side * (0.25 + 0.25 * floorf(i / 2.0))
		var start := from + Vector3(out, randf_range(-0.2, 0.5), 0.1)
		var to := start + Vector3(side * randf_range(0.2, 0.9), randf_range(-1.0, -0.4), 0.2)
		Picture.fly(feather, start, to, randf_range(0.1, 0.3), SHED_SECONDS)
		var turn := randf_range(-PI, PI)
		var tween := feather.create_tween()
		tween.tween_property(feather, "rotation:z", turn + side * 2.0, SHED_SECONDS).from(turn)
		tween.parallel().tween_property(feather, "modulate:a", 0.0, 0.4).set_delay(0.8)
		tween.tween_callback(feather.queue_free)
