extends SceneTree
func _initialize(): call_deferred("run")
func shot(name):
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://evidence/"+name+".png")
func run():
	var game=load("res://ramp.tscn").instantiate()
	root.add_child(game)
	game.start_flight(2)
	game.muted=true
	game.command("operator")
	game.view=4
	var s=game.s
	s.straighten(4.)
	s.tug.y=20.
	for i in 4: s.carts[i].y=20.
	s.started=true
	s.notice=0.
	game.set_process(false)
	game.world.sync(s,0.)
	game.update_camera(0.)
	for f in 4: await process_frame
	await shot("bend-straight")
	var warned=false
	for f in 250:
		s.update(1./30,-.38,.7)
		game.world.sync(s,1./30)
		game.update_camera(1./30)
		game.hud.queue_redraw()
		var bend=0.
		for i in 3: bend=maxf(bend,absf(angle_difference(s.angles[i],s.angles[i+1])))
		if not warned and bend>deg_to_rad(21.) and not s.contact:
			warned=preload("res://bend.gd").condition(s).level==2
			await shot("bend-warning")
		if s.contact: break
		await process_frame
	await shot("bend-stop")
	var stopped=s.contact and s.collisions==1 and s.speed==0.
	game.command("recover")
	var reset=s.can_assist() and not s.contact
	print("Bend warning ",warned," stop ",stopped," reset ",reset)
	game.queue_free()
	await process_frame
	quit(0 if warned and stopped and reset else 1)
