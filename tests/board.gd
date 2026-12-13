extends SceneTree
var game
var failures=0
func _initialize(): call_deferred("run")
func check(value,label):
	print("PASS " if value else "FAIL ",label)
	if not value: failures+=1
func capture(label):
	for i in 5: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://evidence/"+label+".png")
func tap(key):
	var ev=InputEventScreenTouch.new()
	ev.index=1
	ev.position=root.get_final_transform()*game.hud.buttons[key].get_center()
	ev.pressed=true
	Input.parse_input_event(ev)
	await process_frame
	ev.pressed=false
	Input.parse_input_event(ev)
	for i in 2: await process_frame
func run():
	game=load("res://ramp.tscn").instantiate()
	root.add_child(game)
	game.muted=true
	for i in 4: await process_frame
	await tap("board")
	await capture("board")
	await tap("flight3")
	game.command("action")
	check(game.hud.board and game.s.flight==0,"Uncleared flight locked")
	await tap("flight0")
	await tap("action")
	check(not game.hud.board and game.s.flight==0,"Start first flight")
	game.command("action")
	game.command("action")
	game.command("board")
	for n in 2: await process_frame
	var t=game.s.progress
	await capture("board-pause")
	check(game.s.progress==t,"Board pauses machinery")
	await tap("action")
	check(game.hud.confirm,"Changing a live flight asks first")
	await tap("cancel")
	check(game.s.started,"Cancel keeps shift")
	for spec in game.Career.FLIGHTS: game.career.records[spec.id]=[3,1180,216]
	game.command("board")
	for n in 2: await process_frame
	await tap("flight5")
	await capture("board-complete")
	await tap("action")
	await tap("yes")
	check(game.s.flight==5 and game.world.rain.visible and game.s.loader.y==1.,"Storm starts undocked")
	for i in [5,4,3,2,1]:
		if i!=5:
			await tap("board")
			await tap("flight"+str(i))
			await tap("action")
		game.view=6
		game.update_camera(0.)
		game.hud.clean=true
		await capture("weather"+str(i))
		game.hud.clean=false
		game.view=0
		game.update_camera(0.)
		await capture("flight"+str(i))
		check(game.world.placards[0][0].text==game.s.IDS[0],"Updated cargo labels "+str(i))
		check(game.s.wet()==game.world.rain.visible,"Weather "+str(i))
	game.queue_free()
	await process_frame
	print("Flight board failures ",failures)
	quit(1 if failures else 0)
