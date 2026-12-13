extends SceneTree
var game
func _initialize():
	call_deferred("run")
func capture(tag):
	await RenderingServer.frame_post_draw
	var img=root.get_texture().get_image()
	img.save_png("res://evidence/"+tag+".png")
	print(tag," ",Engine.get_frames_per_second()," fps")
func key(code):
	var event=InputEventKey.new()
	event.keycode=code
	event.pressed=true
	Input.parse_input_event(event)
	await process_frame
	event.pressed=false
	Input.parse_input_event(event)
	await process_frame
func run():
	game=load("res://ramp.tscn").instantiate()
	root.add_child(game)
	for n in 12: await process_frame
	await capture("opening")
	await key(KEY_H)
	await capture("apron")
	await key(KEY_H)
	await key(KEY_TAB)
	await capture("tools")
	await key(KEY_O)
	await capture("operator")
	await key(KEY_O)
	for i in 32: await process_frame
	await key(KEY_M)
	await capture("manifest")
	await key(KEY_M)
	for n in game.views.size()-1:
		await key(KEY_C)
		await capture("view"+str(n+1))
	await key(KEY_C)
	await key(KEY_N)
	await capture("day")
	await key(KEY_N)
	for j in 120:
		var s=game.s
		if s.finished: break
		print(j," ",s.plan())
		await key(KEY_E)
		for f in 600:
			if s.busy=="" and not s.assisted: break
			await process_frame
			if f==19 and j in [1,2,4,6,28,30,33,42,47,49,63,78]: await capture("step"+str(j))
			if j==47 and f==46: await capture("shed-return")
			if j==2 and f==11:
				await key(KEY_H)
				await capture("transfer")
				await key(KEY_H)
	await capture("end")
	print("FINISHED ",game.s.finished," ",game.s.places," ",game.s.score())
	var passed=game.s.finished
	game.muted=true
	for i in 8: await process_frame
	game.queue_free()
	for i in 5: await process_frame
	quit(0 if passed else 1)
