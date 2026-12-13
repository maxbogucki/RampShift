extends SceneTree
func _initialize(): call_deferred("run")
func run():
	var game=load("res://ramp.tscn").instantiate()
	root.add_child(game)
	game.command("sun")
	game.command("clean")
	for i in 14: await process_frame
	await RenderingServer.frame_post_draw
	var pic=root.get_texture().get_image()
	pic.save_png("res://evidence/daylight.png")
	var clipped=0
	var samples=0
	for x in range(0,pic.get_width(),4):
		for y in range(0,pic.get_height(),4):
			var col=pic.get_pixel(x,y)
			samples+=1
			if minf(col.r,minf(col.g,col.b))>.985: clipped+=1
	var rate=float(clipped)/samples
	print("Daylight white clipping ",rate)
	game.queue_free()
	await process_frame
	quit(1 if rate>.026 else 0)
