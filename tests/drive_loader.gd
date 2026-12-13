extends SceneTree
var errors=0
var game
func _initialize(): call_deferred("run")
func check(ok,msg):
	print("PASS " if ok else "FAIL ",msg)
	if not ok: errors+=1
func shot(label):
	for i in 3:
		game.hud.queue_redraw()
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://evidence/approach-"+label+".png")
	var rects=game.hud.buttons
	for k in rects:
		for other in rects:
			if k<other and rects[k].intersects(rects[other]): check(false,k+" overlaps "+other)
func run():
	game=load("res://ramp.tscn").instantiate()
	root.add_child(game)
	game.muted=true
	game.set_process(false)
	game.command("action")
	game.command("action")
	game._process(.12)
	var original=game.s
	var time=original.elapsed
	var h=game.hud
	var a=game.school.approach
	game.command("training")
	game.command("previous")
	await shot("brief")
	game.command("action")
	game._process(.016)
	check(a.active and a.markers.visible and game.s.loader_driving,"Start loader exercise")
	await shot("start")
	h.holds[1]="w"
	for i in 600: game._process(1./60)
	check(a.failed!="" and game.s.collisions==1,"Missed turn stays failed")
	await shot("miss")
	game.command("action")
	game._process(.03)
	check(game.s.collisions==0 and a.failed=="" and a.rolled==0,"Retry clears input")
	var s=game.s
	var tractor=s.tug
	var shown=0
	var position_error=0.
	for i in 1000:
		h.holds[1]="w"
		if a.yaw<-.054: h.holds[2]="a"
		else: h.holds.erase(2)
		if a.rear.y<=a.STOP+.50: h.holds[3]="brake"
		game._process(1./60.)
		var front=game.world.base.to_global(Vector3(0,0,a.FRONT))
		position_error=maxf(position_error,Vector2(front.x,front.z).distance_to(a.front()))
		if a.yaw>-.72 and shown==0:
			var steering_error=0.
			for wheel in game.world.loader_wheels:
				var axle=wheel.get_parent()
				if axle.position.z<5.:
					var radius=(10./s.loader_turn+axle.position.x)*tan(axle.rotation.y-PI/2.)
					steering_error=maxf(steering_error,absf(radius-(a.REAR-axle.position.z)))
			print("Front axle convergence error ",steering_error)
			check(steering_error<.001,"Both steering axles turn about the same center")
			await shot("turn")
			game.command("camera")
			await shot("cab")
			game.command("camera")
			root.size=Vector2i(390,844)
			shown=1
		if a.yaw>-.04 and shown==1:
			await shot("align")
			shown=2
		if game.school.passed or a.failed!="": break
	print("Position error ",position_error," yaw ",a.yaw," front ",a.front()," rear ",a.rear," reason ",a.failed)
	check(position_error<.001 and s.tug==tractor and game.school.passed and game.school.completed[5],"Visible chassis matches simulation and passes")
	await shot("park")
	game._process(.7)
	game.command("action")
	check(game.s==original and time==original.elapsed and not a.markers.visible and game.world.base.rotation.y==0.,"Return to same shift and restore vehicle")
	game.queue_free()
	await process_frame
	print("Loader run errors ",errors)
	quit(1 if errors else 0)
