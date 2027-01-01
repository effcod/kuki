class_name TapFinder
extends RefCounted
## Na co hráč na obrazovce ťukl: na věc, nebo na zem. Kam se jde a co se tam udělá, ví core/.

## Každá věc jde trefit aspoň do téhle dálky od svého středu, větší i kousek vedle. V bodech
## obrazovky.
const REACH := 50.0
const BESIDE := 16.0


## Věc pod prstem nebo kousek vedle něj, null, když tam žádná není. Přednost má ta, se kterou jde
## něco dělat, potom ta bližší prstu.
static func thing(things: Array[TapGoal], at: Vector2, camera: Camera3D) -> TapGoal:
	var best: TapGoal = null
	var nearest := Vector2.INF
	for goal in things:
		var gap := _gap(goal, at, camera)
		if gap.x > BESIDE and gap.y > REACH:
			continue
		goal.settle(ground(at, camera))
		# Co leží na zemi a nic se s tím dělat nedá, je jen zem. Voda ne, u té se ví, na který břeh.
		if goal.tall == 0.0 and not goal.is_useful and goal.place == goal.stands:
			continue
		var is_better := best == null or (goal.is_useful and not best.is_useful)
		if is_better or (goal.is_useful == best.is_useful and gap < nearest):
			best = goal
			nearest = gap
	return best


## Jak daleko od prstu je kraj věci a její střed. Za kamerou není žádná.
static func _gap(goal: TapGoal, at: Vector2, camera: Camera3D) -> Vector2:
	var foot := Vector3(goal.seen_at().x, 0, goal.seen_at().y)
	if camera.is_position_behind(foot):
		return Vector2.INF
	var middle := center(goal, camera)
	var metre := camera.unproject_position(foot).distance_to(
		camera.unproject_position(foot + Vector3.RIGHT)
	)
	var from_edge := 0.0
	if goal.tall == 0.0:
		var away := ground(at, camera).distance_to(goal.seen_at()) - goal.wide
		from_edge = maxf(0.0, away * metre)
	else:
		var half := Vector2(goal.wide, goal.tall / 2.0) * metre
		from_edge = ((at - middle).abs() - half).max(Vector2.ZERO).length()
	return Vector2(from_edge, at.distance_to(middle))


## Kde na obrazovce je střed věci. Obrázky jsou zakloněné ke kameře, výška se proto měří po nich.
static func center(goal: TapGoal, camera: Camera3D) -> Vector2:
	var up := Picture.along() * (goal.lifted + goal.tall / 2.0)
	return camera.unproject_position(Vector3(goal.seen_at().x, 0, goal.seen_at().y) + up)


## Místo na zemi, INF nad obzorem.
static func ground(at: Vector2, camera: Camera3D) -> Vector2:
	var from := camera.project_ray_origin(at)
	var hit: Variant = Plane.PLANE_XZ.intersects_ray(from, camera.project_ray_normal(at))
	if hit == null:
		return Vector2.INF
	var place: Vector3 = hit
	return Vector2(place.x, place.z)
