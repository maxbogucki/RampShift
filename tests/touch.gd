extends SceneTree
var game
var errors=0
func _initialize(): call_deferred("run")
func check(ok,desc):
	print("PASS " if ok else "FAIL ",desc)
	if not ok: errors+=1
func touch(k,id,down):
	var ev=InputEventScreenTouch.new()
	ev.index=id
	ev.position=root.get_final_transform()*game.hud.buttons[k].get_center()
	ev.pressed=down
	Input.parse_input_event(ev)
	await process_frame
func tap(k):
	await touch(k,0,true)
	var ev=InputEventScreenTouch.new()
	ev.index=0
	ev.position=Vector2.ZERO
	ev.pressed=false
	Input.parse_input_event(ev)
	await process_frame
	await process_frame
func run():
	game=load("res://ramp.tscn").instantiate()
	root.add_child(game)
	for j in 12: await process_frame
	await tap("action")
	check(not game.s.locks[0] and game.s.busy=="","Tap performs exactly one action")
	await tap("menu")
	check(game.hud.buttons.has("lift"),"Touch can access loader controls")
	await tap("guide")
	var clock=game.s.elapsed
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://evidence/guide.png")
	game.command("action")
	game.command("recover")
	for i in 5: await process_frame
	check(game.hud.guide and game.s.elapsed==clock and game.s.busy=="" and game.s.penalties==0,"Guide pauses time and blocks gameplay")
	await tap("cancel")
	check(not game.hud.guide and game.s.elapsed>clock,"Resume from guide")
	await tap("menu")
	await touch("w",1,true)
	await touch("a",2,true)
	for i in 6: await process_frame
	check(game.s.heading<0 and game.s.speed>0,"Multi-touch drives and steers")
	await touch("a",2,false)
	await touch("w",1,false)
	await tap("recover")
	check(game.s.tug.y==12 and game.s.heading==0 and game.s.speed==0,"Recovery from menu restores lane")
	await tap("bridge")
	check(game.s.busy=="bridge","Bridge responds to touch")
	await tap("reset")
	await tap("yes")
	check(game.s.bridge==game.s.HIGH and not game.s.started,"Restart during motion")
	await tap("menu")
	await tap("sun")
	check(game.world.day,"Time of day")
	await tap("clean")
	check(game.hud.clean,"Hide UI")
	var tap_event=InputEventScreenTouch.new()
	tap_event.index=3
	tap_event.position=Vector2(600,300)
	tap_event.pressed=true
	Input.parse_input_event(tap_event)
	await process_frame
	tap_event.pressed=false
	Input.parse_input_event(tap_event)
	await process_frame
	check(not game.hud.clean,"Tap to restore UI")
	await RenderingServer.frame_post_draw
	check(game.hud.buttons.has("operator"),"Operator button after redraw")
	await tap("operator")
	await touch("action",4,true)
	for i in 8: await process_frame
	await touch("action",4,false)
	await process_frame
	var position=game.s.loader.y
	check(position<1 and position>0 and game.s.paused_actuator,"Touch hold moves loader, release pauses")
	for i in 5: await process_frame
	check(game.s.loader.y==position,"Paused actuator holds its position")
	await touch("action",4,true)
	for i in 70: await process_frame
	await touch("action",4,false)
	check(game.s.loader.y==0,"Touch resumes docking to completion")
	game.muted=true
	for i in 10: await process_frame
	game.queue_free()
	await process_frame
	quit(1 if errors else 0)
