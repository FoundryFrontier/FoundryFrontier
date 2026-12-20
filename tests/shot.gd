extends SceneTree
## Renders the game for a few frames and saves screenshots (needs a display, e.g. xvfb).
func _initialize() -> void:
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for i in 20: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("/tmp/shot_menu.png")
	main.start_mode("sandbox")
	var c := Vector2i(64, 64)
	main.place("drill", c + Vector2i(5, 0), 0)
	for x in range(c.x + 4, c.x + 1, -1):
		main.place("conveyor", Vector2i(x, c.y), 2)
	main.place("gun", Vector2i(c.x + 3, c.y + 2), 0)
	for i in 120:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("/tmp/shot_game.png")
	quit()
