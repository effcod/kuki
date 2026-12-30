class_name Sight
extends RefCounted
## Co je kolem kuřátka vidět na obrazovce. Kdo má přiběhnout z jejího okraje nebo za ním zmizet,
## potřebuje to vědět i bez obrazu. Že to sedí na skutečnou kameru, hlídá free_wolf_view_test.gd.

## Kamera se dál k okraji mapy neposouvá, stejně jako FollowCamera.EDGE.
const EDGE := Vector2(5.5, 3.5)
## Kam až je na zem vidět nahoru a dolů od středu obrazu. Dole je připočtená výška zvířete.
const ABOVE := 10.6
const BELOW := 6.0
## Polovina šířky ve středu obrazu a o kolik na metr dolů ubývá. Počítá s nejširším telefonem.
const ASIDE := 11.4
const NARROWS := 0.56


static func shows(map: MapData, around: Vector2, place: Vector2) -> bool:
	var limit := map.half_size - EDGE
	var from_center := place - around.clamp(-limit, limit)
	if from_center.y < -ABOVE or from_center.y > BELOW:
		return false
	return absf(from_center.x) < ASIDE - NARROWS * from_center.y
