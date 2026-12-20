extends SceneTree
## Headless smoke test: builds a drill+belt line to the core, a gun, forces a wave.

func _initialize() -> void:
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	await process_frame
	main.start_mode("normal")
	var c := Vector2i(64, 64)
	# ore at c.x+5..9, rows -2..2. drill at (c.x+5, c.y) -> 2x2
	main.place("drill", c + Vector2i(5, 0), 0)
	print("drill placed: ", main.get_building(c + Vector2i(5, 0)) != null, " copper=", main.inventory.copper)
	# belt from x=c.x+4 back to core edge (core covers c-1..c+1)
	for x in range(c.x + 4, c.x + 1, -1):
		main.place("conveyor", Vector2i(x, c.y), 2)
	main.place("gun", Vector2i(c.x + 3, c.y + 2), 0)
	for i in 600:
		main._process(1.0 / 60.0)
	print("delivered=", main.delivered, " copper=", main.inventory.copper)
	main.start_wave()
	main.spawn_left = 0
	main.spawn_enemy("grunt")
	main.enemies[0].pos = Vector2(c * 16) + Vector2(100, 40)
	var gun = main.get_building(c + Vector2i(3, 2))
	gun.ammo = 20
	for i in 900:
		main._process(1.0 / 60.0)
	print("enemies left=", main.enemies.size(), " wave=", main.wave, " over=", main.over, " core hp=", main.buildings[0].hp)
	main.reveal()
	main.ui._open_research()
	print("research buy: ", main.buy_research("gun"), " rs=", main.rs)
	print("SMOKE DONE")
	quit()
