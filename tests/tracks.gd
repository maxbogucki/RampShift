extends SceneTree
var game
var errors=0
func _initialize(): call_deferred("run")
func check(ok,msg):
	print("PASS " if ok else "FAIL ",msg)
	if not ok: errors+=1
func shot(label):
	for i in 4: await process_frame
	await RenderingServer.frame_post_draw
	var img=root.get_texture().get_image()
	img.save_png("res://evidence/tracks-"+label+".png")
	return img
func run():
	game=load("res://ramp.tscn").instantiate()
	root.add_child(game)
	game.muted=true
	game.set_process(false)
	game.start_flight(3)
	game.hud.clean=true
	game.s.elapsed=300.
	var s=game.s
	var w=game.world
	var tracks=w.tracks
	s.job=3
	s.places=["store","store","store","cart","cart","cart"]
	s.straighten(-12.)
	s.started=true
	game.camera.look_at_from_position(Vector3(-14.,2.9,18.),Vector3(-8.,.12,12.))
	for i in 370:
		s.drive(1./60.,.87,-.29 if i>126 and i<180 else .29 if i>=180 and i<227 else 0.,false)
		s.elapsed+=1./60.
		tracks.update(s,1./60.,false)
	var total=tracks.strips.visible_instance_count
	print("Track segments ",total,"   tug ",s.tug)
	check(total>200 and total<=tracks.CAPACITY and tracks.node.visible,"Loaded wet approach leaves tracks")
	w.sync(s,.016)
	game.reflection.sync(game.camera,w,s,.6)
	# Isolate the contact strips from the clock-driven rain particles.
	w.rain.visible=false
	w.ground.set_shader_parameter("rain",0.)
	for e in w.spray.emitters: e.visible=false
	var wet=await shot("wet")
	tracks.node.visible=false
	var plain=await shot("plain")
	var changed=0
	for y in range(wet.get_height()):
		for x in range(0,wet.get_width(),2):
			if wet.get_pixel(x,y).get_luminance()+.014<plain.get_pixel(x,y).get_luminance(): changed+=1
	print("Darker pixels ",changed)
	check(changed>200,"Visible marks on the ramp")
	tracks.node.visible=true
	s.elapsed+=7.
	s.speed=0.
	tracks.update(s,.1,false)
	check(not tracks.node.visible and tracks.strips.visible_instance_count==0,"Water fills tracks")
	s.speed=-1.
	tracks.update(s,.1,false)
	s.straighten(1.)
	tracks.update(s,.1,false)
	check(not tracks.node.visible,"No teleport streak")
	s.speed=-1.
	for j in 30:
		s.drive(.016,-.9,0.,false)
		s.elapsed+=.016
		tracks.update(s,.016,false)
	check(tracks.node.visible,"Reverse lays tracks")
	tracks.update(s,.1,true)
	check(not tracks.node.visible,"Eco clears tracks")
	s.weather="Day"
	tracks.update(s,.1,false)
	check(not tracks.node.visible,"No dry trails")
	game.queue_free()
	await process_frame
	print("Track issues ",errors)
	quit(1 if errors else 0)
