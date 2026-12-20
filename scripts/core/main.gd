extends Node2D
## Game root: world, fog, placement, waves, enemies, research. UI lives in scripts/ui/ui.gd.

const T := Defs.TILE
const TUT := [
	"Open Mining, pick the Drill, then click the orange ore.",
	"Pick a Conveyor and drag from the drill to the blue core.",
	"Copper is arriving! Build a Gun and feed it copper by conveyor.",
	"Open Research for upgrades. Good luck!",
]

var world: World
var fog: Node2D
var layer: Node2D
var fx: Node2D
var cam: Camera2D
var ui

var grid := {}
var buildings: Array = []
var inventory := {"copper": 100, "lead": 0, "coal": 0}
var selected := "conveyor"
var rot := 0
var erase := false
var sandbox := false
var mode := ""
var waves_on := false
var wave := 0
var countdown := 75.0
var enemies: Array = []
var bullets: Array = []
var parts: Array = []
var spawn_left := 0
var spawn_t := 0.0
var wave_live := false
var over := false
var delivered := 0
var rs := {"drill": 0, "gun": 0, "belt": 0}
var tut_step := 0
var tut_t := 0.0

var seen := PackedByteArray()
var fog_img: Image
var fog_tex: ImageTexture
var painting := false
var erasing := false
var panning := false
var last_cell := Vector2i(-999, -999)
var tick := 0.0

func _ready() -> void:
	world = World.new()
	add_child(world)
	world.generate(randi())
	fog = Node2D.new()
	fog.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	fog.draw.connect(_draw_fog)
	add_child(fog)
	layer = Node2D.new()
	add_child(layer)
	fx = Node2D.new()
	fx.z_index = 100
	fx.draw.connect(_draw_fx)
	add_child(fx)
	cam = Camera2D.new()
	add_child(cam)
	seen.resize(World.W * World.H)
	fog_img = Image.create(World.W, World.H, false, Image.FORMAT_RGBA8)
	fog_tex = ImageTexture.create_from_image(fog_img)
	var center := Vector2i(World.W / 2, World.H / 2)
	cam.zoom = Vector2(3, 3)
	cam.position = Vector2(center * T)
	spawn_building("core", center - Vector2i(1, 1), 0)
	ui = preload("res://scripts/ui/ui.gd").new()
	ui.game = self
	add_child(ui)
	reveal(true)

# ---------- helpers ----------
func size_of(id: String) -> int:
	return int(Defs.BUILDINGS[id].size)

func footprint(id: String, c: Vector2i) -> Array:
	var s := size_of(id)
	var out: Array = []
	for y in s:
		for x in s:
			out.append(c + Vector2i(x, y))
	return out

func get_building(c: Vector2i):
	return grid.get(c)

func add_item(item: String, n: int) -> void:
	inventory[item] = int(inventory.get(item, 0)) + n

func belt_mult() -> float:
	return 1.0 + 0.5 * float(rs["belt"])

func drill_mult() -> float:
	return 1.0 + 0.5 * float(rs["drill"])

func gun_mult() -> float:
	return 1.0 + 0.5 * float(rs["gun"])

func can_afford(id: String) -> bool:
	if sandbox:
		return true
	var cost: Dictionary = Defs.BUILDINGS[id].cost
	for k in cost:
		if int(inventory.get(k, 0)) < int(cost[k]):
			return false
	return true

func can_place(id: String, c: Vector2i) -> bool:
	var ore := false
	for p in footprint(id, c):
		if not world.is_buildable(p):
			return false
		var ex = grid.get(p)
		if ex != null and not (id == "conveyor" and ex.id == "conveyor"):
			return false
		if Defs.ORE_ITEM.has(world.get_terrain(p)):
			ore = true
	if Defs.BUILDINGS[id].kind == "drill" and not ore:
		return false
	return can_afford(id)

func spawn_building(id: String, c: Vector2i, d: int) -> Building:
	var b: Building
	match String(Defs.BUILDINGS[id].kind):
		"conveyor": b = Conveyor.new()
		"drill": b = Drill.new()
		"router": b = RouterB.new()
		"gun": b = GunB.new()
		_: b = CoreB.new()
	b.setup(id, c, d, self)
	layer.add_child(b)
	buildings.append(b)
	for p in footprint(id, c):
		grid[p] = b
	return b

func place(id: String, c: Vector2i, d: int) -> void:
	if not can_place(id, c):
		return
	var ex = grid.get(c)
	if ex != null and ex.id == "conveyor" and id == "conveyor":
		ex.dir = d
		return
	if not sandbox:
		var cost: Dictionary = Defs.BUILDINGS[id].cost
		for k in cost:
			inventory[k] = int(inventory[k]) - int(cost[k])
	spawn_building(id, c, d)

func destroy_building(b) -> void:
	for p in footprint(b.id, b.cell):
		grid.erase(p)
	buildings.erase(b)
	b.queue_free()

func remove_at(c: Vector2i) -> void:
	var b = grid.get(c)
	if b == null or b.id == "core":
		return
	if not sandbox:
		var cost: Dictionary = b.def.cost
		for k in cost:
			add_item(k, int(cost[k]) / 2)
	destroy_building(b)

func mouse_cell() -> Vector2i:
	var wp := get_global_mouse_position()
	return Vector2i(floori(wp.x / T), floori(wp.y / T))

func act(c: Vector2i) -> void:
	if c == last_cell:
		return
	last_cell = c
	if erase:
		remove_at(c)
	else:
		place(selected, c, rot)

# ---------- UI-facing actions ----------
func select(id: String) -> void:
	selected = id
	erase = false
	ui.refresh()

func start_mode(m: String) -> void:
	mode = m
	ui.hide_menu()
	if m == "normal":
		sandbox = false
		waves_on = true
		countdown = 75.0
		ui.toast("First wave in 75s. Build guns and feed them copper by conveyor.")
	else:
		sandbox = true
		waves_on = false
		ui.toast("Sandbox: everything is free. Use Waves to toggle enemies.")
	cam.position = Vector2(Vector2i(World.W / 2, World.H / 2) * T)
	ui.refresh()

func research_cost(k: String) -> Dictionary:
	var l: int = int(rs[k]) + 1
	return {"copper": 40 * l, "lead": 15 * l}

func buy_research(k: String) -> bool:
	if int(rs[k]) >= 3:
		return false
	var c := research_cost(k)
	if not sandbox:
		if int(inventory["copper"]) < int(c.copper) or int(inventory["lead"]) < int(c.lead):
			ui.toast("Need %d copper and %d lead" % [c.copper, c.lead])
			return false
		inventory["copper"] = int(inventory["copper"]) - int(c.copper)
		inventory["lead"] = int(inventory["lead"]) - int(c.lead)
	rs[k] = int(rs[k]) + 1
	return true

# ---------- combat ----------
func fire(from: Vector2, target: Dictionary) -> void:
	bullets.append({"pos": from, "tg": target})

func pick_type() -> String:
	var r := randf()
	if wave >= 6 and r < 0.2: return "heavy"
	if wave >= 3 and r < 0.45: return "fast"
	return "grunt"

func spawn_enemy(t: String) -> void:
	var side := randi() % 4
	var r := randf()
	var pos := Vector2.ZERO
	var sx := float(World.W * T)
	var sy := float(World.H * T)
	match side:
		0: pos = Vector2(2, r * sy)
		1: pos = Vector2(sx - 2, r * sy)
		2: pos = Vector2(r * sx, 2)
		_: pos = Vector2(r * sx, sy - 2)
	var d: Dictionary = Defs.ENEMY[t]
	var s := 1.0 + wave * 0.12
	enemies.append({"pos": pos, "hp": float(d.hp) * s, "mx": float(d.hp) * s, "sp": float(d.sp),
		"dmg": float(d.dmg), "rng": float(d.rng), "r": float(d.r), "col": d.col, "cd": 0.0,
		"boss": t == "boss", "dead": false})

func start_wave() -> void:
	wave += 1
	countdown = maxf(25.0, 45.0 - wave)
	spawn_left = 3 + wave * 2
	spawn_t = 0.0
	wave_live = true
	if wave % 5 == 0:
		spawn_enemy("boss")
		ui.toast("Boss wave %d!" % wave)
	else:
		ui.toast("Wave %d incoming" % wave)

func hurt(b, d: float) -> void:
	b.hp -= d
	if b.hp > 0.0:
		return
	if b.id == "core":
		if mode == "sandbox":
			b.hp = float(b.def.hp)
			return
		over = true
		ui.show_over("Your core fell on wave %d." % wave)
		return
	destroy_building(b)

func _sim(delta: float) -> void:
	if waves_on:
		countdown -= delta
		if countdown <= 0.0:
			start_wave()
	if spawn_left > 0:
		spawn_t -= delta
		if spawn_t <= 0.0:
			spawn_enemy(pick_type())
			spawn_left -= 1
			spawn_t = 0.8
	var core: Building = buildings[0]
	var core_pos := core.position + Vector2(24, 24)
	for e in enemies:
		var tg = null
		var bd := 1e9
		for b in buildings:
			var s: float = b.bsize() * T / 2.0
			var d: float = (b.position + Vector2(s, s)).distance_to(e.pos) - s
			if d < bd:
				bd = d
				tg = b
		if tg != null and bd < e.rng:
			e.cd -= delta
			if e.cd <= 0.0:
				e.cd = 0.8
				hurt(tg, e.dmg)
		else:
			e.pos += (core_pos - e.pos).normalized() * e.sp * delta
	for bl in bullets:
		if bl.tg.hp <= 0.0:
			bl.dead = true
			continue
		var to: Vector2 = bl.tg.pos - bl.pos
		if to.length() < 4.0:
			bl.tg.hp -= 8.0 * gun_mult()
			bl.dead = true
		else:
			bl.pos += to.normalized() * 220.0 * delta
	bullets = bullets.filter(func(b): return not b.get("dead", false))
	for p in parts:
		p.pos += p.vel * delta
		p.l -= delta
	parts = parts.filter(func(p): return p.l > 0.0)
	for e in enemies:
		if e.hp <= 0.0 and not e.dead:
			e.dead = true
			for i in 8:
				parts.append({"pos": e.pos, "vel": Vector2(randf() - 0.5, randf() - 0.5) * 70.0, "l": 0.5, "c": e.col})
			if mode == "normal":
				add_item("copper", 25 if e.boss else 1)
	enemies = enemies.filter(func(e): return not e.dead)
	if wave_live and enemies.is_empty() and spawn_left == 0:
		wave_live = false
		if mode == "normal":
			var r := 10 + wave * 5
			add_item("copper", r)
			ui.toast("Wave %d cleared, +%d copper" % [wave, r])
		else:
			ui.toast("Wave %d cleared" % wave)

# ---------- fog ----------
func reveal(force := false) -> void:
	var ch := force
	for b in buildings:
		var r := 3.0
		match String(b.id):
			"core": r = 10.0
			"gun": r = 7.0
			"drill": r = 5.0
		var s: float = b.bsize() / 2.0
		var bx: float = b.cell.x + s
		var by: float = b.cell.y + s
		for y in range(maxi(0, int(by - r)), mini(World.H - 1, int(by + r)) + 1):
			for x in range(maxi(0, int(bx - r)), mini(World.W - 1, int(bx + r)) + 1):
				if seen[y * World.W + x] == 0 and (x - bx) * (x - bx) + (y - by) * (y - by) <= r * r:
					seen[y * World.W + x] = 1
					ch = true
	if ch:
		fog_img.fill(Color("05070a"))
		for y in World.H:
			for x in World.W:
				if seen[y * World.W + x] == 1:
					fog_img.set_pixel(x, y, Color(0, 0, 0, 0))
		fog_tex.update(fog_img)
		fog.queue_redraw()

func _tut_check() -> void:
	if mode == "" or tut_step >= TUT.size():
		return
	var has := func(id: String) -> bool:
		for b in buildings:
			if b.id == id:
				return true
		return false
	var before := tut_step
	if tut_step == 0 and has.call("drill"): tut_step = 1
	if tut_step == 1 and delivered > 0: tut_step = 2
	if tut_step == 2 and has.call("gun"): tut_step = 3
	if tut_step == 3:
		tut_t += 0.3
		if tut_t > 12.0: tut_step = 99
	if tut_step != before:
		ui.refresh_tut()

# ---------- loop ----------
func _process(delta: float) -> void:
	for b in buildings:
		b.update(delta)
	if mode == "":
		var t := Time.get_ticks_msec() / 1000.0
		cam.position = Vector2(Vector2i(World.W / 2, World.H / 2) * T) + Vector2(sin(t / 6.0) * 160.0, cos(t / 7.0) * 100.0)
	else:
		var v := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
		if Input.is_key_pressed(KEY_A): v.x -= 1
		if Input.is_key_pressed(KEY_D): v.x += 1
		if Input.is_key_pressed(KEY_W): v.y -= 1
		if Input.is_key_pressed(KEY_S): v.y += 1
		cam.position += v.limit_length(1.0) * 400.0 * delta / cam.zoom.x
		cam.position = cam.position.clamp(Vector2.ZERO, Vector2(World.W, World.H) * T)
		if not over:
			_sim(delta)
	tick += delta
	if tick >= 0.3:
		tick = 0.0
		reveal()
		_tut_check()
	fx.queue_redraw()

func _input(e: InputEvent) -> void:
	if e is InputEventMouseButton and not e.pressed:
		if e.button_index == MOUSE_BUTTON_LEFT: painting = false
		if e.button_index == MOUSE_BUTTON_RIGHT: erasing = false
		if e.button_index == MOUSE_BUTTON_MIDDLE: panning = false

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo:
		match e.keycode:
			KEY_R:
				rot = (rot + 1) % 4
				ui.refresh()
			KEY_E:
				erase = not erase
				ui.refresh()
			KEY_1: select("conveyor")
			KEY_2: select("drill")
			KEY_3: select("router")
			KEY_4: select("gun")
	elif e is InputEventMouseButton and e.pressed:
		match e.button_index:
			MOUSE_BUTTON_LEFT:
				if mode != "" and not over:
					painting = true
					last_cell = Vector2i(-999, -999)
					act(mouse_cell())
			MOUSE_BUTTON_RIGHT:
				if mode != "" and not over:
					erasing = true
					remove_at(mouse_cell())
			MOUSE_BUTTON_MIDDLE: panning = true
			MOUSE_BUTTON_WHEEL_UP: cam.zoom = (cam.zoom * 1.1).clamp(Vector2(1, 1), Vector2(8, 8))
			MOUSE_BUTTON_WHEEL_DOWN: cam.zoom = (cam.zoom / 1.1).clamp(Vector2(1, 1), Vector2(8, 8))
	elif e is InputEventMouseMotion:
		if panning:
			cam.position -= e.relative / cam.zoom.x
		elif painting:
			act(mouse_cell())
		elif erasing:
			remove_at(mouse_cell())

# ---------- drawing ----------
func _draw_fog() -> void:
	fog.draw_texture_rect(fog_tex, Rect2(0, 0, World.W * T, World.H * T), false)

func _draw_fx() -> void:
	for b in buildings:
		var mx := float(b.def.hp)
		if b.hp < mx:
			var w: float = b.bsize() * T
			fx.draw_rect(Rect2(b.position.x, b.position.y - 4, w, 3), Color.BLACK)
			fx.draw_rect(Rect2(b.position.x, b.position.y - 4, w * b.hp / mx, 3), Color("44cc44"))
	var now := Time.get_ticks_msec()
	var core_pos: Vector2 = Vector2.ZERO
	if not buildings.is_empty():
		core_pos = buildings[0].position + Vector2(24, 24)
	for e in enemies:
		var p: Vector2 = e.pos
		var r: float = e.r
		var fa := (core_pos - p).angle()
		var w := sin(now / 90.0 + p.x)
		for k in range(-1, 2):
			for s in [-1, 1]:
				var a: float = fa + s * (1.4 + k * 0.5) + w * 0.15 * k
				fx.draw_line(p, p + Vector2(cos(a), sin(a)) * r * 1.6, Color("1a1214"), 1.5)
		fx.draw_circle(p, r + 1.0, Color.BLACK)
		fx.draw_circle(p, r, e.col)
		fx.draw_circle(p - Vector2(r, r) * 0.3, r * 0.45, Color(1, 1, 1, 0.25))
		fx.draw_rect(Rect2(p + Vector2(cos(fa), sin(fa)) * r * 0.6 - Vector2(1, 1), Vector2(2, 2)), Color("ffef9a"))
		if e.boss:
			fx.draw_arc(p, r + 3.0, 0.0, TAU, 24, Color("ff6a4a"), 2.0)
		if e.hp < e.mx:
			fx.draw_rect(Rect2(p.x - r, p.y - r - 4, r * 2, 2), Color.BLACK)
			fx.draw_rect(Rect2(p.x - r, p.y - r - 4, r * 2 * e.hp / e.mx, 2), Color("ee4444"))
	for bl in bullets:
		fx.draw_rect(Rect2(bl.pos - Vector2(2, 2), Vector2(4, 4)), Color(1, 0.63, 0.24, 0.45))
		fx.draw_rect(Rect2(bl.pos - Vector2(1, 1), Vector2(2, 2)), Color("fff3b0"))
	for p in parts:
		var c: Color = p.c
		c.a = clampf(p.l * 2.0, 0.0, 1.0)
		fx.draw_rect(Rect2(p.pos - Vector2(1, 1), Vector2(3, 3)), c)
	if mode != "" and not over:
		var c := mouse_cell()
		if erase:
			fx.draw_rect(Rect2(Vector2(c * T), Vector2(T, T)), Color(1, 0.3, 0.25, 0.4))
		else:
			var ok := can_place(selected, c)
			var s := size_of(selected)
			fx.draw_rect(Rect2(Vector2(c * T), Vector2(s * T, s * T)), Color(0.3, 1, 0.4, 0.4) if ok else Color(1, 0.25, 0.25, 0.4))
			if Defs.BUILDINGS[selected].rotates:
				var ctr := Vector2(c * T) + Vector2(T / 2.0, T / 2.0)
				var v := Vector2(Defs.DIR_VEC[rot])
				var n := Vector2(-v.y, v.x)
				fx.draw_line(ctr - v * 5, ctr + v * 5, Color.WHITE, 2.0)
				fx.draw_line(ctr + v * 5, ctr + v * 2 + n * 3, Color.WHITE, 2.0)
				fx.draw_line(ctr + v * 5, ctr + v * 2 - n * 3, Color.WHITE, 2.0)
