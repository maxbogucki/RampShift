extends SceneTree
var game
var failures=0
func _initialize(): call_deferred("run")
func check(ok,msg):
	print("PASS " if ok else "FAIL ",msg)
	if not ok: failures+=1
func shot(name):
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://evidence/feet-"+name+".png")
func run():
	game=load("res://ramp.tscn").instantiate()
	root.add_child(game)
	game.muted=true
	game.hud.clean=true
	game.set_process(false)
	game.camera.look_at_from_position(Vector3(3.4,.47,7.26),Vector3(1.68,.35,7.94))
	var s=game.s
	var scene=game.world
	var dt=1./60
	s.toggle_operator()
	s.action()
	var moving_on_feet=false
	var pause_ok=false
	var half=false
	for i in 130:
		var prev=s.loader
		s.update(dt)
		scene.sync(s,dt)
		if prev!=s.loader and s.support()>.001: moving_on_feet=true
		if i==45: await shot("moving")
		if s.support()>.42 and not half:
			var v=s.support()
			s.update(.1,0.,0.,false,false)
			pause_ok=s.support()==v and v<1.
			half=true
			await shot("half")
	check(pause_ok,"Releasing dock control pauses the support cylinders")
	check(s.loader==Vector2.ZERO and scene.feet.size()==4 and scene.feet.all(func(n):return absf(n.global_position.y)<.001),"All four feet reach ground")
	await shot("seated")
	s.job=6
	s.places=["store","store","store","air","air","air"]
	s.set_precision(true)
	for i in 10: s.update(dt,-1.)
	check(s.loader==Vector2.ZERO and s.support()>0 and s.support()<1,"Manual release starts before motion")
	for ticks in [0,45]:
		for i in ticks: s.update(dt,-1.)
		for i in 100:
			var prev=s.loader
			s.update(dt,1.)
			if prev!=s.loader and s.support()>.001: moving_on_feet=true
		check(s.loader==Vector2.ZERO and s.support()==1,"Forward jog seats all four feet after "+str(ticks)+" reverse ticks")
		for i in 10: s.update(dt,-1.)
	s.set_precision(false)
	var before=s.support()
	s.action()
	check(is_equal_approx(before,s.support()),"Switch to assist preserves partial retraction")
	for i in 135:
		var prev=s.loader
		s.update(dt)
		scene.sync(s,dt)
		if prev!=s.loader and s.support()>.001: moving_on_feet=true
	check(not moving_on_feet and s.loader.y==1 and s.support()==0,"No floor contact while rolling")
	check(scene.feet.all(func(n):return n.global_position.y>.18),"Stowed feet have clearance")
	game.queue_free()
	await process_frame
	print("Support errors ",failures)
	quit(1 if failures else 0)
