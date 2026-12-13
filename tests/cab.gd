extends SceneTree
var game
var errors=0
func _initialize(): call_deferred("run")
func check(ok,label):
	print("PASS " if ok else "FAIL ",label)
	if not ok: errors+=1
func shot(label):
	game.update_camera(.45)
	game.update_camera(.45)
	for i in 5: await process_frame
	await RenderingServer.frame_post_draw
	var img=root.get_texture().get_image()
	img.save_png("res://evidence/cab-"+label+".png")
	if label=="reverse":
		# Sample the projected center of each lit segment. The two
		# monitor sizes and the glove pose must leave the bar visible.
		var lit=0
		var panel=game.world.instruments.speed.get_parent()
		for i in 9:
			var z=(.056+(i+.4)/20.-.5)*.321
			var tick=panel.to_global(Vector3(-.025,.0585,z))
			var screen=game.camera.unproject_position(tick)
			var uv=screen/root.get_visible_rect().size
			var pos=Vector2i(uv*Vector2(img.get_size()))
			if i==0: print("First segment ",pos," in ",img.get_size())
			if not Rect2i(Vector2i.ZERO,img.get_size()).has_point(pos): continue
			var c=img.get_pixelv(pos)
			if c.g>.55 and c.g>c.r*1.5: lit+=1
		print("Illuminated speed segments ",lit)
		check(lit>=8,"Speed bar visible on gauge face")
func run():
	game=load("res://ramp.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	game.hud.clean=true
	game.muted=true
	game.view=1
	var s=game.s
	var panel=game.world.instruments
	await shot("park")
	check(panel.speed.text=="P   00.0" and panel.distance.text=="PARKED","Park indication")
	s.speed_limit=9.
	panel.sync(s,false,null)
	check(panel.limit.text.contains("T14"),"Empty train clears loaded limit")
	s.job=3
	s.places=["cart","cart","cart","rack","rack","rack"]
	s.straighten(-16.)
	s.started=true
	s.operator=true
	s.speed_limit=9.
	s.speed=-3.5
	game._process(.01)
	await shot("reverse")
	check(panel.callout.text.begins_with("D1") and panel.distance.text.begins_with("-") and panel.speed.text.begins_with("R") and panel.speed.modulate==Color(panel.RED),"Reverse with cargo over limit")
	s.straighten(s.DEPOT+4.37)
	s.speed=-2.
	game._process(.01)
	await shot("brake")
	check(panel.distance.modulate==Color("c6ff53"),"Brake cue has distinct color")
	check(panel.speed.modulate==Color(game.world.TEAL),"Below loaded limit")
	check(game.aim.in_range and panel.distance.text=="BRAKE" and panel.limit.text.contains("09"),"Loaded stop hint")
	game.aim.in_range=false
	game.aim.predicted.y=game.aim.goal.y+.11
	panel.sync(s,false,game.aim)
	check(panel.distance.text=="ALIGN" and "SIDE" in game.aim.caption(),"Same lateral warning on both displays")
	game.aim.obstruction=true
	panel.sync(s,false,game.aim)
	check(panel.distance.text=="STOP","Obstruction overrides gap")
	s.steering=-.4
	s.speed=0.
	s.straighten(s.DEPOT+4.)
	game._process(.01)
	await shot("docked")
	check(panel.distance.text=="PARKED" and not panel.callout.text.begins_with("D1"),"Clear hint after docking")
	game.queue_free()
	await process_frame
	print("Cab errors ",errors)
	quit(1 if errors else 0)
