extends SceneTree
var failures=0
func check(ok,label):
	print("PASS " if ok else "FAIL ",label)
	if not ok: failures+=1
func _initialize(): call_deferred("run")
func run():
	var g=load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	root.add_child(g)
	g.set_process(false)
	g.muted=true
	check(g.school.course.on,"Opening puts player behind the wheel")
	if not g.school.course.on:
		g.queue_free()
		await process_frame
		quit(1)
		return
	g.command("action")
	g._process(.1)
	check(not g.s.started and g.s.elapsed==0.,"E alone cannot advance the run")
	var r=g.rush
	await shot(g,"start")
	g.hud.holds[2]="w"
	g.hud.holds[3]="creep"
	for i in 34: g._process(.1)
	check(g.s.speed>4.5 and r.fuel<2.4,"Held boost carries the loaded train above cruise")
	g.command("recover")
	check(g.hud.holds.is_empty() and not g.s.started,"Retry clears throttle")
	for i in 520: r.advance(g,1./60.,1.,0.,false,false)
	check(r.reason!="" and not r.won,"Straight throttle fails")
	await shot(g,"miss")
	for n in 3:
		g.command("recover" if n==0 else "route")
		check(r.route==n and not g.s.started,"Fresh course")
		for hz in [30,60,120]:
			g.command("recover")
			var s=g.s
			for i in range(hz*24):
				var err=atan2(r.path(s.tug.x+4.5)-s.tug.y,4.5)-s.heading
				var steer=signf(-err) if absf(err)>.055 else 0.
				var braking=preload("res://lane.gd").stopping_point(s)>35.75
				r.advance(g,1./hz,1.,steer,braking,s.tug.x<26)
				if hz==60 and i==hz*6: await shot(g,"route"+str(n))
				if r.done(): break
			print(n," ",hz," ",s.elapsed," ",s.tug," ",s.heading," ",r.reason," ",r.splits)
			check(r.won and r.splits.size()==3 and r.best[n]<=r.GOLD[n],"Full train gold within target")
	g.command("action")
	check(r.won and r.route==2,"Action cannot skip a result")
	await shot(g,"result")
	root.size=Vector2i(390,844)
	g.command("recover")
	await shot(g,"phone")
	g.command("camera")
	g.command("camera")
	g.command("board")
	check(not g.school.active and not r.active and g.s.operator and not g.s.started and g.career.records.is_empty() and g.checkpoint.data.is_empty(),"Career isolated and hands on")
	await shot(g,"career")
	g.command("operator")
	check(not g.s.operator,"Guided remains available")
	g.command("rush")
	g.command("board")
	check(not g.s.operator and not g.s.started,"Return preserves guided")
	var temp="user://rush-"+str(OS.get_process_id())+"-"+str(Time.get_ticks_usec())
	var entries={temp+"-career":'{"AX 763":[3,1268,232]}',temp+"-slot":'[1,7,32000,0,0,1,0,0]'}
	for path in entries:
		var f=FileAccess.open(path,FileAccess.WRITE)
		f.store_string(entries[path])
		f.close()
	g.career.open(temp+"-career")
	g.checkpoint.open(temp+"-slot",g.career.unlocked())
	g.command("board")
	g.command("rush")
	g.hud.holds[1]="w"
	for i in 100: g._process(.1)
	g.command("board")
	check(g.hud.board and g.resume_selected() and g.career.stars()==3,"Back to saved board")
	g.command("action")
	g.command("rush")
	check(not r.active and g.s.flight==1 and g.s.job==4,"Midflight shortcut cannot replace resumed job")
	for path in entries:
		check(FileAccess.get_file_as_string(path)==entries[path],"Save unchanged on disk")
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	g.queue_free()
	await process_frame
	print("Rush errors ",failures)
	quit(1 if failures else 0)

func shot(g,label):
	if DisplayServer.get_name()=="headless": return
	g.rush.show(g.world)
	g.world.sync(g.s,0.)
	g.update_camera(0.)
	for i in 3:
		g.hud.queue_redraw()
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://evidence/rush-"+label+".png")
	for a in g.hud.buttons:
		for b in g.hud.buttons:
			if a<b and g.hud.buttons[a].intersects(g.hud.buttons[b]): check(false,a+" overlaps "+b)
