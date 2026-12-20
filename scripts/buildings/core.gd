extends Building
class_name CoreB
## 3x3 core. Accepts every item into the shared inventory.

func _process(_d: float) -> void:
	queue_redraw()

func can_accept(_item: String, _from: Vector2i) -> bool:
	return true

func accept_item(item: String, _from: Vector2i) -> bool:
	game.add_item(item, 1)
	game.delivered += 1
	return true

func _draw() -> void:
	var S := float(Defs.TILE * 3)
	var pu := 0.5 + 0.5 * sin(Time.get_ticks_msec() / 400.0)
	draw_rect(Rect2(0, 0, S, S), Color("3d4a5c"))
	draw_rect(Rect2(2, 2, S - 4, 3), Color("566a82"))
	draw_rect(Rect2(2, 2, 3, S - 4), Color("566a82"))
	draw_rect(Rect2(2, S - 5, S - 4, 3), Color("252f3c"))
	draw_rect(Rect2(S - 5, 2, 3, S - 4), Color("252f3c"))
	for p in [Vector2(4, 4), Vector2(S - 8, 4), Vector2(4, S - 8), Vector2(S - 8, S - 8)]:
		draw_rect(Rect2(p, Vector2(4, 4)), Color("c9ced6"))
	draw_rect(Rect2(10, 10, S - 20, S - 20), Color("1d3a5a"))
	draw_rect(Rect2(12, 12, S - 24, S - 24), Color(0.37, 0.69, 0.91, 0.6 + 0.4 * pu))
	draw_rect(Rect2(16, 16, S - 32, S - 32), Color("bfe6ff"))
	draw_rect(Rect2(0, 0, S, S), Color("12161c"), false, 2.0)
