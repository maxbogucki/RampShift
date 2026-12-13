extends SceneTree
func _initialize(): call_deferred("run")
func run():
	var game=load("res://ramp.tscn").instantiate()
	root.add_child(game)
	if game.reflection==null:
		print("FAIL look needs a rendering device")
		game.queue_free()
		await process_frame
		quit(1)
		return
	var passed=true
	game.hud.clean=true
	for i in 8: await process_frame
	game.set_process(false)
	for view in ["start","low","equipment","apron","hold","fan","wing","cab","nose"]:
		match view:
			"low": game.camera.look_at_from_position(Vector3(-9,1.75,25),Vector3(2,3,3))
			"equipment": game.camera.look_at_from_position(Vector3(8,1.29,17),Vector3(2,1.85,10))
			"apron": game.camera.look_at_from_position(Vector3(-18,2.0,19),Vector3(0,3,4))
			"hold": game.camera.look_at_from_position(Vector3(-3.7,5.88,-1.25),Vector3(0,5.44,.8))
			"fan": game.camera.look_at_from_position(Vector3(2,2.45,10.45),Vector3(7,2.35,7.7))
			"wing": game.camera.look_at_from_position(Vector3(26,8.8,22),Vector3(12,4.3,10))
			"cab": game.view=1;game.update_camera(0)
			"nose": game.camera.look_at_from_position(Vector3(-16,3,6),Vector3(-8,3.8,1))
		game.world.update_detail(game.camera.global_position)
		game.reflection.sync(game.camera,game.world,game.s,1)
		await RenderingServer.frame_post_draw
		print(view," draw calls ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
		root.get_texture().get_image().save_png("res://evidence/look-"+view+".png")
		if view=="low":
			var raw=game.reflection.get_texture().get_image()
			raw.save_png("res://evidence/mirror.png")
			var lit=0
			for x in range(0,raw.get_width(),4):
				for y in range(0,raw.get_height(),4):
					if raw.get_pixel(x,y).get_luminance()>.2: lit+=1
			var reflected=root.get_texture().get_image()
			game.world.ground.set_shader_parameter("mirror_strength",0.)
			await process_frame
			await RenderingServer.frame_post_draw
			var matte=root.get_texture().get_image()
			game.world.ground.set_shader_parameter("mirror_strength",1.)
			var changed=0
			var above=0
			for x in range(0,matte.get_width(),4):
				for y in range(0,matte.get_height(),4):
					var delta=reflected.get_pixel(x,y).get_luminance()-matte.get_pixel(x,y).get_luminance()
					if delta>.014:
						if y>matte.get_height()*.6: changed+=1
						if y<matte.get_height()*.45: above+=1
			print("Mirror lit samples ",lit," apron changes ",changed," above horizon ",above)
			passed=lit>50 and changed>100 and above<10
		await process_frame
	game.queue_free()
	await process_frame
	if not passed: print("FAIL mirror missing or above horizon")
	quit(0 if passed else 1)
