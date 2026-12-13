extends SceneTree
var errors=0
var game
func _initialize(): call_deferred("run")
func check(ok,label):
	print("PASS " if ok else "FAIL ",label)
	if not ok: errors+=1
func press(code):
	var e=InputEventKey.new()
	e.keycode=code
	e.physical_keycode=code
	for down in [true,false]:
		e.pressed=down
		Input.parse_input_event(e)
		await process_frame
func run():
	var slot="user://reopen-"+str(OS.get_process_id())+".json"
	game=load("res://ramp.tscn").instantiate()
	root.add_child(game)
	game.checkpoint.open(slot,0)
	game.muted=true
	for i in 4: await process_frame
	await press(KEY_I)
	check(game.hud.guide,"Keyboard pauses")
	await press(KEY_ESCAPE)
	for i in 8:
		await press(KEY_E)
		for frame in 120:
			if game.s.busy=="": break
			game._process(.16)
	check(game.s.job==1 and FileAccess.file_exists(slot),"Dolly latch autosaves")
	var time=game.s.elapsed
	game.queue_free()
	await process_frame
	game=load("res://ramp.tscn").instantiate()
	root.add_child(game)
	game.muted=true
	game.checkpoint.open(slot,0)
	await press(KEY_F)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://evidence/reopen.png")
	check(game.resume_selected() and game.hud.buttons.has("action") and not game.hud.buttons.has("resume"),"One default Resume action on board")
	await press(KEY_U)
	check(game.s.job==1 and game.s.places[0]=="cart" and game.s.locks[0] and absf(game.s.elapsed-time)<.5,"U restores the secured pallet and clock")
	await press(KEY_E)
	check(game.s.busy=="lift","Next move after restore")
	await press(KEY_F)
	await RenderingServer.frame_post_draw
	check(not game.hud.buttons.has("resume"),"Cannot overwrite a running flight via resume")
	DirAccess.remove_absolute(slot)
	game.queue_free()
	await process_frame
	print("Reopen errors ",errors)
	quit(1 if errors else 0)
