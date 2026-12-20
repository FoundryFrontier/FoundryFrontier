extends Node2D
class_name Building
## Base building. Items move only via accept_item()/update(); never teleport.

var id: String
var def: Dictionary
var cell: Vector2i
var dir: int = 0
var hp: float
var game

func setup(p_id: String, p_cell: Vector2i, p_dir: int, p_game) -> void:
	id = p_id
	def = Defs.BUILDINGS[p_id]
	cell = p_cell
	dir = p_dir
	game = p_game
	hp = float(def.hp)
	position = Vector2(cell * Defs.TILE)

func bsize() -> int:
	return int(def.size)

func can_accept(_item: String, _from: Vector2i) -> bool:
	return false

func accept_item(_item: String, _from: Vector2i) -> bool:
	return false

func update(_delta: float) -> void:
	pass

func info_text() -> String:
	return "%s  HP %d/%d" % [def.name, hp, def.hp]
