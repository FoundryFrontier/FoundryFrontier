extends Building
class_name GunB
## Automatic turret. Only shoots with copper ammo delivered by conveyor.

var ammo := 0
var cd := 0.0
var ang := 0.0

func can_accept(item: String, _from: Vector2i) -> bool:
	return item == "copper" and ammo < 20

func accept_item(item: String, from: Vector2i) -> bool:
	if not can_accept(item, from):
		return false
	ammo += 2
	return true

func update(delta: float) -> void:
	cd -= delta
	var ctr := position + Vector2(8, 8)
	var best = null
	var bd := 6400.0
	for e in game.enemies:
		var d: float = ctr.distance_squared_to(e.pos)
		if d < bd:
			bd = d
			best = e
	if best != null:
		ang = (best.pos - ctr).angle()
		if ammo > 0 and cd <= 0.0:
			cd = 0.35
			ammo -= 1
			game.fire(ctr, best)
	queue_redraw()

func _draw() -> void:
	var T := Defs.TILE
	draw_rect(Rect2(0, 0, T, T), Color("4a4f57"))
	draw_rect(Rect2(0, 0, T, T), Color("1c1d21"), false, 1.0)
	draw_rect(Rect2(2, 2, T - 4, T - 4), Color("6b727c"))
	draw_circle(Vector2(8, 8), 5.0, Color("8a5a3a"))
	draw_rect(Rect2(6, 6, 2, 2), Color("c98a54"))
	draw_line(Vector2(8, 8), Vector2(8, 8) + Vector2(cos(ang), sin(ang)) * 9.0, Color("cfd3d8"), 3.0)
	if cd > 0.25:
		draw_rect(Rect2(Vector2(8, 8) + Vector2(cos(ang), sin(ang)) * 11.0 - Vector2(2, 2), Vector2(4, 4)), Color("ffe27a"))
	draw_rect(Rect2(2, T - 3, maxf(1.0, ammo / 20.0 * 12.0), 2), Color("e0894a") if ammo > 0 else Color("dd3333"))

func info_text() -> String:
	return "%s  ammo %d/20  HP %d/%d" % [def.name, ammo, hp, def.hp]
