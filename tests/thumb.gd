extends SceneTree
var game
var errors=0
func _initialize(): call_deferred("run")
func check(ok,msg):
	print("PASS " if ok else "FAIL ",msg)
	if not ok: errors+=1
func send(id,p,kind):
	var e=InputEventScreenDrag.new() if kind==2 else InputEventScreenTouch.new()
	e.index=id
	e.position=root.get_final_transform()*p
	if kind!=2: e.pressed=kind==1
	Input.parse_input_event(e)
	for i in 2: await process_frame
func tap(k):
	var center=game.hud.buttons[k].get_center()
	await send(0,center,1)
	await send(0,center,0)
func run():
	game=load("res://ramp.tscn").instantiate()
	root.add_child(game)
	game.muted=true
	var h=game.hud
	for i in 12: await process_frame
	await tap("menu")
	await tap("pad_mode")
	await tap("menu")
	game.command("training")
	game.command("drill4")
	game.command("action")
	for size in [Vector2i(932,430),Vector2i(390,844)]:
		root.size=size
		for i in 6: await process_frame
		check(h.buttons.has("stick") and not h.buttons.has("a"),"Course stick "+str(size))
		var p=h.thumb.center
		var r=h.thumb.reach
		var mouse=InputEventMouseButton.new()
		mouse.button_index=MOUSE_BUTTON_LEFT
		mouse.pressed=true
		mouse.position=p+Vector2.UP*r*.75
		h._input(mouse)
		check(h.thumb.axes(h).y<-.4,"Mouse drives stick")
		var hover=InputEventMouseMotion.new()
		hover.position=mouse.position
		hover.button_mask=0
		h._input(hover)
		check(h.thumb.axes(h)==Vector2.ZERO,"Unpressed mouse returning releases throttle")
		mouse.pressed=false
		h._input(mouse)
		await send(1,p+Vector2(.1,-.1)*r,1)
		check(h.thumb.axes(h)==Vector2.ZERO,"Neutral zone")
		await send(1,p+Vector2(.52,-.7)*r,2)
		var axes=h.thumb.axes(h)
		check(axes.x>.2 and axes.x<.5 and axes.y<-.5 and axes.y>-.7,"Progressive two-axis response")
		await send(2,p+Vector2.LEFT*r,1)
		await send(2,p,0)
		check(h.thumb.axes(h)==axes,"Second finger cannot steal stick")
		for i in 8: await process_frame
		check(game.s.speed>0 and game.s.heading>0,"Loaded tug turns and accelerates")
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://evidence/stick-%d.png"%size.x)
		var view=game.view
		await tap("camera")
		check(game.view!=view and h.thumb.axes(h)==axes,"View change preserves drive input")
		var speed=game.s.speed
		var b=h.buttons.brake.get_center()
		await send(3,b,1)
		check(game.s.speed<speed and h.thumb.axes(h)==axes,"Independent brake")
		await send(3,b,0)
		await send(1,p+Vector2(0,2)*r,2)
		check(h.thumb.axes(h)==Vector2.DOWN,"Reverse clamps outside pad")
		await send(1,Vector2.ZERO,0)
		check(h.thumb.axes(h)==Vector2.ZERO,"Release outside pad")
		await send(1,p-Vector2(0,r),1)
		game.command("reset")
		check(h.thumb.axes(h)==Vector2.ZERO,"Retry releases throttle")
		await send(1,p,0)
	game.command("cancel")
	for i in 4: await process_frame
	await tap("menu")
	await send(4,h.thumb.center+Vector2.UP*h.thumb.reach,1)
	h._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	check(h.thumb.axes(h)==Vector2.ZERO,"Focus clears stick")
	await send(4,Vector2.ZERO,0)
	await tap("pad_mode")
	check(h.buttons.has("a") and not h.buttons.has("stick"),"Arrows restored")
	game.queue_free()
	await process_frame
	print("Stick errors ",errors)
	quit(1 if errors else 0)
