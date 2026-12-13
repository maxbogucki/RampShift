extends SceneTree
var failures=0
func check(ok,label):
	print("PASS " if ok else "FAIL ",label)
	if not ok: failures+=1
func _initialize(): call_deferred("run")

func shot(g,label):
	if label=="start":
		# A player should see the forecast moving even 1.5 m out.
		check(g.freight.has_method("needle") and g.freight.needle(-1.5,.125)>-96.,"Readable approach")
	if DisplayServer.get_name()=="headless": return
	for i in 4:
		g.hud.queue_redraw()
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://evidence/sprint-"+label+".png")
	for a in g.hud.buttons:
		for b in g.hud.buttons:
			if a<b and g.hud.buttons[a].intersects(g.hud.buttons[b]): check(false,a+" overlaps "+b)

func run():
	var g=load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	root.add_child(g)
	g.set_process(false)
	g.muted=true
	var f=g.freight
	await shot(g,"opening")
	g.command("freight")
	g.command("action")
	g._process(.1)
	check(f.active and not g.s.started and not g.rush.active,"Clock waits for real controls")
	await shot(g,"start")
	var forward=InputEventKey.new()
	forward.physical_keycode=KEY_W
	forward.keycode=KEY_Z
	forward.pressed=true
	g.hud._input(forward)
	check(f.active,"AZERTY forward stays in Sprint")
	if not f.active: g.command("freight")
	g.hud.holds[1]="w"
	g._process(.1)
	var before=g.s
	g.command("menu")
	check(f.active and g.hud.interrupted and g.s==before,"Menu pauses instead of losing a live run")
	if f.active:
		await shot(g,"pause")
		g.command("cancel")
	else: g.command("freight")
	g.command("recover")
	for j in 3:
		if j>0: g.command("route")
		check(f.job==j,"Contract selector")
		for hz in [30,60,120]:
			g.command("recover")
			var s=g.s
			var seen=[]
			for i in range(hz*26):
				g.hud.holds.clear()
				if not f.release:
					var delta=f.forecast(s)
					var ready=absf(delta)<.068
					var tug=preload("res://lane.gd").stopping_point(s)-4.
					if f.phase==f.SPOT and not f.parked:
						if absf(tug)<.079: g.hud.holds[3]="brake"
						else: g.hud.holds[1]="w" if tug<0 else "s"
					if f.rollers():
						if ready: g.hud.holds[3]="brake"
						else: g.hud.holds[1]="w" if delta<0 else "s"
					elif not (f.phase==f.SPOT and f.level):
						if ready: g.hud.holds[3]="brake"
						else: g.hud.holds[2]="d" if delta<0 else "a"
				if hz==30: g._process(1./hz)
				else: f.step(g,1./hz,g.held("w",KEY_W)-g.held("s",KEY_S),g.held("d",KEY_D)-g.held("a",KEY_A),g.held("brake",KEY_SPACE)>0)
				if hz==30 and j==0 and not seen.has(f.phase) and (not f.rollers() or s.progress>.45):
					seen.append(f.phase)
					if f.phase==f.DONE:
						for _wait in 9: g._process(.1)
					await shot(g,"stage"+str(f.phase))
				if f.phase==f.DONE: break
			check(f.splits.size()==4 and f.records[j].size()==4 and (hz==30 or f.comparison.ends_with("vs best")),"Four splits against the best run")
			print("job ",j," hz ",hz," time ",s.elapsed," penalty ",f.penalty," perfect ",f.perfect," phase ",f.phase)
			check(f.phase==f.DONE and s.places[0]=="cart" and s.locks[0] and s.aligned(0,0) and f.score(s)<=f.GOLD[j] and f.penalty==0,"Gold with clean delivery")
			if failures: break
		if failures: break
	g.command("recover")
	await recovery(g)
	g.command("recover")
	root.size=Vector2i(390,844)
	g._process(.05)
	await shot(g,"phone")
	if DisplayServer.get_name()!="headless":
		await touch(g,"w",1,true)
		await touch(g,"d",2,true)
		for i in 5: g._process(.1)
		check(g.s.speed>0 and g.s.lift>g.s.LOW,"Two fingers operate separate machines")
		await touch(g,"w",1,false)
		await touch(g,"d",2,false)
		await touch(g,"brake",3,true)
		for i in 6: g._process(.1)
		check(g.s.speed==0 and f.velocity==0,"Touch brake stops both")
		await touch(g,"brake",3,false)
		g.hud.pause_on_focus_loss=true
		g.hud._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
		var stamp=g.s.elapsed
		g._process(.1)
		check(g.hud.interrupted and stamp==g.s.elapsed,"Focus loss pauses the run")
		g.command("continue_shift")
		g.hud.pause_on_focus_loss=false
	g.command("rush")
	check(not f.active and g.rush.active,"Return to Rush")
	g.command("board")
	check(not g.school.active and not g.s.started and g.s.operator,"Career restored")
	var path="user://sprint-"+str(Time.get_ticks_usec())
	var entries={path+"-career":'{"AX 763":[3,1268,232]}',path+"-slot":'[1,7,32000,0,0,1,0,0]'}
	for key in entries:
		var file=FileAccess.open(key,FileAccess.WRITE)
		file.store_string(entries[key])
		file.close()
	g.career.open(path+"-career")
	g.checkpoint.open(path+"-slot",g.career.unlocked())
	g.command("board")
	g.command("freight")
	g.hud.holds[1]="w"
	g._process(.1)
	g.command("board")
	check(g.hud.board and g.resume_selected() and g.career.stars()==3,"Saved board restored")
	g.command("action")
	g.command("freight")
	check(not f.active and g.s.flight==1 and g.s.job==4,"Resumed flight protected")
	for key in entries:
		check(FileAccess.get_file_as_string(key)==entries[key],"Save unchanged")
		DirAccess.remove_absolute(ProjectSettings.globalize_path(key))
	g.queue_free()
	await process_frame
	print("Sprint errors ",failures)
	quit(1 if failures else 0)

func recovery(g):
	var f=g.freight
	var s=g.s
	s.straighten(4.)
	s.lift=s.bridge
	g.hud.holds[1]="brake"
	s.started=true
	g._process(.05)
	g.hud.holds[1]="w"
	for i in 45: g._process(.1)
	check(f.phase==f.RECEIVE and f.penalty==1.5 and s.pose(0).z>s.DECK.y+.3,"Hard stop is visible and charged once")
	await shot(g,"miss")
	g.hud.holds[1]="s"
	for i in 20:
		if f.forecast(s)<.06: g.hud.holds[1]="brake"
		g._process(.04)
		if f.phase==f.LOWER: break
	check(f.phase==f.LOWER and s.places[0]=="lift" and s.locks[0],"Reverse to recover without reset")
	g.hud.holds.clear()
	g._process(.1)
	g.hud.holds[1]="a"
	for i in 35: g._process(.1)
	check(f.phase==f.SEND and f.penalty==3.,"Hard touchdown earns a second penalty")
	g.command("recover")
	f.phase=f.LOWER
	g.s.straighten(4.)
	g.s.places[0]="lift"
	g.s.lift=g.s.LOW+.001
	f.velocity=-.2
	f.streak=2
	f.step(g,.016,0.,-.15,false)
	check(f.message=="SOFT LANDING" and f.streak==0 and f.perfect==0 and f.penalty==0.,"Soft touchdown acknowledged without extra points")

func touch(g,k,id,down):
	var e=InputEventScreenTouch.new()
	e.index=id
	e.position=root.get_final_transform()*g.hud.buttons[k].get_center()
	e.pressed=down
	Input.parse_input_event(e)
	for i in 2: await process_frame
