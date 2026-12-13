extends SceneTree
var game
var errors=0
func _initialize(): call_deferred("run")
func check(ok,msg):
	print("PASS " if ok else "FAIL ",msg)
	if not ok: errors+=1
func press(code,joy=false):
	var ev=InputEventJoypadButton.new() if joy else InputEventKey.new()
	if joy: ev.button_index=code
	else: ev.keycode=code
	for down in [true,false]:
		ev.pressed=down
		Input.parse_input_event(ev)
		await process_frame
func shot(name):
	for i in 3:
		game.hud.queue_redraw()
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://evidence/replay-"+name+".png")
	var buttons=game.hud.buttons
	for k in buttons:
		if not Rect2(Vector2.ZERO,game.hud.size).encloses(buttons[k]): check(false,"Offscreen "+k)
		for other in buttons:
			if k<other and buttons[k].intersects(buttons[other]): check(false,k+" overlaps "+other)
func inspect_rail(tape,clock):
	var h=game.hud
	if not h.buttons.has("scrub"):
		check(false,"Timeline available")
		return
	var rail=h.buttons.scrub
	var start=rail.position+Vector2(12,33)
	var orbit=game.orbit
	tape.paused=false
	var finger=InputEventScreenTouch.new()
	finger.index=3
	finger.pressed=true
	finger.position=rail.get_center()
	h._input(finger)
	game._process(.1)
	check(tape.paused and absf(tape.playhead-clock*.5)<.001,"Tap pauses at exact midpoint")
	var other=InputEventScreenTouch.new()
	other.index=4
	other.pressed=true
	other.position=start
	h._input(other)
	check(absf(tape.playhead-clock*.5)<.001,"Second finger cannot steal playhead")
	var drag=InputEventScreenDrag.new()
	drag.index=3
	drag.position=start+Vector2(790,-82)
	drag.relative=Vector2(420,-82)
	h._input(drag)
	check(tape.playhead==clock and game.orbit==orbit,"Drag clamps without turning camera")
	drag.position=start+Vector2(169,0)
	h._input(drag)
	finger.pressed=false
	finger.position=drag.position
	h._input(finger)
	drag.position=start
	h._input(drag)
	check(absf(tape.playhead-clock*.25)<.001 and not h.holds.has(3),"Release freezes at quarter")
	var click=InputEventMouseButton.new()
	click.button_index=MOUSE_BUTTON_LEFT
	click.position=start
	click.pressed=true
	h._input(click)
	check(tape.playhead==0.,"Mouse seeks to first frame")
	var hover=InputEventMouseMotion.new()
	hover.button_mask=0
	hover.position=rail.get_center()
	h._input(hover)
	check(tape.playhead==0. and not h.holds.has(-1),"Mouse returning without button ends timeline drag")
	h._input(click)
	h._notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	check(h.holds.is_empty(),"Focus loss drops rail capture")

func run():
	game=load("res://ramp.tscn").instantiate()
	root.add_child(game)
	game.muted=true
	game.set_process(false)
	var s=game.s
	var tape=game.replay
	game._process(.01)
	game.command("replay")
	check(not tape.active,"No playback during job")
	for step in 105:
		if s.finished: break
		if step==8:
			var count=tape.frames.size()
			game.command("training")
			game.command("drill4")
			game.command("action")
			game._process(.16)
			game.command("cancel")
			check(game.s==s and count==tape.frames.size(),"Practice is excluded")
		game.command("action")
		for frame in 160:
			game._process(.16)
			if s.busy=="" and not s.assisted: break
	for i in 5: game._process(.16)
	check(s.finished and tape.available(game),"Completed flight has replay")
	if not tape.available(game):
		quit(1)
		return
	var records=game.career.records.duplicate(true)
	var score=s.score()
	var clock=s.elapsed
	var result=s.places.duplicate()
	await shot("results")
	await press(KEY_Y)
	check(tape.active and tape.playback!=s and tape.playhead==0.,"Y starts separate replay")
	game._process(.12)
	var time=tape.playhead
	await press(KEY_E)
	game._process(.18)
	check(time>0. and tape.playhead==time and tape.paused,"Pause holds exact time")
	await press(KEY_RIGHT)
	check(absf(tape.playhead-time-10.)<.001,"Seek forward")
	await press(KEY_LEFT)
	await press(KEY_UP)
	check(absf(time-tape.playhead)<.001 and tape.rate==1,"Seek back and change speed")
	await press(KEY_M)
	check(tape.marks.size()==6 and tape.playback.moving==0,"First physical handoff")
	await press(KEY_M)
	check(tape.playback.moving==1 and tape.paused,"Next pallet keeps pause")
	for key in ["recover","reset","board","training","custom","crew","operator","walk","guide"]: game.command(key)
	check(tape.active and game.s==s and not game.hud.board and not game.hud.confirm and not game.hud.manifest,"Playback excludes other commands")
	var moves={}
	var leg=false
	var mismatch=0
	for row in tape.frames:
		var p=tape.sample(row.elapsed)
		if p.tug!=row.tug or p.places!=row.places or p.locks!=row.locks or p.job!=row.job: mismatch+=1
		if p.busy=="rollers" and p.progress>.49 and p.progress<.7:
			if not moves.has(p.moving):
				moves[p.moving]=true
				tape.seek(game,row.elapsed)
				var pos=p.pose(p.moving)
				if game.world.units[p.moving].position.distance_to(Vector3(pos.x,pos.y,pos.z))>.001: mismatch+=1
				if p.moving==0: await shot("pallet")
		if not leg and p.speed<-2.:
			leg=true
			tape.seek(game,row.elapsed)
			await press(KEY_C)
			await shot("driver")
	check(mismatch==0 and moves.size()==6 and leg,"Reconstructed all units and reverse leg")
	var midway=-1.
	for row in tape.frames:
		if row.moving==4 and row.destination=="cart":
			midway=row.elapsed
			break
	tape.seek(game,clock)
	var board=game.world.warehouse
	check(board.last==[3,3,3],"Warehouse cleared at dispatch")
	tape.seek(game,midway)
	check(midway>0 and board.last==[3,2,0] and board.labels[1].text.contains(s.IDS[4]) and board.labels[1].text.contains("ROLLING"),"Backward seek shows live second exchange")
	tape.seek(game,clock-1.)
	root.size=Vector2i(390,844)
	await shot("phone")
	inspect_rail(tape,clock)
	tape.seek(game,clock-1.)
	await press(KEY_H)
	await shot("hidden")
	check(game.hud.buttons.is_empty(),"Clean playback")
	await press(KEY_H)
	await press(KEY_E)
	for i in 10: game._process(.16)
	check(tape.paused and tape.playhead==clock,"Stops on final frame")
	await press(KEY_ESCAPE)
	check(not tape.active and game.s==s and game.view==0 and score==s.score() and s.elapsed==clock and s.places==result and game.career.records==records,"Restore results and untouched records")
	await shot("phone-results")
	await press(JOY_BUTTON_X,true)
	await press(JOY_BUTTON_DPAD_RIGHT,true)
	check(tape.active and tape.playhead==10.,"Controller results and seek")
	await press(JOY_BUTTON_B,true)
	await press(KEY_E)
	check(game.s!=s and not tape.active and tape.frames.is_empty(),"Next flight drops playback data")
	var probe=game.Shift.new()
	for i in 5100:
		probe.elapsed=i*.26
		tape.capture(probe)
	check(tape.frames.size()<=tape.MAX_FRAMES and tape.frames[0].elapsed==0. and tape.interval>.125,"Bounded long-session history")
	game.queue_free()
	await process_frame
	print("Replay issues ",errors)
	quit(1 if errors else 0)
