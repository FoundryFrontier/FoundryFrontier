extends Control
## Minimap: terrain, fog, buildings, enemies and the camera view box.

var game

func _process(_d: float) -> void:
	queue_redraw()

func _draw() -> void:
	var s := size
	draw_rect(Rect2(Vector2.ZERO, s), Color.BLACK)
	if game == null:
		return
	draw_texture_rect(game.world.mini_tex, Rect2(Vector2.ZERO, s), false)
	draw_texture_rect(game.fog_tex, Rect2(Vector2.ZERO, s), false)
	var k := s.x / World.W
	for b in game.buildings:
		var q := maxf(1.5, b.bsize() * k)
		draw_rect(Rect2(Vector2(b.cell) * k, Vector2(q, q)), Color("5fb0e8") if b.id == "core" else Color("e8e8e8"))
	for e in game.enemies:
		draw_rect(Rect2(e.pos / Defs.TILE * k - Vector2(1, 1), Vector2(2, 2)), Color("ff3333"))
	var vs: Vector2 = game.get_viewport_rect().size / game.cam.zoom
	var tl: Vector2 = game.cam.position - vs / 2.0
	draw_rect(Rect2(tl / Defs.TILE * k, vs / Defs.TILE * k), Color.WHITE, false, 1.0)
	draw_rect(Rect2(Vector2.ZERO, s), Color("3a4048"), false, 2.0)
