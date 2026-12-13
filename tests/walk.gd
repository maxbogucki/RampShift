extends SceneTree
var game
var errors=0
func _initialize(): call_deferred("run")
func check(ok,msg):
	print("PASS " if ok else "FAIL ",msg)
	if not ok: errors+=1
func press(code):
	var e=InputEventKey.new()
	e.keycode=code
	e.physical_keycode=code
	for down in [true,false]:
		e.pressed=down
		Input.parse_input_event(e)
		await process_frame
		await process_frame
func tap(k,down):
	var e=InputEventScreenTouch.new()
	e.index=1
	e.position=root.get_final_transform()*game.hud.buttons[k].get_center() if down else Vector2.ZERO
	e.pressed=down
	Input.parse_input_event(e)
	await process_frame
	await process_frame
func shot(name):
	for i in 4: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://evidence/walk-"+name+".png")
func run():
	game=load("res://ramp.tscn").instantiate()
	root.add_child(game)
	game.muted=true
	for i in 6: await process_frame
	var w=game.walk
	var s=game.s
	game.command("action")
	game.command("action")
	for i in 8: await process_frame
	await press(KEY_K)
	var state=[s.elapsed,s.progress,s.tug,s.pose(0)]
	check(w.active and s.busy=="rollers","Inspection during transfer")
	for station in w.NAMES.size():
		check(w.station==station and w.clear(s,w.position),"Valid viewpoint "+str(station))
		await shot(str(station))
		await press(KEY_C)
	await press(KEY_H)
	check(game.hud.clean,"Hide inspection UI")
	await press(KEY_H)
	var p=w.position
	await tap("w",true)
	for i in 30: await process_frame
	await tap("w",false)
	check(p.distance_to(w.position)>1.,"Walk with touch controls")
	var yaw=w.yaw
	var start=InputEventScreenTouch.new()
	start.index=2
	start.position=root.get_final_transform()*game.hud.size*.5
	start.pressed=true
	Input.parse_input_event(start)
	await process_frame
	var pan=InputEventScreenDrag.new()
	pan.index=2
	pan.position=start.position+Vector2(115,30)
	pan.relative=Vector2(115,30)
	Input.parse_input_event(pan)
	await process_frame
	start.pressed=false
	Input.parse_input_event(start)
	await process_frame
	check(absf(yaw-w.yaw)>.1,"Touch drag turns observer")
	for key in ["recover","bridge","lift","operator","crew","board","custom","reset","precision"]: game.command(key)
	check(state==[s.elapsed,s.progress,s.tug,s.pose(0)] and not s.operator and not game.hud.board,"Observer cannot change shift")
	var blocked=0
	for index in 6:
		for direction in 16:
			w.place(s,index)
			w.yaw=direction*TAU/16
			for i in 85:
				w.move(s,.18,Vector2.UP,true)
				if not w.clear(s,w.position): blocked+=1
	check(blocked==0,"96 jogs stay outside obstacles")
	root.size=Vector2i(390,844)
	await shot("portrait")
	await tap("action",true)
	await tap("action",false)
	check(not w.active and game.view==0 and s.progress>state[1],"Return to machinery by touch")
	await press(KEY_TAB)
	await tap("walk",true)
	await tap("walk",false)
	check(w.active,"Tools opens walkaround")
	await press(KEY_ESCAPE)
	check(not w.active,"Escape resumes")
	game.command("operator")
	await press(KEY_K)
	var at=s.progress
	var release=InputEventKey.new()
	release.keycode=KEY_E
	release.physical_keycode=KEY_E
	release.pressed=true
	Input.parse_input_event(release)
	for i in 4: await process_frame
	check(not w.active and s.progress==at,"Exit key cannot also resume a paused actuator")
	release.pressed=false
	Input.parse_input_event(release)
	for i in 2: await process_frame
	await press(KEY_E)
	check(s.progress>at,"Fresh press resumes the actuator")
	game.set_process(false)
	game.start_flight(0)
	s=game.s
	s.straighten(4.)
	s.loader=Vector2.ZERO
	s.speed=3.
	s.started=true
	game.command("walk")
	game.command("walk")
	game.hud.holds[0]="brake"
	game._process(.1)
	check(s.speed<2.4,"Brake held at exit still stops the tug")
	game.hud.holds.clear()
	s.speed=0.
	s.straighten(4.)
	game.command("walk")
	# Walk at known world objects from clear points. Verify distance
	# traveled and the measured stop, independent of the clear() method.
	for test in [[Vector2(4,8),0.,6.,"engine"],[Vector2(-6,18),PI/2,30.,"fence"],[Vector2(4,16),-PI/2,13.05,"tractor"],[Vector2(0,16),-PI/2,13.32,"dolly"],[Vector2(-18,17),PI,-20.,"warehouse"],[Vector2(4,5),PI,2.63,"operator step"]]:
		w.position=test[0]
		w.yaw=test[1]
		w.velocity=Vector2.ZERO
		for i in 90: w.move(s,.12,Vector2(0,1),true)
		var front=Vector2.from_angle(w.yaw)
		var q=w.position+front*.29
		var axis=q.x if absf(front.x)>.9 else q.y
		check(absf(axis-test[2])<.1,"Stop at "+test[3]+" edge "+str(axis))
	game.queue_free()
	await process_frame
	print("Walk errors ",errors)
	quit(1 if errors else 0)
