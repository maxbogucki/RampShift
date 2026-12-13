extends SceneTree
var failures=0
var g
var f
var r
var snapshots={}
func check(ok,label):
	print("PASS " if ok else "FAIL ",label)
	if not ok: failures+=1
func _initialize(): call_deferred("run")
func shot(label):
	if DisplayServer.get_name()=="headless": return
	for i in 4:
		g.hud.queue_redraw()
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://evidence/relay-"+label+".png")
	for a in g.hud.buttons:
		for b in g.hud.buttons:
			if a<b and g.hud.buttons[a].intersects(g.hud.buttons[b]): check(false,a+" overlaps "+b)

func cargo():
	for frame in 800:
		var gas=0.
		var lift=0.
		var brake=false
		if not f.release:
			var gap=preload("res://lane.gd").stopping_point(g.s)-4.
			if f.phase==f.SPOT and not f.parked:
				if absf(gap)<.08: brake=true
				else: gas=-signf(gap)
			var delta=f.forecast(g.s)
			if absf(delta)<.06 and (not f.level or f.phase!=f.SPOT): brake=true
			elif f.rollers(): gas=-signf(delta)
			elif not f.level or f.phase!=f.SPOT: lift=-signf(delta)
		f.step(g,1./60.,gas,lift,brake)
		if f.phase==f.DONE: break

func run():
	g=load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	root.add_child(g)
	g.set_process(false)
	g.muted=true
	f=g.freight
	r=f.relay
	var prefix="user://relay-"+str(OS.get_process_id())+"-"+str(Time.get_ticks_usec())
	snapshots={prefix+"-career":'{"AX 763":[3,1268,232]}',prefix+"-slot":'[1,7,32000,0,0,1,0,0]'}
	for key in snapshots:
		var file=FileAccess.open(key,FileAccess.WRITE)
		file.store_string(snapshots[key])
		file.close()
	g.career.open(prefix+"-career")
	g.checkpoint.open(prefix+"-slot",g.career.unlocked())
	await shot("opening")
	var shoulder=InputEventJoypadButton.new()
	shoulder.button_index=JOY_BUTTON_LEFT_SHOULDER
	shoulder.pressed=true
	g.hud._input(shoulder)
	check(f.active and r.requested and not g.rush.active,"Relay selector")
	await shot("cargo")
	for j in 3:
		f.job=j
		g.command("reset")
		var s=g.s
		cargo()
		check(r.on and s==g.s and s.places[0]=="cart" and s.locks[0] and f.splits.size()==4,"Continuous handoff")
		if not r.on: break
		var start=s.elapsed
		g.hud.holds[1]="w"
		g._process(.12)
		check(s.elapsed==start and s.speed==0,"Held throttle cannot launch the next leg")
		g.hud.holds.clear()
		var base=f.score(s)
		g._process(.1)
		if j==0:
			var economy=g.economy
			g.command("graphics")
			g.command("audio")
			check(g.economy!=economy and not g.muted,"Relay graphics and audio are reachable")
			g.command("audio")
			g.command("graphics")
			r.advance(g,f,0.,1.,0.,false,false)
			check(is_finite(r.stress) and not r.bruised and s.elapsed==start,"Zero length update is inert")
			await shot("grid")
			g.command("camera")
			await shot("cab")
			g.command("camera")
			g.command("menu")
			g._process(.12)
			check(g.hud.interrupted and s.elapsed==start,"Manual relay pause freezes clock")
			g.command("continue_shift")
			g._process(.04)
		if j==1 and DisplayServer.get_name()!="headless":
			root.size=Vector2i(390,844)
			await shot("phone")
			var bottom=g.hud.size.y
			check(r.guide_rect(g.hud).end.y<=bottom-267.,"Portrait gauge clears steering and boost")
		g.hud.holds[1]="w"
		for frame in 140:
			g._process(1./30.)
			if r.stopped(): break
		check(r.reason!="" and s.speed==0 and s.locks[0],"Straight throttle fails safely")
		if j==0: await shot("miss")
		for hz in [30,60,120]:
			for pace in 3:
				var fast=pace!=0
				g.command("recover")
				check(g.s==s and s.elapsed==start and f.score(s)==base and not s.contact and s.locks[0],"Leg checkpoint")
				var capture=hz==30 and not fast
				var seen=[]
				for i in range(26*hz):
					var gas=0.
					var side=0.
					var brake=false
					var boost=false
					if not r.release:
						if r.leg==r.TRUCK:
							var delta=atan2(r.lookahead(s),3.5)-s.heading
							side=signf(delta) if absf(delta)>.047 else 0.
							var gap=36.-preload("res://lane.gd").stopping_point(s)
							brake=absf(gap)<.22
							gas=signf(gap)
							boost=fast and s.tug.x<29. and (pace==1 or s.tug.x>19.)
						elif r.leg==r.FEED:
							var gap=f.forecast(s)
							gas=-signf(gap)
							brake=absf(gap)<.06
					if capture:
						g.hud.holds.clear()
						if gas!=0: g.hud.holds[1]="w" if gas>0 else "s"
						if side!=0: g.hud.holds[2]="d" if side>0 else "a"
						if brake: g.hud.holds[3]="brake"
						if boost: g.hud.holds[4]="creep"
						g._process(1./hz)
						var key="gate" if s.tug.x<20 else "bend" if s.tug.x<29 else "dock" if r.leg==r.TRUCK else "feed" if r.leg==r.FEED and f.travel>1.5 else ""
						if key=="gate" and j==1 and s.tug.x>11 and not seen.has(key):
							var p=g.camera.unproject_position(Vector3(17,.9,16.8))
							var pixel=root.get_final_transform()*p
							print("Gate logical ",p," pixel ",pixel," viewport ",root.size)
							check(pixel.x>39 and pixel.x<351,"Portrait gate stays in view")
						if key!="" and s.tug.x>11 and not seen.has(key):
							seen.append(key)
							await shot(str(j)+"-"+key)
					else: r.advance(g,f,1./hz,gas,side,brake,boost)
					if r.stopped(): break
				print("job ",j," hz ",hz," pace ",pace," leg ",r.leg," ",s.tug," ",s.carts[0]," time ",r.score(s,f)," ",r.reason," hits ",f.penalty," dock ",r.perfect_dock)
				check(r.leg==r.SIGNED and s.places[0]=="dispatch" and s.locks[0] and s.pose(0).z==22.,"Pallet delivered")
				if pace==2: check(not r.bruised and r.score(s,f)<=r.GOLD[f.job],"Boost on the straight earns clean gold")
				if capture: await shot(str(j)+"-receipt")
		if failures: break
		if j==1: root.size=Vector2i(768,432)
	g.command("bridge")
	check(not r.on and not g.s.started and g.s.places[0]=="bridge" and r.requested,"Full retry clears the receiving platform")
	g.command("recover")
	check(not r.on and not g.s.started and g.s.elapsed==0.,"R during Sprint restarts Sprint")
	cargo()
	check(r.on and r.waiting,"Full retry chains a second time")
	g._process(.05)
	g.hud.holds[1]="w"
	g._process(.1)
	var old=g.s
	g.hud._input(shoulder)
	check(r.on and g.s==old and g.s.speed>0,"Shoulder cannot discard a live drive")
	g.command("board")
	check(not r.on and not g.school.active and not g.s.started,"Career restored")
	g.command("board")
	g.command("freight")
	cargo()
	check(f.phase==f.DONE and not r.on,"Standalone Sprint still ends on the dolly")
	g.command("bridge")
	check(r.on and r.waiting and g.s.locks[0],"Opt in after banking a Sprint")
	g.command("board")
	check(g.hud.board and g.resume_selected() and g.career.stars()==3,"Saved board and roster restored")
	g.command("action")
	check(g.s.job==4 and g.s.flight==1,"Career checkpoint resumes")
	for key in snapshots:
		check(FileAccess.get_file_as_string(key)==snapshots[key],"Save unchanged on disk")
		DirAccess.remove_absolute(ProjectSettings.globalize_path(key))
	g.queue_free()
	await process_frame
	print("Relay errors ",failures)
	quit(1 if failures else 0)
