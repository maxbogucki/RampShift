extends SceneTree
var failures=0
func _initialize(): call_deferred("run")
func check(ok,text):
	print("PASS " if ok else "FAIL ",text)
	if not ok: failures+=1
func shot(name):
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://evidence/"+name+".png")
func run():
	var game=load("res://ramp.tscn").instantiate()
	root.add_child(game)
	game.muted=true
	game.set_process(false)
	for i in 5: await process_frame
	for flight in [3,5,0]:
		game.start_flight(flight)
		game.view=1
		game.hud.clean=true
		game.hud.queue_redraw()
		game.update_camera(0)
		game.world.rain_time=0.
		game.world.sync(game.s,0.)
		var first=game.world.wiper.rotation.x
		game.world.sync(game.s,.32)
		var mid=game.world.wiper.rotation.x
		await process_frame
		await shot("windshield-"+str(flight))
		game.world.sync(game.s,(1.2 if flight==5 else 2.45)-.32)
		check(absf(game.world.wiper.rotation.x-first)<.001,"Blade returns to park")
		check((absf(first-mid)>.8)==game.s.wet(),"Motion matches rain "+str(flight))
		check((game.world.windscreen.get_shader_parameter("wet")>0)==game.s.wet(),"Glass moisture matches weather")
		await process_frame
		await shot("parked-"+str(flight))
		var emitters=game.world.spray.emitters
		check(emitters.size()==5 and emitters.all(func(node):return not node.visible),"No spray when parked")
		game.s.speed=-4.
		game.world.sync(game.s,.03)
		check(emitters.all(func(node):return node.visible==game.s.wet()),"Wet wheels spray only in motion")
		if flight==5:
			game.view=4
			game.update_camera(0)
			var tractor=game.world.tug.position
			game.camera.look_at_from_position(tractor+Vector3(-3.,.55,3.6),tractor+Vector3(0,.72,0))
			game.reflection.sync(game.camera,game.world,game.s,.1)
			await process_frame
			await shot("tire-spray")
			# Isolate the droplets against the sky. A visible node with
			# collapsed instance transforms won't change the rendered pixels.
			var mask=game.camera.cull_mask
			for node in emitters: node.layers=1 << 16
			game.camera.cull_mask=1 << 16
			await process_frame
			await RenderingServer.frame_post_draw
			var wet=root.get_texture().get_image()
			for node in emitters:
				node.visible=false
				node.layers=1
			await process_frame
			await RenderingServer.frame_post_draw
			var dry=root.get_texture().get_image()
			var changed=0
			for x in range(0,wet.get_width(),2):
				for y in range(0,wet.get_height(),2):
					if absf(wet.get_pixel(x,y).b-dry.get_pixel(x,y).b)>.012: changed+=1
			print("Spray pixels sampled ",changed)
			check(changed>20,"Moving droplets contribute to the frame")
			game.camera.cull_mask=mask
	game.queue_free()
	await process_frame
	print("Wiper errors ",failures)
	quit(1 if failures else 0)
