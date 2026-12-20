extends Building
class_name RouterB

var held := ""
var src := Vector2i.ZERO
var timer := 0.0
var rr := 0

func can_accept(_item: String, _from: Vector2i) -> bool:
	return held == ""

func accept_item(item: String, from: Vector2i) -> bool:
	if held != "":
		return false
	held = item
	src = from
	timer = 0.0
	queue_redraw()
	return true

func update(delta: float) -> void:
	if held == "":
		return
	timer += delta
	if timer < 0.12:
		return
	for i in 4:
		var n: Vector2i = cell + Defs.DIR_VEC[(rr + i) % 4]
		if n == src:
			continue
		var b = game.get_building(n)
		if b != null and b.accept_item(held, cell):
			held = ""
			rr = (rr + i + 1) % 4
			queue_redraw()
			return

func _draw() -> void:
	var T := Defs.TILE
	draw_rect(Rect2(0, 0, T, T), Color("6a5a3a"))
	draw_rect(Rect2(0, 0, T, T), Color("1c1d21"), false, 1.0)
	draw_line(Vector2(3, T / 2.0), Vector2(T - 3, T / 2.0), Color("c9b27a"), 1.0)
	draw_line(Vector2(T / 2.0, 3), Vector2(T / 2.0, T - 3), Color("c9b27a"), 1.0)
	if held != "":
		draw_rect(Rect2(Vector2(6, 6), Vector2(4, 4)), Defs.ITEM_COLOR[held])
