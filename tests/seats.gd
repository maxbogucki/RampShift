extends SceneTree
var game
var errors=0
func _initialize(): call_deferred("run")
func check(ok,msg):
	print("PASS " if ok else "FAIL ",msg)
	if not ok: errors+=1
func shot(label):
	for f in 3: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://evidence/seat-"+label+".png")
func run():
	game=load("res://ramp.tscn").instantiate()
	root.add_child(game)
	game.muted=true
	game.hud.clean=true
	for frame in 5: await process_frame
	var rig=game.world.operators
	check(rig.arms.size()==4 and rig.driver.get_parent()==game.world.tug and rig.loader.get_parent()==game.world.stages[0],"Station crew attached")
	game.set_process(false)
	var worst=0.
	var length_error=0.
	var wrist_gap=0.
	for pose in [-.055,0.,.075]:
		rig.lean=pose
		for step in range(-25,26):
			game.s.steering=step/25.
			game.world.sync(game.s,0.)
			for i in 2:
				var grip=rig.arms[i][3]
				var local=game.world.steer_wheel.to_local(grip.global_position)
				worst=maxf(worst,absf(local.y)+absf(local.length()-.215))
			for limb in rig.arms:
				var wrist=limb[3].to_global(Vector3(0,-.084,0))
				var cuff=limb[2].to_global(Vector3(0,.258,0))
				wrist_gap=maxf(wrist_gap,cuff.distance_to(wrist))
				for part in [limb[0],limb[2]]:
					length_error=maxf(length_error,absf(part.scale.y-.348))
	rig.lean=0.
	print("Maximum cuff displacement ",wrist_gap)
	check(wrist_gap<.005,"Cuffs follow both wrists")
	print("Grip error ",worst," arm length variation ",length_error)
	check(worst<.001 and length_error<.002,"Gloves stay on rim with bounded arm reach")
	game.s.steering=0.
	game.world.sync(game.s,.1)
	game.camera.look_at_from_position(Vector3(5.8,1.72,14.8),Vector3(4.36,1.31,12.))
	game.reflection.sync(game.camera,game.world,game.s,.5)
	await shot("tug")
	game.camera.look_at_from_position(Vector3(4.7,6.3,7.4),Vector3(1.9,5.41,4.5))
	game.reflection.sync(game.camera,game.world,game.s,.5)
	await shot("platform")
	for view in [1,2,4]:
		game.view=view
		game.update_camera(0.)
		await shot(str(view))
		check(game.camera.get_cull_mask_value(3)==(view!=1) and game.camera.get_cull_mask_value(4)==(view!=2),"Seat layers "+str(view))
	game.queue_free()
	await process_frame
	print("Crew geometry errors ",errors)
	quit(1 if errors else 0)
