extends SceneTree
func _initialize(): call_deferred("run")
func frame(label):
	for i in 5: await process_frame
	await RenderingServer.frame_post_draw
	var image=root.get_texture().get_image()
	image.save_png("res://evidence/ripple-"+label+".png")
	return image
func delta(a,b):
	var changes=0
	for y in range(int(a.get_height()*.68),a.get_height(),2):
		for x in range(0,a.get_width(),2):
			if absf(a.get_pixel(x,y).get_luminance()-b.get_pixel(x,y).get_luminance())>.009: changes+=1
	return changes
func run():
	var game=load("res://ramp.tscn").instantiate()
	root.add_child(game)
	game.hud.clean=true
	game.muted=true
	game.set_process(false)
	game.camera.look_at_from_position(Vector3(-4.2,.98,18.),Vector3(1.,.65,7.4))
	game.reflection.sync(game.camera,game.world,game.s,.5)
	await frame("base")
	var dry=await frame("still")
	var steady=delta(dry,await frame("check"))
	game.world.ground.set_shader_parameter("rain",1.)
	var wet=await frame("rain")
	var rain=delta(wet,await frame("later"))
	game.graphics(true)
	var eco=await frame("eco")
	var quiet=delta(eco,await frame("cheap"))
	print("Pavement changes in still rain eco ",steady," ",rain," ",quiet)
	var ok=steady<10 and rain>steady+20 and quiet<10
	game.queue_free()
	await process_frame
	quit(0 if ok else 1)
