extends Node
## Data-driven definitions (autoload "Defs").

const TILE := 16
enum Terrain { GRASS, DIRT, STONE, WATER, COPPER_ORE, LEAD_ORE, COAL_ORE, SAND }

const DIR_VEC := [Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1)]

const TERRAIN_COLOR := {
	Terrain.GRASS: Color("4a6b3a"), Terrain.DIRT: Color("6b5440"),
	Terrain.STONE: Color("5b5f66"), Terrain.WATER: Color("2f5d8a"),
	Terrain.COPPER_ORE: Color("c97b3c"), Terrain.LEAD_ORE: Color("7d86b8"),
	Terrain.COAL_ORE: Color("26262b"), Terrain.SAND: Color("b8a56b"),
}
const ORE_ITEM := {
	Terrain.COPPER_ORE: "copper", Terrain.LEAD_ORE: "lead", Terrain.COAL_ORE: "coal",
}
const ITEM_COLOR := {
	"copper": Color("e0894a"), "lead": Color("a9b2ea"), "coal": Color("111114"),
}

const BUILDINGS := {
	"conveyor": {"name": "Conveyor", "kind": "conveyor", "cost": {"copper": 1}, "hp": 60, "size": 1, "rotates": true, "cat": "Belts"},
	"router":   {"name": "Router", "kind": "router", "cost": {"copper": 3}, "hp": 60, "size": 1, "rotates": false, "cat": "Belts"},
	"drill":    {"name": "Mechanical Drill", "kind": "drill", "cost": {"copper": 12}, "hp": 100, "size": 2, "rotates": false, "cat": "Mining", "interval": 1.2},
	"gun":      {"name": "Gun", "kind": "gun", "cost": {"copper": 20}, "hp": 150, "size": 1, "rotates": false, "cat": "Guns"},
	"core":     {"name": "Core", "kind": "core", "cost": {}, "hp": 1000, "size": 3, "rotates": false, "cat": ""},
}
const CATS := ["Belts", "Mining", "Guns"]

# hp, speed (px/s), damage, range (px), radius, colour
const ENEMY := {
	"grunt": {"hp": 30.0, "sp": 14.0, "dmg": 4.0, "rng": 7.0, "r": 4.0, "col": Color("9c3b3b")},
	"fast":  {"hp": 18.0, "sp": 30.0, "dmg": 3.0, "rng": 7.0, "r": 3.0, "col": Color("d0a030")},
	"heavy": {"hp": 120.0, "sp": 10.0, "dmg": 10.0, "rng": 8.0, "r": 6.0, "col": Color("6a3a7a")},
	"boss":  {"hp": 500.0, "sp": 8.0, "dmg": 25.0, "rng": 12.0, "r": 11.0, "col": Color("c02020")},
}
