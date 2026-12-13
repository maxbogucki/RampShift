extends SceneTree
# Run a continuous career through the public input path, with real rendering
# at the handoffs and a faster logical clock between those frames.
var game
var failures=0
func _initialize(): call_deferred("run")
func check(value,msg):
	if not value:
		failures+=1
		print("FAIL ",msg)
func press(key):
	var e=InputEventKey.new()
	e.keycode=key
	e.pressed=true
	Input.parse_input_event(e)
	await process_frame
	e.pressed=false
	Input.parse_input_event(e)
	await process_frame
func capture(name):
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://evidence/"+name+".png")
func run():
	var save="user://season-"+str(OS.get_process_id())+".json"
	game=load("res://ramp.tscn").instantiate()
	root.add_child(game)
	game.career.open(save)
	game.muted=true
	for i in 4: await process_frame
	for flight in 6:
		if flight>0: await press(KEY_E)
		var s=game.s
		check(s.flight==flight and not s.started,"Start correct flight")
		check(game.world.aircraft[int(s.atlas)].visible,"Aircraft selected")
		var shot=false
		for action in 105:
			if s.finished: break
			await press(KEY_E)
			for frame in 140:
				if s.busy=="" and not s.assisted: break
				game._process(.16)
				if s.busy=="rollers" and s.progress>.44 and not shot:
					await process_frame
					await capture("career-transfer"+str(flight))
					shot=true
		print("Flight ",flight," time ",s.elapsed," score ",s.score()," stars ",game.career.stars()," status ",s.plan())
		check(s.finished and s.valid_load() and s.collisions==0,"Complete flight "+str(flight))
		check(game.career.stars()==(flight+1)*3,"Star count")
		if not s.finished: break
		game.command("action")
		check(s==game.s,"Ignore extra tap on completion")
		while game.results_delay>0: await process_frame
		await capture("dispatch"+str(flight))
	await press(KEY_F)
	await capture("earned-board")
	var book=preload("res://career.gd").new()
	book.open(save)
	check(book.stars()==18 and book.records.size()==6,"Career survives reload")
	await press(KEY_ESCAPE)
	await press(KEY_E)
	check(game.s.flight==5 and not game.s.started,"Fly again keeps last flight")
	DirAccess.remove_absolute(save)
	game.queue_free()
	await process_frame
	print("Season failures ",failures)
	quit(1 if failures else 0)
