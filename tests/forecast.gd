extends SceneTree
var game
var errors=0
func _initialize(): call_deferred("run")
func check(ok,label):
	print("PASS " if ok else "FAIL ",label)
	if not ok: errors+=1
func shot(name):
	game.hud.queue_redraw()
	for i in 3: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://evidence/forecast-"+name+".png")
func run():
	game=load("res://ramp.tscn").instantiate()
	root.add_child(game)
	game.muted=true
	game.start_flight(1)
	game.command("operator")
	game.set_process(false)
	var s=game.s
	s.started=true
	s.notice=0.
	s.straighten(3.63)
	s.speed=2.
	game._process(.01)
	check(game.aim.in_range and game.aim.caption().contains("BRAKE NOW"),"Call for braking before target")
	game.update_camera(0.)
	await shot("now")
	s.speed=0.
	s.straighten(4.)
	s.angles[0]=.08
	s.carts[0]=s.tug-Vector2.RIGHT*1.48-Vector2.from_angle(.08)*2.52
	for i in range(1,4): s.carts[i]=s.carts[i-1]-Vector2.RIGHT*4.
	game._process(.02)
	check(game.aim.visible and not game.aim.in_range and game.aim.caption().contains("YAW"),"Dolly angle blocks alignment")
	await shot("off")
	s.straighten(4.)
	game._process(.02)
	check(not game.aim.visible and s.plan()[1]!="drive","Gauge clears on dock")
	for hz in [30.,59.,60.,120.,144.]:
		s.straighten(2.45)
		s.speed=4.5
		s.auto_brake=true
		var dt=1./hz
		game._process(dt)
		var predicted=game.aim.predicted
		for i in ceili(1.3*hz):
			if s.speed==0: break
			game._process(dt)
		check(s.carts[0].distance_to(predicted)<.001,"Game loop brakes at predicted point "+str(hz))
	game.queue_free()
	await process_frame
	print("Aim UI errors ",errors)
	quit(1 if errors else 0)
