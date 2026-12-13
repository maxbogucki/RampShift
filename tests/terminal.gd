extends SceneTree
func _initialize(): call_deferred("run")
func shot(label):
	for i in 3: await process_frame
	await RenderingServer.frame_post_draw
	var frame=root.get_texture().get_image()
	frame.save_png("res://evidence/terminal-"+label+".png")
	return frame
func run():
	var game=load("res://ramp.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	game.hud.clean=true
	var tower=game.world.tower
	var eye=game.camera
	eye.fov=34
	eye.look_at_from_position(Vector3(-8,15,-40),Vector3(9,18,-72))
	var night=await shot("night")
	tower.advance(1.25)
	var moved=await shot("sweep")
	var changes=0
	var cabin=0
	var point=Vector2i(root.get_final_transform()*eye.unproject_position(Vector3(9,21.5,-72)))
	for x in range(0,night.get_width(),2):
		for y in range(0,night.get_height(),2):
			if absf(night.get_pixel(x,y).r-moved.get_pixel(x,y).r)>.02: changes+=1
			if abs(x-point.x)<45 and abs(y-point.y)<35 and night.get_pixel(x,y).b>.33: cabin+=1
	game.command("guide")
	var parked=tower.dish.rotation.y
	game._process(.1)
	var frozen=tower.dish.rotation.y==parked
	game.command("cancel")
	game.command("sun")
	await shot("day")
	eye.fov=58
	eye.look_at_from_position(Vector3(5,3,-22),Vector3(21,4,-45))
	await shot("bays")
	game.command("sun")
	await shot("bays-dark")
	print("Sweep samples ",changes," cab lights ",cabin," paused ",frozen)
	var ok=changes>20 and cabin>80 and frozen
	print("Terminal verified ",ok)
	game.queue_free()
	await process_frame
	quit(0 if ok else 1)
