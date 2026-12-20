extends Building
class_name Drill
## 2x2 drill mining the ore beneath it, pushing output into any adjacent acceptor.

var timer := 0.0
var buffer: Array = []
var ore_item := ""
var ore_count := 0
var rr := 0
const SIZE := 2

func setup(p_id: String, p_cell: Vector2i, p_dir: int, p_game) -> void:
	super.setup(p_id, p_cell, p_dir, p_game)
	var counts := {}
	for y in SIZE:
		for x in SIZE:
			var t: int = game.world.get_terrain(cell + Vector2i(x, y))
			if Defs.ORE_ITEM.has(t):
				var it: String = Defs.ORE_ITEM[t]
				counts[it] = int(counts.get(it, 0)) + 1
	var best := 0
	for it in counts:
		if int(counts[it]) > best:
			best = int(counts[it])
			ore_item = it
	ore_count = best

func update(delta: float) -> void:
	if ore_count > 0 and buffer.size() < 10:
		timer += delta
		var interval: float = float(def.interval) * (4.0 / ore_count) / game.drill_mult()
		if timer >= interval:
			timer = 0.0
			buffer.append(ore_item)
	if buffer.size() > 0:
		_dump()
	queue_redraw()

func _dump() -> void:
	var outs: Array = []
	for y in SIZE:
		for x in SIZE:
			var c := cell + Vector2i(x, y)
			for d in Defs.DIR_VEC:
				var n: Vector2i = c + d
				if n.x >= cell.x and n.x < cell.x + SIZE and n.y >= cell.y and n.y < cell.y + SIZE:
					continue
				outs.append([n, c])
	for i in outs.size():
		var o = outs[(rr + i) % outs.size()]
		var b = game.get_building(o[0])
		if b != null and b != self and b.accept_item(buffer[0], o[1]):
			buffer.pop_front()
			rr = (rr + i + 1) % outs.size()
			return

func _draw() -> void:
	var S := float(Defs.TILE * SIZE)
	draw_rect(Rect2(0, 0, S, S), Color("55595f"))
	draw_rect(Rect2(1, 1, S - 2, 2), Color("7b818b"))
	draw_rect(Rect2(1, 1, 2, S - 2), Color("7b818b"))
	draw_rect(Rect2(1, S - 3, S - 2, 2), Color("2e3136"))
	draw_rect(Rect2(S - 3, 1, 2, S - 2), Color("2e3136"))
	draw_rect(Rect2(5, 5, S - 10, S - 10), Color("202327"))
	for p in [Vector2(2, 2), Vector2(S - 4, 2), Vector2(2, S - 4), Vector2(S - 4, S - 4)]:
		draw_rect(Rect2(p, Vector2(2, 2)), Color("c9ced6"))
	var a := Time.get_ticks_msec() / 200.0 if ore_count > 0 else 0.0
	var ctr := Vector2(S / 2.0, S / 2.0)
	for k in 4:
		var ang := a + k * PI / 2.0
		draw_line(ctr, ctr + Vector2(cos(ang), sin(ang)) * 8.0, Color("9aa0aa"), 2.0)
	if ore_item != "":
		draw_rect(Rect2(ctr - Vector2(2, 2), Vector2(4, 4)), Defs.ITEM_COLOR[ore_item])

func info_text() -> String:
	return "%s  mining %s x%d  buffer %d" % [def.name, ore_item if ore_item != "" else "nothing", ore_count, buffer.size()]
