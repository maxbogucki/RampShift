extends SceneTree
var issues=0
var g
func _initialize(): call_deferred("run")
func check(ok,title):
	print("PASS " if ok else "FAIL ",title)
	if not ok: issues+=1
func shot(name):
	for i in 3:
		g.hud.queue_redraw()
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://evidence/incoming-"+name+".png")
	for key in g.hud.buttons:
		for other in g.hud.buttons:
			if key<other and g.hud.buttons[key].intersects(g.hud.buttons[other]): check(false,key+" overlaps "+other)
func run():
	g=load("res://ramp.tscn").instantiate()
	root.add_child(g)
	g.muted=true
	g.set_process(false)
	g.command("custom")
	g.command("next")
	g.command("next")
	g.command("left")
	g.dispatch.weather=3
	g.dispatch.aircraft=0
	await shot("plan")
	g.command("action")
	g._process(.03)
	var s=g.s
	var a=s.incoming
	check(a and g.school.approach.markers.visible and not s.started,"New job begins in the rain")
	await shot("start")
	var h=g.hud
	var tractor=s.tug
	h.holds[1]="w"
	for i in 550: g._process(.02)
	check(s.collisions==1 and s.penalties==30,"Missed turn stops")
	await shot("contact")
	g.command("action")
	check(h.holds.is_empty(),"Reset releases throttle")
	g._process(.02)
	var original=s.elapsed
	g.command("guide")
	g._process(.1)
	check(s.elapsed==original and h.guide,"Guide pauses approach")
	g.command("guide")
	g.command("camera")
	h.holds[1]="w"
	for i in 1000:
		h.holds[1]="w"
		if a.yaw<-.054: h.holds[2]="a"
		else: h.holds.erase(2)
		if a.rear.y<=a.STOP+.49: h.holds[3]="brake"
		g._process(1./60.)
		if i==203:
			await shot("cab")
			g.command("camera")
			root.size=Vector2i(390,844)
		if a.ready() or a.failed!="": break
	check(a.ready() and s.tug==tractor,"Manual turn reaches handoff")
	check(g.world.tracks.node.visible and g.world.tracks.strips.visible_instance_count>40,"Loaded bogies leave paired tracks")
	await shot("handoff")
	g.command("action")
	for i in 120: g._process(1./60.)
	check(not s.incoming and not s.loader_driving and not g.school.approach.markers.visible and s.plan()[1]=="dock" and s.tug==tractor and h.holds.is_empty(),"No stale input or markers at dock")
	root.size=Vector2i(932,430)
	await shot("dock")
	for j in 110:
		if s.finished: break
		g.command("action")
		for f in 700:
			g._process(.12)
			if s.busy=="" and not s.assisted: break
	check(s.finished and s.valid_load() and s.penalties==30 and s.elapsed<s.LIMIT and g.career.records.is_empty(),"Complete the custom shift")
	await shot("result")
	g.command("replay")
	var replay=g.replay
	check(replay.active,"Replay available")
	if not replay.active: quit(1); return
	var tire=g.world.loader_wheels[0]
	var rotation=tire.basis
	replay.seek(g,original+3.)
	check(rotation.is_equal_approx(tire.basis),"Seek does not apply a whole drive of wheel rotation")
	check(replay.playback.loader_driving and absf(replay.playback.loader_yaw)>.2,"Playback includes steering")
	await shot("replay")
	g.command("cancel")
	g._process(.15)
	g.start_flight(-2)
	check(g.s.incoming and not g.s.started and g.s.penalties==0,"Rebuild approach on replaying job")
	g.command("action")
	g._process(.14)
	var location=g.s.loader
	g.command("precision")
	check(g.s.precision and g.s.operator and g.s.loader==location and g.s.assisted,"Choose manual dock without interrupting the turn")
	await shot("manual")
	g.command("board")
	g.command("action")
	await shot("leave")
	check(h.confirm,"Switching jobs asks first")
	g.command("cancel")
	g.start_flight(0)
	check(not g.s.incoming and not g.school.approach.markers.visible,"Standard flight clears markers")
	g.queue_free()
	await process_frame
	print("Arrival integration errors ",issues)
	quit(1 if issues else 0)
