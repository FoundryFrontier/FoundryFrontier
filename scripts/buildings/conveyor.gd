extends Building
class_name Conveyor
## Items carry a progress t (0..1) and are only handed on when the next building accepts.

const MAX := 4
const SPACING := 0.25
var items: Array = []   # [{item:String, t:float}]
var anim := 0.0

func can_accept(_item: String, from: Vector2i) -> bool:
	if items.size() >= MAX:
		return false
	if from == cell + Defs.DIR_VEC[dir]:
		return false
	if items.size() > 0 and float(items.back().t) < SPACING:
		return false
	return true

func accept_item(item: String, from: Vector2i) -> bool:
	if not can_accept(item, from):
		return false
	var back: bool = from == cell - Defs.DIR_VEC[dir]
	var start := 0.0 if (back or items.size() > 0) else 0.3
	items.append({"item": item, "t": start})
	return true

func update(delta: float) -> void:
	anim += delta
	var speed: float = 1.0 * game.belt_mult()
	for i in items.size():
		var limit := 1.0
		if i > 0:
			limit = float(items[i - 1].t) - SPACING
		items[i].t = minf(float(items[i].t) + speed * delta * 1.2, limit)
	if items.size() > 0 and float(items[0].t) >= 1.0:
		var target = game.get_building(cell + Defs.DIR_VEC[dir])
		if target != null and target.accept_item(items[0].item, cell):
			items.pop_front()
	queue_redraw()

func _draw() -> void:
	var T := Defs.TILE
	var v := Vector2(Defs.DIR_VEC[dir])
	draw_rect(Rect2(0, 0, T, T), Color("34373d"))
	var rail := Color("5b606a")
	if dir % 2 == 0:
		draw_rect(Rect2(0, 0, T, 2), rail)
		draw_rect(Rect2(0, T - 2, T, 2), rail)
	else:
		draw_rect(Rect2(0, 0, 2, T), rail)
		draw_rect(Rect2(T - 2, 0, 2, T), rail)
	var c := Vector2(T / 2.0, T / 2.0)
	var n := Vector2(-v.y, v.x)
	var off := fposmod(anim * 6.0, 8.0)
	for k in range(-1, 3):
		var p := c + v * (k * 8.0 + off - 8.0)
		if p.x < -1 or p.x > T + 1 or p.y < -1 or p.y > T + 1:
			continue
		draw_line(p - n * 4 - v * 2, p, Color("6a707a"), 1.0)
		draw_line(p + n * 4 - v * 2, p, Color("6a707a"), 1.0)
	draw_rect(Rect2(0, 0, T, T), Color("1c1d21"), false, 1.0)
	for it in items:
		var pos: Vector2 = c + v * ((float(it.t) - 0.5) * T)
		draw_rect(Rect2(pos - Vector2(3, 3), Vector2(6, 6)), Color.BLACK)
		draw_rect(Rect2(pos - Vector2(2, 2), Vector2(4, 4)), Defs.ITEM_COLOR[it.item])
		draw_rect(Rect2(pos - Vector2(2, 2), Vector2(2, 1)), Color(1, 1, 1, 0.45))
