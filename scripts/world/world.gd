extends Node2D
class_name World
## Procedural tile map baked into one textured image with per-tile pixel detail.

const W := 128
const H := 128

var terrain: Array = []
var tex: ImageTexture
var mini_tex: ImageTexture

func generate(seed_value: int) -> void:
	var height := FastNoiseLite.new()
	height.seed = seed_value
	height.frequency = 0.035
	var ore := FastNoiseLite.new()
	ore.seed = seed_value + 99
	ore.frequency = 0.09
	var ore_kind := FastNoiseLite.new()
	ore_kind.seed = seed_value + 7
	ore_kind.frequency = 0.02
	terrain.resize(W * H)
	for y in H:
		for x in W:
			var h := height.get_noise_2d(x, y)
			var t: int
			if h < -0.35: t = Defs.Terrain.WATER
			elif h < -0.28: t = Defs.Terrain.SAND
			elif h > 0.38: t = Defs.Terrain.STONE
			elif h > 0.2: t = Defs.Terrain.DIRT
			else: t = Defs.Terrain.GRASS
			if t in [Defs.Terrain.GRASS, Defs.Terrain.DIRT] and ore.get_noise_2d(x, y) > 0.42:
				var k := ore_kind.get_noise_2d(x, y)
				t = Defs.Terrain.COPPER_ORE if k < -0.1 else (Defs.Terrain.LEAD_ORE if k < 0.25 else Defs.Terrain.COAL_ORE)
			terrain[y * W + x] = t
	var c := Vector2i(W / 2, H / 2)
	for y in range(-6, 7):
		for x in range(-6, 7):
			terrain[(c.y + y) * W + c.x + x] = Defs.Terrain.GRASS
	for y in range(-2, 3):
		for x in range(5, 10):
			terrain[(c.y + y) * W + c.x + x] = Defs.Terrain.COPPER_ORE
	_bake()

func _r(h: int, i: int) -> int:
	return (h >> (i * 3)) & 15

func _bake() -> void:
	var T := Defs.TILE
	var img := Image.create(W * T, H * T, false, Image.FORMAT_RGBA8)
	var mini := Image.create(W, H, false, Image.FORMAT_RGBA8)
	for y in H:
		for x in W:
			var t: int = terrain[y * W + x]
			var base: Color = Defs.TERRAIN_COLOR[t]
			if (x + y) % 2 == 0:
				base = base.darkened(0.04)
			mini.set_pixel(x, y, base)
			var px := x * T
			var py := y * T
			img.fill_rect(Rect2i(px, py, T, T), base)
			var h := ((x * 73856093) ^ (y * 19349663)) & 0x7fffffff
			match t:
				Defs.Terrain.GRASS:
					for i in 3:
						img.fill_rect(Rect2i(px + _r(h, i) % 14, py + _r(h, i + 4) % 14, 1, 2), Color("5a7d46"))
					img.fill_rect(Rect2i(px + _r(h, 2) % 14, py + _r(h, 5) % 14, 2, 1), Color("3a5530"))
				Defs.Terrain.DIRT:
					img.fill_rect(Rect2i(px + _r(h, 0), py + _r(h, 1), 2, 1), Color("7d6550"))
					img.fill_rect(Rect2i(px + _r(h, 2), py + _r(h, 3), 2, 2), Color("53402f"))
				Defs.Terrain.STONE:
					img.fill_rect(Rect2i(px + 2, py + 2, T - 4, 3), Color("6d727a"))
					img.fill_rect(Rect2i(px + _r(h, 1) % 10 + 2, py + 8 + _r(h, 2) % 5, 5, 1), Color("464a50"))
					img.fill_rect(Rect2i(px + _r(h, 3) % 10, py + _r(h, 4) % 10 + 3, 1, 4), Color("464a50"))
				Defs.Terrain.SAND:
					img.fill_rect(Rect2i(px + _r(h, 0), py + _r(h, 1), 2, 1), Color("cdb97a"))
					img.fill_rect(Rect2i(px + _r(h, 2), py + _r(h, 3), 1, 1), Color("9d8c55"))
				Defs.Terrain.WATER:
					img.fill_rect(Rect2i(px + _r(h, 0) % 10, py + _r(h, 1) % 12 + 2, 5, 1), Color("4a7fb0"))
					img.fill_rect(Rect2i(px + _r(h, 2) % 10, py + _r(h, 3) % 12, 4, 1), Color("244a70"))
				_:
					var hi := Color("ffb877")
					var lo := Color("7a421d")
					if t == Defs.Terrain.LEAD_ORE:
						hi = Color("d4dbff"); lo = Color("4a5288")
					elif t == Defs.Terrain.COAL_ORE:
						hi = Color("55555e"); lo = Color.BLACK
					for i in 4:
						var ox := px + 2 + (_r(h, i) * 7 + i * 3) % 11
						var oy := py + 2 + (_r(h, i + 3) * 5 + i * 4) % 11
						img.fill_rect(Rect2i(ox, oy + 1, 3, 3), lo)
						img.fill_rect(Rect2i(ox, oy, 3, 3), base)
						img.fill_rect(Rect2i(ox, oy, 1, 1), hi)
	tex = ImageTexture.create_from_image(img)
	mini_tex = ImageTexture.create_from_image(mini)
	queue_redraw()

func _draw() -> void:
	if tex:
		draw_texture(tex, Vector2.ZERO)

func in_bounds(p: Vector2i) -> bool:
	return p.x >= 0 and p.y >= 0 and p.x < W and p.y < H

func get_terrain(p: Vector2i) -> int:
	return terrain[p.y * W + p.x]

func is_buildable(p: Vector2i) -> bool:
	return in_bounds(p) and get_terrain(p) != Defs.Terrain.WATER
