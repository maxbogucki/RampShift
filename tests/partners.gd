extends SceneTree
var game
var failures=0
func _initialize(): call_deferred("run")
func check(ok,label):
	print("PASS " if ok else "FAIL ",label)
	if not ok: failures+=1
func send(code,down):
	var e=InputEventKey.new()
	e.physical_keycode=code
	e.keycode=code
	e.pressed=down
	Input.parse_input_event(e)
	await process_frame
func key(code):
	await send(code,true)
	await send(code,false)
func capture(label):
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://evidence/"+label+".png")
func run():
	game=load("res://ramp.tscn").instantiate()
	root.add_child(game)
	game.muted=true
	for i in 5: await process_frame
	await capture("crew-opening")
	await key(KEY_G)
	for i in 650:
		await process_frame
		if game.crew.driving(game.s): break
	check(game.s.operator and game.crew.mode==1 and game.crew.driving(game.s),"Crew runs loader for driver")
	await capture("crew-driver")
	await key(KEY_G)
	for i in 24: await process_frame
	check(game.s.speed>0,"Computer takes control")
	check(not game.hud.buttons.has("brake") and not game.hud.buttons.has("w") and not game.hud.buttons.has("creep"),"AI driver owns all vehicle controls")
	await capture("crew-transit")
	await key(KEY_E)
	check(game.s.speed>0,"Action does not stop computer driver")
	for i in 180:
		await process_frame
		if not game.crew.driving(game.s) and game.s.parked(): break
	check(game.s.aligned(0,0.) and game.s.parked(),"Crew drives to first plate")
	await capture("crew-loader")
	check(game.hud.buttons.has("lift") and game.hud.buttons.has("bridge") and not game.hud.buttons.has("w"),"Loader controls replace steering")
	root.size=Vector2i(390,844)
	for f in 5: await process_frame
	await capture("crew-touch")
	if game.hud.buttons.has("lift"):
		var pad=game.hud.buttons.lift
		var touch=InputEventScreenTouch.new()
		touch.position=pad.get_center()
		touch.index=5
		touch.pressed=true
		game.hud._input(touch)
		for f in 7: await process_frame
		touch.pressed=false
		game.hud._input(touch)
		var before=game.s.lift
		for f in 4: await process_frame
		check(game.s.busy=="lift" and game.s.paused_actuator and before==game.s.lift,"Dedicated lift pauses on release")
		touch.pressed=true
		game.hud._input(touch)
		for f in 170:
			await process_frame
			if game.s.busy=="": break
		touch.pressed=false
		game.hud._input(touch)
		check(game.s.busy=="" and game.s.lift==game.s.HIGH,"Dedicated lift resumes")
	root.size=Vector2i(932,430)
	await key(KEY_G)
	game.start_flight(1)
	for i in 5: await process_frame
	var x=game.s.tug.x
	await send(KEY_W,true)
	for i in 8: await process_frame
	check(game.s.tug.x==x and not game.crew.signed_off,"Driver waits for clearance")
	await capture("crew-wait")
	await key(KEY_E)
	for i in 10: await process_frame
	check(game.s.tug.x>x and game.crew.signed_off,"Second player clears driver")
	await send(KEY_W,false)
	await capture("crew-driving")
	await key(KEY_G)
	check(game.crew.mode==0,"Solo restored")
	game.start_flight(0)
	game.hud.clean=true
	game.hud.queue_redraw()
	game.set_process(false)
	game.camera.look_at_from_position(Vector3(-5,1.6,10),Vector3(-2.57,1.04,7.82))
	for i in 3: await process_frame
	await capture("marshaller")
	game.queue_free()
	await process_frame
	print("Partner failures ",failures)
	quit(1 if failures else 0)
